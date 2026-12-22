import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_motion.dart';
import '../../theme_engine/atmosphere.dart';

/// Living weather scene painted behind the interface.
///
/// Layers (back to front): sky gradient, stars, sun / moon, clouds at three
/// depths, fog, rain, snow, lightning flash and an optional bottom fade.
/// Every layer is a [CustomPainter] driven by one clock, so no widgets rebuild
/// per frame. When [animate] is false (reduced motion, off-screen) the scene
/// renders a calm static frame.
class SkyScene extends StatefulWidget {
  const SkyScene({
    super.key,
    required this.atmosphere,
    this.animate = true,
    this.bottomFade = 0,
    this.fadeColor = AppColors.paper,
  });

  final Atmosphere atmosphere;
  final bool animate;

  /// Fraction of the height (0–1, from the bottom) that fades into [fadeColor].
  final double bottomFade;
  final Color fadeColor;

  @override
  State<SkyScene> createState() => _SkySceneState();
}

class _SkySceneState extends State<SkyScene> with TickerProviderStateMixin {
  static const int _clockSeconds = 120;

  late final AnimationController _clock;
  late final AnimationController _transition;
  late final Listenable _repaint;
  late Atmosphere _from;
  late Atmosphere _to;

  @override
  void initState() {
    super.initState();
    _from = widget.atmosphere;
    _to = widget.atmosphere;
    _clock = AnimationController(
      vsync: this,
      duration: const Duration(seconds: _clockSeconds),
    );
    _transition = AnimationController(
      vsync: this,
      duration: AppMotion.atmosphere,
      value: 1,
    );
    _repaint = Listenable.merge([_clock, _transition]);
    if (widget.animate) _clock.repeat();
  }

  @override
  void didUpdateWidget(SkyScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.atmosphere, widget.atmosphere)) {
      _from = _current;
      _to = widget.atmosphere;
      if (widget.animate) {
        _transition.duration = AppMotion.atmosphere;
        _transition.forward(from: 0);
      } else {
        _transition.value = 1;
      }
    }
    if (oldWidget.animate != widget.animate) {
      if (widget.animate) {
        _clock.repeat();
        _transition.value = 1;
      } else {
        _clock.stop();
        _transition.value = 1;
      }
    }
  }

  Atmosphere get _current => Atmosphere.lerp(
    _from,
    _to,
    AppMotion.gentle.transform(_transition.value),
  );

  double get _seconds => _clock.value * _clockSeconds.toDouble();

  @override
  void dispose() {
    _clock.dispose();
    _transition.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _SkyPainter(
              () => _current,
              () => _seconds,
              widget.atmosphere,
              _repaint,
            ),
          ),
        ),
        RepaintBoundary(
          child: CustomPaint(
            painter: _CloudsPainter(
              () => _current,
              () => _seconds,
              widget.atmosphere,
              _repaint,
            ),
          ),
        ),
        RepaintBoundary(
          child: CustomPaint(
            painter: _WeatherFxPainter(
              () => _current,
              () => _seconds,
              widget.atmosphere,
              repaint: _repaint,
              animate: widget.animate,
              bottomFade: widget.bottomFade,
              fadeColor: widget.fadeColor,
            ),
          ),
        ),
      ],
    );
  }
}

/// Small deterministic random generator so scenes look the same on every run.
class _Rand {
  _Rand(this._seed);

  int _seed;

  double next() {
    _seed = (_seed * 1664525 + 1013904223) & 0xFFFFFFFF;
    return (_seed >> 8) / 0x1000000;
  }

  double range(double min, double max) => min + (max - min) * next();
}

// ---------------------------------------------------------------------------
// Sky: gradient, horizon glow, haze, stars, sun and moon
// ---------------------------------------------------------------------------

class _SkyPainter extends CustomPainter {
  _SkyPainter(this.read, this.readSeconds, this.target, Listenable repaint)
    : super(repaint: repaint);

  final Atmosphere Function() read;
  final double Function() readSeconds;
  final Atmosphere target;

