import 'dart:math' as math;
import 'package:flutter/material.dart';

class StarryNightBackground extends StatefulWidget {
  final Widget? child;
  final bool animateClouds;

  const StarryNightBackground({
    super.key,
    this.child,
    this.animateClouds = true,
  });

  @override
  State<StarryNightBackground> createState() => _StarryNightBackgroundState();
}

class _StarryNightBackgroundState extends State<StarryNightBackground>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _controller;
  final List<Star> _stars = [];
  final List<Cloud> _clouds = [];
  final math.Random _random = math.Random(42); // Seeded random for consistent layout

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    // Generate stars
    for (int i = 0; i < 80; i++) {
      _stars.add(Star(
        x: _random.nextDouble(),
        y: _random.nextDouble() * 0.7, // Top 70% of screen
        size: _random.nextDouble() * 2.0 + 0.5,
        twinkleSpeed: _random.nextDouble() * 2 + 1,
        phase: _random.nextDouble() * math.pi * 2,
      ));
    }

    // Generate clouds
    for (int i = 0; i < 3; i++) {
      _clouds.add(Cloud(
        y: 0.15 + i * 0.15,
        scale: 0.6 + _random.nextDouble() * 0.5,
        speed: 0.02 + _random.nextDouble() * 0.03,
        initialOffset: _random.nextDouble(),
        opacity: 0.04 + _random.nextDouble() * 0.06,
      ));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _controller.stop(); // Stop ticker to save power when app is not visible
    } else if (state == AppLifecycleState.resumed) {
      if (mounted) {
        _controller.repeat(); // Resume ticker when app comes back to foreground
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: StarryNightPainter(
            stars: _stars,
            clouds: _clouds,
            animationValue: _controller.value,
            animateClouds: widget.animateClouds,
          ),
          child: widget.child,
        );
      },
    );
  }
}

class Star {
  final double x; // 0.0 to 1.0 (relative width)
  final double y; // 0.0 to 1.0 (relative height)
  final double size;
  final double twinkleSpeed;
  final double phase;

  Star({
    required this.x,
    required this.y,
    required this.size,
    required this.twinkleSpeed,
    required this.phase,
  });
}

class Cloud {
  final double y; // relative height
  final double scale;
  final double speed;
  final double initialOffset;
  final double opacity;

  Cloud({
    required this.y,
    required this.scale,
    required this.speed,
    required this.initialOffset,
    required this.opacity,
  });
}

class StarryNightPainter extends CustomPainter {
  final List<Star> stars;
  final List<Cloud> clouds;
  final double animationValue;
  final bool animateClouds;

  StarryNightPainter({
    required this.stars,
    required this.clouds,
    required this.animationValue,
    required this.animateClouds,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw Background Gradient
    final Rect rect = Offset.zero & size;
    const Gradient gradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFF03050F), // Deep black-blue
        Color(0xFF0C1033), // Midnight blue
        Color(0xFF1B1842), // Deep purple-blue
      ],
      stops: [0.0, 0.5, 1.0],
    );
    final Paint bgPaint = Paint()..shader = gradient.createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // 2. Draw Stars
    for (var star in stars) {
      final double starX = star.x * size.width;
      final double starY = star.y * size.height;

      // Calculate twinkle opacity
      final double twinkle = math.sin(animationValue * math.pi * 2 * star.twinkleSpeed + star.phase);
      final double opacity = 0.3 + (twinkle + 1.0) / 2.0 * 0.7; // Range 0.3 to 1.0

      final Paint starPaint = Paint()
        ..color = Colors.white.withOpacity(opacity)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(Offset(starX, starY), star.size, starPaint);

      // Add a tiny glow to larger stars
      if (star.size > 1.8 && opacity > 0.7) {
        final Paint glowPaint = Paint()
          ..color = const Color(0xFFE0E7FF).withOpacity((opacity - 0.7) * 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);
        canvas.drawCircle(Offset(starX, starY), star.size * 2.5, glowPaint);
      }
    }

    // 3. Draw Moon
    final double moonX = size.width * 0.8;
    final double moonY = size.height * 0.15;
    final double moonRadius = size.width * 0.08;

    // Moon Glow
    final Paint glowPaint = Paint()
      ..color = const Color(0xFFFDE047).withOpacity(0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 25.0);
    canvas.drawCircle(Offset(moonX, moonY), moonRadius * 2.5, glowPaint);

    // Moon Body (Soft Golden crescent or full moon with soft colors)
    final Paint moonPaint = Paint()
      ..color = const Color(0xFFFFFBEB)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(moonX, moonY), moonRadius, moonPaint);

    // Crescent shadow to make it a crescent moon
    final Paint shadowPaint = Paint()
      ..color = const Color(0xFF070B1F) // Same as top background
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(moonX - moonRadius * 0.5, moonY - moonRadius * 0.2), moonRadius * 0.95, shadowPaint);

    // 4. Draw Clouds
    for (var cloud in clouds) {
      // Calculate horizontal position with wrapping
      double progress = cloud.initialOffset + (animateClouds ? (animationValue * cloud.speed) : 0.0);
      progress = progress % 1.0;
      final double cloudX = progress * (size.width + 300) - 150; // Start offscreen left and end offscreen right
      final double cloudY = cloud.y * size.height;

      final Paint cloudPaint = Paint()
        ..color = const Color(0xFFE0E7FF).withOpacity(cloud.opacity)
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10.0);

      // Draw cloud shape by combining several circles
      final double scale = cloud.scale * 40;
      canvas.drawCircle(Offset(cloudX, cloudY), scale, cloudPaint);
      canvas.drawCircle(Offset(cloudX - scale * 0.6, cloudY + scale * 0.2), scale * 0.7, cloudPaint);
      canvas.drawCircle(Offset(cloudX + scale * 0.7, cloudY + scale * 0.1), scale * 0.8, cloudPaint);
      canvas.drawCircle(Offset(cloudX - scale * 1.2, cloudY + scale * 0.4), scale * 0.5, cloudPaint);
      canvas.drawCircle(Offset(cloudX + scale * 1.3, cloudY + scale * 0.3), scale * 0.6, cloudPaint);
    }
  }

  @override
  bool shouldRepaint(covariant StarryNightPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}
