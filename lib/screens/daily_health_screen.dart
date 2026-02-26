import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/daily_health_log.dart';
import '../theme/app_theme.dart';
import 'package:intl/intl.dart';

class DailyHealthScreen extends StatefulWidget {
  const DailyHealthScreen({super.key});

  @override
  State<DailyHealthScreen> createState() => _DailyHealthScreenState();
}

class _DailyHealthScreenState extends State<DailyHealthScreen> {
  static const int _waterGoal = 8;
  static const int _exerciseGoalMinutes = 30;

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthService>().currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();

    final today =
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily log'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<DailyHealthLog?>(
        stream: FirestoreService.dailyHealthLogStream(uid, today),
        builder: (context, snap) {
          final log = snap.data ?? DailyHealthLog(userId: uid, date: today);
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  color: AppTheme.primary.withValues(alpha: 0.06),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      DateFormat('EEEE, MMMM d').format(today),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _WaterCard(
                  current: log.waterGlasses,
                  goal: _waterGoal,
                  onChanged: (v) => _saveTodayLog(log.copyWith(waterGlasses: v)),
                ),
                const SizedBox(height: 16),
                _ExerciseCard(
                  minutes: log.exerciseMinutes,
                  goalMinutes: _exerciseGoalMinutes,
                  onChanged: (v) =>
                      _saveTodayLog(log.copyWith(exerciseMinutes: v)),
                ),
                const SizedBox(height: 16),
                _SleepCard(
                  hours: log.sleepHours,
                  onChanged: (v) => _saveTodayLog(log.copyWith(sleepHours: v)),
                ),
                const SizedBox(height: 16),
                _MoodCard(
                  score: log.moodScore,
                  onChanged: (v) => _saveTodayLog(log.copyWith(moodScore: v)),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => _saveTodayLog(log),
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Log today'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    textStyle: const TextStyle(fontSize: 18),
                  ),
                ),
                const SizedBox(height: 28),
                _AnalyticsSection(uid: uid, waterGoal: _waterGoal),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Saves only the current day's log (date forced to today).
  Future<void> _saveTodayLog(DailyHealthLog log) async {
    final today =
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final todayLog = log.copyWith(date: today);
    await FirestoreService.setDailyHealthLog(todayLog);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Today\'s log saved'),
          behavior: SnackBarBehavior.floating),
    );
  }
}

class _WaterCard extends StatelessWidget {
  final int current;
  final int goal;
  final ValueChanged<int> onChanged;

