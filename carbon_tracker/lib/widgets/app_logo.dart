import 'dart:math' as math;
import 'package:flutter/material.dart';

enum LogoState { idle, breathing, pulse, celebrate }

/// The Carbon Tracker app logo: a leaf with a small carbon-atom dot
/// (orbital ring + nucleus) inside. Custom-painted so it tints with
/// the theme, scales crisply, and animates smoothly.
class AppLogo extends StatefulWidget {
  final double size;
  final LogoState state;
  final Color? tint;

  const AppLogo({
    super.key,
    this.size = 96,
    this.state = LogoState.idle,
    this.tint,
  });

  @override
  State<AppLogo> createState() => _AppLogoState();
}

class _AppLogoState extends State<AppLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _applyState();
  }

  @override
  void didUpdateWidget(covariant AppLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state != oldWidget.state) {
      _applyState();
    }
  }

  void _applyState() {
    switch (widget.state) {
      case LogoState.idle:
        _controller.stop();
        _controller.value = 0;
        break;
      case LogoState.breathing:
        _controller.duration = const Duration(milliseconds: 2400);
        _controller.repeat();
        break;
      case LogoState.pulse:
        _controller.duration = const Duration(milliseconds: 4000);
        _controller.repeat();
        break;
      case LogoState.celebrate:
        _controller.duration = const Duration(milliseconds: 600);
        _controller.forward(from: 0);
        break;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tint = widget.tint ?? const Color(0xFF2E7D32);
    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: AppLogoPainter(
                t: _controller.value,
                state: widget.state,
                tint: tint,
              ),
            );
          },
        ),
      ),
    );
  }
}

class AppLogoPainter extends CustomPainter {
  final double t;
  final LogoState state;
  final Color tint;

  AppLogoPainter({required this.t, required this.state, required this.tint});

  @override
  void paint(Canvas canvas, Size size) {
    final leafScale = _leafScale();
    final ringRotation = state == LogoState.pulse ? t * 2 * math.pi : 0.0;
    final nucleusBrightness = state == LogoState.pulse
        ? 0.6 + 0.4 * (0.5 + 0.5 * math.sin(t * 2 * math.pi))
        : 1.0;
    final nucleusColor = state == LogoState.celebrate
        ? Color.lerp(const Color(0xFFFFC107), tint, t) ?? tint
        : tint;

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(leafScale);

    final leafPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          tint.withValues(alpha: 1.0),
          tint.withValues(alpha: 0.7),
        ],
      ).createShader(Rect.fromCircle(
        center: Offset.zero,
        radius: size.width / 2,
      ));
    final leafPath = _buildLeafPath(size);
    canvas.drawPath(leafPath, leafPaint);

    final veinPaint = Paint()
      ..color = tint.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.012
      ..strokeCap = StrokeCap.round;
    final veinPath = Path()
      ..moveTo(0, size.height * 0.35)
      ..quadraticBezierTo(0, 0, 0, -size.height * 0.35);
    canvas.drawPath(veinPath, veinPaint);

    canvas.restore();

    if (state == LogoState.pulse || state == LogoState.idle) {
      canvas.save();
      canvas.translate(size.width / 2, size.height / 2);
      canvas.rotate(ringRotation);
      final ringPaint = Paint()
        ..color = tint.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.018;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: size.width * 0.30,
          height: size.width * 0.12,
        ),
        ringPaint,
      );
      canvas.restore();
    }

    final nucleusPaint = Paint()
      ..color = nucleusColor.withValues(alpha: nucleusBrightness);
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width * 0.07,
      nucleusPaint,
    );
  }

  double _leafScale() {
    switch (state) {
      case LogoState.idle:
        return 1.0;
      case LogoState.breathing:
        return 1.0 + 0.05 * math.sin(t * 2 * math.pi);
      case LogoState.pulse:
        return 1.0;
      case LogoState.celebrate:
        if (t < 0.6) {
          return 1.0 + (t / 0.6) * 0.15;
        }
        return 1.15 - ((t - 0.6) / 0.4) * 0.10;
    }
  }

  Path _buildLeafPath(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(0, h * 0.45)
      ..quadraticBezierTo(w * 0.5, h * 0.45, w * 0.35, -h * 0.1)
      ..quadraticBezierTo(w * 0.2, -h * 0.45, 0, -h * 0.45)
      ..quadraticBezierTo(-w * 0.2, -h * 0.45, -w * 0.35, -h * 0.1)
      ..quadraticBezierTo(-w * 0.5, h * 0.45, 0, h * 0.45)
      ..close();
  }

  @override
  bool shouldRepaint(covariant AppLogoPainter old) =>
      old.t != t || old.state != state || old.tint != tint;
}
