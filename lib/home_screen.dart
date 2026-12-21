import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'tools/server_hacking_tool.dart';
import 'widgets/tcord_logo_mark.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _background = Color(0xFF090909);
  static const _tools = <Widget>[ServerHackingTool()];

  final _toolsController = PageController(viewportFraction: 0.84);
  int _currentTool = 0;

  @override
  void dispose() {
    _toolsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Column(
          children: [
            const _HomeHeader(),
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
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                              ),
                              child: Center(child: _tools[index]),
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
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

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
                const Icon(
                  Icons.menu_rounded,
                  color: Color(0xFFE9E9EC),
                  size: 23,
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
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(
                      Icons.notifications_none_rounded,
                      color: Color(0xFFE9E9EC),
                      size: 23,
                    ),
                    Positioned(
                      right: -2,
                      top: -1,
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Color(0xFFC665D8),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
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
