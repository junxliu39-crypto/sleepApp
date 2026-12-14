import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../widgets/starry_night_background.dart';
import '../widgets/glass_card.dart';

class SoundItem {
  final String id;
  final String name;
  final String chineseName;
  final IconData icon;
  final String url;
  bool isPlaying;
  double volume;
  AudioPlayer? player;

  SoundItem({
    required this.id,
    required this.name,
    required this.chineseName,
    required this.icon,
    required this.url,
    this.isPlaying = false,
    this.volume = 0.5,
  });
}

class WhiteNoiseScreen extends StatefulWidget {
  const WhiteNoiseScreen({super.key});

  @override
  State<WhiteNoiseScreen> createState() => _WhiteNoiseScreenState();
}

class _WhiteNoiseScreenState extends State<WhiteNoiseScreen> {
  final List<SoundItem> _sounds = [
    SoundItem(
      id: 'rain',
      name: 'Rainfall',
      chineseName: '淅淅沥沥雨声',
      icon: Icons.thunderstorm_outlined,
      url: 'sounds/rain.mp3', // Gentle rain
    ),
    SoundItem(
      id: 'ocean',
      name: 'Ocean Waves',
      chineseName: '潮起潮落海浪',
      icon: Icons.waves,
      url: 'sounds/ocean.mp3', // Waves
    ),
    SoundItem(
      id: 'wind',
      name: 'Forest Wind',
      chineseName: '林间微风徐徐',
      icon: Icons.air,
      url: 'sounds/wind.mp3', // Wind
    ),
    SoundItem(
      id: 'fire',
      name: 'Campfire',
      chineseName: '温暖篝火木炭',
      icon: Icons.local_fire_department_outlined,
      url: 'sounds/fireplace.mp3', // Crackling fire
    ),
  ];

  Timer? _sleepTimer;
  int _secondsRemaining = 0;
  bool _timerActive = false;

  final List<int> _timerPresets = [10, 20, 30, 60]; // in minutes


  @override
  void initState() {
    super.initState();
    // Initialize audio players
    for (var sound in _sounds) {
      sound.player = AudioPlayer();
      sound.player!.setReleaseMode(ReleaseMode.loop);
    }
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    for (var sound in _sounds) {
      sound.player?.dispose();
    }
    super.dispose();
  }

  Future<void> _toggleSound(SoundItem sound) async {
    if (sound.player == null) return;

    setState(() {
      sound.isPlaying = !sound.isPlaying;
    });

    try {
      if (sound.isPlaying) {
        await sound.player!.setVolume(sound.volume);
        await sound.player!.play(AssetSource(sound.url));
      } else {
        await sound.player!.pause();
      }
    } catch (e) {
      debugPrint('Error playing white noise ${sound.name}: $e');
      setState(() {
        sound.isPlaying = false;
      });
    }
  }

  void _updateVolume(SoundItem sound, double volume) {
    setState(() {
      sound.volume = volume;
    });
    if (sound.isPlaying && sound.player != null) {
      sound.player!.setVolume(volume);
    }
  }

