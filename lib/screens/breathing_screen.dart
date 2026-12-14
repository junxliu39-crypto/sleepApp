import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:audioplayers/audioplayers.dart';
import '../providers/sleep_provider.dart';
import '../widgets/starry_night_background.dart';
import '../widgets/glass_card.dart';

class BreathingStep {
  final String label; // "Inhale", "Hold", "Exhale"
  final int durationSeconds;
  final double startScale;
  final double endScale;
  final Color glowColor;

  BreathingStep({
    required this.label,
    required this.durationSeconds,
    required this.startScale,
    required this.endScale,
    required this.glowColor,
  });
}

class BreathingPattern {
  final String name;
  final String chineseName;
  final String description;
  final List<BreathingStep> steps;

  BreathingPattern({
    required this.name,
    required this.chineseName,
    required this.description,
    required this.steps,
  });
}

class BreathingScreen extends StatefulWidget {
  const BreathingScreen({super.key});

  @override
  State<BreathingScreen> createState() => _BreathingScreenState();
}

class _BreathingScreenState extends State<BreathingScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late List<BreathingPattern> _patterns;
  int _selectedPatternIndex = 0;
  
  bool _isPlaying = false;
  int _currentStepIndex = 0;
  int _secondsRemaining = 0;
  Timer? _timer;
  
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    
    // Initialize standard sleep-inducing breathing patterns
    _patterns = [
      BreathingPattern(
        name: '4-7-8 Sleep Method',
        chineseName: '4-7-8 助眠呼吸法',
        description: 'Designed by Dr. Andrew Weil to act as a natural tranquilizer for the nervous system.',
        steps: [
          BreathingStep(label: 'Inhale', durationSeconds: 4, startScale: 0.3, endScale: 1.0, glowColor: const Color(0xFF67E8F9)), // Cyan
          BreathingStep(label: 'Hold', durationSeconds: 7, startScale: 1.0, endScale: 1.0, glowColor: const Color(0xFFC084FC)),  // Purple
          BreathingStep(label: 'Exhale', durationSeconds: 8, startScale: 1.0, endScale: 0.3, glowColor: const Color(0xFFFCD34D)), // Amber
        ],
      ),
      BreathingPattern(
        name: 'Box Breathing',
        chineseName: '箱式呼吸法',
        description: 'Used by Navy SEALs to clear the mind, relax the body, and improve concentration.',
        steps: [
          BreathingStep(label: 'Inhale', durationSeconds: 4, startScale: 0.3, endScale: 1.0, glowColor: const Color(0xFF67E8F9)),
          BreathingStep(label: 'Hold', durationSeconds: 4, startScale: 1.0, endScale: 1.0, glowColor: const Color(0xFFC084FC)),
          BreathingStep(label: 'Exhale', durationSeconds: 4, startScale: 1.0, endScale: 0.3, glowColor: const Color(0xFFFCD34D)),
          BreathingStep(label: 'Hold', durationSeconds: 4, startScale: 0.3, endScale: 0.3, glowColor: const Color(0xFF94A3B8)), // Slate grey
        ],
      ),
      BreathingPattern(
        name: 'Calm Breathing',
        chineseName: '平心静气呼吸',
        description: 'A simple, balanced breathing exercise to slow down your heart rate and ease anxiety.',
        steps: [
          BreathingStep(label: 'Inhale', durationSeconds: 4, startScale: 0.3, endScale: 1.0, glowColor: const Color(0xFF67E8F9)),
          BreathingStep(label: 'Exhale', durationSeconds: 6, startScale: 1.0, endScale: 0.3, glowColor: const Color(0xFFFCD34D)),
        ],
      ),
    ];

    // Setup animation controller
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4), // Will be updated dynamically per step
    );
    
    _scaleAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _animationController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      if (_isPlaying) {
        _stopBreathing(); // Stop breathing when app is not visible to prevent background audio alerts
      }
    }
  }

  void _startBreathing() {
    if (_isPlaying) return;
    
    setState(() {
      _isPlaying = true;
      _currentStepIndex = 0;
    });
    _runStep();
  }

  void _stopBreathing() {
    _timer?.cancel();
    _animationController.stop();
    setState(() {
      _isPlaying = false;
      _currentStepIndex = 0;
      _secondsRemaining = 0;
    });
  }

  void _runStep() {
    if (!_isPlaying) return;

    final pattern = _patterns[_selectedPatternIndex];
    final step = pattern.steps[_currentStepIndex];

    setState(() {
      _secondsRemaining = step.durationSeconds;
    });

    // Update animation duration and scale range for current step
    _animationController.duration = Duration(seconds: step.durationSeconds);
    _scaleAnimation = Tween<double>(
      begin: step.startScale,
      end: step.endScale,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    // Reset and start animation
    _animationController.reset();
    _animationController.forward();

    // Trigger haptic at step start
    HapticFeedback.mediumImpact();
    _playTransitionSound();

    // Setup countdown timer
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;

      setState(() {
        if (_secondsRemaining > 1) {
          _secondsRemaining--;
        } else {
          // Move to next step
          timer.cancel();
          _currentStepIndex = (_currentStepIndex + 1) % pattern.steps.length;
          _runStep();
        }
      });
    });
  }

  Future<void> _playTransitionSound() async {
    final provider = Provider.of<SleepProvider>(context, listen: false);
    if (provider.soundEnabled) {
      try {
        // High quality soothing chime
        await _audioPlayer.play(
          AssetSource('sounds/chime_transition.mp3'),
          volume: 0.15,
        );
      } catch (e) {
        debugPrint('Transition audio error: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SleepProvider>(context);
    final pattern = _patterns[_selectedPatternIndex];
    final currentStep = _isPlaying ? pattern.steps[_currentStepIndex] : null;

    return Scaffold(
      body: StarryNightBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white70),
                      onPressed: () {
                        _stopBreathing();
                        Navigator.of(context).pop();
                      },
                    ),
                    const Text(
                      'Breathing Guide',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        provider.soundEnabled ? Icons.volume_up : Icons.volume_off,
                        color: Colors.white70,
                      ),
                      onPressed: () => provider.setSoundEnabled(!provider.soundEnabled),
                    ),
                  ],
                ),
              ),

              // Pattern selector (disabled when playing)
              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 20),
                        if (!_isPlaying) ...[
                          const Text(
                            'Choose Exercise',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Dropdown / horizontal list of patterns
                          SizedBox(
                            height: 110,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: _patterns.length,
                              itemBuilder: (context, index) {
                                final isSelected = index == _selectedPatternIndex;
                                final pat = _patterns[index];
                                return GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _selectedPatternIndex = index;
                                    });
                                  },
                                  child: Container(
                                    width: 200,
                                    margin: const EdgeInsets.only(right: 12),
                                    child: GlassCard(
                                      padding: const EdgeInsets.all(12),
                                      borderColor: isSelected
                                          ? const Color(0xFF8B5CF6)
                                          : Colors.white.withOpacity(0.08),
                                      color: isSelected
                                          ? const Color(0xFF8B5CF6).withOpacity(0.15)
                                          : null,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            pat.chineseName,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            pat.name,
                                            style: TextStyle(
                                              color: Colors.white.withOpacity(0.6),
                                              fontSize: 11,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            _getPatternTimingString(pat),
                                            style: const TextStyle(
                                              color: Color(0xFFC084FC),
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Description Card
                          GlassCard(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              pattern.description,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 14,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ] else ...[
                          // When playing, center the breathing guide
                          const SizedBox(height: 40),
                          Center(
                            child: Text(
                              pattern.chineseName,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.5),
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 50),

                        // Visual Breathing Circle
                        Center(
                          child: AnimatedBuilder(
                            animation: _scaleAnimation,
                            builder: (context, child) {
                              final double currentScale = _isPlaying ? _scaleAnimation.value : 0.4;
                              final Color glowColor = currentStep?.glowColor ?? const Color(0xFF8B5CF6);

                              return Container(
                                width: 280,
                                height: 280,
                                alignment: Alignment.center,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Soft breathing glow background
                                    Container(
                                      width: 250 * currentScale,
                                      height: 250 * currentScale,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: glowColor.withOpacity(0.04),
                                        boxShadow: [
                                          BoxShadow(
                                            color: glowColor.withOpacity(_isPlaying ? 0.35 : 0.15),
                                            blurRadius: _isPlaying ? 45 * currentScale : 20,
                                            spreadRadius: _isPlaying ? 15 * currentScale : 5,
                                          ),
                                        ],
                                      ),
                                    ),
                                    // Outer ring
                                    Container(
                                      width: 260 * currentScale,
                                      height: 260 * currentScale,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: glowColor.withOpacity(0.25),
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                    // Inner soft gradient circle
                                    Container(
                                      width: 220 * currentScale,
                                      height: 220 * currentScale,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: RadialGradient(
                                          colors: [
                                            glowColor.withOpacity(0.4),
                                            glowColor.withOpacity(0.0),
                                          ],
                                          stops: const [0.6, 1.0],
                                        ),
                                      ),
                                      child: child,
                                    ),

                                    // Centered numbers / labels
                                    Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          _isPlaying ? _getStepChineseLabel(currentStep!.label) : 'Ready',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 28,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 1.5,
                                            shadows: [
                                              Shadow(
                                                color: Colors.black45,
                                                blurRadius: 10,
                                                offset: Offset(0, 4),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (_isPlaying) ...[
                                          const SizedBox(height: 8),
                                          Text(
                                            '$_secondsRemaining',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 54,
                                              fontWeight: FontWeight.w200,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Play / Stop control bar
              Padding(
                padding: const EdgeInsets.all(32.0),
                child: Center(
                  child: GestureDetector(
                    onTap: _isPlaying ? _stopBreathing : _startBreathing,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                      decoration: BoxDecoration(
                        gradient: _isPlaying
                            ? LinearGradient(
                                colors: [Colors.white.withOpacity(0.1), Colors.white.withOpacity(0.05)],
                              )
                            : const LinearGradient(
                                colors: [Color(0xFF8B5CF6), Color(0xFF3B82F6)],
                              ),
                        borderRadius: BorderRadius.circular(30),
                        border: _isPlaying
                            ? Border.all(color: Colors.white24, width: 1.0)
                            : null,
                        boxShadow: _isPlaying
                            ? null
                            : [
                                BoxShadow(
                                  color: const Color(0xFF8B5CF6).withOpacity(0.3),
                                  blurRadius: 15,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _isPlaying ? Icons.stop : Icons.play_arrow,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isPlaying ? 'Stop' : 'Start Session',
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
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getPatternTimingString(BreathingPattern pat) {
    return pat.steps.map((s) => '${s.durationSeconds}s').join(' - ');
  }

  String _getStepChineseLabel(String englishLabel) {
    switch (englishLabel) {
      case 'Inhale':
        return '吸气';
      case 'Hold':
        return '屏气';
      case 'Exhale':
        return '呼气';
      default:
        return englishLabel;
    }
  }
}
