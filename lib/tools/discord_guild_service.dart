import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

const _configuredApiBaseUrl = String.fromEnvironment(
  'TCORD_API_BASE_URL',
  defaultValue: 'https://s7-production-0c8ed1f8.up.railway.app',
);

class DiscordGuild {
  const DiscordGuild({
    required this.id,
    required this.name,
    this.icon,
    this.isOwner = false,
  });

  final String id;
  final String name;
  final String? icon;
  final bool isOwner;

  Uri? get iconUri {
    final hash = icon;
    if (hash == null) return null;
    final extension = hash.startsWith('a_') ? 'gif' : 'png';
    return Uri.https('cdn.discordapp.com', '/icons/$id/$hash.$extension', {
      'size': '128',
    });
  }

  factory DiscordGuild.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final icon = json['icon'];
    final owner = json['owner'];
    final parsedIcon = icon is String ? icon : null;
    if (id is! String ||
        name is! String ||
        (icon != null && parsedIcon == null) ||
        (owner != null && owner is! bool)) {
      throw const FormatException('Invalid guild response');
    }
    return DiscordGuild(
      id: id,
      name: name,
      icon: parsedIcon,
      isOwner: owner == true,
    );
  }
}

class DiscordChannel {
  const DiscordChannel({
    required this.id,
    required this.name,
    required this.type,
  });

  final String id;
  final String name;
  final int type;

  factory DiscordChannel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final type = json['type'];
    if (id is! String || name is! String || type is! int) {
      throw const FormatException('Invalid channel response');
    }
    return DiscordChannel(id: id, name: name, type: type);
  }
}

class DiscordRole {
  const DiscordRole({
    required this.id,
    required this.name,
    required this.isManaged,
  });

  final String id;
  final String name;
  final bool isManaged;

  factory DiscordRole.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final managed = json['managed'];
    if (id is! String || name is! String || managed is! bool) {
      throw const FormatException('Invalid role response');
    }
    return DiscordRole(id: id, name: name, isManaged: managed);
  }
}

class DiscordGuildException implements Exception {
  const DiscordGuildException(this.message);

  final String message;

  @override
  String toString() => message;
}

typedef CreateGuildChannel = Future<void> Function(
  String token,
  String guildId,
  String name,
);

typedef GuildAction = Future<void> Function(String token, String guildId);
typedef CreateGuildRole = Future<void> Function(
  String token,
  String guildId,
  String name,
);
typedef DeleteGuildChannel = Future<void> Function(
  String token,
  String guildId,
  String channelId,
);
typedef DeleteGuildRole = Future<void> Function(
  String token,
  String guildId,
  String roleId,
);
typedef SendGuildMessage = Future<void> Function(
  String token,
  String guildId,
  String channelId,
  String content,
);
typedef BanGuildMember = Future<void> Function(
  String token,
  String guildId,
  String userId,
  String reason,
);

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
    throw const DiscordGuildException(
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
    throw const DiscordGuildException('سجّل الدخول عبر Discord أولاً.');
  }
  return accessToken;
}

Future<dynamic> _post(
  String path,
  Map<String, Object?> body, {
  http.Client? client,
  Uri? baseUri,
  String? accessToken,
}) async {
  final requestClient = client ?? http.Client();
  final closeClient = client == null;
  try {
    final response = await requestClient
        .post(
          _apiUri(path, baseUri),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${_currentAccessToken(accessToken)}',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 25));
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid API response');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded['error'];
      throw DiscordGuildException(
        message is String ? message : 'تعذر تنفيذ الطلب. حاول مرة أخرى.',
      );
    }
    if (!decoded.containsKey('data')) {
      throw const FormatException('Missing API response data');
    }
    return decoded['data'];
  } on TimeoutException {
    throw const DiscordGuildException('انتهت مهلة الاتصال. حاول مرة أخرى.');
  } on FormatException {
    throw const DiscordGuildException(
      'استجابة غير متوقعة من خدمة Railway. حاول مرة أخرى.',
    );
  } finally {
    if (closeClient) {
      requestClient.close();
    }
  }
}

Future<List<DiscordGuild>> fetchDiscordGuilds(
  String token, {
  http.Client? client,
  Uri? baseUri,
  String? accessToken,
}) async {
  final data = await _post(
    'guilds',
    {'token': token.trim()},
    client: client,
    baseUri: baseUri,
    accessToken: accessToken,
  );
  if (data is! List) {
    throw const DiscordGuildException('استجابة غير متوقعة من الخدمة.');
  }
  return data
      .map((item) {
        if (item is! Map<String, dynamic>) {
          throw const DiscordGuildException('استجابة غير متوقعة من الخدمة.');
        }
        return DiscordGuild.fromJson(item);
      })
      .toList(growable: false);
}

