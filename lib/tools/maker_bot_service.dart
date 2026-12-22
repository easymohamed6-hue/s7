import 'package:http/http.dart' as http;

import '../tcord_api_client.dart';

enum MakerBotFeature {
  voicePresence('voice_presence'),
  help('help'),
  ping('ping');

  const MakerBotFeature(this.apiValue);

  final String apiValue;
}

class MakerBot {
  const MakerBot({
    required this.id,
    required this.botName,
    required this.applicationId,
    required this.guildId,
    required this.voiceChannelId,
    required this.modules,
    required this.enabled,
    required this.status,
    this.statusMessage,
  });

  final String id;
  final String botName;
  final String applicationId;
  final String guildId;
  final String? voiceChannelId;
  final List<String> modules;
  final bool enabled;
  final String status;
  final String? statusMessage;

  factory MakerBot.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['botName'];
    final applicationId = json['applicationId'];
    final guildId = json['guildId'];
    final voiceChannelId = json['voiceChannelId'];
    final modules = json['modules'];
    final enabled = json['enabled'];
    final status = json['status'];
    final statusMessage = json['statusMessage'];
    if (id is! String ||
        name is! String ||
        applicationId is! String ||
        guildId is! String ||
        (voiceChannelId != null && voiceChannelId is! String) ||
        modules is! List ||
        !modules.every((module) => module is String) ||
        enabled is! bool ||
        status is! String ||
        (statusMessage != null && statusMessage is! String)) {
      throw const FormatException('Invalid Maker Bot response');
    }
    return MakerBot(
      id: id,
      botName: name,
      applicationId: applicationId,
      guildId: guildId,
      voiceChannelId: voiceChannelId as String?,
      modules: List<String>.unmodifiable(modules.cast<String>()),
      enabled: enabled,
      status: status,
      statusMessage: statusMessage as String?,
    );
  }
}

class MakerBotException implements Exception {
  const MakerBotException(this.message);

  final String message;

  @override
  String toString() => message;
}

class MakerBotService {
  MakerBotService({this.client, this.baseUri, this.accessToken});

  final http.Client? client;
  final Uri? baseUri;
  final String? accessToken;

  Future<List<MakerBot>> fetchBots() async {
    final data = await _request('GET', 'maker-bots');
    if (data is! List) {
      throw const MakerBotException('استجابة غير متوقعة من الخدمة.');
    }
    try {
      return data
          .map((item) {
            if (item is! Map<String, dynamic>) {
              throw const FormatException('Invalid Maker Bot response');
            }
            return MakerBot.fromJson(item);
          })
          .toList(growable: false);
    } on FormatException {
      throw const MakerBotException('استجابة غير متوقعة من الخدمة.');
    }
  }

  Future<MakerBot> createBot({
    required String botToken,
    required String applicationId,
    required String guildId,
    required String? voiceChannelId,
    required List<MakerBotFeature> features,
  }) async {
    if (features.isEmpty) {
      throw const MakerBotException('اختر ميزة واحدة على الأقل.');
    }
    final data = await _request(
      'POST',
      'maker-bots',
      body: {
        'botToken': botToken.trim(),
        'applicationId': applicationId.trim(),
        'guildId': guildId.trim(),
        'voiceChannelId': voiceChannelId?.trim(),
        'modules': features.map((feature) => feature.apiValue).toList(),
      },
    );
    if (data is! Map<String, dynamic>) {
      throw const MakerBotException('استجابة غير متوقعة من الخدمة.');
    }
    try {
      return MakerBot.fromJson(data);
    } on FormatException {
      throw const MakerBotException('استجابة غير متوقعة من الخدمة.');
    }
  }

  Future<MakerBot> setEnabled(String id, bool enabled) async {
    final data = await _request(
      'PATCH',
      'maker-bots/$id',
      body: {'enabled': enabled},
    );
    if (data is! Map<String, dynamic>) {
      throw const MakerBotException('استجابة غير متوقعة من الخدمة.');
    }
    try {
      return MakerBot.fromJson(data);
    } on FormatException {
      throw const MakerBotException('استجابة غير متوقعة من الخدمة.');
    }
  }

  Future<void> deleteBot(String id) async {
    final data = await _request('DELETE', 'maker-bots/$id');
    if (data is! Map<String, dynamic> || data['deleted'] != true) {
      throw const MakerBotException('لم يتم حذف البوت.');
    }
  }

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, Object?>? body,
  }) async {
    try {
      return await requestTcordApi(
        method,
        path,
        body: body,
        client: client,
        baseUri: baseUri,
        accessToken: accessToken,
      );
    } on TcordApiException catch (error) {
      throw MakerBotException(error.message);
    }
  }
}
