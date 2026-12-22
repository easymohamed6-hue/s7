import 'package:material_ui/material_ui.dart';

import 'bot_token_screen.dart';

class ServerHackingTool extends StatelessWidget {
  const ServerHackingTool({super.key});

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) => Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey<String>('server-hacking-tool-card'),
          borderRadius: BorderRadius.circular(17),
          onTap: () {
            Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const BotTokenScreen(),
              ),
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
                colors: [
                  Color(0xFF3A1118),
                  Color(0xFF211014),
                  Color(0xFF130D0F),
                ],
              ),
              border: Border.all(color: const Color(0xFF8F2837), width: 1),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x553D0C16),
                  blurRadius: 18,
                  offset: Offset(0, 7),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  children: [
                    Container(
                      width: 66,
                      height: 66,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D0D0D),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: const Color(0xFF722432)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: const CustomPaint(
                        key: ValueKey<String>('server-tool-illustration'),
                        painter: _ServerRackPainter(),
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Directionality(
                        textDirection: TextDirection.rtl,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'تهكير سيرفرات',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFFFFE5E8),
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 5),
                            const Text(
                              'أداة خوادم TCord',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFFCDAEB3),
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
                                  color: const Color(0xFF8E2637),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFFC74253),
                                    width: 0.7,
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'استخدام',
                                      style: TextStyle(
                                        color: Color(0xFFFFF0F1),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    SizedBox(width: 5),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 13,
                                      color: Color(0xFFFFE5E8),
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
      ),
    );
  }
}

class _ServerRackPainter extends CustomPainter {
  const _ServerRackPainter();

  static const _gold = Color(0xFFEF4444);
  static const _dimGold = Color(0xFF8F2837);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 100;
    canvas
      ..save()
      ..scale(scale);

    const center = Offset(50, 50);
    canvas
      ..drawCircle(
        center,
        36,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = _dimGold.withValues(alpha: 0.42),
      )
      ..drawCircle(
        center,
        28,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..color = _dimGold.withValues(alpha: 0.27),
      );

    const rackRect = Rect.fromLTWH(31, 19, 38, 62);
    final rack = RRect.fromRectAndRadius(rackRect, const Radius.circular(6));
    canvas
      ..drawRRect(
        rack,
        Paint()
          ..color = const Color(0xFF11110F)
          ..style = PaintingStyle.fill,
      )
      ..drawRRect(
        rack,
        Paint()
          ..color = _dimGold.withValues(alpha: 0.95)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );

    final unitPaint = Paint()..color = const Color(0xFF211014);
    final unitBorder = Paint()
      ..color = _dimGold.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    for (var index = 0; index < 3; index++) {
      final top = 25.0 + index * 17;
      final rect = Rect.fromLTWH(35, top, 30, 13);
      final unit = RRect.fromRectAndRadius(rect, const Radius.circular(2));
      canvas
        ..drawRRect(unit, unitPaint)
        ..drawRRect(unit, unitBorder)
        ..drawCircle(Offset(40, rect.center.dy), 1.3, Paint()..color = _gold)
        ..drawCircle(
          Offset(44, rect.center.dy),
          1,
          Paint()..color = _gold.withValues(alpha: 0.5),
        );

      final ventPaint = Paint()
        ..color = _dimGold.withValues(alpha: 0.65)
        ..strokeWidth = 0.7;
      for (var vent = 0; vent < 3; vent++) {
        final x = 56.0 + vent * 2.5;
        canvas.drawLine(Offset(x, top + 3), Offset(x, top + 10), ventPaint);
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ServerRackPainter oldDelegate) => false;
}
