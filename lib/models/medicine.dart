/// A single time slot (hour and minute) for taking medicine.
class MedicineTimeSlot {
  final int hour;   // 0-23
  final int minute; // 0-59

  const MedicineTimeSlot({required this.hour, required this.minute});

  Map<String, dynamic> toMap() => {'hour': hour, 'minute': minute};

  factory MedicineTimeSlot.fromMap(dynamic map) {
    if (map is Map<String, dynamic>) {
      return MedicineTimeSlot(
        hour: (map['hour'] as num?)?.toInt() ?? 0,
        minute: (map['minute'] as num?)?.toInt() ?? 0,
      );
    }
    return const MedicineTimeSlot(hour: 0, minute: 0);
  }
}

/// When to take medicine relative to food. null = anytime / not specified.
enum FoodTiming { before, after, anytime }

/// Days of week: 1 = Monday, 7 = Sunday. Used for frequency.
class Medicine {
  final String? id;
  final String userId;
  final String name;
  final String dosage;
  /// Time slots (hour + minute) for each dose. Stored properly in backend.
  final List<MedicineTimeSlot> scheduleTimes;
  /// 1 = Monday, 7 = Sunday. Empty or full week = every day.
  final List<int> daysOfWeek;
  final bool isActive;
  /// Optional start date for the course. null = no start limit.
  final DateTime? startDate;
  /// Optional end date for the course. null = no end limit.
  final DateTime? endDate;
  /// Before food, after food, or anytime.
  final FoodTiming foodTiming;

  Medicine({
    this.id,
    required this.userId,
    required this.name,
    required this.dosage,
    required this.scheduleTimes,
    List<int>? daysOfWeek,
    this.isActive = true,
    this.startDate,
    this.endDate,
    this.foodTiming = FoodTiming.anytime,
  }) : daysOfWeek = daysOfWeek ?? [1, 2, 3, 4, 5, 6, 7];

  /// True if taken every day (all 7 days).
  bool get isEveryDay =>
      daysOfWeek.isEmpty || daysOfWeek.length == 7;

  /// Short day labels for display (e.g. "Mon, Wed" or "Mon–Sun").
  static const List<String> dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  String get daysDisplay {
    if (isEveryDay) return 'Mon–Sun';
    return daysOfWeek.map((d) => dayLabels[d - 1]).join(', ');
  }

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'name': name,
        'dosage': dosage,
        'scheduleTimes': scheduleTimes.map((t) => t.toMap()).toList(),
        'daysOfWeek': daysOfWeek,
        'isActive': isActive,
        if (startDate != null) 'startDate': startDate!.toIso8601String(),
        if (endDate != null) 'endDate': endDate!.toIso8601String(),
        'foodTiming': foodTiming.name,
      };

  factory Medicine.fromMap(String id, Map<String, dynamic> map) {
    List<MedicineTimeSlot> scheduleTimes = [];
    if (map['scheduleTimes'] != null && map['scheduleTimes'] is List) {
      for (final e in map['scheduleTimes'] as List) {
        scheduleTimes.add(MedicineTimeSlot.fromMap(e));
      }
    }
    // Backward compatibility: legacy "times" was List<int> of hours only
    if (scheduleTimes.isEmpty && map['times'] != null && map['times'] is List) {
      for (final e in map['times'] as List) {
        final h = (e is int) ? e : int.tryParse(e.toString()) ?? 0;
        scheduleTimes.add(MedicineTimeSlot(hour: h, minute: 0));
      }
    }
    List<int> daysOfWeek = [];
    if (map['daysOfWeek'] != null && map['daysOfWeek'] is List) {
      for (final e in map['daysOfWeek'] as List) {
        final d = (e is int) ? e : int.tryParse(e.toString());
        if (d != null && d >= 1 && d <= 7) daysOfWeek.add(d);
      }
    }
    if (daysOfWeek.isEmpty) daysOfWeek = [1, 2, 3, 4, 5, 6, 7];
    DateTime? startDate;
    if (map['startDate'] != null) {
      startDate = DateTime.tryParse(map['startDate'] as String);
    }
    DateTime? endDate;
    if (map['endDate'] != null) {
      endDate = DateTime.tryParse(map['endDate'] as String);
    }
    FoodTiming foodTiming = FoodTiming.anytime;
    if (map['foodTiming'] != null) {
      final s = (map['foodTiming'] as String?).toString();
      if (s == 'before') foodTiming = FoodTiming.before;
      if (s == 'after') foodTiming = FoodTiming.after;
    }
    return Medicine(
      id: id,
      userId: map['userId'] as String,
      name: map['name'] as String,
      dosage: map['dosage'] as String? ?? '',
      scheduleTimes: scheduleTimes,
      daysOfWeek: daysOfWeek,
      isActive: map['isActive'] as bool? ?? true,
      startDate: startDate,
      endDate: endDate,
      foodTiming: foodTiming,
    );
  }

  Medicine copyWith({
    String? id,
    String? userId,
    String? name,
    String? dosage,
    List<MedicineTimeSlot>? scheduleTimes,
    List<int>? daysOfWeek,
    bool? isActive,
    DateTime? startDate,
    DateTime? endDate,
    FoodTiming? foodTiming,
  }) =>
      Medicine(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        name: name ?? this.name,
        dosage: dosage ?? this.dosage,
        scheduleTimes: scheduleTimes ?? this.scheduleTimes,
        daysOfWeek: daysOfWeek ?? this.daysOfWeek,
        isActive: isActive ?? this.isActive,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
        foodTiming: foodTiming ?? this.foodTiming,
      );
}
