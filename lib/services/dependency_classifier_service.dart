import '../models/health_assessment.dart';

/// Rule-based classifier mimicking Random Forest behavior from the 5 behavioural inputs.
/// Output: Independent | Moderately Dependent | Highly Dependent.
class DependencyClassifierService {
  static DependencyCategory classify(HealthAssessmentInput input) {
    double score = 0;
    // Each factor 0-1; we treat low values as increasing dependency.
    score += (1 - input.medicationAdherence) * 1.2;  // missed meds weight
    score += (1 - input.hydrationHabit) * 0.8;
    score += (1 - input.exerciseFrequency) * 1.0;
    score += (1 - input.sleepQuality) * 1.0;
    score += (1 - input.moodLevel) * 1.0;
    // Normalize to roughly 0-5 scale; thresholds approximate RF decision boundaries.
    if (score <= 1.5) return DependencyCategory.independent;
    if (score <= 3.2) return DependencyCategory.moderatelyDependent;
    return DependencyCategory.highlyDependent;
  }

  static String getExplanation(DependencyCategory category) {
    switch (category) {
      case DependencyCategory.independent:
        return 'Your health habits are in good shape. Keep up your routine and we\'ll send gentle reminders.';
      case DependencyCategory.moderatelyDependent:
        return 'We notice some areas that could use more support. You\'ll get more frequent reminders to help you stay on track.';
      case DependencyCategory.highlyDependent:
        return 'We recommend extra support. You\'ll receive more frequent reminders and we suggest sharing your status with a caregiver.';
    }
  }
}
