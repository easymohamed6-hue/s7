import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

const _configuredApiBaseUrl = String.fromEnvironment(
  'TCORD_API_BASE_URL',
  defaultValue: 'https://s7-production-0c8ed1f8.up.railway.app',
);

class TcordApiException implements Exception {
  const TcordApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

Uri _apiUri(String path, Uri? baseUri) {
  final configuredUri =
      baseUri ??
      (_configuredApiBaseUrl.isEmpty
          ? null
          : Uri.tryParse(_configuredApiBaseUrl.trim()));
  if (configuredUri == null ||
      !configuredUri.hasAuthority ||
      configuredUri.scheme != 'https' ||
      configuredUri.userInfo.isNotEmpty) {
    throw const TcordApiException(
      'رابط خدمة Railway غير مضبوط. استخدم رابط HTTPS عند بناء التطبيق.',
    );
  }
  final base = configuredUri.toString().replaceFirst(RegExp(r'/+$'), '');
  return Uri.parse('$base/api/$path');
}

String _currentAccessToken(String? suppliedToken) {
  final accessToken =
      suppliedToken ??
      Supabase.instance.client.auth.currentSession?.accessToken;
  if (accessToken == null || accessToken.isEmpty) {
    throw const TcordApiException('سجّل الدخول عبر Discord أولاً.');
  }
  return accessToken;
}

Future<dynamic> requestTcordApi(
  String method,
  String path, {
  Map<String, Object?>? body,
  http.Client? client,
  Uri? baseUri,
  String? accessToken,
}) async {
  final requestClient = client ?? http.Client();
  final closeClient = client == null;
  try {
    final headers = <String, String>{
      'Authorization': 'Bearer ${_currentAccessToken(accessToken)}',
    };
    if (body != null) {
      headers['Content-Type'] = 'application/json';
    }
    final request = http.Request(method, _apiUri(path, baseUri))
      ..headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);
    final response = await requestClient
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 25));
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const TcordApiException(
        'استجابة غير متوقعة من خدمة Railway. حاول مرة أخرى.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded['error'];
      throw TcordApiException(
        message is String ? message : 'تعذر تنفيذ الطلب. حاول مرة أخرى.',
      );
    }
    if (!decoded.containsKey('data')) {
      throw const TcordApiException(
        'استجابة غير متوقعة من خدمة Railway. حاول مرة أخرى.',
      );
    }
    return decoded['data'];
  } on TimeoutException {
    throw const TcordApiException('انتهت مهلة الاتصال. حاول مرة أخرى.');
  } on http.ClientException {
    throw const TcordApiException('تعذر الاتصال بالخدمة. حاول مرة أخرى.');
  } on FormatException {
    throw const TcordApiException(
      'استجابة غير متوقعة من خدمة Railway. حاول مرة أخرى.',
    );
  } finally {
    if (closeClient) {
      requestClient.close();
    }
  }
}
