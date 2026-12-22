import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'user_profile_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    this.loadProfile = fetchCurrentUserProfile,
    this.recordDevice = recordCurrentDeviceType,
  });

  final UserProfileLoader loadProfile;
  final DeviceTypeRecorder recordDevice;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0D1C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF11152B),
        foregroundColor: const Color(0xFFF4F6FF),
        title: const Text('الإعدادات'),
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: const Color(0xFF151A31),
              child: ListTile(
                key: const ValueKey<String>('about-app-tile'),
                leading: const Icon(
                  Icons.info_outline_rounded,
                  color: Color(0xFF72E4FF),
                ),
                title: const Text('حول التطبيق'),
                subtitle: const Text('معرّف حسابك ومعلومات الجهاز'),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => AboutAppScreen(
                      loadProfile: loadProfile,
                      recordDevice: recordDevice,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AboutAppScreen extends StatefulWidget {
  const AboutAppScreen({
    super.key,
    this.loadProfile = fetchCurrentUserProfile,
    this.recordDevice = recordCurrentDeviceType,
  });

  final UserProfileLoader loadProfile;
  final DeviceTypeRecorder recordDevice;

  @override
  State<AboutAppScreen> createState() => _AboutAppScreenState();
}

class _AboutAppScreenState extends State<AboutAppScreen> {
  late Future<UserProfile> _profileFuture;
  bool _isRecordingDevice = false;

  @override
  void initState() {
    super.initState();
    _profileFuture = widget.loadProfile();
  }

  Future<void> _copyId(String publicId) async {
    await Clipboard.setData(ClipboardData(text: publicId));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('تم نسخ المعرّف.')));
  }

  Future<void> _recordDeviceAndReload() async {
    if (_isRecordingDevice) return;
    setState(() => _isRecordingDevice = true);
    try {
      await widget.recordDevice();
      if (!mounted) return;
      setState(() {
        _profileFuture = widget.loadProfile();
      });
    } on PostgrestException {
      _showDeviceError(
        'تعذر حفظ نوع الجهاز. تأكد من تشغيل user_profiles.sql في Supabase.',
      );
    } on PlatformException {
      _showDeviceError('تعذر قراءة معلومات الجهاز.');
    } on MissingPluginException {
      _showDeviceError('معلومات الجهاز غير متاحة على هذا النظام.');
    } on AuthException {
      _showDeviceError('انتهت جلسة الدخول. سجّل الدخول مجددًا.');
    } finally {
      if (mounted) {
        setState(() => _isRecordingDevice = false);
      }
    }
  }

  void _showDeviceError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0D1C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF11152B),
        foregroundColor: const Color(0xFFF4F6FF),
        title: const Text('حول التطبيق'),
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: FutureBuilder<UserProfile>(
          future: _profileFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'تعذر تحميل معرّفك. تأكد من تشغيل إعداد user_profiles في Supabase.\n${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFFFF9DA7)),
                  ),
                ),
              );
            }

            final profile = snapshot.requireData;
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _ProfileInfoCard(
                  title: 'معرّفك في التطبيق',
                  value: profile.publicId,
                  icon: Icons.badge_outlined,
                  trailing: IconButton(
                    key: const ValueKey<String>('copy-user-id-button'),
                    tooltip: 'نسخ المعرّف',
                    onPressed: () => _copyId(profile.publicId),
                    icon: const Icon(Icons.copy_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                _ProfileInfoCard(
                  title: 'نوع الجهاز',
                  value: profile.deviceType ?? 'لم يتم تسجيل نوع الجهاز بعد',
                  icon: Icons.phone_android_rounded,
                  trailing: profile.deviceType == null
                      ? TextButton(
                          key: const ValueKey<String>('record-device-button'),
                          onPressed: _isRecordingDevice
                              ? null
                              : _recordDeviceAndReload,
                          child: Text(
                            _isRecordingDevice ? 'جارٍ الحفظ' : 'تسجيل',
                          ),
                        )
                      : null,
                ),
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Text(
                    'يُحفظ معرّف الحساب ونوع الجهاز في Supabase لعرض معلومات الحساب.',
                    style: TextStyle(
                      color: Color(0xFF9BA4C1),
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProfileInfoCard extends StatelessWidget {
  const _ProfileInfoCard({
    required this.title,
    required this.value,
    required this.icon,
    this.trailing,
  });

  final String title;
  final String value;
  final IconData icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF151A31),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF72E4FF)),
        title: Text(title, style: const TextStyle(color: Color(0xFFB7BED8))),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: SelectableText(
            value,
            style: const TextStyle(
              color: Color(0xFFF4F6FF),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        trailing: trailing,
      ),
    );
  }
}
