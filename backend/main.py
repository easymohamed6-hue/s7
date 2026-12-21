import re
from typing import Any
from urllib.parse import quote

import httpx
from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict, Field, field_validator

DISCORD_API = "https://discord.com/api/v10"
ID_PATTERN = re.compile(r"^\d{1,20}$")


class ApiError(Exception):
    def __init__(self, status_code: int, message: str):
        self.status_code = status_code
        self.message = message


class ActionRequest(BaseModel):
    model_config = ConfigDict(extra="ignore")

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


app = FastAPI()
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["GET", "POST", "OPTIONS"],
    allow_headers=["content-type"],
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


@app.post("/api/guilds")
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


@app.post("/api/channels/list")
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


@app.post("/api/roles/list")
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


@app.post("/api/channels/create")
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


@app.post("/api/channels/delete")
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


@app.post("/api/roles/create")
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


@app.post("/api/roles/delete")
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


@app.post("/api/messages/send")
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


@app.post("/api/members/ban")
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
