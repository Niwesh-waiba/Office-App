import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_collections.dart';
import '../models/plan.dart';

class PlansService {
  PlansService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(FirestoreCollections.plans);

  /// Plans dated within the last [days] (and any future ones), oldest first.
  Stream<List<Plan>> recentPlans({int days = 90}) {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return _col
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(cutoff))
        .orderBy('date')
        .snapshots()
        .map((s) => s.docs.map(Plan.fromDoc).toList());
  }

  Future<void> createPlan(Plan plan) => _col.add(plan.toCreateMap());

  /// Add or remove the current user from a plan's RSVP list.
  /// A transaction touching only `going` keeps it safe under concurrent RSVPs.
  Future<void> toggleRsvp(String planId, Participant me) async {
    final ref = _col.doc(planId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = snap.data()!;
      // Only an open plan accepts RSVP changes.
      if ((data['status'] as String?) != 'upcoming') {
        throw StateError('This plan is no longer open.');
      }
      final going = ((data['going'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final idx = going.indexWhere((e) => e['uid'] == me.uid);
      if (idx >= 0) {
        going.removeAt(idx);
      } else {
        going.add(me.toMap());
      }
      tx.update(ref, {'going': going});
    });
  }

  /// Edit an existing plan's details (admin). Never touches `going`/`status`.
  Future<void> updatePlan(
    String planId, {
    required PlanType type,
    required String title,
    required String notes,
    required DateTime date,
  }) =>
      _col.doc(planId).update({
        'type': type.id,
        'title': title,
        'notes': notes,
        'date': Timestamp.fromDate(date),
      });

  Future<void> completePlan(String planId, {double? distanceKm}) {
    final data = <String, dynamic>{
      'status': 'completed',
      'completedAt': FieldValue.serverTimestamp(),
    };
    if (distanceKm != null) data['distanceKm'] = distanceKm;
    return _col.doc(planId).update(data);
  }

  /// Re-open a completed/cancelled plan back to upcoming.
  Future<void> reopenPlan(String planId) => _col.doc(planId).update({
        'status': 'upcoming',
        'distanceKm': null,
        'completedAt': null,
      });

  Future<void> cancelPlan(String planId) =>
      _col.doc(planId).update({'status': 'cancelled'});

  Future<void> deletePlan(String planId) => _col.doc(planId).delete();
}
