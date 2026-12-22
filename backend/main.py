import asyncio
import logging
import os
import re
import time
from collections import deque
from datetime import datetime, timezone
from typing import Any
from uuid import UUID
from urllib.parse import quote, urlparse

import discord
import httpx
from cryptography.fernet import Fernet, InvalidToken
from discord import app_commands
from discord.ext import commands
from fastapi import Depends, FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict, Field, field_validator

DISCORD_API = "https://discord.com/api/v10"
ID_PATTERN = re.compile(r"^\d{1,20}$")
TOOL_KEY = "bot_servers"
MAKER_BOTS_TOOL_KEY = "maker_bots"
API_REQUEST_LIMIT = 60
API_REQUEST_WINDOW_SECONDS = 60
MAKER_BOT_POLL_SECONDS = 15
logger = logging.getLogger(__name__)
_user_request_times: dict[str, deque[float]] = {}
_rate_limit_lock = asyncio.Lock()
_maker_bot_worker_task: asyncio.Task[None] | None = None
_active_maker_bots: dict[
    str, tuple[tuple[str, ...], discord.Client, asyncio.Task[None]]
] = {}

ALLOWED_ORIGINS = [
    origin.strip()
    for origin in os.getenv("TCORD_ALLOWED_ORIGINS", "").split(",")
    if origin.strip()
]


class ApiError(Exception):
    def __init__(self, status_code: int, message: str):
        self.status_code = status_code
        self.message = message


class ActionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    token: str = Field(min_length=1, max_length=300)
    guildId: str | None = Field(default=None, max_length=20)
    channelId: str | None = Field(default=None, max_length=20)
    roleId: str | None = Field(default=None, max_length=20)
    userId: str | None = Field(default=None, max_length=20)
    name: str | None = Field(default=None, max_length=100)
    content: str | None = Field(default=None, max_length=2000)
    reason: str | None = Field(default=None, max_length=512)

    @field_validator("token")
    @classmethod
    def trim_token(cls, value: str) -> str:
        token = value.strip()
        if not token:
            raise ValueError("token is required")
        return token

    @field_validator("guildId", "channelId", "roleId", "userId")
    @classmethod
    def validate_ids(cls, value: str | None) -> str | None:
        if value is None:
            return value
        normalized = value.strip()
        if not ID_PATTERN.fullmatch(normalized):
            raise ValueError("invalid id")
        return normalized

    @field_validator("name", "content", "reason")
    @classmethod
    def trim_optional_text(cls, value: str | None) -> str | None:
        return value.strip() if value is not None else None


class MakerBotCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    botToken: str = Field(min_length=20, max_length=300)
    applicationId: str = Field(min_length=17, max_length=20)
    guildId: str = Field(min_length=17, max_length=20)
    voiceChannelId: str | None = Field(default=None, min_length=17, max_length=20)
    modules: list[str] = Field(min_length=1, max_length=3)

    @field_validator("botToken")
    @classmethod
    def trim_bot_token(cls, value: str) -> str:
        token = value.strip()
        if not token:
            raise ValueError("bot token is required")
        return token

    @field_validator("applicationId", "guildId")
    @classmethod
    def validate_maker_bot_ids(cls, value: str) -> str:
        normalized = value.strip()
        if not re.fullmatch(r"^\d{17,20}$", normalized):
            raise ValueError("invalid Discord ID")
        return normalized

    @field_validator("voiceChannelId")
    @classmethod
    def validate_voice_channel_id(cls, value: str | None) -> str | None:
        if value is None:
            return None
        normalized = value.strip()
        if not re.fullmatch(r"^\d{17,20}$", normalized):
            raise ValueError("invalid Discord ID")
        return normalized

    @field_validator("modules")
    @classmethod
    def validate_maker_bot_modules(cls, values: list[str]) -> list[str]:
        supported = {"voice_presence", "help", "ping"}
        if not values or len(set(values)) != len(values):
            raise ValueError("choose unique modules")
        if not set(values).issubset(supported):
            raise ValueError("unsupported module")
        return values


class MakerBotEnabledRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    enabled: bool


