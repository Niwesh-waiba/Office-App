import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_collections.dart';
import '../models/daily_status.dart';
import '../models/lunch_poll.dart';
import '../models/notice.dart';

class DashboardService {
  DashboardService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<DailyStatus?> getTodayStatus(String uid) async {
    final id = DailyStatus.docId(uid, DateTime.now());
    final col = _db.collection(FirestoreCollections.dailyStatus);
    final doc = await col.doc(id).get();
    return doc.exists ? DailyStatus.fromDoc(doc) : null;
  }

  Future<void> setTodayStatus(String uid, StatusType status) async {
    final now = DateTime.now();
    final id = DailyStatus.docId(uid, now);
    final entry = DailyStatus(uid: uid, status: status, date: now);
    await _db
        .collection(FirestoreCollections.dailyStatus)
        .doc(id)
        .set(entry.toMap());
  }

  Future<void> clearTodayStatus(String uid) async {
    final id = DailyStatus.docId(uid, DateTime.now());
    await _db.collection(FirestoreCollections.dailyStatus).doc(id).delete();
  }

  Stream<List<Notice>> noticesStream({int limit = 10}) {
    return _db
        .collection(FirestoreCollections.notices)
        .orderBy('pinned', descending: true)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((s) => s.docs
            .map((d) => Notice.fromDoc(d as DocumentSnapshot<Map<String, dynamic>>))
            .toList());
  }

  Future<void> postNotice(Notice notice, String authorId) async {
    await _db
        .collection(FirestoreCollections.notices)
        .add(notice.toMap(authorId));
  }

  Future<void> deleteNotice(String id) async {
    await _db.collection(FirestoreCollections.notices).doc(id).delete();
  }

  Future<void> setNoticePinned(String id, bool pinned) async {
    await _db
        .collection(FirestoreCollections.notices)
        .doc(id)
        .update({'pinned': pinned});
  }

  Stream<LunchPoll?> todayPollStream() {
    final id = LunchPoll.todayId();
    return _db
        .collection(FirestoreCollections.lunchPolls)
        .doc(id)
        .snapshots()
        .map((s) => s.exists
            ? LunchPoll.fromDoc(s)
            : null);
  }

  /// Create today's poll only if one doesn't already exist (a transaction with
  /// create-only semantics) so an accidental re-create can't wipe existing
  /// votes. Throws [StateError] if a poll already exists for today.
  Future<void> createPoll(LunchPoll poll, String createdByUid) async {
    final ref =
        _db.collection(FirestoreCollections.lunchPolls).doc(poll.id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (snap.exists) {
        throw StateError('A poll already exists for today.');
      }
      tx.set(ref, poll.toMap(createdByUid));
    });
  }

  Future<void> setPollClosed(String pollId, bool closed) async {
    await _db
        .collection(FirestoreCollections.lunchPolls)
        .doc(pollId)
        .update({'closed': closed});
  }

  Future<void> deletePoll(String pollId) async {
    await _db.collection(FirestoreCollections.lunchPolls).doc(pollId).delete();
  }

  /// Toggle a vote. Pass [optionId] = null to simply retract the user's vote.
  Future<void> vote({
    required String pollId,
    required String uid,
    String? optionId,
    String? previousOptionId,
  }) async {
    final ref = _db.collection(FirestoreCollections.lunchPolls).doc(pollId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = Map<String, dynamic>.from(snap.data() as Map);
      if (data['closed'] == true) {
        throw StateError('This poll is closed.');
      }
      final options = (data['options'] as List)
          .map((o) => Map<String, dynamic>.from(o as Map))
          .toList();
      for (final o in options) {
        final votes = List<String>.from(o['votes'] as List? ?? []);
        if (o['id'] == previousOptionId) votes.remove(uid);
        if (optionId != null && o['id'] == optionId && !votes.contains(uid)) {
          votes.add(uid);
        }
        o['votes'] = votes;
      }
      tx.update(ref, {'options': options});
    });
  }
}
