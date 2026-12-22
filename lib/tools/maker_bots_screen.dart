import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'maker_bot_service.dart';

class MakerBotsTool extends StatelessWidget {
  const MakerBotsTool({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const ValueKey<String>('maker-bots-tool-card'),
        borderRadius: BorderRadius.circular(17),
        onTap: () {
          Navigator.of(context).push<void>(
            MaterialPageRoute<void>(builder: (_) => const MakerBotsScreen()),
          );
        },
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 360),
          height: 148,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF20245A), Color(0xFF151833), Color(0xFF101322)],
            ),
            border: Border.all(color: const Color(0xFF555ED1)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x443B3F9C),
                blurRadius: 18,
                offset: Offset(0, 7),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                children: [
                  Container(
                    width: 66,
                    height: 66,
                    decoration: BoxDecoration(
                      color: const Color(0xFF11152B),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.smart_toy_outlined,
                      color: Color(0xFF9FA5FF),
                      size: 37,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Maker Bots',
                            style: TextStyle(
                              color: Color(0xFFE9E9FF),
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'أنشئ وأدر بوتات Discord',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Color(0xFFB8BBE6),
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF454EBA),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'إدارة البوتات',
                                    style: TextStyle(
                                      color: Color(0xFFF4F4FF),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  SizedBox(width: 5),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 13,
                                    color: Color(0xFFF4F4FF),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MakerBotsScreen extends StatefulWidget {
  const MakerBotsScreen({super.key, this.service});

  final MakerBotService? service;

  @override
  State<MakerBotsScreen> createState() => _MakerBotsScreenState();
}

class _MakerBotsScreenState extends State<MakerBotsScreen> {
  late final MakerBotService _service = widget.service ?? MakerBotService();
  Timer? _refreshTimer;
  List<MakerBot> _bots = const [];
  String? _error;
  bool _isLoading = true;
  String? _busyBotId;

  @override
  void initState() {
    super.initState();
    _loadBots();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _loadBots(silent: true),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadBots({bool silent = false}) async {
    if (_busyBotId != null || (_isLoading && silent)) return;
    if (!silent && mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final bots = await _service.fetchBots();
      if (!mounted) return;
      setState(() {
        _bots = bots;
        _error = null;
        _isLoading = false;
      });
    } on MakerBotException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isLoading = false;
      });
    } finally {
      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _createBot() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => MakerBotCreateScreen(service: _service),
      ),
    );
    if (created == true) {
      await _loadBots();
    }
  }

  Future<void> _toggleBot(MakerBot bot, bool enabled) async {
    setState(() => _busyBotId = bot.id);
    try {
      await _service.setEnabled(bot.id, enabled);
      if (mounted) setState(() => _busyBotId = null);
      await _loadBots(silent: true);
    } on MakerBotException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _busyBotId = null);
    }
  }

  Future<void> _deleteBot(MakerBot bot) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF171B34),
        title: const Text('حذف البوت'),
        content: Text('سيتم حذف إعدادات ${bot.botName} وإيقافه.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;
    setState(() => _busyBotId = bot.id);
    try {
      await _service.deleteBot(bot.id);
      if (mounted) setState(() => _busyBotId = null);
      await _loadBots(silent: true);
    } on MakerBotException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _busyBotId = null);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0D1C),
      appBar: AppBar(
        title: const Text('Maker Bots'),
        backgroundColor: const Color(0xFF11152B),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey<String>('maker-bots-create-button'),
        onPressed: _createBot,
        icon: const Icon(Icons.add_rounded),
        label: const Text('إنشاء بوت'),
        backgroundColor: const Color(0xFF555ED1),
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadBots(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            if (_isLoading && _bots.isEmpty)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null && _bots.isEmpty)
              _MakerBotError(message: _error!, onRetry: () => _loadBots())
            else if (_bots.isEmpty)
              const _MakerBotsEmptyState()
            else
              for (final bot in _bots)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _MakerBotTile(
                    bot: bot,
                    isBusy: _busyBotId == bot.id,
                    onToggle: (enabled) => _toggleBot(bot, enabled),
                    onDelete: () => _deleteBot(bot),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class MakerBotCreateScreen extends StatefulWidget {
  const MakerBotCreateScreen({super.key, required this.service});

  final MakerBotService service;

  @override
  State<MakerBotCreateScreen> createState() => _MakerBotCreateScreenState();
}

class _MakerBotCreateScreenState extends State<MakerBotCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tokenController = TextEditingController();
  final _applicationController = TextEditingController();
  final _guildController = TextEditingController();
  final _voiceController = TextEditingController();
  final Set<MakerBotFeature> _features = {
    MakerBotFeature.voicePresence,
    MakerBotFeature.help,
    MakerBotFeature.ping,
  };
  bool _hideToken = true;
  bool _isSubmitting = false;
  String? _error;

  @override
  void dispose() {
    _tokenController.dispose();
    _applicationController.dispose();
    _guildController.dispose();
    _voiceController.dispose();
    super.dispose();
  }

  String? _validateId(String? value) {
    final id = value?.trim() ?? '';
    if (!RegExp(r'^\d{17,20}$').hasMatch(id)) {
      return 'أدخل ID صحيحًا من Discord (17 إلى 20 رقمًا).';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_isSubmitting || !(_formKey.currentState?.validate() ?? false)) return;
    if (_features.isEmpty) {
      setState(() => _error = 'اختر ميزة واحدة على الأقل.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      await widget.service.createBot(
        botToken: _tokenController.text,
        applicationId: _applicationController.text,
        guildId: _guildController.text,
        voiceChannelId: _features.contains(MakerBotFeature.voicePresence)
            ? _voiceController.text
            : null,
        features: _features.toList(growable: false),
      );
      _tokenController.clear();
      if (mounted) Navigator.of(context).pop(true);
    } on MakerBotException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      _tokenController.clear();
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0D1C),
      appBar: AppBar(
        title: const Text('إضافة بوت'),
        backgroundColor: const Color(0xFF11152B),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'أدخل بيانات البوت والروم الذي سينضم إليه. فعّل Developer Mode في Discord لنسخ Server ID وVoice Channel ID؛ Application ID من Developer Portal. استخدم Bot Token فقط، ولا تستخدم توكن حسابك الشخصي. يُرسل التوكن عبر اتصال آمن ويُخزّن مشفّرًا على الخادم.',
              style: TextStyle(color: Color(0xFFB9BED7), height: 1.5),
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 20),
            _input(
              controller: _tokenController,
              label: 'Bot Token',
              validator: (value) => (value?.trim().length ?? 0) < 20
                  ? 'أدخل Bot Token صالحًا.'
                  : null,
              obscureText: _hideToken,
              suffix: IconButton(
                onPressed: () => setState(() => _hideToken = !_hideToken),
                icon: Icon(
                  _hideToken
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            const SizedBox(height: 12),
            _input(
              controller: _applicationController,
              label: 'Application ID',
              validator: _validateId,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            _input(
              controller: _guildController,
              label: 'Server ID',
              validator: _validateId,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            _input(
              controller: _voiceController,
              label: 'Voice Channel ID (اختياري)',
              validator: _features.contains(MakerBotFeature.voicePresence)
                  ? _validateId
                  : (value) => (value?.trim().isEmpty ?? true)
                        ? null
                        : _validateId(value),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 22),
            const Text(
              'الميزات',
              style: TextStyle(
                color: Color(0xFFF2F3FF),
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 5),
            _featureOption(
              MakerBotFeature.voicePresence,
              'البقاء في الروم الصوتي',
            ),
            _featureOption(MakerBotFeature.help, 'أمر /help'),
            _featureOption(MakerBotFeature.ping, 'أمر /ping'),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                textDirection: TextDirection.rtl,
                style: const TextStyle(color: Color(0xFFFF858D)),
              ),
            ],
            const SizedBox(height: 22),
            FilledButton.icon(
              key: const ValueKey<String>('maker-bot-submit-button'),
              onPressed: _isSubmitting ? null : _submit,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.rocket_launch_outlined),
              label: Text(
                _isSubmitting ? 'جارٍ التحقق والإنشاء...' : 'إنشاء البوت',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF555ED1),
                minimumSize: const Size.fromHeight(50),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,
    required String label,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffix,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      obscureText: obscureText,
      autocorrect: false,
      enableSuggestions: false,
      textDirection: TextDirection.ltr,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFFB9BED7)),
        filled: true,
        fillColor: const Color(0xFF141830),
        suffixIcon: suffix,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF303653)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF303653)),
        ),
      ),
    );
  }

  Widget _featureOption(MakerBotFeature feature, String title) {
    return CheckboxListTile(
      value: _features.contains(feature),
      onChanged: (selected) {
        setState(() {
          if (selected == true) {
            _features.add(feature);
          } else {
            _features.remove(feature);
          }
        });
      },
      activeColor: const Color(0xFF747CFF),
      title: Text(
        title,
        textDirection: TextDirection.rtl,
        style: const TextStyle(color: Color(0xFFE7E9F8)),
      ),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
    );
  }
}