app = FastAPI()
app.add_middleware(
    CORSMiddleware,
    allow_origins=ALLOWED_ORIGINS,
    allow_methods=["GET", "POST", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=["authorization", "content-type"],
)


@app.exception_handler(ApiError)
async def handle_api_error(_request: Request, error: ApiError) -> JSONResponse:
    return JSONResponse(
        status_code=error.status_code,
        content={"error": error.message},
        headers={"cache-control": "no-store"},
    )


@app.exception_handler(RequestValidationError)
async def handle_validation_error(
    _request: Request, _error: RequestValidationError
) -> JSONResponse:
    return JSONResponse(
        status_code=400,
        content={"error": "بيانات الطلب غير صالحة."},
        headers={"cache-control": "no-store"},
    )


@app.middleware("http")
async def limit_request_size(request: Request, call_next: Any) -> Any:
    content_length = request.headers.get("content-length")
    if content_length and content_length.isdigit() and int(content_length) > 16 * 1024:
        return JSONResponse(
            status_code=413,
            content={"error": "حجم الطلب أكبر من المسموح."},
            headers={"cache-control": "no-store"},
        )
    response = await call_next(request)
    response.headers["cache-control"] = "no-store"
    return response


def _supabase_settings() -> tuple[str, str]:
    project_url = os.getenv("SUPABASE_URL", "").strip().rstrip("/")
    anon_key = os.getenv("SUPABASE_ANON_KEY", "").strip()
    parsed_url = urlparse(project_url)
    if (
        parsed_url.scheme != "https"
        or not parsed_url.netloc
        or parsed_url.username is not None
        or parsed_url.password is not None
        or not anon_key
    ):
        raise ApiError(503, "خدمة المصادقة غير مضبوطة على الخادم.")
    return project_url, anon_key


async def _supabase_get(
    path: str,
    *,
    params: dict[str, str] | None = None,
    access_token: str | None = None,
) -> httpx.Response:
    project_url, anon_key = _supabase_settings()
    headers = {
        "apikey": anon_key,
        "Authorization": f"Bearer {access_token or anon_key}",
    }
    try:
        async with httpx.AsyncClient(timeout=8) as client:
            return await client.get(
                f"{project_url}{path}",
                params=params,
                headers=headers,
            )
    except httpx.HTTPError as error:
        raise ApiError(503, "تعذر التحقق من إعدادات الأمان.") from error


async def require_authenticated_user(request: Request) -> str:
    authorization = request.headers.get("authorization", "")
    scheme, separator, access_token = authorization.partition(" ")
    access_token = access_token.strip()
    if (
        not separator
        or scheme.lower() != "bearer"
        or not access_token
        or len(access_token) > 8192
    ):
        raise ApiError(401, "يلزم تسجيل الدخول لاستخدام هذه الخدمة.")

    response = await _supabase_get(
        "/auth/v1/user",
        access_token=access_token,
    )
    if response.status_code in (401, 403):
        raise ApiError(401, "انتهت جلسة تسجيل الدخول. سجّل الدخول مجددًا.")
    if response.status_code != 200:
        raise ApiError(503, "تعذر التحقق من جلسة تسجيل الدخول.")
    try:
        user = response.json()
    except ValueError as error:
        raise ApiError(503, "استجابة غير متوقعة من خدمة المصادقة.") from error
    if not isinstance(user, dict) or not isinstance(user.get("id"), str):
        raise ApiError(401, "جلسة تسجيل الدخول غير صالحة.")
    return user["id"]


async def _require_open_control(
    table: str,
    filters: dict[str, str],
    label: str,
) -> None:
    response = await _supabase_get(
        f"/rest/v1/{table}",
        params={"select": "status", **filters},
    )
    if response.status_code != 200:
        raise ApiError(503, "تعذر التحقق من حالة التطبيق أو الأداة.")
    try:
        rows = response.json()
    except ValueError as error:
        raise ApiError(503, "استجابة غير متوقعة من Supabase.") from error
    if (
        not isinstance(rows, list)
        or len(rows) != 1
        or not isinstance(rows[0], dict)
        or rows[0].get("status") not in ("open", "close")
    ):
        raise ApiError(503, "إعداد حالة التطبيق أو الأداة غير مكتمل.")
    if rows[0]["status"] != "open":
        raise ApiError(403, f"{label} مغلق مؤقتًا.")


async def require_enabled_tool() -> None:
    await _require_open_control(
        "app_control",
        {"id": "eq.1"},
        "التطبيق",
    )
    await _require_open_control(
        "tool_control",
        {"tool_key": f"eq.{TOOL_KEY}"},
        "الأداة",
    )


async def require_maker_bots_enabled() -> None:
    await _require_open_control(
        "app_control",
        {"id": "eq.1"},
        "التطبيق",
    )
    await _require_open_control(
        "tool_control",
        {"tool_key": f"eq.{MAKER_BOTS_TOOL_KEY}"},
        "أداة Maker Bots",
    )


async def require_request_limit(
    user_id: str = Depends(require_authenticated_user),
) -> None:
    now = time.monotonic()
    async with _rate_limit_lock:
        for tracked_user, request_times in list(_user_request_times.items()):
            while (
                request_times
                and now - request_times[0] >= API_REQUEST_WINDOW_SECONDS
            ):
                request_times.popleft()
            if not request_times:
                del _user_request_times[tracked_user]

        request_times = _user_request_times.setdefault(user_id, deque())
        if len(request_times) >= API_REQUEST_LIMIT:
            raise ApiError(429, "طلبات كثيرة. انتظر قليلًا ثم حاول مجددًا.")
        request_times.append(now)


def _protected_api_dependencies() -> list[Any]:
    return [
        Depends(require_authenticated_user),
        Depends(require_request_limit),
        Depends(require_enabled_tool),
    ]


def _maker_bot_api_dependencies() -> list[Any]:
    return [
        Depends(require_authenticated_user),
        Depends(require_request_limit),
        Depends(require_maker_bots_enabled),
    ]


def _supabase_service_key() -> str:
    service_key = os.getenv("SUPABASE_SERVICE_ROLE_KEY", "").strip()
    if not service_key:
        raise ApiError(503, "خدمة إدارة البوتات غير مضبوطة على الخادم.")
    return service_key


async def _supabase_admin_request(
    method: str,
    path: str,
    *,
    params: dict[str, str] | None = None,
    body: Any = None,
    prefer: str | None = None,
) -> httpx.Response:
    project_url, _ = _supabase_settings()
    service_key = _supabase_service_key()
    headers = {
        "apikey": service_key,
        "Authorization": f"Bearer {service_key}",
        "Content-Type": "application/json",
    }
    if prefer:
        headers["Prefer"] = prefer
    try:
        async with httpx.AsyncClient(timeout=12) as client:
            response = await client.request(
                method,
                f"{project_url}{path}",
                params=params,
                headers=headers,
                json=body,
            )
    except httpx.HTTPError as error:
        raise ApiError(503, "تعذر الاتصال بخدمة إدارة البوتات.") from error
    if response.status_code == 409:
        raise ApiError(409, "هذا البوت مسجل بالفعل في Maker Bots.")
    if not response.is_success:
        logger.warning(
            "Supabase bot-management request failed with status %s",
            response.status_code,
        )
        raise ApiError(503, "تعذر حفظ بيانات البوت على الخادم.")
    return response


def _maker_bot_fernet() -> Fernet:
    key = os.getenv("MAKER_BOT_ENCRYPTION_KEY", "").strip()
    if not key:
        raise ApiError(503, "تشفير توكنات البوت غير مضبوط على الخادم.")
    try:
        return Fernet(key.encode("ascii"))
    except (ValueError, UnicodeEncodeError) as error:
        raise ApiError(503, "مفتاح تشفير توكنات البوت غير صالح.") from error


def _maker_bot_response(row: dict[str, Any]) -> dict[str, Any]:
    return {
        "id": row.get("id"),
        "applicationId": row.get("application_id"),
        "botName": row.get("bot_name"),
        "guildId": row.get("guild_id"),
        "voiceChannelId": row.get("voice_channel_id"),
        "modules": row.get("modules"),
        "enabled": row.get("enabled"),
        "status": row.get("status"),
        "statusMessage": row.get("status_message"),
        "createdAt": row.get("created_at"),
    }


def required(value: str | None, label: str, max_length: int) -> str:
    if value is None or not value or len(value) > max_length:
        raise ApiError(400, f"حقل {label} مطلوب أو غير صالح.")
    return value


def required_id(value: str | None, label: str) -> str:
    normalized = required(value, label, 20)
    if not ID_PATTERN.fullmatch(normalized):
        raise ApiError(400, f"قيمة {label} غير صالحة.")
    return normalized


def discord_error(status_code: int) -> str:
    if status_code == 401:
        return "توكن البوت غير صحيح أو لم يعد صالحًا."
    if status_code == 403:
        return "البوت لا يملك الصلاحية المطلوبة في هذا السيرفر."
    if status_code == 404:
        return "العنصر المطلوب غير موجود في هذا السيرفر."
    if status_code == 429:
        return "أرسل Discord طلبات كثيرة. حاول بعد قليل."
    if status_code >= 500:
        return "Discord يواجه مشكلة مؤقتة. حاول مرة أخرى."
    return "رفض Discord هذا الطلب. تحقق من البيانات والصلاحيات."


async def discord_request(
    token: str,
    method: str,
    path: str,
    body: dict[str, Any] | None = None,
    audit_reason: str | None = None,
) -> Any:
    headers = {"Authorization": f"Bot {token}"}
    if audit_reason:
        headers["X-Audit-Log-Reason"] = quote(audit_reason, safe="")

    try:
        async with httpx.AsyncClient(timeout=20) as client:
            response = await client.request(
                method,
                f"{DISCORD_API}{path}",
                headers=headers,
                json=body,
            )
    except httpx.HTTPError as error:
        raise ApiError(502, "تعذر الاتصال بـ Discord. حاول مرة أخرى.") from error

    if not response.is_success:
        raise ApiError(response.status_code, discord_error(response.status_code))
    if not response.content:
        return None
    try:
        return response.json()
    except ValueError as error:
        raise ApiError(502, "استجابة غير متوقعة من Discord.") from error


def channel_path(guild_id: str) -> str:
    return f"/guilds/{guild_id}/channels"


def response_data(data: Any) -> dict[str, Any]:
    return {"data": data}


@app.get("/health")
async def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/api/maker-bots", dependencies=_maker_bot_api_dependencies())
async def list_maker_bots(
    user_id: str = Depends(require_authenticated_user),
) -> dict[str, Any]:
    response = await _supabase_admin_request(
        "GET",
        "/rest/v1/maker_bots",
        params={
            "select": (
                "id,application_id,bot_name,guild_id,voice_channel_id,"
                "modules,enabled,status,status_message,created_at"
            ),
            "owner_id": f"eq.{user_id}",
            "order": "created_at.desc",
        },
    )
    try:
        rows = response.json()
    except ValueError as error:
        raise ApiError(503, "استجابة غير متوقعة من خدمة إدارة البوتات.") from error
    if not isinstance(rows, list) or not all(isinstance(row, dict) for row in rows):
        raise ApiError(503, "استجابة غير متوقعة من خدمة إدارة البوتات.")
    return response_data([_maker_bot_response(row) for row in rows])


@app.post("/api/maker-bots", dependencies=_maker_bot_api_dependencies())
async def create_maker_bot(
    request: MakerBotCreateRequest,
    user_id: str = Depends(require_authenticated_user),
) -> dict[str, Any]:
    bot_user = await discord_request(
        request.botToken,
        "GET",
        "/users/@me",
    )
    if (
        not isinstance(bot_user, dict)
        or bot_user.get("id") != request.applicationId
        or not isinstance(bot_user.get("username"), str)
    ):
        raise ApiError(400, "Application ID لا يطابق هوية البوت.")

    if "voice_presence" in request.modules:
        if request.voiceChannelId is None:
            raise ApiError(400, "أدخل ID الروم الصوتي لاستخدام ميزة البقاء فيه.")
        channels = await discord_request(
            request.botToken,
            "GET",
            channel_path(request.guildId),
        )
        voice_channel = (
            next(
                (
                    channel
                    for channel in channels
                    if isinstance(channel, dict)
                    and channel.get("id") == request.voiceChannelId
                ),
                None,
            )
            if isinstance(channels, list)
            else None
        )
        if voice_channel is None or voice_channel.get("type") not in (2, 13):
            raise ApiError(400, "اختر رومًا صوتيًا موجودًا في السيرفر المحدد.")

    encrypted_token = _maker_bot_fernet().encrypt(
        request.botToken.encode("utf-8")
    ).decode("ascii")
    response = await _supabase_admin_request(
        "POST",
        "/rest/v1/maker_bots",
        body={
            "owner_id": user_id,
            "application_id": request.applicationId,
            "bot_name": bot_user["username"],
            "guild_id": request.guildId,
            "voice_channel_id": request.voiceChannelId,
            "modules": request.modules,
            "enabled": True,
            "status": "starting",
            "status_message": None,
            "encrypted_token": encrypted_token,
        },
        prefer="return=representation",
    )
    try:
        rows = response.json()
    except ValueError as error:
        raise ApiError(503, "استجابة غير متوقعة من خدمة إدارة البوتات.") from error
    if not isinstance(rows, list) or len(rows) != 1 or not isinstance(rows[0], dict):
        raise ApiError(503, "تعذر إنشاء سجل البوت.")
    return response_data(_maker_bot_response(rows[0]))


@app.patch(
    "/api/maker-bots/{bot_id}",
    dependencies=_maker_bot_api_dependencies(),
)
async def set_maker_bot_enabled(
    bot_id: UUID,
    request: MakerBotEnabledRequest,
    user_id: str = Depends(require_authenticated_user),
) -> dict[str, Any]:
    enabled = request.enabled
    response = await _supabase_admin_request(
        "PATCH",
        "/rest/v1/maker_bots",
        params={
            "id": f"eq.{bot_id}",
            "owner_id": f"eq.{user_id}",
        },
        body={
            "enabled": enabled,
            "status": "starting" if enabled else "stopped",
            "status_message": None if enabled else "تم الإيقاف من لوحة التحكم.",
            "updated_at": datetime.now(timezone.utc).isoformat(),
        },
        prefer="return=representation",
    )
    try:
        rows = response.json()
    except ValueError as error:
        raise ApiError(503, "استجابة غير متوقعة من خدمة إدارة البوتات.") from error
    if not isinstance(rows, list) or len(rows) != 1 or not isinstance(rows[0], dict):
        raise ApiError(404, "لم يتم العثور على هذا البوت في حسابك.")
    return response_data(_maker_bot_response(rows[0]))


@app.delete(
    "/api/maker-bots/{bot_id}",
    dependencies=_maker_bot_api_dependencies(),
)
async def delete_maker_bot(
    bot_id: UUID,
    user_id: str = Depends(require_authenticated_user),
) -> dict[str, bool]:
    response = await _supabase_admin_request(
        "DELETE",
        "/rest/v1/maker_bots",
        params={
            "id": f"eq.{bot_id}",
            "owner_id": f"eq.{user_id}",
        },
        prefer="return=representation",
    )
    try:
        rows = response.json()
    except ValueError as error:
        raise ApiError(503, "استجابة غير متوقعة من خدمة إدارة البوتات.") from error
    if not isinstance(rows, list) or len(rows) != 1:
        raise ApiError(404, "لم يتم العثور على هذا البوت في حسابك.")
    await _stop_maker_bot(str(bot_id))
    return {"deleted": True}


@app.post("/api/guilds", dependencies=_protected_api_dependencies())
async def list_guilds(request: ActionRequest) -> dict[str, Any]:
    guilds = await discord_request(request.token, "GET", "/users/@me/guilds")
    if not isinstance(guilds, list):
        raise ApiError(502, "استجابة غير متوقعة من Discord.")
    return response_data(
        [
            {
                "id": guild.get("id"),
                "name": guild.get("name"),
                "icon": guild.get("icon"),
                "owner": guild.get("owner"),
            }
            for guild in guilds
            if isinstance(guild, dict)
        ]
    )


@app.post("/api/channels/list", dependencies=_protected_api_dependencies())
async def list_channels(request: ActionRequest) -> dict[str, Any]:
    guild_id = required_id(request.guildId, "السيرفر")
    channels = await discord_request(
        request.token, "GET", channel_path(guild_id)
    )
    if not isinstance(channels, list):
        raise ApiError(502, "استجابة غير متوقعة من Discord.")
    return response_data(
        [
            {
                "id": channel.get("id"),
                "name": channel.get("name"),
                "type": channel.get("type"),
                "parentId": channel.get("parent_id"),
            }
            for channel in channels
            if isinstance(channel, dict)
        ]
    )


@app.post("/api/roles/list", dependencies=_protected_api_dependencies())
async def list_roles(request: ActionRequest) -> dict[str, Any]:
    guild_id = required_id(request.guildId, "السيرفر")
    roles = await discord_request(
        request.token, "GET", f"/guilds/{guild_id}/roles"
    )
    if not isinstance(roles, list):
        raise ApiError(502, "استجابة غير متوقعة من Discord.")
    return response_data(
        [
            {
                "id": role.get("id"),
                "name": role.get("name"),
                "managed": role.get("managed"),
                "position": role.get("position"),
            }
            for role in roles
            if isinstance(role, dict)
        ]
    )


@app.post("/api/channels/create", dependencies=_protected_api_dependencies())
async def create_channel(request: ActionRequest) -> dict[str, Any]:
    guild_id = required_id(request.guildId, "السيرفر")
    name = required(request.name, "اسم الروم", 100)
    result = await discord_request(
        request.token,
        "POST",
        channel_path(guild_id),
        {"name": name, "type": 0},
    )
    return response_data(result)


@app.post("/api/channels/delete", dependencies=_protected_api_dependencies())
async def delete_channel(request: ActionRequest) -> dict[str, Any]:
    guild_id = required_id(request.guildId, "السيرفر")
    channel_id = required_id(request.channelId, "الروم")
    channels = await discord_request(
        request.token, "GET", channel_path(guild_id)
    )
    if not isinstance(channels, list) or not any(
        isinstance(channel, dict) and channel.get("id") == channel_id
        for channel in channels
    ):
        raise ApiError(404, "الروم غير موجود في السيرفر المحدد.")
    result = await discord_request(
        request.token,
        "DELETE",
        f"/channels/{channel_id}",
        audit_reason=f"Delete channel {channel_id}",
    )
    return response_data(result)


@app.post("/api/roles/create", dependencies=_protected_api_dependencies())
async def create_role(request: ActionRequest) -> dict[str, Any]:
    guild_id = required_id(request.guildId, "السيرفر")
    name = required(request.name, "اسم الرتبة", 100)
    result = await discord_request(
        request.token,
        "POST",
        f"/guilds/{guild_id}/roles",
        {"name": name},
    )
    return response_data(result)


@app.post("/api/roles/delete", dependencies=_protected_api_dependencies())
async def delete_role(request: ActionRequest) -> dict[str, Any]:
    guild_id = required_id(request.guildId, "السيرفر")
    role_id = required_id(request.roleId, "الرتبة")
    roles = await discord_request(
        request.token, "GET", f"/guilds/{guild_id}/roles"
    )
    if not isinstance(roles, list):
        raise ApiError(502, "استجابة غير متوقعة من Discord.")
    role = next(
        (
            item
            for item in roles
            if isinstance(item, dict) and item.get("id") == role_id
        ),
        None,
    )
    if role is None:
        raise ApiError(404, "الرتبة غير موجودة في السيرفر المحدد.")
    if role_id == guild_id or role.get("managed"):
        raise ApiError(400, "لا يمكن حذف رتبة @everyone أو رتبة مُدارة.")
    result = await discord_request(
        request.token,
        "DELETE",
        f"/guilds/{guild_id}/roles/{role_id}",
        audit_reason=f"Delete role {role_id}",
    )
    return response_data(result)


@app.post("/api/messages/send", dependencies=_protected_api_dependencies())
async def send_message(request: ActionRequest) -> dict[str, Any]:
    guild_id = required_id(request.guildId, "السيرفر")
    channel_id = required_id(request.channelId, "الروم")
    content = required(request.content, "الرسالة", 2000)
    channels = await discord_request(
        request.token, "GET", channel_path(guild_id)
    )
    channel = (
        next(
            (
                item
                for item in channels
                if isinstance(item, dict) and item.get("id") == channel_id
            ),
            None,
        )
        if isinstance(channels, list)
        else None
    )
    if channel is None or channel.get("type") not in (0, 5):
        raise ApiError(400, "اختر رومًا نصيًا من السيرفر المحدد.")
    result = await discord_request(
        request.token,
        "POST",
        f"/channels/{channel_id}/messages",
        {"content": content, "allowed_mentions": {"parse": []}},
    )
    return response_data(result)


@app.post("/api/members/ban", dependencies=_protected_api_dependencies())
async def ban_member(request: ActionRequest) -> dict[str, Any]:
    guild_id = required_id(request.guildId, "السيرفر")
    user_id = required_id(request.userId, "معرّف العضو")
    reason = request.reason or ""
    await discord_request(
        request.token, "GET", f"/guilds/{guild_id}/members/{user_id}"
    )
    result = await discord_request(
        request.token,
        "PUT",
        f"/guilds/{guild_id}/bans/{user_id}",
        {"delete_message_seconds": 0},
        audit_reason=reason or "Ban member requested from TCord",
    )
    return response_data(result)


async def _maker_bot_rows() -> list[dict[str, Any]]:
    response = await _supabase_admin_request(
        "GET",
        "/rest/v1/maker_bots",
        params={
            "select": (
                "id,application_id,bot_name,guild_id,voice_channel_id,"
                "modules,encrypted_token"
            ),
            "enabled": "eq.true",
        },
    )
    try:
        rows = response.json()
    except ValueError as error:
        raise ApiError(503, "استجابة غير متوقعة من خدمة إدارة البوتات.") from error
    if not isinstance(rows, list) or not all(isinstance(row, dict) for row in rows):
        raise ApiError(503, "استجابة غير متوقعة من خدمة إدارة البوتات.")
    return rows


async def _set_maker_bot_status(
    bot_id: str,
    status: str,
    message: str | None,
    *,
    enabled: bool | None = None,
) -> None:
    now = datetime.now(timezone.utc).isoformat()
    body: dict[str, Any] = {
        "status": status,
        "status_message": message,
        "updated_at": now,
    }
    if status == "running":
        body["last_seen_at"] = now
    if enabled is not None:
        body["enabled"] = enabled
    await _supabase_admin_request(
        "PATCH",
        "/rest/v1/maker_bots",
        params={"id": f"eq.{bot_id}"},
        body=body,
    )


def _maker_bot_signature(row: dict[str, Any]) -> tuple[str, ...]:
    required_fields = (
        "id",
        "application_id",
        "guild_id",
        "encrypted_token",
    )
    if any(not isinstance(row.get(field), str) for field in required_fields):
        raise ApiError(503, "إعدادات أحد البوتات المخزنة غير صالحة.")
    modules = row.get("modules")
    if not isinstance(modules, list) or not all(
        isinstance(module, str) for module in modules
    ):
        raise ApiError(503, "إعدادات أحد البوتات المخزنة غير صالحة.")
    voice_channel_id = row.get("voice_channel_id")
    if voice_channel_id is not None and not isinstance(voice_channel_id, str):
        raise ApiError(503, "إعدادات أحد البوتات المخزنة غير صالحة.")
    return (
        row["application_id"],
        row["guild_id"],
        voice_channel_id or "",
        row["encrypted_token"],
        *sorted(modules),
    )


def _create_maker_bot_client(row: dict[str, Any]) -> commands.Bot:
    bot_id = row["id"]
    guild_id = int(row["guild_id"])
    modules = set(row["modules"])
    guild = discord.Object(id=guild_id)
    intents = discord.Intents.none()
    intents.guilds = True
    intents.voice_states = "voice_presence" in modules

    class MakerBotClient(commands.Bot):
        async def setup_hook(self) -> None:
            await self.tree.sync(guild=guild)

    client = MakerBotClient(command_prefix="!", intents=intents)

    if "ping" in modules:

        async def ping_command(interaction: discord.Interaction) -> None:
            await interaction.response.send_message("Pong!", ephemeral=True)

        client.tree.add_command(
            app_commands.Command(
                name="ping",
                description="Check whether the bot is responding.",
                callback=ping_command,
            ),
            guild=guild,
        )

    if "help" in modules:

        async def help_command(interaction: discord.Interaction) -> None:
            enabled_commands = [
                f"/{name}" for name in ("help", "ping") if name in modules
            ]
            description = "الأوامر المتاحة: " + "، ".join(enabled_commands)
            await interaction.response.send_message(description, ephemeral=True)

        client.tree.add_command(
            app_commands.Command(
                name="help",
                description="Show the bot's available commands.",
                callback=help_command,
            ),
            guild=guild,
        )

    @client.event
    async def on_ready() -> None:
        if "voice_presence" in modules:
            try:
                target_guild = client.get_guild(guild_id)
                voice_channel_id = row.get("voice_channel_id")
                channel = (
                    target_guild.get_channel(int(voice_channel_id))
                    if target_guild is not None and isinstance(voice_channel_id, str)
                    else None
                )
                if not isinstance(channel, (discord.VoiceChannel, discord.StageChannel)):
                    await _set_maker_bot_status(
                        bot_id,
                        "error",
                        "روم الصوت غير متاح للبوت. تحقق من السيرفر والروم.",
                        enabled=False,
                    )
                    await client.close()
                    return
                current_voice = next(
                    (
                        voice
                        for voice in client.voice_clients
                        if voice.guild.id == guild_id
                    ),
                    None,
                )
                if current_voice is None or not current_voice.is_connected():
                    await channel.connect(timeout=20, reconnect=True)
            except (
                asyncio.TimeoutError,
                discord.ClientException,
                discord.Forbidden,
                discord.HTTPException,
            ):
                logger.exception("Maker Bot voice connection failed for %s", bot_id)
                await _set_maker_bot_status(
                    bot_id,
                    "error",
                    "تعذر الاتصال بالروم الصوتي. تحقق من صلاحيات البوت.",
                    enabled=False,
                )
                await client.close()
                return

        await _set_maker_bot_status(bot_id, "running", None)

    return client


async def _stop_maker_bot(bot_id: str) -> None:
    active = _active_maker_bots.pop(bot_id, None)
    if active is None:
        return
    _, client, task = active
    await client.close()
    if not task.done():
        task.cancel()
    await asyncio.gather(task, return_exceptions=True)


async def _stop_all_maker_bots() -> None:
    for bot_id in list(_active_maker_bots):
        await _stop_maker_bot(bot_id)


async def _reconcile_maker_bots() -> None:
    try:
        await require_maker_bots_enabled()
    except ApiError as error:
        if error.status_code != 403:
            raise
        await _stop_all_maker_bots()
        await _supabase_admin_request(
            "PATCH",
            "/rest/v1/maker_bots",
            params={"enabled": "eq.true"},
            body={
                "status": "stopped",
                "status_message": "أداة Maker Bots مغلقة من لوحة التحكم.",
                "updated_at": datetime.now(timezone.utc).isoformat(),
            },
        )
        return

    rows = await _maker_bot_rows()
    desired: dict[str, tuple[dict[str, Any], tuple[str, ...]]] = {}
    for row in rows:
        bot_id = row.get("id")
        if not isinstance(bot_id, str):
            raise ApiError(503, "إعدادات أحد البوتات المخزنة غير صالحة.")
        desired[bot_id] = (row, _maker_bot_signature(row))

    for bot_id, (signature, _client, task) in list(_active_maker_bots.items()):
        desired_entry = desired.get(bot_id)
        if desired_entry is None or desired_entry[1] != signature or task.done():
            await _stop_maker_bot(bot_id)
            if desired_entry is None:
                await _set_maker_bot_status(
                    bot_id,
                    "stopped",
                    "تم إيقاف البوت من لوحة التحكم.",
                )
            if task.done() and desired_entry is not None:
                try:
                    task.result()
                except asyncio.CancelledError:
                    pass
                except Exception:
                    logger.exception("Maker Bot stopped unexpectedly: %s", bot_id)
                    await _set_maker_bot_status(
                        bot_id,
                        "error",
                        "تعذر تشغيل البوت. تحقق من التوكن وإعدادات Discord.",
                        enabled=False,
                    )
                    desired.pop(bot_id, None)

    for bot_id, (row, signature) in desired.items():
        if bot_id in _active_maker_bots:
            continue
        try:
            encrypted_token = row["encrypted_token"]
            token = _maker_bot_fernet().decrypt(
                encrypted_token.encode("ascii")
            ).decode("utf-8")
        except (
            InvalidToken,
            ValueError,
            UnicodeEncodeError,
            UnicodeDecodeError,
        ) as error:
            logger.exception("Could not decrypt Maker Bot token for %s", bot_id)
            raise ApiError(503, "تعذر فك تشفير توكن أحد البوتات.") from error

        client = _create_maker_bot_client(row)
        await _set_maker_bot_status(bot_id, "starting", None)
        task = asyncio.create_task(client.start(token))
        _active_maker_bots[bot_id] = (signature, client, task)


async def _maker_bot_worker() -> None:
    while True:
        try:
            await _reconcile_maker_bots()
        except asyncio.CancelledError:
            raise
        except Exception:
            logger.exception("Maker Bots reconciliation failed; stopping active bots.")
            await _stop_all_maker_bots()
        await asyncio.sleep(MAKER_BOT_POLL_SECONDS)


@app.on_event("startup")
async def start_maker_bot_worker() -> None:
    global _maker_bot_worker_task
    _maker_bot_worker_task = asyncio.create_task(_maker_bot_worker())


@app.on_event("shutdown")
async def stop_maker_bot_worker() -> None:
    global _maker_bot_worker_task
    worker = _maker_bot_worker_task
    _maker_bot_worker_task = None
    if worker is not None:
        worker.cancel()
        await asyncio.gather(worker, return_exceptions=True)
    await _stop_all_maker_bots()
