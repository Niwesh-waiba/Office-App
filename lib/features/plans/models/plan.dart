import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// The kinds of team activity a plan can be.
enum PlanType { futsal, cricksal, hiking, bikeRide, nightOut, run, other }

extension PlanTypeMeta on PlanType {
  String get id => switch (this) {
        PlanType.futsal => 'futsal',
        PlanType.cricksal => 'cricksal',
        PlanType.hiking => 'hiking',
        PlanType.bikeRide => 'bike_ride',
        PlanType.nightOut => 'night_out',
        PlanType.run => 'run',
        PlanType.other => 'other',
      };

  String get label => switch (this) {
        PlanType.futsal => 'Futsal',
        PlanType.cricksal => 'Cricksal',
        PlanType.hiking => 'Hiking',
        PlanType.bikeRide => 'Bike Ride',
        PlanType.nightOut => 'Night Out',
        PlanType.run => 'Run / Walk',
        PlanType.other => 'Other',
      };

  IconData get icon => switch (this) {
        PlanType.futsal => Icons.sports_soccer_rounded,
        PlanType.cricksal => Icons.sports_cricket_rounded,
        PlanType.hiking => Icons.hiking_rounded,
        PlanType.bikeRide => Icons.directions_bike_rounded,
        PlanType.nightOut => Icons.nightlife_rounded,
        PlanType.run => Icons.directions_run_rounded,
        PlanType.other => Icons.event_rounded,
      };

  // On-brand Aurora accents — the icon + label disambiguate the activity, so
  // a few brand hues are reused rather than introducing off-palette colors.
  Color get color => switch (this) {
        PlanType.futsal => const Color(0xFF2FE6C6), // teal
        PlanType.cricksal => const Color(0xFF5BC8E0), // cyan
        PlanType.hiking => const Color(0xFF46D98A), // green
        PlanType.bikeRide => const Color(0xFFE0B36A), // gold
        PlanType.nightOut => const Color(0xFFD9C18B), // gold soft
        PlanType.run => const Color(0xFF0FA98E), // teal dark
        PlanType.other => const Color(0xFF6FD0C0), // aqua
      };

  /// Whether a distance (km) is meaningful for this activity.
  bool get isDistance =>
      this == PlanType.hiking || this == PlanType.bikeRide || this == PlanType.run;

  static PlanType fromId(String? v) => switch (v) {
        'futsal' => PlanType.futsal,
        'cricksal' => PlanType.cricksal,
        'hiking' => PlanType.hiking,
        'bike_ride' => PlanType.bikeRide,
        'night_out' => PlanType.nightOut,
        'run' => PlanType.run,
        _ => PlanType.other,
      };
}

enum PlanStatus { upcoming, completed, cancelled }

PlanStatus _statusFromId(String? v) => switch (v) {
      'completed' => PlanStatus.completed,
      'cancelled' => PlanStatus.cancelled,
      _ => PlanStatus.upcoming,
    };

String _statusId(PlanStatus s) => s.name;

/// A teammate who RSVP'd to a plan.
class Participant {
  const Participant({required this.uid, required this.name, this.photoUrl});
  final String uid;
  final String name;
  final String? photoUrl;

  factory Participant.fromMap(Map<String, dynamic> m) => Participant(
        uid: m['uid'] as String? ?? '',
        name: m['name'] as String? ?? '',
        photoUrl: m['photoUrl'] as String?,
      );

  Map<String, dynamic> toMap() =>
      {'uid': uid, 'name': name, 'photoUrl': photoUrl};
}

class Plan {
  final String id;
  final PlanType type;
  final String title;
  final String notes;
  final DateTime date;
  final String createdBy;
  final String createdByName;
  final PlanStatus status;
  final double? distanceKm;
  final List<Participant> going;
  final DateTime createdAt;

  const Plan({
    required this.id,
    required this.type,
    required this.title,
    required this.notes,
    required this.date,
    required this.createdBy,
    required this.createdByName,
    required this.status,
    required this.going,
    required this.createdAt,
    this.distanceKm,
  });

  bool isGoing(String uid) => going.any((p) => p.uid == uid);
  int get goingCount => going.length;

  /// Scheduled time is in the past.
  bool get isPast => date.isBefore(DateTime.now());

  /// Still 'upcoming' but its time has passed — awaiting an admin to wrap up.
  bool get isOverdue => status == PlanStatus.upcoming && isPast;

  factory Plan.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Plan(
      id: doc.id,
      type: PlanTypeMeta.fromId(d['type'] as String?),
      title: d['title'] as String? ?? '',
      notes: d['notes'] as String? ?? '',
      date: (d['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdBy: d['createdBy'] as String? ?? '',
      createdByName: d['createdByName'] as String? ?? '',
      status: _statusFromId(d['status'] as String?),
      distanceKm: (d['distanceKm'] as num?)?.toDouble(),
      going: (d['going'] as List? ?? [])
          .map((e) => Participant.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toCreateMap() => {
        'type': type.id,
        'title': title,
        'notes': notes,
        'date': Timestamp.fromDate(date),
        'createdBy': createdBy,
        'createdByName': createdByName,
        'status': _statusId(PlanStatus.upcoming),
        'distanceKm': null,
        'going': going.map((p) => p.toMap()).toList(),
        'createdAt': FieldValue.serverTimestamp(),
      };
}
