import 'package:flutter_test/flutter_test.dart';

import 'package:claros_team/features/plans/models/plan.dart';
import 'package:claros_team/features/plans/providers/plans_provider.dart';
import 'package:claros_team/features/plans/services/plans_service.dart';

/// Fake service that emits a fixed plan list (never touches Firestore).
class _FakePlansService implements PlansService {
  _FakePlansService(this._plans);
  final List<Plan> _plans;

  @override
  Stream<List<Plan>> recentPlans({int days = 90}) => Stream.value(_plans);

  @override
  dynamic noSuchMethod(Invocation invocation) => Future.value();
}

Participant _p(String uid, String name) => Participant(uid: uid, name: name);

Plan _plan({
  required String id,
  required PlanType type,
  required PlanStatus status,
  required DateTime date,
  double? distanceKm,
  List<Participant> going = const [],
}) =>
    Plan(
      id: id,
      type: type,
      title: '',
      notes: '',
      date: date,
      createdBy: 'admin',
      createdByName: 'Admin',
      status: status,
      distanceKm: distanceKm,
      going: going,
      createdAt: date,
    );

void main() {
  final now = DateTime.now();
  final thisMonth = DateTime(now.year, now.month, 2);

  group('PlansProvider stats', () {
    late PlansProvider provider;

    setUp(() async {
      provider = PlansProvider(
        service: _FakePlansService([
          _plan(
            id: 'a',
            type: PlanType.hiking,
            status: PlanStatus.completed,
            date: thisMonth,
            distanceKm: 8,
            going: [_p('u1', 'Ada'), _p('u2', 'Bo')],
          ),
          _plan(
            id: 'b',
            type: PlanType.futsal,
            status: PlanStatus.completed,
            date: thisMonth,
            going: [_p('u1', 'Ada')],
          ),
          _plan(
            id: 'c',
            type: PlanType.run,
            status: PlanStatus.upcoming,
            date: now.add(const Duration(days: 3)),
            going: [_p('u2', 'Bo')],
          ),
        ]),
      );
      provider.init();
      await Future.delayed(Duration.zero); // let the stream emit
    });

    test('splits upcoming and completed', () {
      expect(provider.upcoming.length, 1);
      expect(provider.upcoming.first.id, 'c');
      expect(provider.completed.length, 2);
    });

    test('monthly participation counts attended of total', () {
      expect(provider.totalThisMonth, 2);
      expect(provider.joinedThisMonth('u1'), 2); // both completed
      expect(provider.joinedThisMonth('u2'), 1); // only the hike
      expect(provider.participationPct('u1'), 1.0);
      expect(provider.participationPct('u2'), 0.5);
    });

    test('most active is the top participant', () {
      expect(provider.mostActive?.uid, 'u1');
      expect(provider.mostActive?.value, 2);
    });

    test('distance leaderboard only credits distance-type plans', () {
      // Only the hike (8km) counts; futsal has no distance.
      expect(provider.myDistanceThisMonth('u1'), 8);
      expect(provider.myDistanceThisMonth('u2'), 8);
      expect(provider.teamDistanceThisMonth, 16);
    });
  });
}
