import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

const _defaultProjectUrl = 'https://uowhbqhtsuorlxtxynyt.supabase.co';
const _projectUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: _defaultProjectUrl,
);
const _anonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue:
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVvd2hicWh0c3Vvcmx4dHh5bnl0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTc4NTcxMzEsImV4cCI6MjExMzQzMzEzMX0.nmpRlpF1iayd4L9aP76fgt3V7UdvQb5vkGGqxMo208g',
);

class SupabaseStatusException implements Exception {
  const SupabaseStatusException(this.message);

  final String message;

  @override
  String toString() => message;
}

Future<bool> fetchAppOpenStatus({
  http.Client? client,
  Uri? projectUrl,
  String? anonKey,
}) async {
  final baseUri = projectUrl ?? Uri.tryParse(_projectUrl);
  final key = anonKey ?? _anonKey;
  if (baseUri == null ||
      !baseUri.hasAuthority ||
      baseUri.scheme != 'https' ||
      key.trim().isEmpty) {
    throw const SupabaseStatusException(
      'تعذر التحقق من حالة التطبيق. تحقق من إعداد Supabase.',
    );
  }

  final base = baseUri.toString().replaceFirst(RegExp(r'/+$'), '');
  final uri = Uri.parse('$base/rest/v1/app_control')
      .replace(queryParameters: const {'select': 'status', 'id': 'eq.1'});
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
      throw const SupabaseStatusException(
        'تعذر التحقق من حالة التطبيق. تحقق من إعدادات جدول Supabase.',
      );
    }

    final data = jsonDecode(response.body);
    if (data is! List || data.length != 1) {
      throw const SupabaseStatusException(
        'تعذر قراءة صف حالة التطبيق في Supabase.',
      );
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
