import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_config.dart';
import 'user_profile_service.dart';

class DiscordAuthGate extends StatefulWidget {
  const DiscordAuthGate({super.key, required this.child});

  final Widget child;

  @override
  State<DiscordAuthGate> createState() => _DiscordAuthGateState();
}

class _DiscordAuthGateState extends State<DiscordAuthGate> {
  late final StreamSubscription<AuthState> _authSubscription;
  bool _isSignedIn = false;
  bool _isSigningIn = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final auth = Supabase.instance.client.auth;
    _isSignedIn = auth.currentSession != null;
    if (_isSignedIn) {
      unawaited(_recordDeviceType());
    }
    _authSubscription = auth.onAuthStateChange.listen((state) {
      if (!mounted) return;
      setState(() {
        _isSignedIn = state.session != null;
        _errorMessage = null;
      });
      if (state.session != null) {
        unawaited(_recordDeviceType());
      }
    });
  }

  @override
  void dispose() {
    unawaited(_authSubscription.cancel());
    super.dispose();
  }

  Future<void> _signInWithDiscord() async {
    if (_isSigningIn) return;
    setState(() {
      _isSigningIn = true;
      _errorMessage = null;
    });
    try {
      final launched = await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.discord,
        redirectTo: kIsWeb ? Uri.base.origin : supabaseMobileRedirectUrl,
        scopes: 'identify',
      );
      if (!launched && mounted) {
        setState(() => _errorMessage = 'تعذر فتح صفحة تسجيل الدخول.');
      }
    } on AuthException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'تعذر تسجيل الدخول: ${error.message}');
      }
    } on PlatformException {
      if (mounted) {
        setState(() => _errorMessage = 'تعذر فتح Discord. حاول مرة أخرى.');
      }
    } finally {
      if (mounted) {
        setState(() => _isSigningIn = false);
      }
    }
  }

  Future<void> _recordDeviceType() async {
    try {
      await recordCurrentDeviceType();
    } on AuthException {
      return;
    } on PostgrestException {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('تعذر حفظ نوع الجهاز في Supabase.')),
      );
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('تعذر قراءة معلومات الجهاز.')),
      );
    } on MissingPluginException {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('معلومات الجهاز غير متاحة على هذا النظام.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isSignedIn) return widget.child;
    return _DiscordLoginScreen(
      isSigningIn: _isSigningIn,
      errorMessage: _errorMessage,
      onSignIn: _signInWithDiscord,
    );
  }
}

class _DiscordLoginScreen extends StatelessWidget {
  const _DiscordLoginScreen({
    required this.isSigningIn,
    required this.errorMessage,
    required this.onSignIn,
  });

  final bool isSigningIn;
  final String? errorMessage;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0A1022), Color(0xFF17132E), Color(0xFF0B1D2B)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    color: Color(0xFF72E4FF),
                    size: 56,
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'سجّل الدخول للمتابعة',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFF4F6FF),
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'سيتم التحقق من حسابك قبل استخدام أدوات TCord.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFFB8B8C2), height: 1.5),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    key: const ValueKey<String>('discord-sign-in-button'),
                    onPressed: isSigningIn ? null : onSignIn,
                    icon: const Icon(Icons.discord),
                    label: Text(
                      isSigningIn
                          ? 'جارٍ فتح Discord...'
                          : 'تسجيل الدخول عبر Discord',
                    ),
                  ),
                  if (errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFFF777F)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