Future<List<DiscordChannel>> fetchDiscordGuildChannels(
  String token,
  String guildId, {
  http.Client? client,
  Uri? baseUri,
  String? accessToken,
}) async {
  final data = await _post(
    'channels/list',
    {'token': token.trim(), 'guildId': guildId},
    client: client,
    baseUri: baseUri,
    accessToken: accessToken,
  );
  if (data is! List) {
    throw const DiscordGuildException('استجابة غير متوقعة من الخدمة.');
  }
  return data
      .map((item) {
        if (item is! Map<String, dynamic>) {
          throw const DiscordGuildException('استجابة غير متوقعة من الخدمة.');
        }
        return DiscordChannel.fromJson(item);
      })
      .toList(growable: false);
}

Future<List<DiscordRole>> fetchDiscordGuildRoles(
  String token,
  String guildId, {
  http.Client? client,
  Uri? baseUri,
  String? accessToken,
}) async {
  final data = await _post(
    'roles/list',
    {'token': token.trim(), 'guildId': guildId},
    client: client,
    baseUri: baseUri,
    accessToken: accessToken,
  );
  if (data is! List) {
    throw const DiscordGuildException('استجابة غير متوقعة من الخدمة.');
  }
  return data
      .map((item) {
        if (item is! Map<String, dynamic>) {
          throw const DiscordGuildException('استجابة غير متوقعة من الخدمة.');
        }
        return DiscordRole.fromJson(item);
      })
      .toList(growable: false);
}

Future<void> createDiscordGuildChannel(
  String token,
  String guildId,
  String name, {
  http.Client? client,
  Uri? baseUri,
  String? accessToken,
}) async {
  final normalizedName = name.trim();
  if (normalizedName.isEmpty || normalizedName.length > 100) {
    throw const DiscordGuildException(
      'اسم الروم يجب أن يكون من 1 إلى 100 حرف.',
    );
  }
  await _post(
    'channels/create',
    {'token': token.trim(), 'guildId': guildId, 'name': normalizedName},
    client: client,
    baseUri: baseUri,
    accessToken: accessToken,
  );
}

Future<void> deleteDiscordGuildChannel(
  String token,
  String guildId,
  String channelId, {
  http.Client? client,
  Uri? baseUri,
  String? accessToken,
}) async {
  await _post(
    'channels/delete',
    {'token': token.trim(), 'guildId': guildId, 'channelId': channelId},
    client: client,
    baseUri: baseUri,
    accessToken: accessToken,
  );
}

Future<void> createDiscordGuildRole(
  String token,
  String guildId,
  String name, {
  http.Client? client,
  Uri? baseUri,
  String? accessToken,
}) async {
  final normalizedName = name.trim();
  if (normalizedName.isEmpty || normalizedName.length > 100) {
    throw const DiscordGuildException(
      'اسم الرتبة يجب أن يكون من 1 إلى 100 حرف.',
    );
  }
  await _post(
    'roles/create',
    {'token': token.trim(), 'guildId': guildId, 'name': normalizedName},
    client: client,
    baseUri: baseUri,
    accessToken: accessToken,
  );
}

Future<void> deleteDiscordGuildRole(
  String token,
  String guildId,
  String roleId, {
  http.Client? client,
  Uri? baseUri,
  String? accessToken,
}) async {
  await _post(
    'roles/delete',
    {'token': token.trim(), 'guildId': guildId, 'roleId': roleId},
    client: client,
    baseUri: baseUri,
    accessToken: accessToken,
  );
}

Future<void> sendDiscordGuildMessage(
  String token,
  String guildId,
  String channelId,
  String content, {
  http.Client? client,
  Uri? baseUri,
  String? accessToken,
}) async {
  final normalizedContent = content.trim();
  if (normalizedContent.isEmpty || normalizedContent.length > 2000) {
    throw const DiscordGuildException('الرسالة يجب أن تكون من 1 إلى 2000 حرف.');
  }
  await _post(
    'messages/send',
    {
      'token': token.trim(),
      'guildId': guildId,
      'channelId': channelId,
      'content': normalizedContent,
    },
    client: client,
    baseUri: baseUri,
    accessToken: accessToken,
  );
}

Future<void> banDiscordGuildMember(
  String token,
  String guildId,
  String userId,
  String reason, {
  http.Client? client,
  Uri? baseUri,
  String? accessToken,
}) async {
  await _post(
    'members/ban',
    {
      'token': token.trim(),
      'guildId': guildId,
      'userId': userId.trim(),
      'reason': reason.trim(),
    },
    client: client,
    baseUri: baseUri,
    accessToken: accessToken,
  );
}
