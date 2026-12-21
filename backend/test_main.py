import unittest
from unittest.mock import AsyncMock, patch

import httpx

from main import app


class ApiTests(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self) -> None:
        self.client = httpx.AsyncClient(
            transport=httpx.ASGITransport(app=app),
            base_url="http://test",
        )

    async def asyncTearDown(self) -> None:
        await self.client.aclose()

    async def test_health(self) -> None:
        response = await self.client.get("/health")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {"status": "ok"})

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