  @override
  void paint(Canvas canvas, Size size) {
    final atm = read();
    final t = readSeconds();
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    // Sky gradient.
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: atm.skyColors,
        stops: atm.skyStops,
      ).createShader(rect);
    canvas.drawRect(rect, skyPaint);

    final anchor = Offset(
      (atm.celestialAnchor.x + 1) / 2 * w,
      (atm.celestialAnchor.y + 1) / 2 * h,
    );

    // Horizon glow, brighter around sunrise / sunset and the sun position.
    final glowCenter = Offset(anchor.dx.clamp(w * 0.2, w * 0.8), h * 0.58);
    final glowRadius = math.max(w, h) * 0.78;
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          atm.horizonGlow.withValues(alpha: 0.50),
          atm.horizonGlow.withValues(alpha: 0.18),
          atm.horizonGlow.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: glowCenter, radius: glowRadius));
    canvas.drawRect(rect, glowPaint);

    // Distant mist band near the horizon.
    if (atm.mistOpacity > 0.01) {
      final mistPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            atm.mistColor.withValues(alpha: 0.0),
            atm.mistColor.withValues(alpha: 0.42 * atm.mistOpacity),
            atm.mistColor.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(Rect.fromLTWH(0, h * 0.42, w, h * 0.5));
      canvas.drawRect(Rect.fromLTWH(0, h * 0.42, w, h * 0.5), mistPaint);
    }

    _paintStars(canvas, size, atm, t);
    if (atm.moonOpacity > 0.01) _paintMoon(canvas, size, atm, anchor);
    if (atm.sunOpacity > 0.01) _paintSun(canvas, size, atm, anchor, t);
  }

  void _paintStars(Canvas canvas, Size size, Atmosphere atm, double t) {
    if (atm.starOpacity <= 0.01) return;
    final w = size.width;
    final h = size.height;
    final rand = _Rand(48151623);
    final paint = Paint();
    final scale = w / 390;
    for (var i = 0; i < 90; i++) {
      final x = rand.next() * w;
      final y = math.pow(rand.next(), 1.5).toDouble() * h * 0.78;
      final radius = rand.range(0.55, 1.5) * scale;
      final phase = rand.next() * math.pi * 2;
      final speed = rand.range(0.6, 1.9);
      final base = rand.range(0.35, 1.0);
      final twinkle = 0.55 + 0.45 * math.sin(t * speed + phase);
      final alpha = (atm.starOpacity * base * twinkle).clamp(0.0, 1.0);
      if (alpha < 0.03) continue;
      paint.color = Color.lerp(
        AppColors.white,
        atm.celestial,
        0.25,
      )!.withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), radius, paint);
      if (base > 0.9 && radius > 1.1 * scale) {
        // Soft halo on the brightest stars.
        final halo = Paint()
          ..shader =
              RadialGradient(
                colors: [
                  atm.celestial.withValues(
                    alpha: 0.35 * twinkle * atm.starOpacity,
                  ),
                  atm.celestial.withValues(alpha: 0.0),
                ],
              ).createShader(
                Rect.fromCircle(center: Offset(x, y), radius: radius * 5),
              );
        canvas.drawCircle(Offset(x, y), radius * 5, halo);
      }
    }
  }

  void _paintSun(
    Canvas canvas,
    Size size,
    Atmosphere atm,
    Offset center,
    double t,
  ) {
    final w = size.width;
    final h = size.height;
    final sun = atm.sunOpacity;
    final unit = math.min(w, h);
    final haloRadius = w * 0.46;

    canvas.save();
    canvas.translate(center.dx, center.dy);

    // Wide atmospheric glow.
    final halo = Paint()
      ..shader = RadialGradient(
        colors: [
          atm.celestialGlow.withValues(alpha: 0.62 * sun),
          atm.celestial.withValues(alpha: 0.22 * sun),
          atm.celestialGlow.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.35, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: haloRadius));
    canvas.drawCircle(Offset.zero, haloRadius, halo);

    // Soft rotating rays.
    final rayStrength = atm.rayStrength * sun;
    if (rayStrength > 0.02) {
      final rayPaint = Paint()
        ..color = atm.celestialGlow.withValues(alpha: 0.16 * rayStrength);
      final rayCount = 14;
      final baseAngle = t * 0.018;
      final inner = unit * 0.085;
      for (var i = 0; i < rayCount; i++) {
        final angle = baseAngle + i * (math.pi * 2 / rayCount);
        final length = unit * (0.20 + 0.07 * math.sin(t * 0.5 + i * 1.7));
        final spread = 0.032;
        final path = Path()
          ..moveTo(
            math.cos(angle - spread) * inner,
            math.sin(angle - spread) * inner,
          )
          ..lineTo(math.cos(angle) * length, math.sin(angle) * length)
          ..lineTo(
            math.cos(angle + spread) * inner,
            math.sin(angle + spread) * inner,
          )
          ..close();
        canvas.drawPath(path, rayPaint);
      }
    }

    // Sun disc with a soft highlight.
    final discRadius = unit * 0.088;
    final disc = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.35),
        radius: 1.05,
        colors: [
          Color.lerp(atm.celestial, AppColors.white, 0.78)!,
          atm.celestial,
          Color.lerp(atm.celestial, atm.accent, 0.55)!,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: discRadius));
    canvas.drawCircle(Offset.zero, discRadius, disc);
    canvas.restore();
  }

  void _paintMoon(Canvas canvas, Size size, Atmosphere atm, Offset center) {
    final w = size.width;
    final unit = math.min(w, size.height);
    final moon = atm.moonOpacity;
    canvas.save();
    canvas.translate(center.dx, center.dy);

    final haloRadius = unit * 0.38;
    final halo = Paint()
      ..shader = RadialGradient(
        colors: [
          atm.celestialGlow.withValues(alpha: 0.40 * moon),
          atm.celestial.withValues(alpha: 0.14 * moon),
          atm.celestialGlow.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.4, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: haloRadius));
    canvas.drawCircle(Offset.zero, haloRadius, halo);

    // Crescent: full disc minus an offset disc.
    final radius = unit * 0.078;
    final outer = Path()
      ..addOval(Rect.fromCircle(center: Offset.zero, radius: radius));
    final cutter = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(radius * 0.62, -radius * 0.3),
          radius: radius * 0.9,
        ),
      );
    final crescent = Path.combine(PathOperation.difference, outer, cutter);
    final moonPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.4, -0.4),
        radius: 1.2,
        colors: [
          AppColors.white.withValues(alpha: moon),
          atm.celestial.withValues(alpha: moon),
          Color.lerp(
            atm.celestial,
            atm.celestialGlow,
            0.5,
          )!.withValues(alpha: moon),
        ],
        stops: const [0.0, 0.6, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: radius));
    canvas.drawPath(crescent, moonPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SkyPainter oldDelegate) =>
      !identical(oldDelegate.target, target);
}

