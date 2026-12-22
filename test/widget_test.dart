import 'package:http/http.dart' as http;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tcord/home_screen.dart';
import 'package:tcord/loading_screen.dart';
import 'package:tcord/settings_screen.dart';
import 'package:tcord/tools/bot_token_screen.dart';
import 'package:tcord/tools/discord_guild_service.dart';
import 'package:tcord/tools/guild_dashboard_screen.dart';
import 'package:tcord/user_profile_service.dart';

void main() {
  testWidgets('shows TCord branding, version, and horizontal tool cards', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: HomeScreen(checkToolStatus: (_) async => true)),
    );
    await tester.pumpAndSettle();

    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('T'), findsOneWidget);
    expect(find.text('Cord'), findsOneWidget);
    expect(find.text('TCORD BETA VERSION 1.0'), findsOneWidget);
    expect(find.text('تهكير سيرفرات'), findsOneWidget);
    expect(
      tester
          .widget<PageView>(find.byKey(const ValueKey('tools-page-view')))
          .scrollDirection,
      Axis.horizontal,
    );
    expect(
      find.byKey(const ValueKey<String>('tcord-brand-mark')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('home-appbar-logo-mark')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('server-tool-illustration')),
      findsOneWidget,
    );
    expect(find.byType(BottomNavigationBar), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey<String>('profile-avatar-button')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('settings-menu-item')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('drawer-sign-out-item')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('settings-menu-item')));
    await tester.pumpAndSettle();
    expect(find.text('الإعدادات'), findsOneWidget);
    expect(find.text('حول التطبيق'), findsOneWidget);
  });

  testWidgets('shows Maker Bots behind its independent tool status gate', (
    tester,
  ) async {
    final checkedToolKeys = <String>{};
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          checkToolStatus: (toolKey) async {
            checkedToolKeys.add(toolKey);
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey<String>('tools-page-view')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();

    expect(find.text('Maker Bots'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('maker-bots-tool-card')),
      findsOneWidget,
    );
    expect(checkedToolKeys, containsAll(['bot_servers', 'maker_bots']));
  });

  testWidgets('shows the account ID and device in about app settings', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AboutAppScreen(
          loadProfile: () async => const UserProfile(
            publicId: 'A1B2C3D4',
            deviceType: 'Google Pixel',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('A1B2C3D4'), findsOneWidget);
    expect(find.text('Google Pixel'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('copy-user-id-button')),
      findsOneWidget,
    );
  });

  testWidgets('can retry recording the device type from about settings', (
    tester,
  ) async {
    String? deviceType;
    await tester.pumpWidget(
      MaterialApp(
        home: AboutAppScreen(
          loadProfile: () async =>
              UserProfile(publicId: 'A1B2C3D4', deviceType: deviceType),
          recordDevice: () async {
            deviceType = 'Google Pixel';
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('لم يتم تسجيل نوع الجهاز بعد'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('record-device-button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Google Pixel'), findsOneWidget);
    expect(find.text('لم يتم تسجيل نوع الجهاز بعد'), findsNothing);
  });

  testWidgets('shows screenshot-style guild rows and back navigation', (
    tester,
  ) async {
    var requestedToken = '';
    var createdChannel = '';
    final createdChannels = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: BotTokenScreen(
          fetchGuilds: (token) async {
            requestedToken = token;
            return const [
              DiscordGuild(id: '123', name: 'Test server'),
              DiscordGuild(id: '456', name: 'Owned server', isOwner: true),
            ];
          },
          fetchChannels: (token, guildId) async {
            throw const DiscordGuildException(
              'رابط خدمة Railway غير مضبوط. استخدم رابط HTTPS عند بناء التطبيق.',
            );
          },
          createChannel: (token, guildId, name) async {
            expect(token, 'test-token');
            expect(guildId, '123');
            createdChannel = name;
            createdChannels.add(name);
          },
        ),
      ),
    );

    final tokenField = tester.widget<TextField>(
      find.byKey(const ValueKey('bot-token-field')),
    );
    expect(tokenField.obscureText, isTrue);
    expect(
      find.byKey(const ValueKey('bot-token-screen-logo-mark')),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('bot-token-field')),
      '  test-token  ',
    );
    await tester.tap(find.byKey(const ValueKey('load-guilds-button')));
    await tester.pumpAndSettle();

    expect(requestedToken, 'test-token');
    expect(find.byKey(const ValueKey('guilds-screen-logo')), findsOneWidget);
    expect(find.byKey(const ValueKey('guilds-back-button')), findsOneWidget);
    expect(find.text('اختر السيرفر الذي تريد عرضه'), findsOneWidget);
    expect(find.text('Test server'), findsOneWidget);
    expect(find.text('عضو'), findsOneWidget);
    expect(find.text('Owned server'), findsOneWidget);
    expect(find.text('مالك السيرفر'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right_rounded), findsNWidgets(2));
    expect(find.byIcon(Icons.copy_rounded), findsNothing);
    expect(find.byKey(const ValueKey('guild-card-123')), findsOneWidget);
    final firstCard = tester.widget<Material>(
      find
          .ancestor(
            of: find.byKey(const ValueKey('guild-card-123')),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(firstCard.color, const Color(0xFF222222));
    final firstCardRect = tester.getRect(
      find.byKey(const ValueKey('guild-card-123')),
    );
    final secondCardRect = tester.getRect(
      find.byKey(const ValueKey('guild-card-456')),
    );
    expect(secondCardRect.top - firstCardRect.bottom, 10);

    await tester.tap(find.byKey(const ValueKey('guild-card-123')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('guild-dashboard-logo-mark')),
      findsOneWidget,
    );
    expect(find.text('إدارة السيرفر'), findsOneWidget);
    final optionsGrid = tester.widget<GridView>(
      find.byKey(const ValueKey('guild-dashboard-options')),
    );
    expect(
      (optionsGrid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount)
          .childAspectRatio,
      1.35,
    );
    await tester.tap(find.byKey(const ValueKey('guild-dashboard-1')));
    await tester.pumpAndSettle();
    expect(find.text('إنشاء رومات نصية'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('confirm-create-channel')));
    await tester.pumpAndSettle();
    expect(createdChannel, 'tcord-tool');
    expect(createdChannels, ['tcord-tool']);
    expect(find.text('تم إنشاء الروم بنجاح.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('guild-dashboard-1')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('new-channel-name-field')),
      'general',
    );
    await tester.tap(find.byKey(const ValueKey('confirm-create-channel')));
    await tester.pumpAndSettle();
    expect(createdChannel, 'general');
    expect(find.text('تم إنشاء الروم بنجاح.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('guild-dashboard-1')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('new-channel-count-field')),
      '2',
    );
    await tester.enterText(
      find.byKey(const ValueKey('new-channel-name-field')),
      'news',
    );
    await tester.tap(find.byKey(const ValueKey('confirm-create-channel')));
    await tester.pumpAndSettle();
    expect(createdChannels, ['tcord-tool', 'general', 'news', 'news']);
    expect(find.text('تم إنشاء جميع الرومات (2) بنجاح.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('guild-dashboard-1')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('new-channel-count-field')),
      '21',
    );
    await tester.tap(find.byKey(const ValueKey('confirm-create-channel')));
    await tester.pumpAndSettle();
    expect(find.text('حدد عددًا من 1 إلى 20 رومات.'), findsOneWidget);
    expect(createdChannels, ['tcord-tool', 'general', 'news', 'news']);
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();

    expect(find.text('إنشاء رومات'), findsOneWidget);
    expect(find.text('رسائل'), findsOneWidget);
    expect(find.text('إنشاء رولات'), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('guild-dashboard-options')),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(find.text('حذف الرومات'), findsOneWidget);
    expect(find.text('حذف الرولات'), findsOneWidget);
    expect(find.text('حظر الأعضاء'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('guild-dashboard-4')));
    await tester.pumpAndSettle();
    expect(find.text('حذف روم'), findsOneWidget);
    expect(
      find.text(
        'رابط خدمة Railway غير مضبوط. استخدم رابط HTTPS عند بناء التطبيق.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('إغلاق'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('guild-dashboard-back-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('guilds-back-button')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('bot-token-field')))
          .controller!
          .text,
      isEmpty,
    );
  });

  testWidgets('runs selected actions and confirms destructive actions', (
    tester,
  ) async {
    final actions = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: GuildDashboardScreen(
          guild: const DiscordGuild(id: '123', name: 'Test server'),
          botToken: 'test-token',
          fetchChannels: (token, guildId) async {
            expect(token, 'test-token');
            expect(guildId, '123');
            return const [
              DiscordChannel(id: '456', name: 'general', type: 0),
              DiscordChannel(id: '457', name: 'voice', type: 2),
              DiscordChannel(id: '458', name: 'category', type: 4),
            ];
          },
          fetchRoles: (token, guildId) async => const [
            DiscordRole(id: '123', name: '@everyone', isManaged: false),
            DiscordRole(id: '789', name: 'Managed role', isManaged: true),
            DiscordRole(id: '987', name: 'Member', isManaged: false),
          ],
          createRole: (token, guildId, name) async {
            actions.add('create-role:$guildId:$name');
          },
          deleteChannel: (token, guildId, channelId) async {
            actions.add('delete-channel:$guildId:$channelId');
          },
          deleteRole: (token, guildId, roleId) async {
            actions.add('delete-role:$guildId:$roleId');
          },
          sendMessage: (token, guildId, channelId, content) async {
            actions.add('send-message:$guildId:$channelId:$content');
          },
          banMember: (token, guildId, userId, reason) async {
            actions.add('ban:$guildId:$userId:$reason');
          },
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('guild-dashboard-2')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('message-content-field')),
      'Hello',
    );
    await tester.tap(find.byKey(const ValueKey('confirm-channel-action')));
    await tester.pumpAndSettle();
    expect(actions, ['send-message:123:456:Hello']);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('guild-dashboard-3')));
    await tester.tap(find.byKey(const ValueKey('guild-dashboard-3')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('new-role-name-field')),
      'Moderator',
    );
    await tester.tap(find.byKey(const ValueKey('confirm-create-role')));
    await tester.pumpAndSettle();
    expect(actions.last, 'create-role:123:Moderator');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('guild-dashboard-4')));
    await tester.tap(find.byKey(const ValueKey('guild-dashboard-4')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('delete-channel-456')), findsOneWidget);
    expect(find.byKey(const ValueKey('delete-channel-457')), findsOneWidget);
    expect(find.byKey(const ValueKey('delete-channel-458')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('delete-channel-457')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-channel-action')));
    await tester.pumpAndSettle();
    expect(actions, hasLength(2));
    await tester.tap(find.text('حذف الروم'));
    await tester.pumpAndSettle();
    expect(actions.last, 'delete-channel:123:457');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('guild-dashboard-5')));
    await tester.tap(find.byKey(const ValueKey('guild-dashboard-5')));
    await tester.pumpAndSettle();
    expect(find.text('Member'), findsOneWidget);
    expect(find.text('@everyone'), findsNothing);
    expect(find.text('Managed role'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('confirm-delete-role')));
    await tester.pumpAndSettle();
    expect(actions, hasLength(3));
    await tester.tap(find.text('حذف الرتبة'));
    await tester.pumpAndSettle();
    expect(actions.last, 'delete-role:123:987');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('guild-dashboard-6')));
    await tester.tap(find.byKey(const ValueKey('guild-dashboard-6')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('ban-member-id-field')),
      '123456789012345678',
    );
    await tester.enterText(
      find.byKey(const ValueKey('ban-reason-field')),
      'moderation',
    );
    await tester.tap(find.byKey(const ValueKey('confirm-ban-member')));
    await tester.pumpAndSettle();
    expect(actions, hasLength(4));
    await tester.tap(find.text('حظر العضو'));
    await tester.pumpAndSettle();
    expect(actions.last, 'ban:123:123456789012345678:moderation');
  });

  testWidgets('shows an error when the bot token is empty', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BotTokenScreen()));
    await tester.tap(find.byKey(const ValueKey('load-guilds-button')));
    await tester.pump();

    expect(find.text('أدخل توكن البوت أولاً.'), findsOneWidget);
  });

  testWidgets('shows connection details when channel creation cannot connect', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: GuildDashboardScreen(
          guild: const DiscordGuild(id: '123', name: 'Test server'),
          botToken: 'test-token',
          createChannel: (token, guildId, name) async {
            throw http.ClientException('test socket details');
          },
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('guild-dashboard-1')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('new-channel-name-field')),
      'general',
    );
    await tester.tap(find.byKey(const ValueKey('confirm-create-channel')));
    await tester.pumpAndSettle();

    expect(
      find.text('تعذر الاتصال بخدمة TCord: test socket details'),
      findsOneWidget,
    );
  });

  testWidgets('starts with brand colors without a progress indicator', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoadingScreen()));

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ColoredBox && widget.color == const Color(0xFF0A1022),
      ),
      findsOneWidget,
    );
    final titleFade = find
        .ancestor(of: find.text('Cord'), matching: find.byType(FadeTransition))
        .first;
    expect(tester.widget<FadeTransition>(titleFade).opacity.value, 0);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('reveals the TCord name and tagline after the logo', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoadingScreen()));
    await tester.pump(const Duration(milliseconds: 9200));

    expect(find.text('T'), findsOneWidget);
    expect(find.text('Cord'), findsOneWidget);
    expect(find.text('الأعظم دائماً'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('shows the loading line 2.5 seconds after the logo animation', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoadingScreen()));

    await tester.pump(const Duration(seconds: 10));
    expect(find.byKey(const ValueKey('splash-loading-line')), findsNothing);

    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 2499));
    expect(find.byKey(const ValueKey('splash-loading-line')), findsNothing);

    await tester.pump(const Duration(milliseconds: 20));
    expect(find.byKey(const ValueKey('splash-loading-line')), findsOneWidget);
  });

  testWidgets('fills the loading line after its four-second animation', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoadingScreen()));
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 2510));
    await tester.pump(const Duration(milliseconds: 16));
    expect(
      find.byKey(const ValueKey('splash-loading-line-fill')),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 4010));

    expect(
      tester
          .getSize(find.byKey(const ValueKey('splash-loading-line-fill')))
          .width,
      136,
    );
  });

  testWidgets('waits for the tagline before the lightweight home transition', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoadingScreen(
          homeBuilder: (context) => const Scaffold(body: Text('TCord home')),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 10000));

    final taglineFade = find
        .ancestor(
          of: find.text('الأعظم دائماً'),
          matching: find.byType(FadeTransition),
        )
        .first;
    expect(
      tester.widget<FadeTransition>(taglineFade).opacity.value,
      greaterThan(0.99),
    );
    expect(find.text('TCord home'), findsNothing);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 2510));
    expect(find.text('TCord home'), findsNothing);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 3800));
    expect(find.text('TCord home'), findsNothing);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('TCord home'), findsOneWidget);
    final homeTransition = find
        .ancestor(
          of: find.text('TCord home'),
          matching: find.byType(SlideTransition),
        )
        .first;
    expect(
      tester.widget<SlideTransition>(homeTransition).position.value,
      Offset.zero,
    );
  });
}
