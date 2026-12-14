import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/sleep_provider.dart';
import '../models/sleep_record.dart';
import '../widgets/glass_card.dart';
import '../widgets/starry_night_background.dart';
import '../widgets/sleep_chart_painter.dart';
import 'sheep_counting_screen.dart';
import 'white_noise_screen.dart';
import 'breathing_screen.dart';
import 'zen_sand_screen.dart';
import 'constellation_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 5 || hour >= 22) {
      return 'Time for sleep, dreamer';
    } else if (hour < 12) {
      return 'Good morning';
    } else if (hour < 18) {
      return 'Good afternoon';
    } else {
      return 'Good evening';
    }
  }

  String _getChineseGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 5 || hour >= 22) {
      return '深夜了，今晚做个好梦';
    } else if (hour < 12) {
      return '早上好，昨晚睡得好吗';
    } else if (hour < 18) {
      return '下午好，累了可以稍作休息';
    } else {
      return '晚上好，准备好入睡了吗';
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SleepProvider>(context);
    final records = provider.records;

    // Calculate metrics
    final double avgQuality = records.isEmpty
        ? 0.0
        : records.map((r) => r.sleepQuality).reduce((a, b) => a + b) / records.length;

    final double avgDuration = records.isEmpty
        ? 0.0
        : records.map((r) => r.durationMinutes).reduce((a, b) => a + b) / records.length;

    final double avgDurationHours = avgDuration / 60.0;
    final double goalProgress = provider.sleepTargetHours > 0
        ? math.min(1.0, avgDurationHours / provider.sleepTargetHours)
        : 0.0;

    return Scaffold(
      body: StarryNightBackground(
        animateClouds: true,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _getChineseGreeting(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getGreeting(),
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 12,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    // Quick stats/Avatar or simple settings icon
                    _SettingsButton(provider: provider),
                  ],
                ),
              ),

              // Main Dashboard Area
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 10),

                      // Goal progress + Quick metrics
                      Row(
                        children: [
                          // Radial Goal Ring
                          SizedBox(
                            width: 120,
                            height: 120,
                            child: CustomPaint(
                              painter: GoalRingPainter(
                                progress: goalProgress,
                                strokeWidth: 10,
                                primaryColor: const Color(0xFF8B5CF6),
                                secondaryColor: const Color(0xFF67E8F9),
                              ),
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '${(goalProgress * 100).toInt()}%',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      'of target',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.4),
                                        fontSize: 9,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 24),
                          // Stats text details
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _StatMetricTile(
                                  label: 'Avg. Quality / 平均质量',
                                  value: '${avgQuality.toStringAsFixed(1)} / 5.0',
                                  icon: Icons.star_rounded,
                                  iconColor: const Color(0xFFFCD34D),
                                ),
                                const SizedBox(height: 12),
                                _StatMetricTile(
                                  label: 'Avg. Duration / 平均时长',
                                  value: '${avgDurationHours.toStringAsFixed(1)} hrs',
                                  icon: Icons.access_time_filled_rounded,
                                  iconColor: const Color(0xFF67E8F9),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 30),

                      // Core sleep tools
                      const Text(
                        'Sleep Induction Tools / 助眠工具',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Tools Grid
                      Row(
                        children: [
                          Expanded(
                            child: _ToolCard(
                              title: 'Counting Sheep',
                              chineseTitle: '趣味数羊',
                              icon: Icons.pets_rounded,
                              gradient: const LinearGradient(
                                colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)],
                              ),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (context) => const SheepCountingScreen()),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _ToolCard(
                              title: 'White Noise',
                              chineseTitle: '白噪音混合',
                              icon: Icons.music_note_rounded,
                              gradient: const LinearGradient(
                                colors: [Color(0xFF3B82F6), Color(0xFF06B6D4)],
                              ),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (context) => const WhiteNoiseScreen()),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _ToolCard(
                              title: 'Zen Sand',
                              chineseTitle: '荧光画沙盘',
                              icon: Icons.gesture_rounded,
                              gradient: const LinearGradient(
                                colors: [Color(0xFF0D9488), Color(0xFF0F766E)],
                              ),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (context) => const ZenSandScreen()),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _ToolCard(
                              title: 'Star Connect',
                              chineseTitle: '星空连星座',
                              icon: Icons.star_outline_rounded,
                              gradient: const LinearGradient(
                                colors: [Color(0xFFBE185D), Color(0xFF9D174D)],
                              ),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (context) => const ConstellationScreen()),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _ToolCardLong(
                        title: 'Calm Breathing Guide',
                        chineseTitle: '呼吸放松法',
                        description: 'Slow down and relax using guided breathing exercises.',
                        icon: Icons.air_rounded,
                        gradient: const LinearGradient(
                          colors: [Color(0xFF10B981), Color(0xFF059669)],
                        ),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (context) => const BreathingScreen()),
                          );
                        },
                      ),

                      const SizedBox(height: 30),

                      // Sleep Trends Chart
                      const Text(
                        'Weekly Sleep Trends / 周睡眠趋势',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),
                      GlassCard(
                        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
                        height: 200,
                        child: CustomPaint(
                          painter: SleepChartPainter(records: records),
                          child: const SizedBox.expand(),
                        ),
                      ),

                      const SizedBox(height: 30),

                      // Sleep log records
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Sleep History / 睡眠历史记录',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (records.isNotEmpty)
                            TextButton(
                              onPressed: () => _confirmClearAll(context, provider),
                              child: Text(
                                'Clear All',
                                style: TextStyle(
                                  color: Colors.redAccent.withOpacity(0.8),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      if (records.isEmpty)
                        GlassCard(
                          padding: const EdgeInsets.all(24),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.nights_stay_outlined,
                                  color: Colors.white.withOpacity(0.3),
                                  size: 48,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Your sleep history will appear here',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.4),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: records.length,
                          itemBuilder: (context, index) {
                            final record = records[index];
                            return _SleepRecordTile(
                              record: record,
                              onDelete: () => provider.deleteRecord(record.id),
                            );
                          },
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

  void _confirmClearAll(BuildContext context, SleepProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        title: const Text('Clear All Records?', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Are you sure you want to delete all sleep records? This action cannot be undone.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
            onPressed: () => Navigator.of(context).pop(),
          ),
          TextButton(
            child: const Text('Delete All', style: TextStyle(color: Colors.redAccent)),
            onPressed: () {
              provider.clearAllRecords();
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}

class GoalRingPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color primaryColor;
  final Color secondaryColor;

  GoalRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.primaryColor,
    required this.secondaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // 1. Draw track
    final Paint trackPaint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    // 2. Draw Progress Arc with a gradient
    final Paint progressPaint = Paint()
      ..shader = SweepGradient(
        colors: [primaryColor, secondaryColor, primaryColor],
        stops: const [0.0, 0.5, 1.0],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final double sweepAngle = 2 * math.pi * progress;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2, // Start at top
      sweepAngle,
      false,
      progressPaint,
    );

    // Add soft glow to progress
    if (progress > 0) {
      final Paint glowPaint = Paint()
        ..color = secondaryColor.withOpacity(0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 6
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweepAngle,
        false,
        glowPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant GoalRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _StatMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;

  const _StatMetricTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.4),
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolCard extends StatelessWidget {
  final String title;
  final String chineseTitle;
  final IconData icon;
  final Gradient gradient;
  final VoidCallback onTap;

  const _ToolCard({
    required this.title,
    required this.chineseTitle,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 130,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: gradient,
          boxShadow: [
            BoxShadow(
              color: gradient.colors.first.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: Colors.white, size: 28),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    chineseTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolCardLong extends StatelessWidget {
  final String title;
  final String chineseTitle;
  final String description;
  final IconData icon;
  final Gradient gradient;
  final VoidCallback onTap;

  const _ToolCardLong({
    required this.title,
    required this.chineseTitle,
    required this.description,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: gradient,
          boxShadow: [
            BoxShadow(
              color: gradient.colors.first.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: 36),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chineseTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      description,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _SleepRecordTile extends StatelessWidget {
  final SleepRecord record;
  final VoidCallback onDelete;

  const _SleepRecordTile({
    required this.record,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final DateFormat dayFormatter = DateFormat('EEEE, MMM d');
    final DateFormat timeFormatter = DateFormat('h:mm a');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // Left block with sleep quality (emoji)
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.04),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                _getQualityEmoji(record.sleepQuality),
                style: const TextStyle(fontSize: 22),
              ),
            ),
            const SizedBox(width: 16),

            // Middle block with details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dayFormatter.format(record.date),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.access_time_rounded, color: Colors.white.withOpacity(0.4), size: 12),
                      const SizedBox(width: 4),
                      Text(
                        '${record.durationMinutes} min',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.6),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(Icons.pets_rounded, color: Colors.white.withOpacity(0.4), size: 12),
                      const SizedBox(width: 4),
                      Text(
                        '${record.sheepCounted} sheep',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.6),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  if (record.notes.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      '"${record.notes}"',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),

            // Right delete button
            IconButton(
              icon: Icon(Icons.delete_outline_rounded, color: Colors.white.withOpacity(0.3)),
              onPressed: () {
                // Confirm delete
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    backgroundColor: const Color(0xFF0F172A),
                    title: const Text('Delete Record', style: TextStyle(color: Colors.white)),
                    content: const Text('Are you sure you want to delete this sleep session?', style: TextStyle(color: Colors.white70)),
                    actions: [
                      TextButton(
                        child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      TextButton(
                        child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
                        onPressed: () {
                          onDelete();
                          Navigator.of(context).pop();
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String _getQualityEmoji(int rating) {
    switch (rating) {
      case 1:
        return '😩'; // Very Restless
      case 2:
        return '🥱'; // Slightly Awake
      case 3:
        return '😌'; // Peaceful
      case 4:
        return '😴'; // Very Relaxed
      case 5:
        return '✨'; // Deeply Sleepy
      default:
        return '😌';
    }
  }
}

class _SettingsButton extends StatelessWidget {
  final SleepProvider provider;

  const _SettingsButton({required this.provider});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.settings_rounded, color: Colors.white70),
      onPressed: () => _showSettingsDialog(context),
    );
  }

  void _showSettingsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF0C1033),
              title: const Text(
                'Settings / 睡眠设置',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Sleep Goal slider
                    Text(
                      'Daily Sleep Target: ${provider.sleepTargetHours.toStringAsFixed(1)} hrs',
                      style: const TextStyle(color: Colors.white),
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: const Color(0xFF8B5CF6),
                        thumbColor: const Color(0xFFC084FC),
                      ),
                      child: Slider(
                        value: provider.sleepTargetHours,
                        min: 4.0,
                        max: 12.0,
                        divisions: 16,
                        onChanged: (val) {
                          provider.setSleepTargetHours(val);
                          setDialogState(() {}); // rebuild dialog
                        },
                      ),
                    ),

                    const Divider(color: Colors.white12),

                    // Sheep autoplay settings
                    SwitchListTile(
                      title: const Text('Auto-Count Sheep', style: TextStyle(color: Colors.white, fontSize: 14)),
                      subtitle: const Text('Automaticaly spawn sheep when counting', style: TextStyle(color: Colors.white54, fontSize: 11)),
                      value: provider.autoPlaySheep,
                      activeColor: const Color(0xFFC084FC),
                      onChanged: (val) {
                        provider.setAutoPlaySheep(val);
                        setDialogState(() {});
                      },
                    ),

                    if (provider.autoPlaySheep) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Auto-Count Interval: ${provider.autoPlaySpeed.toStringAsFixed(1)}s',
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: const Color(0xFF8B5CF6),
                          thumbColor: const Color(0xFFC084FC),
                        ),
                        child: Slider(
                          value: provider.autoPlaySpeed,
                          min: 1.0,
                          max: 6.0,
                          divisions: 10,
                          onChanged: (val) {
                            provider.setAutoPlaySpeed(val);
                            setDialogState(() {});
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  child: const Text('Done', style: TextStyle(color: Color(0xFFC084FC))),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
