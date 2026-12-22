import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/utils/wmo.dart';

/// Vector weather symbol (sun, moon, cloud, rain, snow, fog, thunder).
/// Painted in a 100×100 design box so it stays crisp at any size.
class WeatherGlyph extends StatelessWidget {
  const WeatherGlyph({
    super.key,
    required this.condition,
    this.isDay = true,
    this.size = 28,
    this.semanticLabel,
  });

  final WeatherCondition condition;
  final bool isDay;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      image: true,
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _WeatherGlyphPainter(condition: condition, isDay: isDay),
          ),
        ),
      ),
    );
  }
}

class _WeatherGlyphPainter extends CustomPainter {
  const _WeatherGlyphPainter({required this.condition, required this.isDay});

  final WeatherCondition condition;
  final bool isDay;

  static final Path _moonPath = Path.combine(
    PathOperation.difference,
    Path()..addOval(Rect.fromCircle(center: const Offset(50, 50), radius: 23)),
    Path()..addOval(Rect.fromCircle(center: const Offset(64, 42), radius: 20)),
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final c = condition;
    if (c == WeatherCondition.clear) {
      isDay
          ? _sun(canvas, const Offset(50, 50), 19)
          : _moon(canvas, const Offset(50, 50));
    } else if (c == WeatherCondition.mainlyClear ||
        c == WeatherCondition.partlyCloudy) {
      if (isDay) {
        _sun(canvas, const Offset(64, 36), 15);
      } else {
        _moon(canvas, const Offset(64, 36), scale: 0.78);
      }
      _cloud(canvas, const Offset(44, 58), 64);
    } else if (c.isThunder) {
      _cloud(canvas, const Offset(50, 38), 72);
      _bolt(canvas, const Offset(50, 74), 36);
    } else if (c.isSnow) {
      _cloud(canvas, const Offset(50, 40), 72);
      _flake(canvas, const Offset(35, 73), 5.4);
      _flake(canvas, const Offset(51, 80), 5.4);
      _flake(canvas, const Offset(67, 73), 5.4);
    } else if (c.isRain) {
      _cloud(canvas, const Offset(50, 40), 72);
      final light =
          c == WeatherCondition.drizzle ||
          c == WeatherCondition.freezingDrizzle;
      if (light) {
        _drop(canvas, const Offset(38, 69), 8, 2.6);
        _drop(canvas, const Offset(53, 74), 8, 2.6);
        _drop(canvas, const Offset(67, 69), 8, 2.6);
      } else {
        _drop(canvas, const Offset(36, 68), 14, 3.4);
        _drop(canvas, const Offset(52, 71), 15, 3.4);
        _drop(canvas, const Offset(67, 68), 14, 3.4);
      }
    } else if (c.isFoggy) {
      _cloud(canvas, const Offset(50, 36), 70);
      _fogLines(canvas);
    } else {
      _cloud(canvas, const Offset(50, 50), 74);
    }
    canvas.restore();
  }