class _MakerBotTile extends StatelessWidget {
  const _MakerBotTile({
    required this.bot,
    required this.isBusy,
    required this.onToggle,
    required this.onDelete,
  });

  final MakerBot bot;
  final bool isBusy;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (bot.status) {
      'running' => const Color(0xFF67DDA4),
      'error' => const Color(0xFFFF858D),
      'starting' => const Color(0xFFF2C66D),
      _ => const Color(0xFFADB3C9),
    };
    final statusText = switch (bot.status) {
      'running' => 'يعمل',
      'starting' => 'جارٍ التشغيل',
      'error' => 'توجد مشكلة',
      _ => 'متوقف',
    };
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF141830),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFF303653)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              textDirection: TextDirection.rtl,
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFF282D5A),
                  child: Icon(
                    Icons.smart_toy_outlined,
                    color: Color(0xFF9FA5FF),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bot.botName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFF2F3FF),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        statusText,
                        style: TextStyle(color: statusColor, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                if (isBusy)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Switch(
                    key: ValueKey<String>('maker-bot-switch-${bot.id}'),
                    value: bot.enabled,
                    onChanged: onToggle,
                  ),
              ],
            ),
            if (bot.statusMessage != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  bot.statusMessage!,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    color: Color(0xFFFFB8BD),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
            const Divider(color: Color(0xFF303653), height: 22),
            Row(
              textDirection: TextDirection.rtl,
              children: [
                Expanded(
                  child: Text(
                    'Server: ${bot.guildId}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFADB3C9),
                      fontSize: 11,
                    ),
                  ),
                ),
                IconButton(
                  key: ValueKey<String>('maker-bot-delete-${bot.id}'),
                  tooltip: 'حذف البوت',
                  onPressed: isBusy ? null : onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFFF858D),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MakerBotsEmptyState extends StatelessWidget {
  const _MakerBotsEmptyState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(Icons.smart_toy_outlined, size: 46, color: Color(0xFF777DAB)),
          SizedBox(height: 12),
          Text(
            'لا توجد بوتات بعد. أنشئ أول بوت من الزر أدناه.',
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: TextStyle(color: Color(0xFFB9BED7)),
          ),
        ],
      ),
    );
  }
}

class _MakerBotError extends StatelessWidget {
  const _MakerBotError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Color(0xFFFF858D)),
        ),
        TextButton(onPressed: onRetry, child: const Text('إعادة المحاولة')),
      ],
    );
  }
}