  void _setSleepTimer(int minutes, int presetIndex) {
    _sleepTimer?.cancel();
    setState(() {
      _secondsRemaining = minutes * 60;
      _timerActive = true;
    });

    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;

      setState(() {
        if (_secondsRemaining > 1) {
          _secondsRemaining--;
        } else {
          // Timer finished
          timer.cancel();
          _secondsRemaining = 0;
          _timerActive = false;
          _fadeOutAndStopAll();
        }
      });
    });
  }

  void _cancelSleepTimer() {
    _sleepTimer?.cancel();
    setState(() {
      _timerActive = false;
      _secondsRemaining = 0;
    });
  }

  void _fadeOutAndStopAll() {
    // Premium feature: Fade out volumes over 5 seconds, then stop
    const int fadeSteps = 10;
    const Duration stepDuration = Duration(milliseconds: 500);
    int currentStep = 0;

    // Store original volume values to fade down
    final Map<String, double> originalVolumes = {};
    for (var sound in _sounds) {
      if (sound.isPlaying) {
        originalVolumes[sound.id] = sound.volume;
      }
    }

    Timer.periodic(stepDuration, (timer) {
      currentStep++;
      final double ratio = 1.0 - (currentStep / fadeSteps);

      setState(() {
        for (var sound in _sounds) {
          if (sound.isPlaying && originalVolumes.containsKey(sound.id)) {
            final double nextVolume = originalVolumes[sound.id]! * ratio;
            sound.player?.setVolume(nextVolume);
          }
        }
      });

      if (currentStep >= fadeSteps) {
        timer.cancel();
        // Fully stop and restore volume slider settings
        setState(() {
          for (var sound in _sounds) {
            if (sound.isPlaying) {
              sound.isPlaying = false;
              sound.player?.stop();
              // Reset player volume back to the slider value for next play
              sound.player?.setVolume(sound.volume);
            }
          }
        });
      }
    });
  }

  String _formatTimerText() {
    final int minutes = _secondsRemaining ~/ 60;
    final int seconds = _secondsRemaining % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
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
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Text(
                      'White Noise Mixer',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 48), // Spacer
                  ],
                ),
              ),

              // Sounds List & Controls
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 10),
                      const Text(
                        'Mix Your Ambient Sounds',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Sound mixer cards
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _sounds.length,
                        itemBuilder: (context, index) {
                          final sound = _sounds[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            child: GlassCard(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              borderColor: sound.isPlaying
                                  ? const Color(0xFF8B5CF6).withOpacity(0.3)
                                  : null,
                              child: Row(
                                children: [
                                  // Icon / Toggle
                                  GestureDetector(
                                    onTap: () => _toggleSound(sound),
                                    child: Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: sound.isPlaying
                                            ? const Color(0xFF8B5CF6).withOpacity(0.2)
                                            : Colors.white.withOpacity(0.04),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: sound.isPlaying
                                              ? const Color(0xFF8B5CF6)
                                              : Colors.white.withOpacity(0.08),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Icon(
                                        sound.icon,
                                        color: sound.isPlaying ? const Color(0xFFC084FC) : Colors.white60,
                                        size: 24,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),

                                  // Name & slider
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              sound.chineseName,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            Text(
                                              sound.name,
                                              style: TextStyle(
                                                color: Colors.white.withOpacity(0.4),
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        // Volume Slider
                                        SliderTheme(
                                          data: SliderTheme.of(context).copyWith(
                                            activeTrackColor: const Color(0xFF8B5CF6),
                                            inactiveTrackColor: Colors.white12,
                                            thumbColor: const Color(0xFFC084FC),
                                            trackHeight: 3.0,
                                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
                                            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14.0),
                                          ),
                                          child: Slider(
                                            value: sound.volume,
                                            onChanged: sound.isPlaying
                                                ? (value) => _updateVolume(sound, value)
                                                : null, // Disable slider if not playing
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 20),

                      // Sleep Timer Section
                      const Text(
                        'Sleep Timer',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),

                      GlassCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_timerActive) ...[
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Timer Active',
                                        style: TextStyle(
                                          color: Colors.greenAccent,
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Sounds will fade out automatically',
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.5),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    _formatTimerText(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 32,
                                      fontWeight: FontWeight.w200,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.redAccent,
                                  side: const BorderSide(color: Colors.redAccent),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: _cancelSleepTimer,
                                child: const Text('Cancel Timer'),
                              ),
                            ] else ...[
                              Text(
                                'Select how long you want to play sounds:',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.6),
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: List.generate(_timerPresets.length, (index) {
                                  final minutes = _timerPresets[index];
                                  return Expanded(
                                    child: GestureDetector(
                                      onTap: () => _setSleepTimer(minutes, index),
                                      child: Container(
                                        margin: EdgeInsets.only(
                                          left: index == 0 ? 0 : 4,
                                          right: index == _timerPresets.length - 1 ? 0 : 4,
                                        ),
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.04),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(
                                            color: Colors.white.withOpacity(0.08),
                                          ),
                                        ),
                                        child: Text(
                                          '${minutes}m',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 40),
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
