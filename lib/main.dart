import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'discord_auth_gate.dart';
import 'home_screen.dart';
import 'loading_screen.dart';
import 'startup_gate.dart';
import 'supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseProjectUrl,
    publishableKey: supabaseAnonKey,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TCord',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
      home: StartupGate(
        homeBuilder: (context) => DiscordAuthGate(
          child: LoadingScreen(
            homeBuilder: (context) {
              final metadata =
                  Supabase.instance.client.auth.currentUser?.userMetadata ??
                  const <String, dynamic>{};
              final avatar = metadata['avatar_url'] ?? metadata['picture'];
              final name =
                  metadata['full_name'] ??
                  metadata['name'] ??
                  metadata['preferred_username'];
              return HomeScreen(
                avatarUrl: avatar is String ? avatar : null,
                accountName: name is String ? name : 'حساب Discord',
                onSignOut: () => Supabase.instance.client.auth.signOut(),
              );
            },
          ),
        ),
      ),
    );
  }
}
