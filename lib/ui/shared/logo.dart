import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_typography.dart';

/// App logo: a soft 3D white cloud in front of a bright sun, with a soft blue
/// shadow underneath. Used on the splash screen, permission screen, about page
/// and as the source artwork for the launcher icon.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 120, this.showTile = false});

  final double size;

  /// Draws the logo on a rounded white tile background.
  final bool showTile;

  @override
  Widget build(BuildContext context) {
    final logo = CustomPaint(painter: _LogoPainter(), size: Size.square(size));
    if (!showTile) return Semantics(label: 'Weather', image: true, child: logo);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFCFDFF), Color(0xFFEAF2FF)],
        ),
        borderRadius: BorderRadius.circular(size * 0.24),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withValues(alpha: 0.16),
            blurRadius: size * 0.2,
            offset: Offset(0, size * 0.07),
          ),
        ],
      ),
      child: logo,
    );
  }
}

class _LogoPainter extends CustomPainter {
  static const List<List<double>> _puffs = [
    [-0.31, 0.045, 0.165],
    [-0.17, -0.035, 0.205],
    [0.01, -0.115, 0.255],
    [0.18, -0.03, 0.205],
    [0.30, 0.05, 0.155],
    [0.02, 0.085, 0.22],
    [-0.11, 0.09, 0.185],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);

    // Soft blue shadow under the cloud.
    canvas.save();
    canvas.translate(48, 80);
    canvas.scale(30, 7.5);
    canvas.drawCircle(
      Offset.zero,
      1,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF7FA3DC).withValues(alpha: 0.50),
            const Color(0xFF7FA3DC).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1)),
    );
    canvas.restore();

    // Sun glow behind the cloud.
    const sunCenter = Offset(62, 37);
    canvas.drawCircle(
      sunCenter,
      33,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFE08A).withValues(alpha: 0.60),
            const Color(0xFFFFE08A).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: sunCenter, radius: 33)),
    );

    // Sun rays.
    final rayPaint = Paint()
      ..color = const Color(0xFFF8B739)
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 10; i++) {
      final angle = i * math.pi / 5 + 0.2;
      final dir = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        sunCenter + dir * 19.5,
        sunCenter + dir * (i.isEven ? 27.5 : 25),
        rayPaint,
      );
    }

    // Sun disc.
    final sunPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.4),
        radius: 1.15,
        colors: const [Color(0xFFFFECAD), Color(0xFFFBC64B), Color(0xFFF29C2B)],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: 15.5));
    canvas.drawCircle(sunCenter, 15.5, sunPaint);

    // 3D cloud body.
    const cloudCenter = Offset(45, 58);
    const width = 66.0;
    final cloudPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.35, -0.6),
        radius: 1.12,
        colors: [
          Color(0xFFFFFFFF),
          Color(0xFFF9FBFF),
          Color(0xFFE5F0FD),
          Color(0xFFC0D9F6),
          Color(0xFF9DBEE9),
        ],
        stops: [0.0, 0.34, 0.64, 0.86, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1));

    // Cloud base.
    canvas.save();
    canvas.translate(cloudCenter.dx, cloudCenter.dy + width * 0.16);
    canvas.scale(width * 0.42, width * 0.09);
    canvas.drawCircle(
      Offset.zero,
      1,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF7FA3D8).withValues(alpha: 0.42),
            const Color(0xFF7FA3D8).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1)),
    );
    canvas.restore();

    for (final puff in _puffs) {
      final scale = width * puff[2];
      canvas.save();
      canvas.translate(
        cloudCenter.dx + puff[0] * width,
        cloudCenter.dy + puff[1] * width,
      );
      canvas.scale(scale);
      canvas.drawCircle(Offset.zero, 1, cloudPaint);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LogoPainter oldDelegate) => false;
}

/// `Weather` wordmark in the brand serif with an optional tagline.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({
    super.key,
    this.fontSize = 44,
    this.color = AppColors.ink,
    this.showTagline = true,
    this.tagline,
  });

  final double fontSize;
  final Color color;
  final bool showTagline;
  final String? tagline;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Weather',
          style: AppTypography.brand.copyWith(fontSize: fontSize, color: color),
        ),
        if (showTagline && tagline != null) ...[
          SizedBox(height: fontSize * 0.12),
          Text(
            tagline!,
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(
              color: AppColors.slate,
              fontSize: math.max(12, fontSize * 0.3),
            ),
          ),
        ],
      ],
    );
  }
}
