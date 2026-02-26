import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_profile.dart';
import '../models/medicine.dart';
import '../models/medicine_log.dart';
import '../models/daily_health_log.dart';

class FirestoreService {
  static final _firestore = FirebaseFirestore.instance;
  static const _users = 'users';
  static const _medicines = 'medicines';
  static const _medicineLogs = 'medicineLogs';
  static const _dailyHealthLogs = 'dailyHealthLogs';

  static Future<UserProfile?> getUserProfile(String uid) async {
    try {
      final doc = await _firestore.collection(_users).doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return UserProfile.fromMap({...doc.data()!, 'uid': uid});
      }
    } catch (_) {}
    return null;
  }

  static Future<void> setUserProfile(UserProfile profile) async {
    await _firestore.collection(_users).doc(profile.uid).set(profile.toMap());
  }

  static Future<void> updateUserDependency(String uid, String category) async {
    await _firestore.collection(_users).doc(uid).set({
      'dependencyCategory': category,
      'lastAssessmentAt': DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));
  }

  static Stream<List<Medicine>> medicinesStream(String userId) {
    return _firestore
        .collection(_medicines)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Medicine.fromMap(d.id, d.data())).toList());
  }

  static Future<String> addMedicine(Medicine medicine) async {
    final ref = await _firestore.collection(_medicines).add(medicine.toMap());
    return ref.id;
  }

  static Future<void> updateMedicine(Medicine medicine) async {
    if (medicine.id == null) return;
    await _firestore.collection(_medicines).doc(medicine.id).update(medicine.toMap());
  }

  static Future<void> deleteMedicine(String id) async {
    await _firestore.collection(_medicines).doc(id).delete();
  }

  static Future<void> addMedicineLog(MedicineLog log) async {
    await _firestore.collection(_medicineLogs).add(log.toMap());
  }

  static Future<void> markLogTaken(String logId, DateTime takenAt) async {
    await _firestore.collection(_medicineLogs).doc(logId).update({
      'taken': true,
      'takenAt': takenAt.toIso8601String(),
    });
  }

  static Stream<List<MedicineLog>> medicineLogsStream(String userId, [int limit = 200]) {
    return _firestore
        .collection(_medicineLogs)
        .where('userId', isEqualTo: userId)
        .orderBy('scheduledAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map((d) => MedicineLog.fromMap(d.id, d.data())).toList());
  }

  static Future<List<UserProfile>> getAllUsers() async {
    final snap = await _firestore.collection(_users).get();
    return snap.docs.map((d) => UserProfile.fromMap({...d.data(), 'uid': d.id})).toList();
  }

  // Daily health log: one doc per user per day (docId = '$userId_$dateKey')
  static String _dailyLogDocId(String userId, String dateKey) => '${userId}_$dateKey';

  static Future<DailyHealthLog?> getDailyHealthLog(String userId, DateTime date) async {
    final log = DailyHealthLog(userId: userId, date: date);
    final docId = _dailyLogDocId(userId, log.dateKey);
    try {
      final doc = await _firestore.collection(_dailyHealthLogs).doc(docId).get();
      if (doc.exists && doc.data() != null) {
        return DailyHealthLog.fromMap(doc.id, doc.data()!);
      }
    } catch (_) {}
    return null;
  }

  static Stream<DailyHealthLog?> dailyHealthLogStream(String userId, DateTime date) {
    final dateKey =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final docId = _dailyLogDocId(userId, dateKey);
    return _firestore.collection(_dailyHealthLogs).doc(docId).snapshots().map((doc) {
      if (doc.exists && doc.data() != null) {
        return DailyHealthLog.fromMap(doc.id, doc.data()!);
      }
      return null;
    });
  }

  static Future<void> setDailyHealthLog(DailyHealthLog log) async {
    final docId = _dailyLogDocId(log.userId, log.dateKey);
    await _firestore.collection(_dailyHealthLogs).doc(docId).set(log.toMap());
  }

  /// Fetches daily health logs for the last [days] days (including today).
  static Future<List<DailyHealthLog>> getDailyHealthLogsLastDays(
      String userId, int days) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final refs = <DocumentReference>[];
    for (int i = 0; i < days; i++) {
      final d = today.subtract(Duration(days: i));
      final key =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      refs.add(_firestore.collection(_dailyHealthLogs).doc('${userId}_$key'));
    }
    final snaps = await Future.wait(refs.map((r) => r.get()));
    final list = <DailyHealthLog>[];
    for (final snap in snaps) {
      final data = snap.data();
      if (snap.exists && data != null) {
        list.add(DailyHealthLog.fromMap(snap.id, data as Map<String, dynamic>));
      }
    }
    list.sort((a, b) => b.dateKey.compareTo(a.dateKey));
    return list;
  }
}
