import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tcord/tools/discord_guild_service.dart';

const _apiBaseUri = 'https://api.example.test';

void main() {
  test(
    'uses the deployed Railway API when no build define is provided',
    () async {
      final client = MockClient((request) async {
        expect(
          request.url.origin,
          'https://s7-production-0c8ed1f8.up.railway.app',
        );
        expect(request.headers['authorization'], 'Bearer test-user-token');
        return http.Response(jsonEncode({'data': []}), 200);
      });

      final guilds = await fetchDiscordGuilds(
        'test-token',
        client: client,
        accessToken: 'test-user-token',
      );

      expect(guilds, isEmpty);
      client.close();
    },
  );

  test('sends the entered token to the API in the request body', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/guilds');
      expect(jsonDecode(request.body), {'token': 'test-token'});
      expect(request.url.query, isEmpty);
      return http.Response(
        jsonEncode({
          'data': [
            {'id': '123', 'name': 'Test server', 'owner': true},
          ],
        }),
        200,
      );
    });

    final guilds = await fetchDiscordGuilds(
      '  test-token ',
      client: client,
      baseUri: Uri.parse(_apiBaseUri),
      accessToken: 'test-user-token',
    );

    expect(guilds.single.id, '123');
    expect(guilds.single.name, 'Test server');
    expect(guilds.single.isOwner, isTrue);
    client.close();
  });

  test('reports rejected bot tokens without exposing the token', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({'error': 'توكن البوت غير صحيح.'}),
        401,
        headers: {'content-type': 'application/json'},
      ),
    );

    await expectLater(
      fetchDiscordGuilds(
        'secret-token',
        client: client,
        baseUri: Uri.parse(_apiBaseUri),
        accessToken: 'test-user-token',
      ),
      throwsA(
        isA<DiscordGuildException>()
            .having((error) => error.message, 'message', contains('غير صحيح'))
            .having(
              (error) => error.message,
              'message',
              isNot(contains('secret-token')),
            ),
      ),
    );
    client.close();
  });

  test('creates one text channel through the Railway API', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/channels/create');
      expect(jsonDecode(request.body), {
        'token': 'test-token',
        'guildId': '123',
        'name': 'general',
      });
      return http.Response(jsonEncode({'data': null}), 200);
    });

    await createDiscordGuildChannel(
      'test-token',
      '123',
      ' general ',
      client: client,
      baseUri: Uri.parse(_apiBaseUri),
      accessToken: 'test-user-token',
    );
    client.close();
  });

  test('rejects an empty channel name before sending a request', () async {
    var requestSent = false;
    final client = MockClient((_) async {
      requestSent = true;
      return http.Response(jsonEncode({'data': null}), 200);
    });

    await expectLater(
      createDiscordGuildChannel(
        'test-token',
        '123',
        '  ',
        client: client,
        baseUri: Uri.parse(_apiBaseUri),
      ),
      throwsA(isA<DiscordGuildException>()),
    );
    expect(requestSent, isFalse);
    client.close();
  });

  test('maps missing Discord permissions from the API response', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({'error': 'البوت لا يملك الصلاحية المطلوبة.'}),
        403,
        headers: {'content-type': 'application/json'},
      ),
    );

    await expectLater(
      createDiscordGuildChannel(
        'test-token',
        '123',
        'general',
        client: client,
        baseUri: Uri.parse(_apiBaseUri),
        accessToken: 'test-user-token',
      ),
      throwsA(
        isA<DiscordGuildException>().having(
          (error) => error.message,
          'message',
          contains('الصلاحية'),
        ),
      ),
    );
    client.close();
  });

  test('parses channels and roles returned by the API', () async {
    var requestCount = 0;
    final client = MockClient((request) async {
      requestCount++;
      if (request.url.path == '/api/channels/list') {
        return http.Response(
          jsonEncode({
            'data': [
              {'id': '456', 'name': 'general', 'type': 0},
            ],
          }),
          200,
        );
      }
      expect(request.url.path, '/api/roles/list');
      return http.Response(
        jsonEncode({
          'data': [
            {'id': '789', 'name': 'Moderator', 'managed': false},
          ],
        }),
        200,
      );
    });

    final channels = await fetchDiscordGuildChannels(
      'test-token',
      '123',
      client: client,
      baseUri: Uri.parse(_apiBaseUri),
      accessToken: 'test-user-token',
    );
    final roles = await fetchDiscordGuildRoles(
      'test-token',
      '123',
      client: client,
      baseUri: Uri.parse(_apiBaseUri),
      accessToken: 'test-user-token',
    );

    expect(requestCount, 2);
    expect(channels.single.name, 'general');
    expect(roles.single.name, 'Moderator');
    expect(roles.single.isManaged, isFalse);
    client.close();
  });

  test('builds static and animated Discord guild icon URLs', () {
    const staticGuild = DiscordGuild(id: '123', name: 'Static', icon: 'hash');
    const animatedGuild = DiscordGuild(
      id: '456',
      name: 'Animated',
      icon: 'a_hash',
    );

    expect(
      staticGuild.iconUri.toString(),
      'https://cdn.discordapp.com/icons/123/hash.png?size=128',
    );
    expect(
      animatedGuild.iconUri.toString(),
      'https://cdn.discordapp.com/icons/456/a_hash.gif?size=128',
    );
    expect(const DiscordGuild(id: '789', name: 'No icon').iconUri, isNull);
  });
}
