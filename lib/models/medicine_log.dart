class MedicineLog {
  final String? id;
  final String userId;
  final String medicineId;
  final String medicineName;
  final DateTime scheduledAt;
  final bool taken;
  final DateTime? takenAt;

  MedicineLog({
    this.id,
    required this.userId,
    required this.medicineId,
    required this.medicineName,
    required this.scheduledAt,
    required this.taken,
    this.takenAt,
  });

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'medicineId': medicineId,
        'medicineName': medicineName,
        'scheduledAt': scheduledAt.toIso8601String(),
        'taken': taken,
        'takenAt': takenAt?.toIso8601String(),
      };

  factory MedicineLog.fromMap(String id, Map<String, dynamic> map) => MedicineLog(
        id: id,
        userId: map['userId'] as String,
        medicineId: map['medicineId'] as String,
        medicineName: map['medicineName'] as String,
        scheduledAt: DateTime.parse(map['scheduledAt'] as String),
        taken: map['taken'] as bool? ?? false,
        takenAt: map['takenAt'] != null ? DateTime.tryParse(map['takenAt'].toString()) : null,
      );
}