  const _WaterCard({
    required this.current,
    required this.goal,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.water_drop, color: AppTheme.primary, size: 28),
                const SizedBox(width: 12),
                Text('Water', style: Theme.of(context).textTheme.titleLarge),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Glasses today (goal: $goal)',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filled(
                  onPressed: current > 0 ? () => onChanged(current - 1) : null,
                  icon: const Icon(Icons.remove),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(52, 52),
                    backgroundColor: AppTheme.primary.withValues(alpha: 0.2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    '$current',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: current >= goal
                              ? AppTheme.success
                              : AppTheme.primary,
                        ),
                  ),
                ),
                IconButton.filled(
                  onPressed: () => onChanged(current + 1),
                  icon: const Icon(Icons.add),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(52, 52),
                    backgroundColor: AppTheme.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  final int minutes;
  final int goalMinutes;
  final ValueChanged<int> onChanged;

  const _ExerciseCard({
    required this.minutes,
    required this.goalMinutes,
    required this.onChanged,
  });

  static const _presets = [0, 15, 30, 45, 60];

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.directions_walk,
                    color: AppTheme.secondary, size: 28),
                const SizedBox(width: 12),
                Text('Exercise', style: Theme.of(context).textTheme.titleLarge),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Minutes today (goal: $goalMinutes min)',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Colors.grey[800]),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _presets.map((m) {
                final selected = minutes == m;
                return FilterChip(
                  label: Text(m == 0 ? 'None' : '$m min'),
                  selected: selected,
                  onSelected: (_) => onChanged(m),
                  selectedColor: AppTheme.secondary.withValues(alpha: 0.3),
                  visualDensity: VisualDensity.compact,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SleepCard extends StatefulWidget {
  final double? hours;
  final ValueChanged<double?> onChanged;

  const _SleepCard({required this.hours, required this.onChanged});

  @override
  State<_SleepCard> createState() => _SleepCardState();
}

class _SleepCardState extends State<_SleepCard> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.hours != null ? widget.hours!.toStringAsFixed(1) : '',
    );
  }

  @override
  void didUpdateWidget(_SleepCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hours != widget.hours &&
        (widget.hours == null ||
            _controller.text != widget.hours!.toStringAsFixed(1))) {
      _controller.text =
          widget.hours != null ? widget.hours!.toStringAsFixed(1) : '';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.bedtime_outlined,
                    color: AppTheme.primary, size: 28),
                const SizedBox(width: 12),
                Text('Sleep', style: Theme.of(context).textTheme.titleLarge),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Hours last night (e.g. 7.5)',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                hintText: '7.0',
                suffixText: 'hours',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12))),
              ),
              onChanged: (v) {
                final n = double.tryParse(v);
                widget.onChanged(n);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MoodCard extends StatelessWidget {
  final int? score;
  final ValueChanged<int?> onChanged;

  const _MoodCard({required this.score, required this.onChanged});

  static const _labels = ['Poor', 'Fair', 'Okay', 'Good', 'Great'];
  static const _emojis = ['😔', '😐', '🙂', '😊', '😄'];

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.mood_outlined,
                    color: AppTheme.secondary, size: 28),
                const SizedBox(width: 12),
                Text('Mood', style: Theme.of(context).textTheme.titleLarge),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'How do you feel today?',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(5, (i) {
                final value = i + 1;
                final selected = score == value;
                return InkWell(
                  onTap: () => onChanged(value),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_emojis[i], style: const TextStyle(fontSize: 32)),
                        const SizedBox(height: 4),
                        Text(
                          _labels[i],
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                fontWeight: selected ? FontWeight.w600 : null,
                                color: selected
                                    ? AppTheme.primary
                                    : Colors.grey[600],
                              ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnalyticsSection extends StatefulWidget {
  final String uid;
  final int waterGoal;

  const _AnalyticsSection({required this.uid, required this.waterGoal});

  @override
  State<_AnalyticsSection> createState() => _AnalyticsSectionState();
}

class _AnalyticsSectionState extends State<_AnalyticsSection> {
  static const int _days = 14;
  List<DailyHealthLog>? _logs;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await FirestoreService.getDailyHealthLogsLastDays(
          widget.uid, _days);
      if (mounted) setState(() { _logs = list; _error = null; });
    } catch (e) {
      if (mounted) setState(() { _error = e; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Could not load analytics',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.onSurfaceVariant,
                ),
          ),
        ),
      );
    }
    if (_logs == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    final logs = _logs!;
    if (logs.isEmpty) {
      return Card(
        color: AppTheme.surfaceVariant.withValues(alpha: 0.5),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Log a few days to see analytics here',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.onSurfaceVariant,
                ),
          ),
        ),
      );
    }

    final waterSum = logs.fold<int>(0, (s, l) => s + l.waterGlasses);
    final waterAvg = waterSum / logs.length;
    final exerciseSum =
        logs.fold<int>(0, (s, l) => s + l.exerciseMinutes);
    final exerciseAvg = exerciseSum / logs.length;
    final sleepLogs = logs.where((l) => l.sleepHours != null).toList();
    final sleepAvg = sleepLogs.isEmpty
        ? null
        : sleepLogs.fold<double>(0, (s, l) => s + (l.sleepHours ?? 0)) /
            sleepLogs.length;
    final moodLogs = logs.where((l) => l.moodScore != null).toList();
    final moodAvg = moodLogs.isEmpty
        ? null
        : moodLogs.fold<int>(0, (s, l) => s + (l.moodScore ?? 0)) /
            moodLogs.length;

    return Card(
      color: AppTheme.primary.withValues(alpha: 0.04),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.analytics_outlined,
                    color: AppTheme.secondary, size: 26),
                const SizedBox(width: 10),
                Text(
                  'Last $_days days',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _StatRow(
              icon: Icons.water_drop,
              label: 'Water (avg)',
              value: '${waterAvg.toStringAsFixed(1)} glasses',
              goal: '${widget.waterGoal}/day',
              color: AppTheme.primary,
            ),
            const SizedBox(height: 10),
            _StatRow(
              icon: Icons.directions_walk,
              label: 'Exercise (avg)',
              value: '${exerciseAvg.toStringAsFixed(0)} min',
              goal: null,
              color: AppTheme.secondary,
            ),
            const SizedBox(height: 10),
            _StatRow(
              icon: Icons.bedtime_outlined,
              label: 'Sleep (avg)',
              value: sleepAvg != null
                  ? '${sleepAvg.toStringAsFixed(1)} hrs'
                  : '—',
              goal: null,
              color: AppTheme.primary,
            ),
            const SizedBox(height: 10),
            _StatRow(
              icon: Icons.mood_outlined,
              label: 'Mood (avg)',
              value: moodAvg != null ? moodAvg.toStringAsFixed(1) : '—',
              goal: '1–5',
              color: AppTheme.secondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? goal;
  final Color color;

  const _StatRow({
    required this.icon,
    required this.label,
    required this.value,
    this.goal,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.onSurfaceVariant,
                ),
          ),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppTheme.onSurface,
              ),
        ),
        if (goal != null) ...[
          const SizedBox(width: 8),
          Text(
            '($goal)',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.onSurfaceVariant,
                ),
          ),
        ],
      ],
    );
  }
}
