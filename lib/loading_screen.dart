import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'widgets/tcord_logo_mark.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key, this.homeBuilder});

  final WidgetBuilder? homeBuilder;

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _timelineController;
  late final AnimationController _loadingDelayController;
  late final AnimationController _loadingController;
  late final AnimationController _pulseController;
  late final CurvedAnimation _nameOpacity;
  late final CurvedAnimation _taglineOpacity;
  late final CurvedAnimation _loadingLineOpacity;
  late final CurvedAnimation _logoZoom;
  bool _hasOpenedHome = false;
  bool _pulseStarted = false;
  bool _showLoadingLine = false;

  @override
  void initState() {
    super.initState();
    _timelineController =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 10000),
          )
          ..addStatusListener(_handleTimelineStatus)
          ..addListener(_startFinalPulse);
    _loadingDelayController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..addStatusListener(_handleLoadingDelayStatus);
    _loadingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..addStatusListener(_handleLoadingStatus);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _nameOpacity = CurvedAnimation(
      parent: _timelineController,
      curve: const Interval(0.75, 0.82, curve: Curves.easeOut),
    );
    _taglineOpacity = CurvedAnimation(
      parent: _timelineController,
      curve: const Interval(0.84, 0.91, curve: Curves.easeOut),
    );
    _loadingLineOpacity = CurvedAnimation(
      parent: _loadingController,
      curve: const Interval(0, 0.12, curve: Curves.easeOut),
    );
    _logoZoom = CurvedAnimation(
      parent: _loadingController,
      curve: const Interval(0.85, 1, curve: Curves.easeInCubic),
    );
    _timelineController.forward();
  }

  @override
  void dispose() {
    _nameOpacity.dispose();
    _taglineOpacity.dispose();
    _loadingLineOpacity.dispose();
    _logoZoom.dispose();
    _timelineController
      ..removeListener(_startFinalPulse)
      ..removeStatusListener(_handleTimelineStatus)
      ..dispose();
    _loadingDelayController
      ..removeStatusListener(_handleLoadingDelayStatus)
      ..dispose();
    _loadingController
      ..removeStatusListener(_handleLoadingStatus)
      ..dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _startFinalPulse() {
    if (_pulseStarted || _timelineController.value < 0.92) return;
    _pulseStarted = true;
    _pulseController.repeat(reverse: true);
  }

  void _handleTimelineStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;

    _loadingDelayController.forward();
  }

  void _handleLoadingDelayStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _showLoadingLine) return;

    setState(() => _showLoadingLine = true);
    _loadingController.forward();
  }

  void _handleLoadingStatus(AnimationStatus status) {
    final homeBuilder = widget.homeBuilder;
    if (status != AnimationStatus.completed ||
        homeBuilder == null ||
        _hasOpenedHome) {
      return;
    }

    _hasOpenedHome = true;
    Navigator.of(context).pushReplacement<void, void>(
      PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (context, animation, secondaryAnimation) {
          return homeBuilder(context);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final logoWidth = math.min(
      math.min(size.width * 0.94, 360.0),
      size.height * 0.47,
    );
    final logoHeight = logoWidth * (220 / 320);
    final targetZoom = math.max(
      2.4,
      math.max(size.width / logoWidth, size.height / logoHeight) * 0.82,
    );
    final zoomAnimation = widget.homeBuilder == null || !_showLoadingLine
        ? const AlwaysStoppedAnimation<double>(1)
        : Tween<double>(begin: 1, end: targetZoom).animate(_logoZoom);
    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([_timelineController, _loadingController]),
        builder: (context, child) {
          final backgroundProgress = (_timelineController.value / 0.08)
              .clamp(0.0, 1.0)
              .toDouble();
          final flashProgress = _showLoadingLine
              ? ((_loadingController.value - 0.9) / 0.1)
                    .clamp(0.0, 1.0)
                    .toDouble()
              : 0.0;
          final flashOpacity = flashProgress < 0.55
              ? Curves.easeIn.transform(flashProgress / 0.55) * 0.78
              : Curves.easeOut.transform((1 - flashProgress) / 0.45) * 0.78;
          return Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(
                color: Color.lerp(
                  Colors.black,
                  const Color(0xFF070914),
                  backgroundProgress,
                )!,
                child: child,
              ),
              if (widget.homeBuilder != null && flashOpacity > 0)
                IgnorePointer(
                  child: ColoredBox(
                    color: const Color(0xFFF4F6FF)
                        .withValues(alpha: flashOpacity),
                  ),
                ),
            ],
          );
        },
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: zoomAnimation,
                child: SizedBox(
                  width: logoWidth,
                  height: logoHeight,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _TCordLogoPainter(
                        timeline: _timelineController,
                        pulse: _pulseController,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              FadeTransition(
                opacity: _nameOpacity,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.18),
                    end: Offset.zero,
                  ).animate(_nameOpacity),
                  child: _buildWordmark(),
                ),
              ),
              const SizedBox(height: 8),
              FadeTransition(
                opacity: _taglineOpacity,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.12),
                    end: Offset.zero,
                  ).animate(_taglineOpacity),
                  child: const Text(
                    'الأعظم دائماً',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1,
                      color: Color(0xFFD3D7E8),
                      shadows: [
                        Shadow(color: Color(0x6672E4FF), blurRadius: 12),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              if (_showLoadingLine)
                FadeTransition(
                  key: const ValueKey<String>('splash-loading-line'),
                  opacity: _loadingLineOpacity,
                  child: SizedBox(
                    width: 136,
                    height: 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          const ColoredBox(color: Color(0x332D3550)),
                          AnimatedBuilder(
                            animation: _loadingController,
                            builder: (context, child) {
                              return Align(
                                alignment: Alignment.centerLeft,
                                child: SizedBox(
                                  key: const ValueKey<String>(
                                    'splash-loading-line-fill',
                                  ),
                                  width: 136 * _loadingController.value,
                                  height: 3,
                                  child: child,
                                ),
                              );
                            },
                            child: const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFF7457FF),
                                    Color(0xFF287BFF),
                                    Color(0xFF72E4FF),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0xAA72E4FF),
                                    blurRadius: 8,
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWordmark() {
    const wordmarkStyle = TextStyle(
      fontSize: 38,
      fontWeight: FontWeight.w700,
      fontStyle: FontStyle.italic,
      letterSpacing: 2.4,
      height: 1.15,
      shadows: [Shadow(color: Color(0x667457FF), blurRadius: 13)],
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      textDirection: TextDirection.ltr,
      children: [
        Text(
          'T',
          style: wordmarkStyle.copyWith(color: _TCordLogoPainter._silver),
        ),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => const LinearGradient(
            colors: [
              _TCordLogoPainter._violet,
              _TCordLogoPainter._blue,
              _TCordLogoPainter._cyan,
            ],
          ).createShader(bounds),
          child: const Text('Cord', style: wordmarkStyle),
        ),
      ],
    );
  }
}

class _TCordLogoPainter extends CustomPainter {
  _TCordLogoPainter({required this.timeline, required this.pulse})
    : super(repaint: Listenable.merge([timeline, pulse]));

  final Animation<double> timeline;
  final Animation<double> pulse;

  static const _silver = Color(0xFFF4F6FF);
  static const _violet = Color(0xFF7457FF);
  static const _blue = Color(0xFF287BFF);
  static const _cyan = Color(0xFF36D6E8);
  static const _orbitCyan = Color(0xFF72E4FF);
  static const _deepViolet = Color(0xFF33205F);
  static const _designSize = Size(320, 220);

  static final _tPath = TCordLogoPaths.t;
  static final _cPath = TCordLogoPaths.c;
  static final _orbitPath = TCordLogoPaths.createOrbit();

  static const _orbitalStreaks = <(Offset, double, double)>[
    (Offset(28, 78), -0.55, 8),
    (Offset(55, 30), -0.28, 7),
    (Offset(105, 18), 0.02, 9),
    (Offset(218, 18), 0.2, 8),
    (Offset(279, 33), 0.72, 9),
    (Offset(302, 77), 1.3, 7),
    (Offset(303, 148), 1.95, 8),
    (Offset(270, 186), 2.45, 9),
    (Offset(213, 204), 2.95, 7),
    (Offset(105, 205), -2.95, 8),
    (Offset(45, 180), -2.4, 9),
    (Offset(18, 130), -1.65, 7),
  ];

  double _interval(double start, double end, [Curve curve = Curves.linear]) {
    return Interval(start, end, curve: curve).transform(timeline.value);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(
      size.width / _designSize.width,
      size.height / _designSize.height,
    );
    canvas.save();
    canvas.translate(
      (size.width - _designSize.width * scale) / 2,
      (size.height - _designSize.height * scale) / 2,
    );
    canvas.scale(scale);

    final lineProgress = _interval(0.07, 0.47, Curves.easeInOutCubic);
    final reveal = _interval(0.61, 0.73, Curves.easeInOut);
    final orbitOpacity = _interval(0.45, 0.68, Curves.easeOut);
    final shimmerProgress = _interval(0.42, 0.96, Curves.easeIn);
    final finalStage = _interval(0.91, 0.99, Curves.easeOut);
    final finalGlow = reveal * (0.16 + pulse.value * 0.46);

    _drawFinalRings(canvas, finalStage);
    _drawConstruction(canvas, lineProgress, reveal, shimmerProgress);
    _drawFinalLogo(canvas, reveal, finalGlow);
    _drawOrbit(canvas, orbitOpacity, shimmerProgress);
    _drawOrbitalStreaks(canvas, finalStage);

    canvas.restore();
  }

  void _drawConstruction(
    Canvas canvas,
    double progress,
    double reveal,
    double shimmerProgress,
  ) {
    final lineOpacity = (1 - reveal).clamp(0.0, 1.0).toDouble();
    if (lineOpacity <= 0 || progress <= 0) return;

    final cPath = _partialPath(_cPath, progress);
    final tPath = _partialPath(_tPath, progress);
    final cGlow = _strokePaint(
      _orbitCyan.withValues(alpha: 0.42 * lineOpacity),
      3.5,
      blur: 8,
    );
    final tGlow = _strokePaint(
      _violet.withValues(alpha: 0.42 * lineOpacity),
      3.5,
      blur: 8,
    );
    canvas
      ..drawPath(cPath, cGlow)
      ..drawPath(tPath, tGlow);

    canvas
      ..drawPath(
        cPath,
        _strokePaint(_orbitCyan.withValues(alpha: lineOpacity), 2),
      )
      ..drawPath(
        tPath,
        _strokePaint(_violet.withValues(alpha: lineOpacity), 2),
      );

    if (timeline.value >= 0.44 && timeline.value <= 0.74) {
      final movingLight = _strokePaint(
        _silver.withValues(alpha: (1 - reveal) * 0.85),
        4,
        blur: 4,
      );
      _drawMovingHighlight(canvas, _cPath, shimmerProgress, movingLight, 0.1);
      _drawMovingHighlight(canvas, _tPath, shimmerProgress, movingLight, 0.14);
    }
  }

  void _drawFinalLogo(Canvas canvas, double reveal, double glowOpacity) {
    if (reveal <= 0) return;

    canvas.drawPath(
      _cPath,
      Paint()
        ..style = PaintingStyle.fill
        ..color = _orbitCyan.withValues(alpha: glowOpacity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 17),
    );

    final cPaint = _gradientPaint(const Rect.fromLTWH(165, 34, 130, 140), [
      _deepViolet,
      _violet,
      _blue,
      _cyan,
    ], reveal);
    final tPaint = _gradientPaint(const Rect.fromLTWH(58, 38, 136, 110), [
      _silver,
      const Color(0xFFB7C2C8),
      Colors.white,
    ], reveal);
    canvas
      ..drawPath(_cPath, cPaint)
      ..drawPath(_tPath, tPaint);
  }

  void _drawOrbit(Canvas canvas, double opacity, double shimmerProgress) {
    if (opacity <= 0) return;

    canvas.drawPath(
      _orbitPath,
      _strokePaint(_orbitCyan.withValues(alpha: 0.28 * opacity), 1.4, blur: 5),
    );
    canvas.drawPath(
      _orbitPath,
      _strokePaint(_orbitCyan.withValues(alpha: 0.72 * opacity), 1.2),
    );
    _drawMovingHighlight(
      canvas,
      _orbitPath,
      shimmerProgress,
      _strokePaint(_silver.withValues(alpha: 0.8 * opacity), 2.2, blur: 3),
      0.08,
    );
  }

  void _drawFinalRings(Canvas canvas, double opacity) {
    if (opacity <= 0) return;

    final center = const Offset(160, 110);
    canvas
      ..drawCircle(
        center,
        104,
        _strokePaint(_violet.withValues(alpha: 0.12 * opacity), 1),
      )
      ..drawCircle(
        center,
        115,
        _strokePaint(_orbitCyan.withValues(alpha: 0.08 * opacity), 0.8),
      );
  }

  void _drawOrbitalStreaks(Canvas canvas, double opacity) {
    if (opacity <= 0) return;

    for (var index = 0; index < _orbitalStreaks.length; index++) {
      final (center, angle, length) = _orbitalStreaks[index];
      final phase = math.sin(pulse.value * math.pi + index * 0.8);
      final halfLength = length * (0.82 + phase * 0.18);
      final direction = Offset(math.cos(angle), math.sin(angle));
      final normal = Offset(-direction.dy, direction.dx);
      final start = center - direction * halfLength;
      final end = center + direction * halfLength;
      final bend = center + normal * (2.5 + phase);
      final trail = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(bend.dx, bend.dy, end.dx, end.dy);
      final color = index.isEven ? _orbitCyan : _silver;
      final alpha = opacity * (0.2 + (phase + 1) * 0.12);
      canvas
        ..drawPath(
          trail,
          _strokePaint(color.withValues(alpha: alpha * 0.8), 3, blur: 4)
            ..strokeCap = StrokeCap.round,
        )
        ..drawPath(
          trail,
          _strokePaint(color.withValues(alpha: alpha), 1)
            ..strokeCap = StrokeCap.round,
        );
    }
  }

  static Paint _strokePaint(Color color, double width, {double? blur}) {
    return Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.bevel
      ..color = color
      ..maskFilter = blur == null
          ? null
          : MaskFilter.blur(BlurStyle.normal, blur);
  }

  static Paint _gradientPaint(Rect bounds, List<Color> colors, double opacity) {
    return Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors
            .map((color) => color.withValues(alpha: opacity))
            .toList(),
      ).createShader(bounds);
  }

  static Path _partialPath(Path path, double progress) {
    final metrics = path.computeMetrics().toList();
    final totalLength = metrics.fold<double>(
      0,
      (length, metric) => length + metric.length,
    );
    var remaining = totalLength * progress;
    final partial = Path();

    for (final metric in metrics) {
      if (remaining <= 0) break;
      final length = math.min(remaining, metric.length).toDouble();
      partial.addPath(metric.extractPath(0, length), Offset.zero);
      remaining -= length;
    }
    return partial;
  }

  static void _drawMovingHighlight(
    Canvas canvas,
    Path path,
    double progress,
    Paint paint,
    double segmentFraction,
  ) {
    for (final metric in path.computeMetrics()) {
      final length = metric.length;
      final segmentLength = length * segmentFraction;
      final start = (progress * length) % length;
      final end = start + segmentLength;
      if (end <= length) {
        canvas.drawPath(metric.extractPath(start, end), paint);
      } else {
        canvas
          ..drawPath(metric.extractPath(start, length), paint)
          ..drawPath(metric.extractPath(0, end - length), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TCordLogoPainter oldDelegate) {
    return oldDelegate.timeline != timeline || oldDelegate.pulse != pulse;
  }
}
