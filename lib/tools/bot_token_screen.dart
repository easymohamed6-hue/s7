import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

import '../widgets/tcord_logo_mark.dart';
import 'discord_guild_service.dart';
import 'guilds_screen.dart';

class BotTokenScreen extends StatefulWidget {
  const BotTokenScreen({
    super.key,
    this.fetchGuilds = fetchDiscordGuilds,
    this.fetchChannels = fetchDiscordGuildChannels,
    this.createChannel = createDiscordGuildChannel,
  });

  final Future<List<DiscordGuild>> Function(String token) fetchGuilds;
  final Future<List<DiscordChannel>> Function(String token, String guildId)
  fetchChannels;
  final CreateGuildChannel createChannel;

  @override
  State<BotTokenScreen> createState() => _BotTokenScreenState();
}

class _BotTokenScreenState extends State<BotTokenScreen> {
  static const _background = Color(0xFF090909);
  static const _red = Color(0xFFEF4444);

  final _tokenController = TextEditingController();
  String? _errorMessage;
  bool _isLoading = false;

  @override
  void dispose() {
    _tokenController.clear();
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _loadGuilds() async {
    final token = _tokenController.text.trim();
    if (token.isEmpty) {
      setState(() {
        _errorMessage = 'أدخل توكن البوت أولاً.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final guilds = await widget.fetchGuilds(token);
      if (!mounted) return;
      _tokenController.clear();
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => GuildsScreen(
            guilds: guilds,
            botToken: token,
            fetchChannels: widget.fetchChannels,
            createChannel: widget.createChannel,
          ),
        ),
      );
    } on DiscordGuildException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } on http.ClientException {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'تعذر الاتصال بخدمة TCord. تحقق من اتصالك.',
      );
    } on FormatException {
      if (!mounted) return;
      setState(
        () =>
            _errorMessage = 'استجابة غير متوقعة من خدمة TCord. حاول مرة أخرى.',
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF171113),
        foregroundColor: const Color(0xFFFFE5E8),
        centerTitle: true,
        title: const TCordLogoMark(
          key: ValueKey<String>('bot-token-screen-logo'),
          markKey: ValueKey<String>('bot-token-screen-logo-mark'),
          width: 70,
          height: 48,
        ),
      ),
      body: SafeArea(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF211216),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF71303A)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, color: Color(0xFFFF777F)),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'سيُرسل التوكن إلى خدمة TCord لتنفيذ طلبك، ولن يُحفظ. لا تشاركه مع أي شخص.',
                        style: TextStyle(
                          color: Color(0xFFE2C9CD),
                          height: 1.5,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              const Text(
                'توكن البوت',
                style: TextStyle(
                  color: Color(0xFFFFE5E8),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 9),
              TextField(
                key: const ValueKey<String>('bot-token-field'),
                controller: _tokenController,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                enabled: !_isLoading,
                keyboardType: TextInputType.visiblePassword,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  hintText: 'أدخل توكن البوت',
                  hintStyle: const TextStyle(color: Color(0xFF83777A)),
                  prefixIcon: const Icon(
                    Icons.lock_outline_rounded,
                    color: Color(0xFFB88A91),
                  ),
                  filled: true,
                  fillColor: const Color(0xFF151214),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: Color(0xFF453035)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: Color(0xFF453035)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: _red, width: 1.4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const ValueKey<String>('load-guilds-button'),
                onPressed: _isLoading ? null : _loadGuilds,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF8E2637),
                  foregroundColor: const Color(0xFFFFF0F1),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('بدء'),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 18),
                Text(
                  _errorMessage!,
                  key: const ValueKey<String>('guilds-error'),
                  style: const TextStyle(
                    color: Color(0xFFFF777F),
                    fontSize: 14,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
