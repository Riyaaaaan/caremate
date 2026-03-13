import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/health_assessment.dart';
import '../services/dependency_classifier_service.dart';
import '../theme/app_theme.dart';

class MLResultScreen extends StatelessWidget {
  const MLResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final category = GoRouterState.of(context).extra as DependencyCategory? ?? DependencyCategory.independent;
    final explanation = DependencyClassifierService.getExplanation(category);
    Color cardColor;
    IconData icon;
    switch (category) {
      case DependencyCategory.independent:
        cardColor = AppTheme.success;
        icon = Icons.check_circle_rounded;
        break;
      case DependencyCategory.moderatelyDependent:
        cardColor = Colors.orange;
        icon = Icons.info_rounded;
        break;
      case DependencyCategory.highlyDependent:
        cardColor = AppTheme.error;
        icon = Icons.favorite_rounded;
        break;
    }
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Your result'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: cardColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(color: cardColor.withValues(alpha: 0.3), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: cardColor.withValues(alpha: 0.2),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Icon(icon, size: 64, color: cardColor),
              ),
              const SizedBox(height: 28),
              Text(
                category.label,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: cardColor,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                explanation,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppTheme.onSurface,
                      height: 1.5,
                    ),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => context.go('/dashboard'),
                  child: const Text('Go to Dashboard'),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