// ---------------------------------------------------------------------------
// Clouds at three depths
// ---------------------------------------------------------------------------

class _CloudSpec {
  const _CloudSpec({
    required this.x,
    required this.y,
    required this.scale,
    required this.speed,
    required this.opacity,
    required this.layer,
    required this.seed,
  });

  final double x;
  final double y;
  final double scale;
  final double speed;
  final double opacity;
  final int layer; // 0 far, 1 mid, 2 near
  final int seed;
}

class _CloudsPainter extends CustomPainter {
  _CloudsPainter(this.read, this.readSeconds, this.target, Listenable repaint)
    : super(repaint: repaint);

  final Atmosphere Function() read;
  final double Function() readSeconds;
  final Atmosphere target;

  static const List<List<double>> _puffs = [
    [-0.31, 0.03, 0.155],
    [-0.18, -0.05, 0.195],
    [0.00, -0.115, 0.245],
    [0.17, -0.05, 0.20],
    [0.30, 0.035, 0.15],
    [0.02, 0.07, 0.225],
    [-0.11, 0.075, 0.185],
  ];

  List<_CloudSpec> _build(double amount) {
    final rand = _Rand(90210);
    final list = <_CloudSpec>[];
    void layer(
      int count,
      double minScale,
      double maxScale,
      double minY,
      double maxY,
      double minSpeed,
      double maxSpeed,
      double minOpacity,
      double maxOpacity,
      int id,
    ) {
      for (var i = 0; i < count; i++) {
        list.add(
          _CloudSpec(
            x: rand.next(),
            y: rand.range(minY, maxY),
            scale: rand.range(minScale, maxScale),
            speed: rand.range(minSpeed, maxSpeed),
            opacity: rand.range(minOpacity, maxOpacity),
            layer: id,
            seed: (rand.next() * 10000).round(),
          ),
        );
      }
    }

    layer(
      (amount * 6).round(),
      0.34,
      0.58,
      0.02,
      0.40,
      0.0045,
      0.0085,
      0.55,
      0.85,
      0,
    );
    layer(
      (amount * 4.2).round(),
      0.52,
      0.82,
      0.20,
      0.56,
      0.0085,
      0.0145,
      0.75,
      0.95,
      1,
    );
    layer(
      (amount * 2.6).round(),
      0.78,
      1.22,
      0.48,
      0.82,
      0.0145,
      0.022,
      0.88,
      1.0,
      2,
    );
    list.sort((a, b) => a.layer.compareTo(b.layer));
    return list;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final atm = read();
    final t = readSeconds();
    final w = size.width;
    final h = size.height;
    final clouds = _build(atm.cloudAmount);
    for (final cloud in clouds) {
      _paintCloud(canvas, w, h, atm, cloud, t);
    }
  }

