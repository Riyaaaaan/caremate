/// Inputs for ML-style dependency classification.
class HealthAssessmentInput {
  final double medicationAdherence; // 0-1 (e.g. % doses taken)
  final double hydrationHabit;     // 0-1 or glasses per day normalized
  final double exerciseFrequency;  // 0-1 or days per week normalized
  final double sleepQuality;       // 0-1 (hours or quality score)
  final double moodLevel;          // 0-1 (1 = best)

  HealthAssessmentInput({
    required this.medicationAdherence,
    required this.hydrationHabit,
    required this.exerciseFrequency,
    required this.sleepQuality,
    required this.moodLevel,
  });
}

enum DependencyCategory {
  independent,
  moderatelyDependent,
  highlyDependent,
}

extension DependencyCategoryX on DependencyCategory {
  String get label {
    switch (this) {
      case DependencyCategory.independent:
        return 'Independent';
      case DependencyCategory.moderatelyDependent:
        return 'Moderately Dependent';
      case DependencyCategory.highlyDependent:
        return 'Highly Dependent';
    }
  }
  String get shortLabel {
    switch (this) {
      case DependencyCategory.independent:
        return 'Independent';
      case DependencyCategory.moderatelyDependent:
        return 'Moderate';
      case DependencyCategory.highlyDependent:
        return 'High';
    }
  }
}
