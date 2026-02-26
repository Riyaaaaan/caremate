class UserProfile {
  final String uid;
  final String name;
  final int age;
  final String email;
  final String? dependencyCategory; // Independent | Moderately Dependent | Highly Dependent
  final DateTime? lastAssessmentAt;

  UserProfile({
    required this.uid,
    required this.name,
    required this.age,
    required this.email,
    this.dependencyCategory,
    this.lastAssessmentAt,
  });

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'age': age,
        'email': email,
        'dependencyCategory': dependencyCategory,
        'lastAssessmentAt': lastAssessmentAt?.toIso8601String(),
      };

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    final uid = map['uid']?.toString();
    if (uid == null || uid.isEmpty) {
      throw ArgumentError('UserProfile requires uid');
    }
    return UserProfile(
      uid: uid,
      name: (map['name']?.toString() ?? '').trim().isEmpty ? 'User' : map['name']!.toString().trim(),
      age: (map['age'] is int) ? map['age'] as int : int.tryParse(map['age'].toString()) ?? 0,
      email: (map['email']?.toString() ?? '').trim().isEmpty ? '' : map['email']!.toString().trim(),
      dependencyCategory: map['dependencyCategory'] as String?,
      lastAssessmentAt: map['lastAssessmentAt'] != null
          ? DateTime.tryParse(map['lastAssessmentAt'].toString())
          : null,
    );
  }
}