  void _paintCloud(
    Canvas canvas,
    double w,
    double h,
    Atmosphere atm,
    _CloudSpec cloud,
    double t,
  ) {
    final cloudWidth = cloud.scale * w;
    final travel = w + cloudWidth * 2.2;
    final cx =
        (cloud.x * travel + t * cloud.speed * w) % travel - cloudWidth * 1.1;
    final cy = cloud.y * h;
    if (cx < -cloudWidth * 1.2 || cx > w + cloudWidth * 1.2) return;

    // Depth tint: far clouds blend toward the sky, near clouds stay crisp.
    final tint = switch (cloud.layer) {
      0 => Color.lerp(atm.cloudLight, atm.skyColors[2], 0.30)!,
      1 => atm.cloudLight,
      _ => Color.lerp(atm.cloudLight, AppColors.white, 0.18)!,
    };
    final shade = switch (cloud.layer) {
      0 => Color.lerp(atm.cloudShade, atm.skyColors[1], 0.28)!,
      1 => atm.cloudShade,
      _ => atm.cloudShade,
    };
    final deep = switch (cloud.layer) {
      0 => Color.lerp(atm.cloudDeep, atm.skyColors[0], 0.22)!,
      _ => atm.cloudDeep,
    };
    final opacity = cloud.opacity;

    final paint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.55),
        radius: 1.05,
        colors: [
          tint.withValues(alpha: opacity),
          tint.withValues(alpha: opacity * 0.98),
          shade.withValues(alpha: opacity * 0.94),
          deep.withValues(alpha: opacity * 0.80),
        ],
        stops: const [0.0, 0.38, 0.74, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1));

    final rand = _Rand(cloud.seed + 7);
    canvas.save();
    canvas.translate(cx, cy);
    for (final puff in _puffs) {
      final jitterX = (rand.next() - 0.5) * 0.03;
      final jitterY = (rand.next() - 0.5) * 0.02;
      final scale = cloudWidth * puff[2];
      canvas.save();
      canvas.translate(
        (puff[0] + jitterX) * cloudWidth,
        (puff[1] + jitterY) * cloudWidth,
      );
      canvas.scale(scale);
      canvas.drawCircle(Offset.zero, 1, paint);
      canvas.restore();
    }
    // Soft flat base that grounds the cloud.
    final basePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          deep.withValues(alpha: opacity * 0.55),
          deep.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1));
    canvas.save();
    canvas.translate(0, cloudWidth * 0.13);
    canvas.scale(cloudWidth * 0.46, cloudWidth * 0.085);
    canvas.drawCircle(Offset.zero, 1, basePaint);
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CloudsPainter oldDelegate) =>
      !identical(oldDelegate.target, target);
}

