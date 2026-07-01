import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/app_messenger.dart';
import '../models/plan.dart';
import '../services/plans_service.dart';

/// A row in a leaderboard — [value] is a count (participation) or km (distance).
class RankRow {
  const RankRow({
    required this.uid,
    required this.name,
    required this.value,
    this.photoUrl,
  });
  final String uid;
  final String name;
  final String? photoUrl;
  final double value;
}

class PlansProvider extends ChangeNotifier {
  PlansProvider({PlansService? service})
      : _service = service ?? PlansService();

  final PlansService _service;

  List<Plan> _plans = [];
  bool _loaded = false;
  StreamSubscription<List<Plan>>? _sub;

  bool get loaded => _loaded;

  void init() {
    if (_sub != null) return;
    _sub = _service.recentPlans().listen(
      (list) {
        _plans = list;
        _loaded = true;
        notifyListeners();
      },
      onError: (e) {
        if (kDebugMode) debugPrint('recentPlans error: $e');
        _loaded = true;
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  // ---- Lists -------------------------------------------------------------

  List<Plan> get upcoming {
    final list =
        _plans.where((p) => p.status == PlanStatus.upcoming).toList()
          ..sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  List<Plan> get completed {
    final list =
        _plans.where((p) => p.status == PlanStatus.completed).toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  int get upcomingCount => upcoming.length;

  List<Plan> get _completedThisMonth {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month);
    return completed.where((p) => !p.date.isBefore(start)).toList();
  }

  // ---- Participation -----------------------------------------------------

  int get totalThisMonth => _completedThisMonth.length;

  int joinedThisMonth(String uid) =>
      _completedThisMonth.where((p) => p.isGoing(uid)).length;

  double participationPct(String uid) {
    final total = totalThisMonth;
    return total == 0 ? 0 : joinedThisMonth(uid) / total;
  }

  /// Teammate with the most attended plans this month, or null if none.
  RankRow? get mostActive {
    final board = participationLeaderboard;
    return board.isEmpty || board.first.value == 0 ? null : board.first;
  }

  List<RankRow> get participationLeaderboard =>
      _aggregate(_completedThisMonth, (_) => 1.0);

  // ---- Distance ----------------------------------------------------------

  List<RankRow> get distanceLeaderboard => _aggregate(
        _completedThisMonth
            .where((p) => p.type.isDistance && (p.distanceKm ?? 0) > 0),
        (p) => p.distanceKm ?? 0,
      );

  double myDistanceThisMonth(String uid) {
    final row = distanceLeaderboard.where((r) => r.uid == uid);
    return row.isEmpty ? 0 : row.first.value;
  }

  double get teamDistanceThisMonth =>
      distanceLeaderboard.fold(0.0, (a, r) => a + r.value);

  /// Sum [valueOf] across each plan's attendees, keyed by uid, sorted desc.
  List<RankRow> _aggregate(Iterable<Plan> plans, double Function(Plan) valueOf) {
    final byUid = <String, RankRow>{};
    for (final plan in plans) {
      final v = valueOf(plan);
      for (final p in plan.going) {
        final prev = byUid[p.uid];
        byUid[p.uid] = RankRow(
          uid: p.uid,
          name: p.name,
          photoUrl: p.photoUrl ?? prev?.photoUrl,
          value: (prev?.value ?? 0) + v,
        );
      }
    }
    final list = byUid.values.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return list;
  }

  // ---- Mutations (each surfaces success/failure via AppMessenger) --------

  Future<void> _run(Future<void> Function() op,
      {String? success, required String failure}) async {
    try {
      await op();
      if (success != null) AppMessenger.success(success);
    } catch (e) {
      if (kDebugMode) debugPrint('$failure: $e');
      AppMessenger.error(failure);
    }
  }

  Future<void> createPlan(Plan plan) {
    if (plan.createdBy.isEmpty) return Future.value();
    return _run(() => _service.createPlan(plan),
        success: 'Plan created', failure: "Couldn't create plan");
  }

  Future<void> updatePlan(
    String planId, {
    required PlanType type,
    required String title,
    required String notes,
    required DateTime date,
  }) =>
      _run(
          () => _service.updatePlan(planId,
              type: type, title: title, notes: notes, date: date),
          success: 'Plan updated',
          failure: "Couldn't update plan");

  Future<void> toggleRsvp(String planId, Participant me) {
    if (me.uid.isEmpty) return Future.value();
    return _run(() => _service.toggleRsvp(planId, me),
        failure: "Couldn't update your RSVP");
  }

  Future<void> completePlan(String planId, {double? distanceKm}) =>
      _run(() => _service.completePlan(planId, distanceKm: distanceKm),
          success: 'Plan completed', failure: "Couldn't complete plan");

  Future<void> reopenPlan(String planId) => _run(
      () => _service.reopenPlan(planId),
      success: 'Plan reopened',
      failure: "Couldn't reopen plan");

  Future<void> cancelPlan(String planId) => _run(
      () => _service.cancelPlan(planId),
      success: 'Plan cancelled',
      failure: "Couldn't cancel plan");

  Future<void> deletePlan(String planId) => _run(
      () => _service.deletePlan(planId),
      success: 'Plan deleted',
      failure: "Couldn't delete plan");
}
