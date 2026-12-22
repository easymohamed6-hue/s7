import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'settings_screen.dart';
import 'supabase_status_service.dart';
import 'tool_availability_gate.dart';
import 'tools/maker_bots_screen.dart';
import 'tools/server_hacking_tool.dart';
import 'widgets/tcord_logo_mark.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.checkToolStatus = fetchToolOpenStatus,
    this.onSignOut,
    this.avatarUrl,
    this.accountName = 'حساب Discord',
  });

  final ToolStatusCheck checkToolStatus;
  final Future<void> Function()? onSignOut;
  final String? avatarUrl;
  final String accountName;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _background = Color(0xFF0A0D1C);
  static const _tools = <_HomeTool>[
    _HomeTool(
      toolKey: 'bot_servers',
      toolName: 'تهكير سيرفرات',
      child: ServerHackingTool(),
    ),
    _HomeTool(
      toolKey: 'maker_bots',
      toolName: 'Maker Bots',
      child: MakerBotsTool(),
    ),
  ];

  final _toolsController = PageController(viewportFraction: 0.84);
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _currentTool = 0;

  @override
  void dispose() {
    _toolsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: _background,
      drawer: _accountDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            _HomeHeader(
              avatarUrl: widget.avatarUrl,
              onOpenMenu: () => _scaffoldKey.currentState?.openDrawer(),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Column(
                    children: [
                      SizedBox(height: constraints.maxHeight * 0.075),
                      const _BrandIdentity(),
                      const Spacer(),
                      SizedBox(
                        height: math.min(constraints.maxHeight * 0.3, 184),
                        child: PageView.builder(
                          key: const ValueKey<String>('tools-page-view'),
                          controller: _toolsController,
                          itemCount: _tools.length,
                          onPageChanged: (index) {
                            setState(() => _currentTool = index);
                          },
                          itemBuilder: (context, index) {
                            final tool = _tools[index];
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                              ),
                              child: Center(
                                child: ToolAvailabilityGate(
                                  toolKey: tool.toolKey,
                                  toolName: tool.toolName,
                                  checkStatus: widget.checkToolStatus,
                                  child: tool.child,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      if (_tools.length > 1) ...[
                        const SizedBox(height: 12),
                        _ToolPageIndicator(
                          count: _tools.length,
                          currentIndex: _currentTool,
                        ),
                      ],
                      const Spacer(),
                      const Padding(
                        padding: EdgeInsets.only(bottom: 19),
                        child: Text(
                          'TCORD BETA VERSION 1.0',
                          style: TextStyle(
                            color: Color(0xFFF3F0E7),
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _accountDrawer() {
    return Drawer(
      backgroundColor: const Color(0xFF11152B),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
              child: Row(
                children: [
                  _AccountAvatar(avatarUrl: widget.avatarUrl, radius: 25),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      widget.accountName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFF4F6FF),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: Color(0xFF303653)),
            ListTile(
              key: const ValueKey<String>('settings-menu-item'),
              leading: const Icon(
                Icons.settings_outlined,
                color: Color(0xFF72E4FF),
              ),
              title: const Text('الإعدادات'),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                );
              },
            ),
            const Spacer(),
            ListTile(
              key: const ValueKey<String>('drawer-sign-out-item'),
              leading: const Icon(Icons.logout_rounded),
              title: const Text('تسجيل الخروج'),
              onTap: widget.onSignOut == null
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      _signOut();
                    },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    try {
      await widget.onSignOut?.call();
    } on AuthException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر تسجيل الخروج. حاول مرة أخرى.')),
      );
    }
  }
}

class _HomeTool {
  const _HomeTool({
    required this.toolKey,
    required this.toolName,
    required this.child,
  });

  final String toolKey;
  final String toolName;
  final Widget child;
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.avatarUrl, required this.onOpenMenu});

  final String? avatarUrl;
  final VoidCallback onOpenMenu;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      color: const Color(0xFF1D1D1F),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const TCordLogoMark(
            key: ValueKey<String>('home-appbar-logo'),
            markKey: ValueKey<String>('home-appbar-logo-mark'),
            width: 62,
            height: 44,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              textDirection: TextDirection.ltr,
              children: [
                IconButton(
                  key: const ValueKey<String>('account-menu-button'),
                  tooltip: 'الحساب والإعدادات',
                  onPressed: onOpenMenu,
                  icon: const Icon(
                    Icons.menu_rounded,
                    color: Color(0xFFE9E9EC),
                    size: 23,
                  ),
                ),
                const SizedBox(width: 22),
                const Text(
                  'الرئيسية',
                  style: TextStyle(
                    color: Color(0xFFF1F0F2),
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                IconButton(
                  key: const ValueKey<String>('profile-avatar-button'),
                  tooltip: 'الحساب والإعدادات',
                  onPressed: onOpenMenu,
                  icon: _AccountAvatar(avatarUrl: avatarUrl, radius: 17),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountAvatar extends StatelessWidget {
  const _AccountAvatar({required this.avatarUrl, required this.radius});

  final String? avatarUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = avatarUrl;
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFF202843),
      child: url == null
          ? Icon(
              Icons.person_rounded,
              color: const Color(0xFF72E4FF),
              size: radius,
            )
          : ClipOval(
              child: Image.network(
                url,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.person_rounded,
                  color: const Color(0xFF72E4FF),
                  size: radius,
                ),
              ),
            ),
    );
  }
}

class _BrandIdentity extends StatelessWidget {
  const _BrandIdentity();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const TCordLogoMark(width: 132, height: 96),
        const SizedBox(height: 7),
        Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: TextDirection.ltr,
          children: [
            const Text(
              'T',
              style: TextStyle(
                color: Color(0xFFF4F6FF),
                fontSize: 35,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => const LinearGradient(
                colors: [
                  Color(0xFF7457FF),
                  Color(0xFF287BFF),
                  Color(0xFF36D6E8),
                ],
              ).createShader(bounds),
              child: const Text(
                'Cord',
                style: TextStyle(
                  fontSize: 35,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ToolPageIndicator extends StatelessWidget {
  const _ToolPageIndicator({required this.count, required this.currentIndex});

  final int count;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (index) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: index == currentIndex ? 18 : 6,
          height: 6,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: index == currentIndex
                ? const Color(0xFFEF4444)
                : const Color(0xFF542B32),
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}