  void _sun(Canvas canvas, Offset center, double radius) {
    final rayPaint = Paint()
      ..color = const Color(0xFFF7B233).withValues(alpha: 0.9)
      ..strokeWidth = radius * 0.30
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4 + math.pi / 8;
      final dir = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + dir * (radius * 1.42),
        center + dir * (radius * 1.86),
        rayPaint,
      );
    }
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFE7A0).withValues(alpha: 0.55),
          const Color(0xFFFFE7A0).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 2.2));
    canvas.drawCircle(center, radius * 2.2, glow);
    final disc = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.4),
        radius: 1.15,
        colors: const [Color(0xFFFFECAD), Color(0xFFFBC64B), Color(0xFFF29D2C)],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, disc);
  }

  void _moon(Canvas canvas, Offset center, {double scale = 1}) {
    canvas.save();
    canvas.translate(center.dx - 50, center.dy - 50);
    canvas.translate(50, 50);
    canvas.scale(scale);
    canvas.translate(-50, -50);
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFEAF1FF), Color(0xFFBCCDF4), Color(0xFF9AB1E6)],
      ).createShader(const Rect.fromLTWH(25, 25, 50, 50));
    canvas.drawPath(_moonPath, paint);
    canvas.restore();
  }

  static const List<List<double>> _puffs = [
    [-0.30, 0.04, 0.16],
    [-0.17, -0.04, 0.20],
    [0.00, -0.12, 0.255],
    [0.17, -0.04, 0.20],
    [0.29, 0.05, 0.155],
    [0.02, 0.08, 0.215],
    [-0.10, 0.085, 0.18],
  ];

  void _cloud(Canvas canvas, Offset center, double width) {
    final paint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.35, -0.55),
        radius: 1.1,
        colors: [
          Color(0xFFFFFFFF),
          Color(0xFFF8FBFF),
          Color(0xFFE3EFFC),
          Color(0xFFBED7F4),
          Color(0xFF9DBDE7),
        ],
        stops: [0.0, 0.36, 0.66, 0.87, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1));

    // Soft under-shadow grounds the cloud.
    canvas.save();
    canvas.translate(center.dx, center.dy + width * 0.16);
    canvas.scale(width * 0.40, width * 0.075);
    canvas.drawCircle(
      Offset.zero,
      1,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF7FA3D8).withValues(alpha: 0.38),
            const Color(0xFF7FA3D8).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1)),
    );
    canvas.restore();

    for (final puff in _puffs) {
      final scale = width * puff[2];
      canvas.save();
      canvas.translate(
        center.dx + puff[0] * width,
        center.dy + puff[1] * width,
      );
      canvas.scale(scale);
      canvas.drawCircle(Offset.zero, 1, paint);
      canvas.restore();
    }
  }

  void _drop(Canvas canvas, Offset top, double length, double width) {
    final paint = Paint()
      ..color = const Color(0xFF4B8FE8)
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(top, top + Offset(-length * 0.34, length), paint);
  }

  void _flake(Canvas canvas, Offset center, double radius) {
    final paint = Paint()
      ..color = const Color(0xFF6FA5EA)
      ..strokeWidth = radius * 0.42
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final angle = i * math.pi / 3 + math.pi / 2;
      final dir = Offset(math.cos(angle), math.sin(angle)) * radius;
      canvas.drawLine(center - dir, center + dir, paint);
    }
  }

  void _bolt(Canvas canvas, Offset center, double height) {
    final h = height;
    final path = Path()
      ..moveTo(center.dx + 0.10 * h, center.dy - 0.55 * h)
      ..lineTo(center.dx - 0.28 * h, center.dy + 0.06 * h)
      ..lineTo(center.dx - 0.02 * h, center.dy + 0.06 * h)
      ..lineTo(center.dx - 0.16 * h, center.dy + 0.58 * h)
      ..lineTo(center.dx + 0.30 * h, center.dy - 0.12 * h)
      ..lineTo(center.dx + 0.04 * h, center.dy - 0.12 * h)
      ..lineTo(center.dx + 0.26 * h, center.dy - 0.55 * h)
      ..close();
    final paint = Paint()
      ..shader =
          const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFD75E), Color(0xFFF5A321)],
          ).createShader(
            Rect.fromCenter(center: center, width: h, height: h * 1.2),
          );
    canvas.drawPath(path, paint);
  }

  void _fogLines(Canvas canvas) {
    final paint = Paint()
      ..color = const Color(0xFF8EA3C0)
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(26, 68), const Offset(74, 68), paint);
    canvas.drawLine(const Offset(32, 78), const Offset(68, 78), paint);
    canvas.drawLine(const Offset(38, 88), const Offset(62, 88), paint);
  }

  @override
  bool shouldRepaint(_WeatherGlyphPainter oldDelegate) =>
      oldDelegate.condition != condition || oldDelegate.isDay != isDay;
}
