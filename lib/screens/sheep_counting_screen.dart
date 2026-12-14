import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:audioplayers/audioplayers.dart';
import '../providers/sleep_provider.dart';
import '../models/sleep_record.dart';
import '../widgets/starry_night_background.dart';
import '../widgets/sheep_painter.dart';
import '../widgets/glass_card.dart';

class ActiveSheep {
  final String id;
  double progress; // 0.0 to 1.0 (Right to Left)
  final double speed;
  final double scale;
  bool hasTriggeredJumpSound;

  ActiveSheep({
    required this.id,
    this.progress = 0.0,
    required this.speed,
    required this.scale,
    this.hasTriggeredJumpSound = false,
  });
}

class SheepCountingScreen extends StatefulWidget {
  const SheepCountingScreen({super.key});

  @override
  State<SheepCountingScreen> createState() => _SheepCountingScreenState();
}

class _SheepCountingScreenState extends State<SheepCountingScreen>
    with SingleTickerProviderStateMixin {
  final List<ActiveSheep> _activeSheep = [];
  late AnimationController _tickerController;
  final AudioPlayer _audioPlayer = AudioPlayer();
  int _count = 0;
  bool _isAutoPlaying = false;
  Timer? _autoPlayTimer;
  DateTime _startTime = DateTime.now();

  // Ground level y-fraction (e.g. 0.65 of screen height)
  final double _groundLevelFraction = 0.65;
  final double _jumpStart = 0.35;
  final double _jumpEnd = 0.65;

  @override
  void initState() {
    super.initState();
    _startTime = DateTime.now();
    
    // Set up ticker for update loops
    _tickerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..addListener(_updatePhysics);
    _tickerController.repeat();

    // Start auto play if configured
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<SleepProvider>(context, listen: false);
      if (provider.autoPlaySheep) {
        _startAutoPlay(provider.autoPlaySpeed);
      }
    });
  }

  @override
  void dispose() {
    _tickerController.dispose();
    _autoPlayTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _updatePhysics() {
    if (!mounted) return;
    
    final provider = Provider.of<SleepProvider>(context, listen: false);
    
    setState(() {
      final double deltaTime = 0.016; // Approx 60 FPS step
      
      for (int i = _activeSheep.length - 1; i >= 0; i--) {
        final sheep = _activeSheep[i];
        sheep.progress += deltaTime * sheep.speed;

        // Trigger sound when sheep crosses the fence (around progress 0.5)
        if (sheep.progress >= 0.5 && !sheep.hasTriggeredJumpSound) {
          sheep.hasTriggeredJumpSound = true;
          _playJumpSound(provider.soundEnabled);
        }

        // Remove sheep if it exits screen left
        if (sheep.progress >= 1.0) {
          _activeSheep.removeAt(i);
        }
      }
    });
  }

  Future<void> _playJumpSound(bool soundEnabled) async {
    // Premium soft haptic feedback
    HapticFeedback.lightImpact();
    
    if (soundEnabled) {
      try {
        // Soft synth chime/bell sound
        await _audioPlayer.play(
          AssetSource('sounds/chime_jump.mp3'),
          volume: 0.2,
        );
      } catch (e) {
        debugPrint('Audio play error: $e');
      }
    }
  }

  void _spawnSheep() {
    final random = math.Random();
    final String uniqueId = DateTime.now().microsecondsSinceEpoch.toString();
    
    setState(() {
      _count++;
      _activeSheep.add(ActiveSheep(
        id: uniqueId,
        speed: 0.35 + random.nextDouble() * 0.1, // duration around 2.5-3 seconds
        scale: 0.8 + random.nextDouble() * 0.4,  // variation in sizes
      ));
    });
  }

  void _toggleAutoPlay() {
    final provider = Provider.of<SleepProvider>(context, listen: false);
    setState(() {
      _isAutoPlaying = !_isAutoPlaying;
      if (_isAutoPlaying) {
        _startAutoPlay(provider.autoPlaySpeed);
      } else {
        _autoPlayTimer?.cancel();
      }
    });
  }

  void _startAutoPlay(double intervalSeconds) {
    _autoPlayTimer?.cancel();
    _autoPlayTimer = Timer.periodic(
      Duration(milliseconds: (intervalSeconds * 1000).toInt()),
      (timer) {
        if (mounted) {
          _spawnSheep();
        }
      },
    );
  }

  void _finishSession() {
    _autoPlayTimer?.cancel();
    
    final int durationMin = DateTime.now().difference(_startTime).inMinutes;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _SleepRatingSheet(
          sheepCounted: _count,
          durationMinutes: durationMin,
          onSave: (quality, notes) {
            final provider = Provider.of<SleepProvider>(context, listen: false);
            provider.addRecord(SleepRecord(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              date: DateTime.now(),
              durationMinutes: durationMin,
              sleepQuality: quality,
              sheepCounted: _count,
              notes: notes,
            ));
            Navigator.of(context).pop(); // pop sheet
            Navigator.of(context).pop(); // go back to dashboard
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SleepProvider>(context);
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: StarryNightBackground(
        child: SafeArea(
          child: Stack(
            children: [
              // 1. Back button & settings icon
              Positioned(
                top: 10,
                left: 16,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white70),
                  onPressed: () {
                    // Ask if user wants to save
                    if (_count > 0) {
                      _finishSession();
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                ),
              ),

              // 2. Stars and Moon background is rendered. Now draw fence in background of sheep
              CustomPaint(
                painter: FencePainter(groundLevelFraction: _groundLevelFraction),
                size: Size(size.width, size.height),
              ),

              // 3. Dynamic Sheep Layer
              ..._activeSheep.map((sheep) {
                // Calculate X coordinate
                final double startX = size.width + 100;
                final double endX = -100;
                final double x = startX + (endX - startX) * sheep.progress;

                // Calculate Y coordinate (Parabolic jump over fence)
                double y = size.height * _groundLevelFraction;
                SheepState sheepState = SheepState.running;
                double jumpProg = 0.0;

                if (sheep.progress >= _jumpStart && sheep.progress <= _jumpEnd) {
                  sheepState = SheepState.jumping;
                  jumpProg = (sheep.progress - _jumpStart) / (_jumpEnd - _jumpStart);
                  
                  // Parabolic curve: sin(progress * pi)
                  final double jumpHeight = size.height * 0.15; // Jump peak height
                  y -= math.sin(jumpProg * math.pi) * jumpHeight;
                }

                return Positioned(
                  left: x - (60 * sheep.scale),
                  top: y - (50 * sheep.scale),
                  child: SizedBox(
                    width: 120 * sheep.scale,
                    height: 100 * sheep.scale,
                    child: CustomPaint(
                      painter: SheepPainter(
                        state: sheepState,
                        animationValue: _tickerController.value,
                        jumpProgress: jumpProg,
                      ),
                    ),
                  ),
                );
              }),

              // 4. Tap to count overlay
              GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  if (!_isAutoPlaying) {
                    _spawnSheep();
                  }
                },
                child: const SizedBox.expand(),
              ),

              // 5. HUD Controls (Click-through enabled via Stack layout)
              Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.only(top: 60.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Counted Sheep',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 16,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$_count',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 72,
                          fontWeight: FontWeight.w200,
                          shadows: [
                            Shadow(
                              color: Color(0xFFC084FC),
                              blurRadius: 15,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom control panel
              Positioned(
                bottom: 30,
                left: 20,
                right: 20,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!_isAutoPlaying)
                      Text(
                        'Tap anywhere to count a sheep',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.4),
                          fontSize: 14,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Sound Toggle
                        _CircleIconButton(
                          icon: provider.soundEnabled ? Icons.volume_up : Icons.volume_off,
                          onPressed: () => provider.setSoundEnabled(!provider.soundEnabled),
                        ),
                        
                        // Main Action Button (Auto Play Toggle)
                        GestureDetector(
                          onTap: _toggleAutoPlay,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)],
                              ),
                              borderRadius: BorderRadius.circular(30),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF8B5CF6).withOpacity(0.4),
                                  blurRadius: 15,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _isAutoPlaying ? Icons.pause : Icons.play_arrow,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _isAutoPlaying ? 'Pause Auto' : 'Auto Count',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Finish Button
                        _CircleIconButton(
                          icon: Icons.check,
                          color: Colors.greenAccent.withOpacity(0.2),
                          iconColor: Colors.greenAccent,
                          onPressed: _finishSession,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FencePainter extends CustomPainter {
  final double groundLevelFraction;

  FencePainter({required this.groundLevelFraction});

  @override
  void paint(Canvas canvas, Size size) {
    final double groundY = size.height * groundLevelFraction;
    final double fenceX = size.width * 0.5;
    final double fenceWidth = 90.0;
    final double fenceHeight = 55.0;

    final Paint woodPaint = Paint()
      ..color = const Color(0xFF3B2E2A) // Soft dark wood color for night time
      ..style = PaintingStyle.fill;

    final Paint lightWoodPaint = Paint()
      ..color = const Color(0xFF55443E)
      ..style = PaintingStyle.fill;

    // Draw horizontal ground line softly
    final Paint groundPaint = Paint()
      ..color = const Color(0xFF1E1E38).withOpacity(0.3)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, groundY), Offset(size.width, groundY), groundPaint);

    // Left post
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(fenceX - fenceWidth * 0.5, groundY - fenceHeight, 10, fenceHeight),
        const Radius.circular(3),
      ),
      woodPaint,
    );

    // Right post
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(fenceX + fenceWidth * 0.5 - 10, groundY - fenceHeight, 10, fenceHeight),
        const Radius.circular(3),
      ),
      woodPaint,
    );

    // Top rail
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(fenceX - fenceWidth * 0.6, groundY - fenceHeight * 0.8, fenceWidth * 1.2, 8),
        const Radius.circular(2),
      ),
      lightWoodPaint,
    );

    // Bottom rail
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(fenceX - fenceWidth * 0.6, groundY - fenceHeight * 0.4, fenceWidth * 1.2, 8),
        const Radius.circular(2),
      ),
      lightWoodPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final Color? color;
  final Color? iconColor;

  const _CircleIconButton({
    required this.icon,
    required this.onPressed,
    this.color,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(25),
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: color ?? Colors.white.withOpacity(0.08),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withOpacity(0.12),
            width: 1,
          ),
        ),
        child: Icon(
          icon,
          color: iconColor ?? Colors.white70,
          size: 24,
        ),
      ),
    );
  }
}

