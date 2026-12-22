import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserProfile {
  const UserProfile({required this.publicId, this.deviceType});

  final String publicId;
  final String? deviceType;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final publicId = json['public_id'];
    final deviceType = json['device_type'];
    if (publicId is! String || (deviceType != null && deviceType is! String)) {
      throw const FormatException('Invalid user profile response');
    }
    return UserProfile(publicId: publicId, deviceType: deviceType as String?);
  }
}

typedef UserProfileLoader = Future<UserProfile> Function();
typedef DeviceTypeRecorder = Future<void> Function();

Future<UserProfile> fetchCurrentUserProfile() async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) {
    throw const AuthException('يلزم تسجيل الدخول لعرض بيانات الحساب.');
  }

  final row = await Supabase.instance.client
      .from('user_profiles')
      .select('public_id, device_type')
      .eq('user_id', user.id)
      .single();
  return UserProfile.fromJson(row);
}

Future<void> recordCurrentDeviceType() async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) {
    throw const AuthException('يلزم تسجيل الدخول لتسجيل نوع الجهاز.');
  }

  final deviceType = await _getDeviceType();
  await Supabase.instance.client.rpc(
    'record_my_device',
    params: {'p_device_type': deviceType},
  );
}

Future<String> _getDeviceType() async {
  final deviceInfo = DeviceInfoPlugin();
  if (kIsWeb) {
    final info = await deviceInfo.webBrowserInfo;
    return 'Web (${info.browserName.name})';
  }

  return switch (defaultTargetPlatform) {
    TargetPlatform.android => _androidDeviceType(await deviceInfo.androidInfo),
    TargetPlatform.iOS => _iosDeviceType(await deviceInfo.iosInfo),
    TargetPlatform.macOS => _macOsDeviceType(await deviceInfo.macOsInfo),
    TargetPlatform.windows => _windowsDeviceType(await deviceInfo.windowsInfo),
    TargetPlatform.linux => _linuxDeviceType(await deviceInfo.linuxInfo),
    TargetPlatform.fuchsia => 'Fuchsia device',
  };
}

String _androidDeviceType(AndroidDeviceInfo info) {
  final brand = info.brand.trim();
  final model = info.model.trim();
  return [brand, model].where((part) => part.isNotEmpty).join(' ');
}

String _iosDeviceType(IosDeviceInfo info) {
  final model = info.modelName.trim();
  return model.isEmpty ? info.model : model;
}

String _macOsDeviceType(MacOsDeviceInfo info) {
  final model = info.modelName.trim();
  return model.isEmpty ? 'Mac (${info.model})' : model;
}

String _windowsDeviceType(WindowsDeviceInfo info) {
  final name = info.productName.trim();
  return name.isEmpty ? 'Windows PC' : name;
}

String _linuxDeviceType(LinuxDeviceInfo info) {
  final name = info.prettyName.trim();
  return name.isEmpty ? 'Linux device' : name;
}
