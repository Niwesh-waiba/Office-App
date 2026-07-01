import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_collections.dart';
import '../../auth/models/app_user.dart';
import '../../dashboard/models/daily_status.dart';

class TeamService {
  TeamService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// All team members, ordered by name.
  Stream<List<AppUser>> usersStream() {
    return _db
        .collection(FirestoreCollections.users)
        .orderBy('name')
        .snapshots()
        .map((s) => s.docs.map(AppUser.fromDoc).toList());
  }

  /// Every daily_status doc written for today, keyed by uid.
  Stream<Map<String, StatusType>> todayStatusesStream() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    return _db
        .collection(FirestoreCollections.dailyStatus)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('date', isLessThan: Timestamp.fromDate(end))
        .snapshots()
        .map((s) {
      final map = <String, StatusType>{};
      for (final doc in s.docs) {
        final status = DailyStatus.fromDoc(doc);
        map[status.uid] = status.status;
      }
      return map;
    });
  }
}
