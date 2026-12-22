import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tcord/tools/maker_bot_service.dart';

const _apiBaseUri = 'https://api.example.test';
const _testBot = <String, Object?>{
  'id': '00000000-0000-4000-8000-000000000001',
  'applicationId': '12345678901234567',
  'botName': 'Test Bot',
  'guildId': '23456789012345678',
  'voiceChannelId': null,
  'modules': ['help', 'ping'],
  'enabled': true,
  'status': 'starting',
  'statusMessage': null,
  'createdAt': '2026-01-01T00:00:00Z',
};

void main() {
  test(
    'creates a bot with selected features using the signed-in session',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/maker-bots');
        expect(request.headers['authorization'], 'Bearer user-session');
        expect(jsonDecode(request.body), {
          'botToken': 'private-test-token',
          'applicationId': '12345678901234567',
          'guildId': '23456789012345678',
          'voiceChannelId': null,
          'modules': ['ping', 'help'],
        });
        return http.Response(jsonEncode({'data': _testBot}), 200);
      });

      final bot =
          await MakerBotService(
            client: client,
            baseUri: Uri.parse(_apiBaseUri),
            accessToken: 'user-session',
          ).createBot(
            botToken: 'private-test-token',
            applicationId: '12345678901234567',
            guildId: '23456789012345678',
            voiceChannelId: null,
            features: [MakerBotFeature.ping, MakerBotFeature.help],
          );

      expect(bot.botName, 'Test Bot');
      expect(bot.voiceChannelId, isNull);
      expect(bot.modules, ['help', 'ping']);
      client.close();
    },
  );

  test(
    'updates bot state and deletes through owner-scoped API routes',
    () async {
      var requestCount = 0;
      final client = MockClient((request) async {
        requestCount++;
        expect(request.url.path, contains('/api/maker-bots/'));
        if (request.method == 'PATCH') {
          expect(jsonDecode(request.body), {'enabled': false});
          return http.Response(
            jsonEncode({
              'data': {..._testBot, 'enabled': false, 'status': 'stopped'},
            }),
            200,
          );
        }
        expect(request.method, 'DELETE');
        return http.Response(
          jsonEncode({
            'data': {'deleted': true},
          }),
          200,
        );
      });
      final service = MakerBotService(
        client: client,
        baseUri: Uri.parse(_apiBaseUri),
        accessToken: 'user-session',
      );

      final bot = await service.setEnabled(_testBot['id']! as String, false);
      await service.deleteBot(_testBot['id']! as String);

      expect(requestCount, 2);
      expect(bot.enabled, isFalse);
      expect(bot.status, 'stopped');
      client.close();
    },
  );

  test('surfaces API errors without exposing a bot token', () async {
    final client = MockClient(
      (_) async =>
          http.Response(jsonEncode({'error': 'Application ID mismatch.'}), 400),
    );

    await expectLater(
      MakerBotService(
        client: client,
        baseUri: Uri.parse(_apiBaseUri),
        accessToken: 'user-session',
      ).createBot(
        botToken: 'private-test-token',
        applicationId: '12345678901234567',
        guildId: '23456789012345678',
        voiceChannelId: null,
        features: [MakerBotFeature.ping],
      ),
      throwsA(
        isA<MakerBotException>()
            .having(
              (error) => error.message,
              'message',
              contains('Application ID'),
            )
            .having(
              (error) => error.message,
              'message',
              isNot(contains('private-test-token')),
            ),
      ),
    );
    client.close();
  });
}