class _SleepRatingSheet extends StatefulWidget {
  final int sheepCounted;
  final int durationMinutes;
  final Function(int quality, String notes) onSave;

  const _SleepRatingSheet({
    required this.sheepCounted,
    required this.durationMinutes,
    required this.onSave,
  });

  @override
  State<_SleepRatingSheet> createState() => _SleepRatingSheetState();
}

class _SleepRatingSheetState extends State<_SleepRatingSheet> {
  int _selectedQuality = 4;
  final TextEditingController _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderRadius: 24,
      padding: const EdgeInsets.all(24.0),
      color: const Color(0xFF0C1033).withOpacity(0.95),
      borderColor: const Color(0xFF8B5CF6).withOpacity(0.2),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'How are you feeling?',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'You counted ${widget.sheepCounted} sheep in ${widget.durationMinutes} min',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            // Star rating
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                final int rating = index + 1;
                final bool isSelected = rating <= _selectedQuality;
                return IconButton(
                  iconSize: 40,
                  icon: Icon(
                    isSelected ? Icons.star : Icons.star_border,
                    color: isSelected ? const Color(0xFFFCD34D) : Colors.white30,
                  ),
                  onPressed: () {
                    setState(() {
                      _selectedQuality = rating;
                    });
                  },
                );
              }),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                _getQualityLabel(_selectedQuality),
                style: const TextStyle(
                  color: Color(0xFFC084FC),
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Notes input
            TextField(
              controller: _notesController,
              style: const TextStyle(color: Colors.white),
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Add a sleep note (optional)...',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                filled: true,
                fillColor: Colors.white.withOpacity(0.04),
                contentPadding: const EdgeInsets.all(16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF8B5CF6)),
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Save Button
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8B5CF6),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              onPressed: () {
                widget.onSave(_selectedQuality, _notesController.text);
              },
              child: const Text(
                'Save Session',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  String _getQualityLabel(int rating) {
    switch (rating) {
      case 1:
        return 'Very Restless';
      case 2:
        return 'Slightly Awake';
      case 3:
        return 'Peaceful';
      case 4:
        return 'Very Relaxed';
      case 5:
        return 'Deeply Sleepy';
      default:
        return '';
    }
  }
}
