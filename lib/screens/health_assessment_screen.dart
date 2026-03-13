import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../models/health_assessment.dart';
import '../services/auth_service.dart';
import '../services/dependency_classifier_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class HealthAssessmentScreen extends StatefulWidget {
  const HealthAssessmentScreen({super.key});

  @override
  State<HealthAssessmentScreen> createState() => _HealthAssessmentScreenState();
}

class _HealthAssessmentScreenState extends State<HealthAssessmentScreen> {
  double _medication = 0.8;
  double _hydration = 0.7;
  double _exercise = 0.6;
  double _sleep = 0.7;
  double _mood = 0.8;
  bool _loading = false;

  Future<void> _submit() async {
    setState(() => _loading = true);
    final input = HealthAssessmentInput(
      medicationAdherence: _medication,
      hydrationHabit: _hydration,
      exerciseFrequency: _exercise,
      sleepQuality: _sleep,
      moodLevel: _mood,
    );
    final category = DependencyClassifierService.classify(input);
    final auth = context.read<AuthService>();
    final uid = auth.currentUser?.uid;
    if (uid != null) {
      await FirestoreService.updateUserDependency(uid, category.label);
      await auth.refreshProfile();
    }
    if (!context.mounted) return;
    setState(() => _loading = false);
    // ignore: use_build_context_synchronously
    context.push('/ml-result', extra: category);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Health Assessment'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            Text(
              'Help us understand your habits. This helps personalize your reminders.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.onSurfaceVariant, height: 1.4),
            ),
            const SizedBox(height: 24),
            _SliderCard(
              title: 'Medication adherence',
              subtitle: 'How often do you take medicines on time?',
              value: _medication,
              onChanged: (v) => setState(() => _medication = v),
            ),
            _SliderCard(
              title: 'Hydration',
              subtitle: 'Daily water intake habit',
              value: _hydration,
              onChanged: (v) => setState(() => _hydration = v),
            ),
            _SliderCard(
              title: 'Exercise',
              subtitle: 'How often do you do physical activity?',
              value: _exercise,
              onChanged: (v) => setState(() => _exercise = v),
            ),
            _SliderCard(
              title: 'Sleep quality',
              subtitle: 'How well do you sleep?',
              value: _sleep,
              onChanged: (v) => setState(() => _sleep = v),
            ),
            _SliderCard(
              title: 'Mood',
              subtitle: 'How do you feel overall?',
              value: _mood,
              onChanged: (v) => setState(() => _mood = v),
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('See my result'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _SliderCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final double value;
  final ValueChanged<double> onChanged;

  const _SliderCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppTheme.primary,
                inactiveTrackColor: AppTheme.outline,
                thumbColor: AppTheme.primary,
                overlayColor: AppTheme.primary.withValues(alpha: 0.2),
              ),
              child: Slider(value: value, onChanged: onChanged),
            ),
            Text(
              '${(value * 100).round()}%',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
