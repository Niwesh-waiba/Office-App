import 'package:cloud_firestore/cloud_firestore.dart';

enum StatusType { inOffice, remote, out }

String _statusToString(StatusType s) => const {
      StatusType.inOffice: 'in_office',
      StatusType.remote: 'remote',
      StatusType.out: 'out',
    }[s]!;

StatusType _statusFromString(String? v) => const {
      'in_office': StatusType.inOffice,
      'remote': StatusType.remote,
      'out': StatusType.out,
    }[v] ??
    StatusType.inOffice;

class DailyStatus {
  final String uid;
  final StatusType status;
  final DateTime date;

  const DailyStatus({
    required this.uid,
    required this.status,
    required this.date,
  });

  static String docId(String uid, DateTime date) =>
      '${uid}_${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  factory DailyStatus.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return DailyStatus(
      uid: d['uid'] as String? ?? '',
      status: _statusFromString(d['status'] as String?),
      date: (d['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'status': _statusToString(status),
        'date': Timestamp.fromDate(date),
      };
}
