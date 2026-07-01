import 'package:cloud_firestore/cloud_firestore.dart';

class PollOption {
  final String id;
  final String label;
  final List<String> votes;

  const PollOption({
    required this.id,
    required this.label,
    required this.votes,
  });

  bool hasVoted(String uid) => votes.contains(uid);
  int get voteCount => votes.length;

  factory PollOption.fromMap(Map<String, dynamic> m) => PollOption(
        id: m['id'] as String? ?? '',
        label: m['label'] as String? ?? '',
        votes: List<String>.from(m['votes'] as List? ?? []),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'votes': votes,
      };
}

class LunchPoll {
  final String id;
  final String date;
  final String createdByName;
  final List<PollOption> options;
  final bool closed;
  final DateTime createdAt;

  const LunchPoll({
    required this.id,
    required this.date,
    required this.createdByName,
    required this.options,
    required this.createdAt,
    this.closed = false,
  });

  static String todayId() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  String? userVoteId(String uid) {
    for (final o in options) {
      if (o.hasVoted(uid)) return o.id;
    }
    return null;
  }

  int get totalVotes => options.fold(0, (acc, o) => acc + o.voteCount);

  factory LunchPoll.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return LunchPoll(
      id: doc.id,
      date: d['date'] as String? ?? '',
      createdByName: d['createdByName'] as String? ?? '',
      options: (d['options'] as List? ?? [])
          .map((o) => PollOption.fromMap(Map<String, dynamic>.from(o as Map)))
          .toList(),
      closed: d['closed'] as bool? ?? false,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap(String createdByUid) => {
        'date': date,
        'createdBy': createdByUid,
        'createdByName': createdByName,
        'options': options.map((o) => o.toMap()).toList(),
        'closed': closed,
        'createdAt': FieldValue.serverTimestamp(),
      };
}
