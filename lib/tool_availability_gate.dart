import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'supabase_status_service.dart';

class ToolAvailabilityGate extends StatefulWidget {
  const ToolAvailabilityGate({
    super.key,
    required this.toolKey,
    required this.toolName,
    required this.child,
    this.checkStatus = fetchToolOpenStatus,
  });

  final String toolKey;
  final String toolName;
  final Widget child;
  final ToolStatusCheck checkStatus;

  @override
  State<ToolAvailabilityGate> createState() => _ToolAvailabilityGateState();
}

class _ToolAvailabilityGateState extends State<ToolAvailabilityGate>
    with WidgetsBindingObserver {
  static const _refreshInterval = Duration(seconds: 30);

  _ToolStatus _status = _ToolStatus.checking;
  bool _isChecking = false;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkStatus();
    _refreshTimer = Timer.periodic(_refreshInterval, (_) => _checkStatus());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkStatus();
    }
  }

  Future<void> _checkStatus() async {
    if (!mounted || _isChecking) return;
    setState(() => _isChecking = true);
    try {
      final isOpen = await widget.checkStatus(widget.toolKey);
      if (!mounted) return;
      setState(() => _status = isOpen ? _ToolStatus.open : _ToolStatus.closed);
    } on SupabaseStatusException {
      if (!mounted) return;
      setState(() => _status = _ToolStatus.unavailable);
    } on http.ClientException {
      if (!mounted) return;
      setState(() => _status = _ToolStatus.unavailable);
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return switch (_status) {
      _ToolStatus.open => widget.child,
      _ToolStatus.checking => _statusCard(
        icon: Icons.hourglass_top_rounded,
        message: 'جارٍ التحقق من توفر الأداة...',
      ),
      _ToolStatus.closed => _statusCard(
        icon: Icons.lock_outline_rounded,
        message: 'الأداة مغلقة مؤقتًا.',
      ),
      _ToolStatus.unavailable => _statusCard(
        icon: Icons.cloud_off_rounded,
        message: 'تعذر التحقق من حالة الأداة.',
        retry: true,
      ),
    };
  }

  Widget _statusCard({
    required IconData icon,
    required String message,
    bool retry = false,
  }) {
    return Container(
      key: ValueKey<String>('tool-status-${widget.toolKey}'),
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 360),
      height: 148,
      decoration: BoxDecoration(
        color: const Color(0xFF211014),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFF8F2837)),
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFFFF777F), size: 25),
            const SizedBox(height: 8),
            Text(
              widget.toolName,
              style: const TextStyle(
                color: Color(0xFFFFE5E8),
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              style: const TextStyle(color: Color(0xFFCDAEB3), fontSize: 12),
            ),
            if (retry)
              TextButton(
                key: ValueKey<String>('retry-tool-${widget.toolKey}'),
                onPressed: _isChecking ? null : _checkStatus,
                child: const Text('إعادة المحاولة'),
              ),
          ],
        ),
      ),
    );
  }
}

enum _ToolStatus { checking, open, closed, unavailable }
