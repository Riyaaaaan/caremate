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
      appBar: AppBar(
        title: const Text('Your result'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 32),
              Icon(icon, size: 80, color: cardColor),
              const SizedBox(height: 24),
              Text(
                category.label,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: cardColor),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                explanation,
                style: Theme.of(context).textTheme.bodyLarge,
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
