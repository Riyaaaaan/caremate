import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_settings/app_settings.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';

const String _keyHealthReminders = 'caremate_health_reminders';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _healthRemindersEnabled = false;
  bool _remindersLoading = true;
  bool _showExactAlarmPrompt = false;

  @override
  void initState() {
    super.initState();
    _loadHealthRemindersPref();
    _loadExactAlarmPrompt();
  }

  Future<void> _loadHealthRemindersPref() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _healthRemindersEnabled = prefs.getBool(_keyHealthReminders) ?? false;
        _remindersLoading = false;
      });
    }
  }

  Future<void> _loadExactAlarmPrompt() async {
    if (!Platform.isAndroid) return;
    final show = await NotificationService.shouldPromptForExactAlarms();
    if (mounted) setState(() => _showExactAlarmPrompt = show);
  }

  Future<void> _setHealthReminders(bool enabled) async {
    setState(() => _remindersLoading = true);
    final prefs = await SharedPreferences.getInstance();
    if (enabled) {
      await NotificationService.enableHealthReminders();
      await prefs.setBool(_keyHealthReminders, true);
    } else {
      await NotificationService.cancelHealthReminders();
      await prefs.setBool(_keyHealthReminders, false);
    }
    if (mounted) {
      setState(() {
        _healthRemindersEnabled = enabled;
        _remindersLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(enabled ? 'Health reminders enabled' : 'Health reminders disabled'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final profile = auth.profile;
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Profile & settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
        children: [
          if (profile != null) ...[
            Container(
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainer,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.outline.withValues(alpha: 0.5)),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primary.withValues(alpha: 0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 36,
                        backgroundColor: AppTheme.primary.withValues(alpha: 0.12),
                        child: const Icon(Icons.person_rounded, size: 40, color: AppTheme.primary),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.name,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.2,
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            profile.email,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: AppTheme.onSurfaceVariant,
                                  fontSize: 14,
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Age: ${profile.age}',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: AppTheme.onSurfaceVariant,
                                  fontSize: 14,
                                ),
                          ),
                          if (profile.dependencyCategory != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppTheme.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
                              ),
                              child: Text(
                                profile.dependencyCategory!,
                                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                      color: AppTheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
          ],
          _sectionLabel(context, 'Health'),
          const SizedBox(height: 8),
          _profileTile(
            context,
            icon: Icons.favorite_border_rounded,
            title: 'Daily log',
            subtitle: 'Track water, exercise, sleep & mood',
            onTap: () => context.push('/daily-health'),
          ),
          _profileTile(
            context,
            icon: Icons.assignment_outlined,
            title: 'Retake health assessment',
            subtitle: 'Update your dependency category',
            onTap: () => context.push('/assessment'),
          ),
          const SizedBox(height: 24),
          _sectionLabel(context, 'Notifications'),
          const SizedBox(height: 8),
          if (_showExactAlarmPrompt) ...[
            Card(
              color: AppTheme.primary.withValues(alpha: 0.06),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.schedule, color: AppTheme.primary, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'More precise reminder times',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Allow "Alarms & reminders" in app settings so reminders fire at the exact time you set.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppTheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: () => AppSettings.openAppSettings(type: AppSettingsType.settings),
                      icon: const Icon(Icons.settings, size: 18),
                      label: const Text('Open settings'),
                    )
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Card(
            child: SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              secondary: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.secondary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.notifications_active_outlined, color: AppTheme.secondary, size: 22),
              ),
              title: const Text('Health reminders'),
              subtitle: const Text('Hydration & exercise prompts'),
              value: _healthRemindersEnabled,
              onChanged: _remindersLoading ? null : _setHealthReminders,
            ),
          ),
          const SizedBox(height: 24),
          _sectionLabel(context, 'Account'),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.logout_rounded, color: AppTheme.error, size: 22),
              ),
              title: const Text('Sign out', style: TextStyle(color: AppTheme.error, fontWeight: FontWeight.w600)),
              onTap: () async {
                await auth.signOut();
                if (context.mounted) context.go('/login');
              },
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 2),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppTheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              fontSize: 12,
            ),
      ),
    );
  }

  Widget _profileTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.primary.withValues(alpha: 0.15)),
            ),
            child: Icon(icon, color: AppTheme.primary, size: 22),
          ),
          title: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppTheme.onSurfaceVariant),
          ),
          trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.onSurfaceVariant, size: 22),
          onTap: onTap,
        ),
      ),
    );
  }
}
