/// Single-day health log: hydration, exercise, sleep, mood.
/// One log per user per calendar day (date is date-only, no time).
class DailyHealthLog {
  final String? id;
  final String userId;
  final DateTime date; // date only (year, month, day)
  final int waterGlasses; // 0–20 typical
  final int exerciseMinutes; // 0–180 typical
  final double? sleepHours; // e.g. 5.5, 7.0
  final int? moodScore; // 1–5 (1 = low, 5 = great)

  DailyHealthLog({
    this.id,
    required this.userId,
    required this.date,
    this.waterGlasses = 0,
    this.exerciseMinutes = 0,
    this.sleepHours,
    this.moodScore,
  });

  String get dateKey =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'date': dateKey,
        'waterGlasses': waterGlasses,
        'exerciseMinutes': exerciseMinutes,
        'sleepHours': sleepHours,
        'moodScore': moodScore,
      };

  factory DailyHealthLog.fromMap(String? id, Map<String, dynamic> map) {
    final dateStr = map['date'] as String? ?? '';
    final parts = dateStr.split('-');
    final date = parts.length == 3
        ? DateTime(
            int.tryParse(parts[0]) ?? DateTime.now().year,
            int.tryParse(parts[1]) ?? DateTime.now().month,
            int.tryParse(parts[2]) ?? DateTime.now().day,
          )
        : DateTime.now();
    return DailyHealthLog(
      id: id,
      userId: map['userId'] as String? ?? '',
      date: date,
      waterGlasses: (map['waterGlasses'] is int)
          ? map['waterGlasses'] as int
          : int.tryParse(map['waterGlasses'].toString()) ?? 0,
      exerciseMinutes: (map['exerciseMinutes'] is int)
          ? map['exerciseMinutes'] as int
          : int.tryParse(map['exerciseMinutes'].toString()) ?? 0,
      sleepHours: map['sleepHours'] != null
          ? (map['sleepHours'] is num
              ? (map['sleepHours'] as num).toDouble()
              : double.tryParse(map['sleepHours'].toString()))
          : null,
      moodScore: map['moodScore'] != null
          ? (map['moodScore'] is int
              ? map['moodScore'] as int
              : int.tryParse(map['moodScore'].toString()))
          : null,
    );
  }

  DailyHealthLog copyWith({
    String? id,
    String? userId,
    DateTime? date,
    int? waterGlasses,
    int? exerciseMinutes,
    double? sleepHours,
    int? moodScore,
  }) =>
      DailyHealthLog(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        date: date ?? this.date,
        waterGlasses: waterGlasses ?? this.waterGlasses,
        exerciseMinutes: exerciseMinutes ?? this.exerciseMinutes,
        sleepHours: sleepHours ?? this.sleepHours,
        moodScore: moodScore ?? this.moodScore,
      );
}
