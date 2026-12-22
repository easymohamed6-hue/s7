import unittest
from unittest.mock import AsyncMock, patch
from os import environ

import httpx
import discord
from cryptography.fernet import Fernet

from main import (
    ApiError,
    app,
    require_authenticated_user,
    require_enabled_tool,
    require_maker_bots_enabled,
    require_request_limit,
    _create_maker_bot_client,
)


class ApiTests(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self) -> None:
        app.dependency_overrides[require_authenticated_user] = lambda: "test-user"
        app.dependency_overrides[require_enabled_tool] = lambda: None
        app.dependency_overrides[require_maker_bots_enabled] = lambda: None
        self.client = httpx.AsyncClient(
            transport=httpx.ASGITransport(app=app),
            base_url="http://test",
        )

    async def asyncTearDown(self) -> None:
        await self.client.aclose()
        app.dependency_overrides.clear()

    async def test_health(self) -> None:
        response = await self.client.get("/health")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {"status": "ok"})

    async def test_maker_bot_create_encrypts_token_and_never_returns_it(self) -> None:
        key = Fernet.generate_key()
        token = "this-is-a-test-bot-token-that-must-not-leak"
        row = {
            "id": "bot-row-id",
            "application_id": "12345678901234567",
            "bot_name": "TestBot",
            "guild_id": "23456789012345678",
            "voice_channel_id": "34567890123456789",
            "modules": ["voice_presence", "ping"],
            "enabled": True,
            "status": "starting",
            "status_message": None,
            "created_at": "2026-01-01T00:00:00Z",
        }
        with (
            patch.dict(environ, {"MAKER_BOT_ENCRYPTION_KEY": key.decode()}),
            patch(
                "main.discord_request",
                new=AsyncMock(
                    side_effect=[
                        {"id": "12345678901234567", "username": "TestBot"},
                        [{"id": "34567890123456789", "type": 2}],
                    ]
                ),
            ),
            patch(
                "main._supabase_admin_request",
                new=AsyncMock(return_value=httpx.Response(201, json=[row])),
            ) as save_bot,
        ):
            response = await self.client.post(
                "/api/maker-bots",
                json={
                    "botToken": token,
                    "applicationId": "12345678901234567",
                    "guildId": "23456789012345678",
                    "voiceChannelId": "34567890123456789",
                    "modules": ["voice_presence", "ping"],
                },
            )

        self.assertEqual(response.status_code, 200)
        self.assertNotIn(token, response.text)
        encrypted = save_bot.await_args.kwargs["body"]["encrypted_token"]
        self.assertNotEqual(encrypted, token)
        self.assertEqual(Fernet(key).decrypt(encrypted.encode()).decode(), token)
        self.assertEqual(save_bot.await_args.kwargs["body"]["owner_id"], "test-user")

    async def test_maker_bot_create_rejects_mismatched_application_id(self) -> None:
        with (
            patch(
                "main.discord_request",
                new=AsyncMock(return_value={"id": "12345678901234567", "username": "Bot"}),
            ),
            patch("main._supabase_admin_request", new=AsyncMock()) as save_bot,
        ):
            response = await self.client.post(
                "/api/maker-bots",
                json={
                    "botToken": "this-is-a-test-bot-token-that-must-not-leak",
                    "applicationId": "23456789012345678",
                    "guildId": "34567890123456789",
                    "voiceChannelId": "45678901234567890",
                    "modules": ["ping"],
                },
            )

        self.assertEqual(response.status_code, 400)
        save_bot.assert_not_awaited()

    async def test_maker_bot_list_is_owner_scoped_and_excludes_token(self) -> None:
        row = {
            "id": "bot-row-id",
            "application_id": "12345678901234567",
            "bot_name": "TestBot",
            "guild_id": "23456789012345678",
            "voice_channel_id": "34567890123456789",
            "modules": ["ping"],
            "enabled": True,
            "status": "running",
            "status_message": None,
            "created_at": "2026-01-01T00:00:00Z",
        }
        with patch(
            "main._supabase_admin_request",
            new=AsyncMock(return_value=httpx.Response(200, json=[row])),
        ) as get_bots:
            response = await self.client.get("/api/maker-bots")

        self.assertEqual(response.status_code, 200)
        self.assertNotIn("encrypted_token", response.text)
        self.assertEqual(
            get_bots.await_args.kwargs["params"]["owner_id"],
            "eq.test-user",
        )
        self.assertNotIn("encrypted_token", get_bots.await_args.kwargs["params"]["select"])

    async def test_maker_bot_mutations_cannot_access_another_users_bot(self) -> None:
        with patch(
            "main._supabase_admin_request",
            new=AsyncMock(return_value=httpx.Response(200, json=[])),
        ) as change_bot:
            patch_response = await self.client.patch(
                "/api/maker-bots/00000000-0000-4000-8000-000000000001",
                json={"enabled": False},
            )
            delete_response = await self.client.delete(
                "/api/maker-bots/00000000-0000-4000-8000-000000000001",
            )

        self.assertEqual(patch_response.status_code, 404)
        self.assertEqual(delete_response.status_code, 404)
        self.assertEqual(change_bot.await_count, 2)
        for call in change_bot.await_args_list:
            self.assertEqual(call.kwargs["params"]["owner_id"], "eq.test-user")

    async def test_maker_bot_registers_only_selected_slash_commands(self) -> None:
        client = _create_maker_bot_client(
            {
                "id": "bot-row-id",
                "application_id": "12345678901234567",
                "guild_id": "23456789012345678",
                "voice_channel_id": None,
                "modules": ["help", "ping"],
            }
        )

        self.assertEqual(
            {
                command.name
                for command in client.tree.get_commands(
                    guild=discord.Object(id=23456789012345678)
                )
            },
            {"help", "ping"},
        )
        self.assertFalse(client.intents.message_content)
        self.assertFalse(client.intents.voice_states)

    async def test_api_requires_a_supabase_session(self) -> None:
        app.dependency_overrides.clear()
        response = await self.client.post(
            "/api/guilds",
            json={"token": "test-token"},
        )

        self.assertEqual(response.status_code, 401)
        self.assertIn("تسجيل الدخول", response.json()["error"])

    async def test_api_accepts_a_verified_supabase_session(self) -> None:
        app.dependency_overrides.pop(require_authenticated_user)
        with (
            patch(
                "main._supabase_get",
                new=AsyncMock(
                    return_value=httpx.Response(200, json={"id": "verified-user"})
                ),
            ) as verify_session,
            patch("main.discord_request", new=AsyncMock(return_value=[])),
        ):
            response = await self.client.post(
                "/api/guilds",
                headers={"Authorization": "Bearer verified-session"},
                json={"token": "test-token"},
            )

        self.assertEqual(response.status_code, 200)
        verify_session.assert_awaited_once_with(
            "/auth/v1/user",
            access_token="verified-session",
        )

    async def test_api_checks_app_and_tool_controls(self) -> None:
        app.dependency_overrides.pop(require_enabled_tool)
        with patch(
            "main._require_open_control",
            new=AsyncMock(
                side_effect=[
                    None,
                    ApiError(403, "الأداة مغلقة مؤقتًا."),
                ]
            ),
        ) as check_control:
            response = await self.client.post(
                "/api/guilds",
                json={"token": "test-token"},
            )

        self.assertEqual(response.status_code, 403)
        self.assertEqual(check_control.await_count, 2)

    async def test_rate_limit_rejects_excess_requests_for_a_user(self) -> None:
        with patch("main.API_REQUEST_LIMIT", 1):
            await require_request_limit("rate-limit-test-user")
            with self.assertRaises(ApiError) as error:
                await require_request_limit("rate-limit-test-user")

        self.assertEqual(error.exception.status_code, 429)

    async def test_channel_delete_rejects_ids_outside_selected_guild(self) -> None:
        with patch(
            "main.discord_request",
            new=AsyncMock(return_value=[{"id": "456", "type": 0}]),
        ) as discord_request:
            response = await self.client.post(
                "/api/channels/delete",
                json={
                    "token": "test-token",
                    "guildId": "123",
                    "channelId": "789",
                },
            )

        self.assertEqual(response.status_code, 404)
        self.assertEqual(response.json()["error"], "الروم غير موجود في السيرفر المحدد.")
        discord_request.assert_awaited_once()

    async def test_message_send_disables_mentions_and_checks_guild(self) -> None:
        with patch(
            "main.discord_request",
            new=AsyncMock(
                side_effect=[
                    [{"id": "456", "type": 0}],
                    {"id": "789"},
                ]
            ),
        ) as discord_request:
            response = await self.client.post(
                "/api/messages/send",
                json={
                    "token": "test-token",
                    "guildId": "123",
                    "channelId": "456",
                    "content": "@everyone Hello",
                },
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(
            discord_request.await_args_list[1].args[1:],
            (
                "POST",
                "/channels/456/messages",
                {"content": "@everyone Hello", "allowed_mentions": {"parse": []}},
            ),
        )

    async def test_everyone_role_cannot_be_deleted(self) -> None:
        with patch(
            "main.discord_request",
            new=AsyncMock(
                return_value=[{"id": "123", "name": "@everyone", "managed": False}]
            ),
        ) as discord_request:
            response = await self.client.post(
                "/api/roles/delete",
                json={
                    "token": "test-token",
                    "guildId": "123",
                    "roleId": "123",
                },
            )

        self.assertEqual(response.status_code, 400)
        self.assertIn("@everyone", response.json()["error"])
        discord_request.assert_awaited_once()

    async def test_ban_keeps_message_history(self) -> None:
        with patch(
            "main.discord_request",
            new=AsyncMock(side_effect=[None, None]),
        ) as discord_request:
            response = await self.client.post(
                "/api/members/ban",
                json={
                    "token": "test-token",
                    "guildId": "123",
                    "userId": "456",
                    "reason": "moderation",
                },
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(discord_request.await_count, 2)
        self.assertEqual(
            discord_request.await_args_list[1].args[2],
            "/guilds/123/bans/456",
        )
        self.assertEqual(
            discord_request.await_args_list[1].args[3],
            {"delete_message_seconds": 0},
        )
