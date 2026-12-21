import 'dart:async';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'supabase_status_service.dart';

typedef AppStatusCheck = Future<bool> Function();
typedef SupportLinkOpener = Future<bool> Function(Uri uri);

const _discordSupportUri = 'https://discord.gg/KHWHQqR4cQ';

Future<bool> _openSupportLink(Uri uri) {
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

class StartupGate extends StatefulWidget {
  const StartupGate({
    super.key,
    required this.homeBuilder,
    this.checkStatus = fetchAppOpenStatus,
    this.openSupportLink = _openSupportLink,
  });

  final WidgetBuilder homeBuilder;
  final AppStatusCheck checkStatus;
  final SupportLinkOpener openSupportLink;

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> with WidgetsBindingObserver {
  static const _statusRefreshInterval = Duration(seconds: 30);

  _StartupState _state = _StartupState.checking;
  bool _isRetrying = false;
  Timer? _statusRefreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkStatus();
    _statusRefreshTimer = Timer.periodic(
      _statusRefreshInterval,
      (_) => _checkStatus(showLoading: false),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _statusRefreshTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkStatus(showLoading: false);
    }
  }

  Future<void> _checkStatus({bool showLoading = true}) async {
    if (!mounted || _isRetrying) return;
    setState(() {
      if (showLoading) {
        _state = _StartupState.checking;
      }
      _isRetrying = true;
    });
    try {
      final isOpen = await widget.checkStatus();
      if (!mounted) return;
      setState(() {
        _state = isOpen ? _StartupState.open : _StartupState.closed;
        _isRetrying = false;
      });
    } on SupabaseStatusException {
      if (!mounted) return;
      setState(() {
        _state = _StartupState.unavailable;
        _isRetrying = false;
      });
    } on http.ClientException {
      if (!mounted) return;
      setState(() {
        _state = _StartupState.unavailable;
        _isRetrying = false;
      });
    }
  }

  Future<void> _openSupport() async {
    var opened = false;
    try {
      opened = await widget.openSupportLink(Uri.parse(_discordSupportUri));
    } on PlatformException {
      opened = false;
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح Discord. حاول مرة أخرى.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return switch (_state) {
      _StartupState.checking => const Scaffold(
        backgroundColor: Color(0xFF090909),
        body: Center(
          child: CircularProgressIndicator(
            key: ValueKey<String>('startup-status-check'),
          ),
        ),
      ),
      _StartupState.open => widget.homeBuilder(context),
      _StartupState.closed => _SupportScreen(
        isRetrying: _isRetrying,
        message: 'التطبيق مغلق مؤقتًا.',
        onRetry: _checkStatus,
        onOpenDiscord: _openSupport,
      ),
      _StartupState.unavailable => _SupportScreen(
        isRetrying: _isRetrying,
        message: 'تعذر التحقق من حالة التطبيق. حاول مجددًا.',
        onRetry: _checkStatus,
        onOpenDiscord: _openSupport,
      ),
    };
  }
}

enum _StartupState { checking, open, closed, unavailable }

class _SupportScreen extends StatelessWidget {
  const _SupportScreen({
    required this.isRetrying,
    required this.message,
    required this.onRetry,
    required this.onOpenDiscord,
  });

  final bool isRetrying;
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onOpenDiscord;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090909),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Color(0xFFFF777F),
                  size: 66,
                ),
                const SizedBox(height: 20),
                const Text(
                  'حدث خطأ',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFFFFE5E8),
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'يرجى التواصل مع الدعم الفني.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFFD0D0D0),
                    fontSize: 16,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF9C9C9C),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  key: const ValueKey<String>('support-discord-button'),
                  onPressed: isRetrying ? null : onOpenDiscord,
                  icon: const Icon(Icons.support_agent_rounded),
                  label: const Text('التواصل عبر Discord'),
                ),
                const SizedBox(height: 10),
                TextButton(
                  key: const ValueKey<String>('retry-status-button'),
                  onPressed: isRetrying ? null : onRetry,
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
