import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'supabase_config.dart';

class SupabaseStatusException implements Exception {
  const SupabaseStatusException(this.message);

  final String message;

  @override
  String toString() => message;
}

typedef ToolStatusCheck = Future<bool> Function(String toolKey);

Future<bool> fetchAppOpenStatus({
  http.Client? client,
  Uri? projectUrl,
  String? anonKey,
}) {
  return _fetchOpenStatus(
    table: 'app_control',
    filters: const {'id': 'eq.1'},
    subject: 'التطبيق',
    client: client,
    projectUrl: projectUrl,
    anonKey: anonKey,
  );
}

Future<bool> fetchToolOpenStatus(
  String toolKey, {
  http.Client? client,
  Uri? projectUrl,
  String? anonKey,
}) async {
  final normalizedToolKey = toolKey.trim();
  if (normalizedToolKey.isEmpty) {
    throw const SupabaseStatusException('مفتاح الأداة غير مضبوط.');
  }
  return _fetchOpenStatus(
    table: 'tool_control',
    filters: {'tool_key': 'eq.$normalizedToolKey'},
    subject: 'الأداة',
    client: client,
    projectUrl: projectUrl,
    anonKey: anonKey,
  );
}

Future<bool> _fetchOpenStatus({
  required String table,
  required Map<String, String> filters,
  required String subject,
  http.Client? client,
  Uri? projectUrl,
  String? anonKey,
}) async {
  final baseUri = projectUrl ?? Uri.tryParse(supabaseProjectUrl);
  final key = anonKey ?? supabaseAnonKey;
  if (baseUri == null ||
      !baseUri.hasAuthority ||
      baseUri.scheme != 'https' ||
      key.trim().isEmpty) {
    throw SupabaseStatusException(
      'تعذر التحقق من حالة $subject. تحقق من إعداد Supabase.',
    );
  }

  final base = baseUri.toString().replaceFirst(RegExp(r'/+$'), '');
  final uri = Uri.parse('$base/rest/v1/$table')
      .replace(queryParameters: {'select': 'status', ...filters});
  final requestClient = client ?? http.Client();
  final closeClient = client == null;
  try {
    final response = await requestClient
        .get(
          uri,
          headers: {
            'apikey': key.trim(),
            'Authorization': 'Bearer ${key.trim()}',
            'Accept': 'application/json',
            'Cache-Control': 'no-cache, no-store, max-age=0',
            'Pragma': 'no-cache',
          },
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw SupabaseStatusException(
        'تعذر التحقق من حالة $subject. تحقق من إعدادات جدول Supabase.',
      );
    }

    final data = jsonDecode(response.body);
    if (data is! List || data.length != 1) {
      throw SupabaseStatusException('تعذر قراءة حالة $subject في Supabase.');
    }
    final row = data.single;
    if (row is! Map<String, dynamic> || row['status'] is! String) {
      throw const SupabaseStatusException('عمود status في Supabase غير مضبوط.');
    }

    return switch ((row['status'] as String).trim().toLowerCase()) {
      'open' => true,
      'close' => false,
      _ => throw const SupabaseStatusException(
        'قيمة الحالة يجب أن تكون open أو close.',
      ),
    };
  } on TimeoutException {
    throw const SupabaseStatusException(
      'انتهت مهلة الاتصال بـ Supabase. تحقق من اتصالك وحاول مجددًا.',
    );
  } on http.ClientException {
    throw const SupabaseStatusException(
      'تعذر الاتصال بـ Supabase. تحقق من اتصالك وحاول مجددًا.',
    );
  } on FormatException {
    throw const SupabaseStatusException('استجابة غير متوقعة من Supabase.');
  } finally {
    if (closeClient) {
      requestClient.close();
    }
  }
}
