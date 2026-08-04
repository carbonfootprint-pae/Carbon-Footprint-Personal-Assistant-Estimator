import 'dart:math' as math;
import 'package:flutter/material.dart';

/// The app's round "medallion" badge. Loads
/// `assets/images/app_badge.png` if it's bundled, otherwise falls
/// back to a [CustomPainter] reproduction. Sized by [size].
class AppBadge extends StatelessWidget {
  final double size;
  const AppBadge({super.key, this.size = 96});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: Image.asset(
          'assets/images/app_badge.png',
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => CustomPaint(
            size: Size(size, size),
            painter: _AppBadgePainter(),
          ),
        ),
      ),
    );
  }
}

class _AppBadgePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2;

    // 1. Scalloped outer rim (24 lobes).
    final lobes = 24;
    final rimPath = Path();
    final innerR = r * 0.86;
    final outerR = r * 1.0;
    for (var i = 0; i <= lobes; i++) {
      final theta = (i / lobes) * 2 * math.pi;
      // Slight outward bulge at each lobe center.
      final radius = (i.isEven ? outerR : innerR * 1.005);
      final x = center.dx + radius * math.cos(theta);
      final y = center.dy + radius * math.sin(theta);
      if (i == 0) {
        rimPath.moveTo(x, y);
      } else {
        rimPath.lineTo(x, y);
      }
    }
    rimPath.close();
    canvas.drawPath(
      rimPath,
      Paint()..color = const Color(0xFF8BC34A),
    );

    // 2. Inner dark green disc.
    final discR = r * 0.84;
    canvas.drawCircle(
      center,
      discR,
      Paint()..color = const Color(0xFF0F3B2E),
    );

    // 3. City silhouette at the top — clip to the inner disc so
    //    the buildings don't bleed past the rim.
    final skyPath = Path()..addOval(Rect.fromCircle(center: center, radius: discR));
    canvas.save();
    canvas.clipPath(skyPath);

    final cityBaseY = center.dy - discR * 0.10;
    final cityPaint = Paint()..color = const Color(0xFFF9A825);
    final buildingDefs = <_Rect>[];
    final widths = [0.07, 0.10, 0.08, 0.09, 0.10, 0.08, 0.10, 0.09, 0.07];
    final heights = [0.30, 0.45, 0.25, 0.55, 0.40, 0.30, 0.50, 0.35, 0.28];
    final totalW = widths.reduce((a, b) => a + b) * discR;
    var x = center.dx - totalW / 2;
    for (var i = 0; i < widths.length; i++) {
      final w = widths[i] * discR;
      final h = heights[i] * discR;
      buildingDefs.add(_Rect(x, cityBaseY - h, w, h));
      x += w + 0.005 * discR;
    }
    for (final b in buildingDefs) {
      canvas.drawRect(b.toRect(), cityPaint);
    }
    // 3b. A soft "sky" gradient to mimic the photo's warmth.
    final skyPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.8),
        radius: 0.9,
        colors: [Color(0x66F9A825), Color(0x000F3B2E)],
      ).createShader(Rect.fromCircle(center: center, radius: discR));
    canvas.drawCircle(center, discR, skyPaint);
    canvas.restore();

    // 4. Three leaves + recycling dots in the center.
    final leafPaint = Paint()..color = const Color(0xFFA5D6A7);
    for (var i = 0; i < 3; i++) {
      final theta = (-1.2 + i * 1.2) * 1.0;
      final cx = center.dx + discR * 0.30 * math.cos(theta + 1.0);
      final cy = center.dy + discR * 0.30 * math.sin(theta + 1.0);
      _drawLeaf(canvas, Offset(cx, cy), discR * 0.18, leafPaint, theta);
    }
    final dotPaint = Paint()..color = const Color(0xFFC8E6C9);
    for (var i = 0; i < 3; i++) {
      final theta = (-1.2 + i * 1.2) * 1.0 + 0.6;
      final cx = center.dx + discR * 0.46 * math.cos(theta + 1.0);
      final cy = center.dy + discR * 0.46 * math.sin(theta + 1.0);
      canvas.drawCircle(Offset(cx, cy), discR * 0.04, dotPaint);
    }

    // 5. Bottom text.
    final tp1 = TextPainter(
      text: TextSpan(
        text: 'CARBON FOOTPRINT',
        style: TextStyle(
          color: const Color(0xFFE8F5E9),
          fontSize: size.width * 0.058,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width * 0.95);
    tp1.paint(canvas, Offset(center.dx - tp1.width / 2, center.dy + discR * 0.62));

    final tp2 = TextPainter(
      text: TextSpan(
        text: 'PERSONAL ASSISTANT ESTIMATOR',
        style: TextStyle(
          color: const Color(0xFFE8F5E9),
          fontSize: size.width * 0.040,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width * 0.95);
    tp2.paint(canvas, Offset(center.dx - tp2.width / 2, center.dy + discR * 0.80));
  }

  void _drawLeaf(Canvas canvas, Offset c, double s, Paint p, double rot) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rot);
    final path = Path()
      ..moveTo(0, -s * 0.9)
      ..quadraticBezierTo(s * 0.7, -s * 0.2, 0, s * 0.9)
      ..quadraticBezierTo(-s * 0.7, -s * 0.2, 0, -s * 0.9)
      ..close();
    canvas.drawPath(path, p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AppBadgePainter old) => false;
}

class _Rect {
  _Rect(this.x, this.y, this.w, this.h);
  final double x, y, w, h;
  Rect toRect() => Rect.fromLTWH(x, y, w, h);
}
