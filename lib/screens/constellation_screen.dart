import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import '../widgets/starry_night_background.dart';
import '../widgets/glass_card.dart';

class StarNode {
  final int id;
  final Offset position; // Relative coordinates 0.0 to 1.0
  bool isConnected = false;

  StarNode({required this.id, required this.position});
}

class ConstellationLink {
  final int fromId;
  final int toId;
  bool isActivated = false;

  ConstellationLink({required this.fromId, required this.toId});

  bool matches(int a, int b) {
    return (fromId == a && toId == b) || (fromId == b && toId == a);
  }
}

class ConstellationData {
  final String name;
  final String chineseName;
  final List<StarNode> stars;
  final List<ConstellationLink> links;

  ConstellationData({
    required this.name,
    required this.chineseName,
    required this.stars,
    required this.links,
  });
}

class ConstellationScreen extends StatefulWidget {
  const ConstellationScreen({super.key});

  @override
  State<ConstellationScreen> createState() => _ConstellationScreenState();
}

class _ConstellationScreenState extends State<ConstellationScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final List<ConstellationData> _constellations = [];
  int _currentConstellationIndex = 0;
  
  // Dragging state
  int? _activeStartStarId;
  Offset? _dragCurrentPosition;
  
  // Completion animation
  bool _isCompleted = false;
  double _shootingStarProgress = 0.0;
  
  // Harmonic Audio chime scale playback rates for pentatonic scale (Do-Re-Mi-Sol-La)
  final List<double> _pentatonicRates = [0.8, 0.95, 1.1, 1.25, 1.4];

  @override
  void initState() {
    super.initState();
    _initConstellations();
  }

  void _initConstellations() {
    // 1. Ursa Major (北斗七星)
    _constellations.add(ConstellationData(
      name: 'Ursa Major (Big Dipper)',
      chineseName: '大熊座 (北斗七星)',
      stars: [
        StarNode(id: 0, position: const Offset(0.25, 0.45)),
        StarNode(id: 1, position: const Offset(0.35, 0.52)),
        StarNode(id: 2, position: const Offset(0.46, 0.56)),
        StarNode(id: 3, position: const Offset(0.55, 0.52)),
        StarNode(id: 4, position: const Offset(0.56, 0.38)),
        StarNode(id: 5, position: const Offset(0.72, 0.36)),
        StarNode(id: 6, position: const Offset(0.70, 0.50)),
      ],
      links: [
        ConstellationLink(fromId: 0, toId: 1),
        ConstellationLink(fromId: 1, toId: 2),
        ConstellationLink(fromId: 2, toId: 3),
        ConstellationLink(fromId: 3, toId: 4),
        ConstellationLink(fromId: 4, toId: 5),
        ConstellationLink(fromId: 5, toId: 6),
        ConstellationLink(fromId: 6, toId: 3), // forming the bowl
      ],
    ));

    // 2. Cassiopeia (仙后座) - W Shape
    _constellations.add(ConstellationData(
      name: 'Cassiopeia',
      chineseName: '仙后座 (W星座)',
      stars: [
        StarNode(id: 0, position: const Offset(0.20, 0.38)),
        StarNode(id: 1, position: const Offset(0.35, 0.52)),
        StarNode(id: 2, position: const Offset(0.50, 0.42)),
        StarNode(id: 3, position: const Offset(0.65, 0.54)),
        StarNode(id: 4, position: const Offset(0.80, 0.40)),
      ],
      links: [
        ConstellationLink(fromId: 0, toId: 1),
        ConstellationLink(fromId: 1, toId: 2),
        ConstellationLink(fromId: 2, toId: 3),
        ConstellationLink(fromId: 3, toId: 4),
      ],
    ));

    // 3. Cygnus (天鹅座) - Northern Cross Shape
    _constellations.add(ConstellationData(
      name: 'Cygnus (Northern Cross)',
      chineseName: '天鹅座 (北十字)',
      stars: [
        StarNode(id: 0, position: const Offset(0.50, 0.28)), // Tail (Deneb)
        StarNode(id: 1, position: const Offset(0.50, 0.46)), // Center body
        StarNode(id: 2, position: const Offset(0.50, 0.68)), // Head (Albireo)
        StarNode(id: 3, position: const Offset(0.25, 0.40)), // Left wing tip
        StarNode(id: 4, position: const Offset(0.75, 0.40)), // Right wing tip
      ],
      links: [
        ConstellationLink(fromId: 0, toId: 1),
        ConstellationLink(fromId: 1, toId: 2),
        ConstellationLink(fromId: 1, toId: 3),
        ConstellationLink(fromId: 1, toId: 4),
      ],
    ));
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  void _handleDragStart(DragStartDetails details, Size canvasSize) {
    if (_isCompleted) return;

    final currentData = _constellations[_currentConstellationIndex];
    final touchPos = details.localPosition;
    
    // Find if user tapped near a star node (threshold: 30 pixels)
    for (var star in currentData.stars) {
      final starPos = Offset(star.position.dx * canvasSize.width, star.position.dy * canvasSize.height);
      final distance = (touchPos - starPos).distance;
      if (distance < 30.0) {
        HapticFeedback.lightImpact();
        setState(() {
          _activeStartStarId = star.id;
          _dragCurrentPosition = touchPos;
        });
        break;
      }
    }
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (_activeStartStarId == null) return;
    setState(() {
      _dragCurrentPosition = details.localPosition;
    });
  }

  void _handleDragEnd(DragEndDetails details, Size canvasSize) {
    if (_activeStartStarId == null) return;
    
    final currentData = _constellations[_currentConstellationIndex];
    final releasePos = _dragCurrentPosition;
    
    if (releasePos != null) {
      // Check if user released over a DIFFERENT star
      for (var star in currentData.stars) {
        if (star.id == _activeStartStarId) continue;

        final starPos = Offset(star.position.dx * canvasSize.width, star.position.dy * canvasSize.height);
        final distance = (releasePos - starPos).distance;
        
        if (distance < 30.0) {
          // Check if this connection is a valid link in our constellation
          _tryConnect(_activeStartStarId!, star.id);
          break;
        }
      }
    }

    setState(() {
      _activeStartStarId = null;
      _dragCurrentPosition = null;
    });
  }

  void _tryConnect(int fromId, int toId) {
    final currentData = _constellations[_currentConstellationIndex];
    bool linkFound = false;

    for (var link in currentData.links) {
      if (link.matches(fromId, toId)) {
        if (!link.isActivated) {
          setState(() {
            link.isActivated = true;
            // Mark connected stars
            currentData.stars.firstWhere((s) => s.id == fromId).isConnected = true;
            currentData.stars.firstWhere((s) => s.id == toId).isConnected = true;
          });
          linkFound = true;
          _playChime();
        }
        break;
      }
    }

    if (linkFound) {
      // Check if constellation is fully completed
      final bool allCompleted = currentData.links.every((link) => link.isActivated);
      if (allCompleted) {
        _triggerCompletion();
      }
    } else {
      HapticFeedback.vibrate(); // Soft reject vibration
    }
  }

  Future<void> _playChime() async {
    final currentData = _constellations[_currentConstellationIndex];
    final int activeLinkCount = currentData.links.where((l) => l.isActivated).length;
    
    // Select chime based on progress (pentatonic scale Do-Re-Mi-Sol-La)
    final int chimeIndex = (activeLinkCount - 1) % _pentatonicRates.length;
    
    HapticFeedback.mediumImpact();
    try {
      await _audioPlayer.setPlaybackRate(_pentatonicRates[chimeIndex]);
      await _audioPlayer.play(
        AssetSource('sounds/chime_transition.mp3'),
        volume: 0.25,
      );
    } catch (e) {
      debugPrint('Chime error: $e');
    }
  }

  Future<void> _triggerCompletion() async {
    setState(() {
      _isCompleted = true;
      _shootingStarProgress = 0.0;
    });

    // Play final celestial chime
    HapticFeedback.heavyImpact();
    try {
      await _audioPlayer.setPlaybackRate(1.65); // High pitch completion sound
      await _audioPlayer.play(
        AssetSource('sounds/chime_transition.mp3'),
        volume: 0.35,
      );
    } catch (e) {
      debugPrint('Completion sound error: $e');
    }

    // Shooting star animation timeline
    Timer.periodic(const Duration(milliseconds: 30), (timer) {
      if (!mounted) return;
      setState(() {
        if (_shootingStarProgress < 1.0) {
          _shootingStarProgress += 0.04;
        } else {
          timer.cancel();
          // Wait 1.5 seconds and load next constellation
          Future.delayed(const Duration(milliseconds: 1500), () {
            if (mounted) {
              _loadNextConstellation();
            }
          });
        }
      });
    });
  }

  void _loadNextConstellation() {
    setState(() {
      // Reset current constellation activations
      final currentData = _constellations[_currentConstellationIndex];
      for (var star in currentData.stars) {
        star.isConnected = false;
      }
      for (var link in currentData.links) {
        link.isActivated = false;
      }

      // Increment constellation index
      _currentConstellationIndex = (_currentConstellationIndex + 1) % _constellations.length;
      _isCompleted = false;
      _shootingStarProgress = 0.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final currentData = _constellations[_currentConstellationIndex];

    return Scaffold(
      body: StarryNightBackground(
        animateClouds: true,
        child: SafeArea(
          child: Stack(
            children: [
              // Title and back button HUD
              Positioned(
                top: 10,
                left: 16,
                right: 16,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white70),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Column(
                      children: [
                        Text(
                          currentData.chineseName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(
                                color: Color(0xFF67E8F9),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          currentData.name,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.4),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 48), // Spacer
                  ],
                ),
              ),

              // Interactive Connect Layer
              GestureDetector(
                onPanStart: (details) => _handleDragStart(details, size),
                onPanUpdate: _handleDragUpdate,
                onPanEnd: (details) => _handleDragEnd(details, size),
                child: CustomPaint(
                  painter: ConstellationPainter(
                    stars: currentData.stars,
                    links: currentData.links,
                    activeStartStarId: _activeStartStarId,
                    dragCurrentPosition: _dragCurrentPosition,
                    isCompleted: _isCompleted,
                    shootingStarProgress: _shootingStarProgress,
                  ),
                  size: Size.infinite,
                ),
              ),

              // Help overlay (fades after first connection)
              if (currentData.links.every((l) => !l.isActivated))
                Positioned(
                  bottom: 120,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.gesture_rounded,
                          color: const Color(0xFFC084FC).withOpacity(0.4),
                          size: 32,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Drag between stars softly to connect',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.3),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '在星星之间滑动连线，弹奏和谐和弦',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.25),
                            fontSize: 11,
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
    );
  }
}

class ConstellationPainter extends CustomPainter {
  final List<StarNode> stars;
  final List<ConstellationLink> links;
  final int? activeStartStarId;
  final Offset? dragCurrentPosition;
  final bool isCompleted;
  final double shootingStarProgress;

  ConstellationPainter({
    required this.stars,
    required this.links,
    required this.activeStartStarId,
    required this.dragCurrentPosition,
    required this.isCompleted,
    required this.shootingStarProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw connections (links)
    for (var link in links) {
      final starFrom = stars.firstWhere((s) => s.id == link.fromId);
      final starTo = stars.firstWhere((s) => s.id == link.toId);

      final pFrom = Offset(starFrom.position.dx * size.width, starFrom.position.dy * size.height);
      final pTo = Offset(starTo.position.dx * size.width, starTo.position.dy * size.height);

      if (link.isActivated) {
        // Draw glowing activated link
        final Paint glowPaint = Paint()
          ..color = const Color(0xFF67E8F9).withOpacity(isCompleted ? 0.4 : 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.0
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0);
        canvas.drawLine(pFrom, pTo, glowPaint);

        final Paint solidPaint = Paint()
          ..color = const Color(0xFFE0E7FF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
        canvas.drawLine(pFrom, pTo, solidPaint);
      } else {
        // Draw faint guide link line
        final Paint guidePaint = Paint()
          ..color = Colors.white.withOpacity(0.04)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0;
        canvas.drawLine(pFrom, pTo, guidePaint);
      }
    }

    // 2. Draw user current dragging line
    if (activeStartStarId != null && dragCurrentPosition != null) {
      final startStar = stars.firstWhere((s) => s.id == activeStartStarId);
      final pStart = Offset(startStar.position.dx * size.width, startStar.position.dy * size.height);

      final Paint dragPaint = Paint()
        ..color = const Color(0xFFC084FC).withOpacity(0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(pStart, dragCurrentPosition!, dragPaint);
    }

    // 3. Draw Stars
    for (var star in stars) {
      final starPos = Offset(star.position.dx * size.width, star.position.dy * size.height);

      // Star Glow
      if (star.isConnected || isCompleted) {
        final Paint glowPaint = Paint()
          ..color = const Color(0xFFC084FC).withOpacity(0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);
        canvas.drawCircle(starPos, 8.0, glowPaint);
      }

      // Star core
      final Paint starPaint = Paint()
        ..color = (star.isConnected || isCompleted) ? Colors.white : Colors.white60
        ..style = PaintingStyle.fill;
      canvas.drawCircle(starPos, star.isConnected ? 4.5 : 3.0, starPaint);
    }

    // 4. Draw Shooting Star animation on completion
    if (isCompleted && shootingStarProgress > 0) {
      final double y = size.height * 0.3;
      final double width = size.width;
      
      final Offset start = Offset(-width * 0.3 + (width * 1.5) * shootingStarProgress, y + (width * 0.4) * shootingStarProgress);
      final Offset end = start - const Offset(120.0, -40.0); // tail length

      final Paint shootPaint = Paint()
        ..shader = LinearGradient(
          colors: [const Color(0xFF67E8F9).withOpacity(0.0), const Color(0xFFFFFBEB).withOpacity(0.9)],
        ).createShader(Rect.fromPoints(start, end))
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(end, start, shootPaint);
    }
  }

  @override
  bool shouldRepaint(covariant ConstellationPainter oldDelegate) {
    return oldDelegate.activeStartStarId != activeStartStarId ||
        oldDelegate.dragCurrentPosition != dragCurrentPosition ||
        oldDelegate.isCompleted != isCompleted ||
        oldDelegate.shootingStarProgress != shootingStarProgress ||
        oldDelegate.stars != stars ||
        oldDelegate.links != links;
  }
}