// ---------------------------------------------------------------------------
// Weather effects: fog, rain, snow, lightning, bottom fade
// ---------------------------------------------------------------------------

class _WeatherFxPainter extends CustomPainter {
  _WeatherFxPainter(
    this.read,
    this.readSeconds,
    this.target, {
    required Listenable repaint,
    required this.animate,
    required this.bottomFade,
    required this.fadeColor,
  }) : super(repaint: repaint);

  final Atmosphere Function() read;
  final double Function() readSeconds;
  final Atmosphere target;
  final bool animate;
  final double bottomFade;
  final Color fadeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final atm = read();
    final t = readSeconds();
    // Static frame for reduced motion: freeze particles at a pleasant moment.
    final time = animate ? t : 11.0;

    if (atm.fogIntensity > 0.01) _paintFog(canvas, size, atm, time);
    if (atm.rainIntensity > 0.01) _paintRain(canvas, size, atm, time);
    if (atm.snowIntensity > 0.01) _paintSnow(canvas, size, atm, time);
    if (atm.lightning > 0.01 && animate) {
      _paintLightning(canvas, size, atm, time);
    }
    if (bottomFade > 0.001) _paintBottomFade(canvas, size);
  }

  void _paintFog(Canvas canvas, Size size, Atmosphere atm, double t) {
    final w = size.width;
    final h = size.height;
    final strength = atm.fogIntensity;
    final bands = 5;
    final rand = _Rand(31337);
    for (var i = 0; i < bands; i++) {
      final baseX = rand.next();
      final speed = rand.range(0.006, 0.014) * (i.isEven ? 1 : 1);
      final y = (0.30 + i * 0.135 + rand.range(-0.03, 0.03)) * h;
      final rx = w * rand.range(0.62, 0.95);
      final ry = h * rand.range(0.085, 0.14);
      final travel = 1 + 1.0;
      final cx = ((baseX + t * speed) % travel - 0.5) * w;
      final alpha = 0.34 * strength * (0.65 + 0.35 * math.sin(t * 0.25 + i));
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            atm.fogColor.withValues(alpha: alpha),
            atm.fogColor.withValues(alpha: alpha * 0.55),
            atm.fogColor.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1));
      canvas.save();
      canvas.translate(cx, y);
      canvas.scale(rx, ry);
      canvas.drawCircle(Offset.zero, 1, paint);
      canvas.restore();
    }
    // A gentle floor of fog.
    final floor = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          atm.fogColor.withValues(alpha: 0.0),
          atm.fogColor.withValues(alpha: 0.30 * strength),
        ],
      ).createShader(Rect.fromLTWH(0, h * 0.62, w, h * 0.38));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.62, w, h * 0.38), floor);
  }

  void _paintRain(Canvas canvas, Size size, Atmosphere atm, double t) {
    final w = size.width;
    final h = size.height;
    final intensity = atm.rainIntensity;
    final scale = w / 390;
    final rand = _Rand(2718281);
    final count = (14 + intensity * 122).round();
    final paint = Paint()..strokeCap = StrokeCap.round;
    final slant = 0.16 + intensity * 0.05;

    for (var i = 0; i < count; i++) {
      final x0 = rand.range(-0.05, 1.08);
      final phase = rand.next();
      final depth = rand.next();
      final fallDuration = 0.50 + (1 - depth) * 0.55;
      final progress = (phase + t / fallDuration) % 1.0;
      final y = progress * h * 1.22 - h * 0.14;
      final x = (x0 * w - slant * (y + h * 0.14));
      final wrappedX = x % (w * 1.25) + w * 0.12;
      final length = (5.5 + depth * 15) * scale * (0.7 + intensity * 0.5);
      final alpha = ((0.10 + depth * 0.34) * (0.42 + 0.58 * intensity)).clamp(
        0.0,
        0.75,
      );
      paint
        ..color = atm.rainColor.withValues(alpha: alpha)
        ..strokeWidth = (0.65 + depth * 0.95) * scale;
      canvas.drawLine(
        Offset(wrappedX, y),
        Offset(wrappedX - slant * length, y + length),
        paint,
      );
    }

    if (intensity > 0.62) {
      // Fine diagonal sheets for dense rain.
      final sheetPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            atm.rainColor.withValues(alpha: 0.0),
            atm.rainColor.withValues(alpha: 0.06 * intensity),
            atm.rainColor.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size);
      for (var i = 0; i < 4; i++) {
        final offset = ((i * 0.31 + t * 0.05) % 1.0) * w * 1.4 - w * 0.3;
        final path = Path()
          ..moveTo(offset, -h * 0.05)
          ..lineTo(offset + w * 0.09, -h * 0.05)
          ..lineTo(offset + w * 0.09 - h * 0.28, h * 1.05)
          ..lineTo(offset - h * 0.28, h * 1.05)
          ..close();
        canvas.drawPath(path, sheetPaint);
      }
    }
  }

  void _paintSnow(Canvas canvas, Size size, Atmosphere atm, double t) {
    final w = size.width;
    final h = size.height;
    final intensity = atm.snowIntensity;
    final scale = w / 390;
    final rand = _Rand(1618033);
    final count = (16 + intensity * 78).round();
    final core = Paint();
    final glow = Paint();
    for (var i = 0; i < count; i++) {
      final x0 = rand.next();
      final phase = rand.next();
      final depth = rand.next();
      final swayPhase = rand.next() * math.pi * 2;
      final swaySpeed = 0.5 + depth * 0.9;
      final swayAmp = (0.012 + depth * 0.022) * w;
      final fallSpeed = 0.032 + depth * 0.042; // screen heights per second
      final progress = (phase + t * fallSpeed) % 1.15;
      final y = progress * h * 1.1 - h * 0.08;
      final drift = t * 0.008 * w;
      final x =
          ((x0 * w + math.sin(t * swaySpeed + swayPhase) * swayAmp + drift) %
              (w * 1.1)) -
          w * 0.05;
      final radius = (1.1 + depth * 2.6) * scale * (0.75 + 0.35 * intensity);
      final alpha = (0.35 + depth * 0.5) * (0.55 + 0.45 * intensity);
      final center = Offset(x, y);
      if (depth > 0.45) {
        final glowRadius = radius * 3.0;
        glow.shader = RadialGradient(
          colors: [
            atm.snowColor.withValues(alpha: alpha * 0.35),
            atm.snowColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: glowRadius));
        canvas.drawCircle(center, glowRadius, glow);
      }
      core.color = atm.snowColor.withValues(alpha: alpha.clamp(0.0, 0.95));
      canvas.drawCircle(center, radius, core);
    }
  }

  void _paintLightning(Canvas canvas, Size size, Atmosphere atm, double t) {
    // A calm rhythm: double flash roughly every eight seconds.
    const cycle = 8.5;
    final local = t % cycle;
    double envelope(double start, double end) {
      if (local < start || local > end) return 0;
      final p = (local - start) / (end - start);
      return math.sin(p * math.pi);
    }

    final flash = math.max(
      envelope(0.2, 0.29),
      math.max(envelope(0.38, 0.44) * 0.72, envelope(0.9, 0.98) * 0.5),
    );
    if (flash <= 0.01) return;
    final strength = flash * 0.22 * atm.lightning;
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFEAF1FF).withValues(alpha: strength),
          const Color(0xFFC6D8FF).withValues(alpha: strength * 0.55),
          const Color(0xFFC6D8FF).withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, paint);
  }

  void _paintBottomFade(Canvas canvas, Size size) {
    final fadeHeight = size.height * bottomFade.clamp(0.0, 1.0);
    if (fadeHeight <= 0) return;
    final rect = Rect.fromLTWH(
      0,
      size.height - fadeHeight,
      size.width,
      fadeHeight,
    );
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          fadeColor.withValues(alpha: 0.0),
          fadeColor.withValues(alpha: 0.92),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(_WeatherFxPainter oldDelegate) =>
      !identical(oldDelegate.target, target) ||
      oldDelegate.animate != animate ||
      oldDelegate.bottomFade != bottomFade ||
      oldDelegate.fadeColor != fadeColor;
}
