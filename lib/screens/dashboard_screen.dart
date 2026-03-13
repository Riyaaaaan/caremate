import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/medicine.dart';
import '../models/daily_health_log.dart';
import '../theme/app_theme.dart';
import 'package:intl/intl.dart';

/// Next occurrence of a reminder for this medicine (considering daysOfWeek and scheduleTimes with hour+minute).
DateTime? _nextReminderTime(Medicine m, DateTime now) {
  DateTime? next;
  for (var dayOffset = 0; dayOffset < 7; dayOffset++) {
    final d = now.add(Duration(days: dayOffset));
    if (!m.daysOfWeek.contains(d.weekday)) continue;
    for (final slot in m.scheduleTimes) {
      final t = DateTime(d.year, d.month, d.day, slot.hour, slot.minute);
      if (t.isBefore(now)) continue;
      if (next == null || t.isBefore(next)) next = t;
    }
  }
  return next;
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, this.onSwitchToAddMedicine});

  final VoidCallback? onSwitchToAddMedicine;

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthService>().currentUser?.uid;
    final profile = context.watch<AuthService>().profile;
    if (uid == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/login');
      });
      return const SizedBox.shrink();
    }
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('CareMate'),
      ),
      body: StreamBuilder<List<Medicine>>(
        stream: FirestoreService.medicinesStream(uid),
        builder: (context, snap) {
          final medicines = snap.data ?? [];
          final active = medicines.where((m) => m.isActive).toList();
          final now = DateTime.now();
          final nextReminders = <Medicine, DateTime>{};
          for (final m in active) {
            final next = _nextReminderTime(m, now);
            if (next != null) nextReminders[m] = next;
          }
          final nextList = nextReminders.entries.toList();
          nextList.sort((a, b) => a.value.compareTo(b.value));
          final today = DateTime(now.year, now.month, now.day);
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              if (profile != null) _buildWelcomeCard(context, profile.name, profile.dependencyCategory),
              const SizedBox(height: 24),
              _buildSectionHeader(context, "Today's health", onTap: () => context.push('/daily-health'), actionLabel: 'Log'),
              const SizedBox(height: 10),
              StreamBuilder<DailyHealthLog?>(
                stream: FirestoreService.dailyHealthLogStream(uid, today),
                builder: (context, logSnap) {
                  final log = logSnap.data;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Card(
                      child: InkWell(
                        onTap: () => context.push('/daily-health'),
                        borderRadius: BorderRadius.circular(20),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                          child: Row(
                            children: [
                              _HealthChip(
                                icon: Icons.water_drop_rounded,
                                label: 'Water',
                                value: '${log?.waterGlasses ?? 0}/8',
                                color: AppTheme.primary,
                              ),
                              const SizedBox(width: 8),
                              _HealthChip(
                                icon: Icons.directions_walk_rounded,
                                label: 'Exercise',
                                value: '${log?.exerciseMinutes ?? 0}m',
                                color: AppTheme.secondary,
                              ),
                              const SizedBox(width: 8),
                              _HealthChip(
                                icon: Icons.bedtime_rounded,
                                label: 'Sleep',
                                value: log?.sleepHours != null ? '${log!.sleepHours!.toStringAsFixed(1)}h' : '–',
                                color: Colors.indigo,
                              ),
                              const SizedBox(width: 8),
                              _HealthChip(
                                icon: Icons.mood_rounded,
                                label: 'Mood',
                                value: log?.moodScore != null ? ['😔', '😐', '🙂', '😊', '😄'][log!.moodScore! - 1] : '–',
                                color: Colors.amber,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 28),
              _buildSectionHeader(
                context,
                "Today's medication",
                actionLabel: 'Show all',
                onTap: () => context.push('/history'),
                showAction: true,
                actionIcon: Icons.history_rounded,
              ),
              const SizedBox(height: 10),
              if (active.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.medication_liquid_rounded, color: AppTheme.primary, size: 24),
                      ),
                      title: const Text('No medicines added'),
                      subtitle: const Text('Tap to add your first medicine'),
                      onTap: () => onSwitchToAddMedicine != null ? onSwitchToAddMedicine!() : context.push('/add-medicine'),
                    ),
                  ),
                )
              else
                ...active.take(5).map(
                      (m) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                        child: Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.medication_liquid_rounded, color: AppTheme.primary, size: 22),
                            ),
                            title: Text(m.name),
                            subtitle: Text(
                              '${m.dosage} • ${m.daysDisplay} • ${m.scheduleTimes.map((s) => DateFormat.jm().format(DateTime(2000, 1, 1, s.hour, s.minute))).join(', ')}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.onSurfaceVariant),
                            onTap: () => onSwitchToAddMedicine != null ? onSwitchToAddMedicine!() : context.push('/add-medicine'),
                          ),
                        ),
                      ),
                    ),
              const SizedBox(height: 28),
              _buildSectionHeader(context, 'Next reminder', showAction: false),
              const SizedBox(height: 10),
              if (nextList.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      child: Row(
                        children: [
                          const Icon(Icons.notifications_none_rounded, color: AppTheme.onSurfaceVariant, size: 22),
                          const SizedBox(width: 14),
                          Text('No upcoming reminders', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.secondary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.notifications_active_rounded, color: AppTheme.secondary, size: 22),
                      ),
                      title: Text(nextList.first.key.name),
                      subtitle: Text(DateFormat.jm().format(nextList.first.value)),
                    ),
                  ),
                ),
              const SizedBox(height: 28),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/daily-health'),
                  icon: const Icon(Icons.favorite_border_rounded, size: 20),
                  label: const Text('Daily log'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  Widget _buildWelcomeCard(BuildContext context, String name, String? category) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.primary.withValues(alpha: 0.12),
              AppTheme.primary.withValues(alpha: 0.06),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.primary.withValues(alpha: 0.12), width: 1),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primary.withValues(alpha: 0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor: AppTheme.primary.withValues(alpha: 0.15),
                  child: const Icon(Icons.person_rounded, size: 32, color: AppTheme.primary),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hello, $name', style: Theme.of(context).textTheme.titleLarge?.copyWith(letterSpacing: -0.2)),
                    if (category != null) ...[
                      const SizedBox(height: 4),
                      Text(category, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.onSurfaceVariant)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title, {
    String? actionLabel,
    VoidCallback? onTap,
    bool showAction = true,
    IconData actionIcon = Icons.edit_calendar_rounded,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  letterSpacing: -0.3,
                  fontWeight: FontWeight.w600,
                ),
          ),
          if (showAction && actionLabel != null && onTap != null)
            TextButton.icon(
              onPressed: onTap,
              icon: Icon(actionIcon, size: 18, color: AppTheme.primary),
              label: Text(
                actionLabel,
                style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w500),
              ),
            ),
        ],
      ),
    );
  }
}

class _HealthChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _HealthChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withValues(alpha: 0.2), width: 1),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ],
      ),
    );
  }
}
