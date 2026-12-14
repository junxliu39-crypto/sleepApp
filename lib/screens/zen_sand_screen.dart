import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import '../widgets/starry_night_background.dart';


class SandStroke {
  final List<Offset> points = [];
  final DateTime startTime = DateTime.now();
  
  SandStroke(Offset startPoint) {
    points.add(startPoint);
  }
}

class ZenSandScreen extends StatefulWidget {
  const ZenSandScreen({super.key});

  @override
  State<ZenSandScreen> createState() => _ZenSandScreenState();
}

class _ZenSandScreenState extends State<ZenSandScreen> with SingleTickerProviderStateMixin {
  final List<SandStroke> _strokes = [];
  late AnimationController _animationController;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isDrawing = false;
  bool _soundEnabled = true;

  @override
  void initState() {
    super.initState();
    // Continuous ticker to update fade states and redraw at 60 FPS
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..addListener(() {
        _updateStrokes();
      });
    _animationController.repeat();

    // Prepare audio loops for sand raking
    _initAudio();
  }

  Future<void> _initAudio() async {
    try {
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      // Soft brush/sand scratching sound
      await _audioPlayer.setSource(AssetSource('sounds/chime_transition.mp3'));
      await _audioPlayer.setPlaybackRate(0.3); // Slowed down dragging sound
      await _audioPlayer.setVolume(0.0);
    } catch (e) {
      debugPrint('Error initializing sand sound: $e');
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _updateStrokes() {
    if (!mounted) return;
    
    final now = DateTime.now();
    setState(() {
      // Remove strokes older than 8 seconds
      _strokes.removeWhere((stroke) => now.difference(stroke.startTime).inMilliseconds > 8000);
    });
  }

  void _handlePanStart(DragStartDetails details) {
    HapticFeedback.lightImpact();
    setState(() {
      _isDrawing = true;
      _strokes.add(SandStroke(details.localPosition));
    });
    _playSandSound();
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    if (_strokes.isEmpty) return;
    
    setState(() {
      // Add point if it's far enough from the last point to avoid duplicates
      final currentStroke = _strokes.last;
      if (currentStroke.points.isEmpty) {
        currentStroke.points.add(details.localPosition);
      } else {
        final lastPoint = currentStroke.points.last;
        final distance = (details.localPosition - lastPoint).distance;
        if (distance > 4.0) {
          currentStroke.points.add(details.localPosition);
          // Very subtle periodic haptic vibration as user drags
          if (currentStroke.points.length % 5 == 0) {
            HapticFeedback.selectionClick();
          }
        }
      }
    });
  }

  void _handlePanEnd(DragEndDetails details) {
    setState(() {
      _isDrawing = false;
    });
    _stopSandSound();
  }

  void _playSandSound() {
    if (!_soundEnabled) return;
    try {
      _audioPlayer.setVolume(0.15);
      _audioPlayer.resume();
    } catch (e) {
      debugPrint('Error playing sand sound: $e');
    }
  }

  void _stopSandSound() {
    try {
      _audioPlayer.setVolume(0.0);
      _audioPlayer.pause();
    } catch (e) {
      debugPrint('Error pausing sand sound: $e');
    }
  }

  void _clearCanvas() {
    HapticFeedback.mediumImpact();
    setState(() {
      _strokes.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StarryNightBackground(
        animateClouds: false, // Keep it fully static for ultimate focus
        child: SafeArea(
          child: Stack(
            children: [
              // Drawing Canvas Area
              GestureDetector(
                onPanStart: _handlePanStart,
                onPanUpdate: _handlePanUpdate,
                onPanEnd: _handlePanEnd,
                child: CustomPaint(
                  painter: GlowSandPainter(strokes: _strokes),
                  size: Size.infinite,
                ),
              ),

              // Title and Back button HUD
              Positioned(
                top: 10,
                left: 16,
                right: 16,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white70),
                      onPressed: () {
                        _stopSandSound();
                        Navigator.of(context).pop();
                      },
                    ),
                    const Column(
                      children: [
                        Text(
                          'Bioluminescent Sand',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '月夜荧光沙盘',
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: Icon(
                        _soundEnabled ? Icons.volume_up : Icons.volume_off,
                        color: Colors.white70,
                      ),
                      onPressed: () {
                        setState(() {
                          _soundEnabled = !_soundEnabled;
                          if (!_soundEnabled) {
                            _stopSandSound();
                          } else if (_isDrawing) {
                            _playSandSound();
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),

              // Instruction Overlay (Fades out when drawing starts)
              if (_strokes.isEmpty)
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.fingerprint_rounded,
                        color: const Color(0xFF67E8F9).withOpacity(0.3),
                        size: 64,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Drag your finger slowly to rake the sand',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.4),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '荧光波纹会随时间慢慢平滑流走',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.3),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

              // Clear Button HUD
              Positioned(
                bottom: 30,
                left: 0,
                right: 0,
                child: Center(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: BorderSide(color: Colors.white.withOpacity(0.12)),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      backgroundColor: Colors.black12,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    onPressed: _clearCanvas,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.refresh, color: Colors.white.withOpacity(0.6), size: 18),
                        const SizedBox(width: 8),
                        const Text('Clear Sand / 抚平沙盘'),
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
}

class GlowSandPainter extends CustomPainter {
  final List<SandStroke> strokes;

  GlowSandPainter({required this.strokes});

  @override
  void paint(Canvas canvas, Size size) {
    final now = DateTime.now();

    for (var stroke in strokes) {
      if (stroke.points.length < 2) continue;

      // Calculate stroke age to fade opacity
      final ageMs = now.difference(stroke.startTime).inMilliseconds;
      final double lifeRatio = math.max(0.0, 1.0 - (ageMs / 8000.0)); // 8 seconds lifetime
      
      // bioluminescent color shifting: goes from light cyan to deep indigo/purple before fading out
      final double colorRatio = lifeRatio;
      final Color strokeColor = Color.lerp(
        const Color(0xFF8B5CF6), // Purple
        const Color(0xFF67E8F9), // Cyan
        colorRatio,
      )!.withOpacity(lifeRatio * 0.7);

      // We draw 3 parallel lines for each point to simulate a multi-pronged rake!
      // This is an extremely premium zen garden raking detail.
      final double rakeSpacing = 8.0;

      for (int rakeIndex = -1; rakeIndex <= 1; rakeIndex++) {
        final Path strokePath = Path();
        
        for (int i = 0; i < stroke.points.length; i++) {
          final point = stroke.points[i];
          
          // Calculate normal vector to offset the parallel rake lines
          Offset offsetPoint = point;
          if (i > 0) {
            final prevPoint = stroke.points[i - 1];
            final direction = point - prevPoint;
            if (direction.distance > 0) {
              final normal = Offset(-direction.dy, direction.dx).normalize();
              offsetPoint = point + normal * (rakeIndex * rakeSpacing);
            }
          }

          if (i == 0) {
            strokePath.moveTo(offsetPoint.dx, offsetPoint.dy);
          } else {
            strokePath.lineTo(offsetPoint.dx, offsetPoint.dy);
          }
        }

        // Draw outer glow paint
        final Paint glowPaint = Paint()
          ..color = strokeColor.withOpacity(lifeRatio * 0.15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10.0);
        canvas.drawPath(strokePath, glowPaint);

        // Draw inner sharp paint
        final Paint corePaint = Paint()
          ..color = strokeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        canvas.drawPath(strokePath, corePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant GlowSandPainter oldDelegate) => true; // Always repaint to update fades
}

extension OffsetExtension on Offset {
  Offset normalize() {
    final double length = distance;
    if (length == 0) return Offset.zero;
    return Offset(dx / length, dy / length);
  }
}
