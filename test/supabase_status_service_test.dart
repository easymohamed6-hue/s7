import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tcord/supabase_status_service.dart';

void main() {
  const projectUrl = 'https://project.supabase.co';
  const anonKey = 'public-anon-key';

  test('reads the single open status row using the anonymous key', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/rest/v1/app_control');
      expect(request.url.queryParameters, {'select': 'status', 'id': 'eq.1'});
      expect(request.headers['apikey'], anonKey);
      expect(request.headers['authorization'], 'Bearer $anonKey');
      expect(request.headers['cache-control'], 'no-cache, no-store, max-age=0');
      expect(request.headers['pragma'], 'no-cache');
      return http.Response(
        jsonEncode([
          {'status': 'open'},
        ]),
        200,
      );
    });

    final isOpen = await fetchAppOpenStatus(
      client: client,
      projectUrl: Uri.parse(projectUrl),
      anonKey: anonKey,
    );

    expect(isOpen, isTrue);
    client.close();
  });

  test('returns closed for the close value', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode([
          {'status': 'close'},
        ]),
        200,
      ),
    );

    final isOpen = await fetchAppOpenStatus(
      client: client,
      projectUrl: Uri.parse(projectUrl),
      anonKey: anonKey,
    );

    expect(isOpen, isFalse);
    client.close();
  });

  test('fails closed when the status row is missing', () async {
    final client = MockClient((_) async => http.Response('[]', 200));

    await expectLater(
      fetchAppOpenStatus(
        client: client,
        projectUrl: Uri.parse(projectUrl),
        anonKey: anonKey,
      ),
      throwsA(isA<SupabaseStatusException>()),
    );
    client.close();
  });

  test('rejects insecure Supabase URLs before sending a request', () async {
    var requestSent = false;
    final client = MockClient((_) async {
      requestSent = true;
      return http.Response('[]', 200);
    });

    await expectLater(
      fetchAppOpenStatus(
        client: client,
        projectUrl: Uri.parse('http://project.supabase.co'),
        anonKey: anonKey,
      ),
      throwsA(isA<SupabaseStatusException>()),
    );
    expect(requestSent, isFalse);
    client.close();
  });

  test('reads the status of an individual tool', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/rest/v1/tool_control');
      expect(request.url.queryParameters, {
        'select': 'status',
        'tool_key': 'eq.bot_servers',
      });
      return http.Response(
        jsonEncode([
          {'status': 'close'},
        ]),
        200,
      );
    });

    final isOpen = await fetchToolOpenStatus(
      'bot_servers',
      client: client,
      projectUrl: Uri.parse(projectUrl),
      anonKey: anonKey,
    );

    expect(isOpen, isFalse);
    client.close();
  });

  test('rejects an empty tool key without requesting Supabase', () async {
    var requestSent = false;
    final client = MockClient((_) async {
      requestSent = true;
      return http.Response('[]', 200);
    });

    await expectLater(
      fetchToolOpenStatus(
        ' ',
        client: client,
        projectUrl: Uri.parse(projectUrl),
        anonKey: anonKey,
      ),
      throwsA(isA<SupabaseStatusException>()),
    );
    expect(requestSent, isFalse);
    client.close();
  });
}
