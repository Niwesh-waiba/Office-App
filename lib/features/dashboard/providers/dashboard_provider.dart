import 'package:flutter/foundation.dart';
import 'dart:async';

import '../../../core/app_messenger.dart';
import '../models/daily_status.dart';
import '../models/lunch_poll.dart';
import '../models/notice.dart';
import '../services/dashboard_service.dart';

class DashboardProvider extends ChangeNotifier {
  DashboardProvider({DashboardService? service})
      : _service = service ?? DashboardService();

  final DashboardService _service;

  StatusType? _todayStatus;
  List<Notice> _notices = [];
  LunchPoll? _todayPoll;
  bool _loadingStatus = false;
  bool _postingNotice = false;

  StatusType? get todayStatus => _todayStatus;
  List<Notice> get notices => _notices;
  LunchPoll? get todayPoll => _todayPoll;
  bool get loadingStatus => _loadingStatus;
  bool get postingNotice => _postingNotice;

  StreamSubscription<List<Notice>>? _noticesSub;
  StreamSubscription<LunchPoll?>? _pollSub;
  bool _started = false;

  /// Idempotent: subscribes once. Safe to call from initState on every
  /// tab re-entry. Use [refresh] for an explicit pull-to-refresh.
  void init(String uid) {
    if (_started) return;
    _started = true;
    _loadTodayStatus(uid);
    _noticesSub = _service.noticesStream().listen(
      (list) { _notices = list; notifyListeners(); },
      onError: (e) { if (kDebugMode) debugPrint('noticesStream error: $e'); },
    );
    _pollSub = _service.todayPollStream().listen(
      (poll) { _todayPoll = poll; notifyListeners(); },
      onError: (e) { if (kDebugMode) debugPrint('pollStream error: $e'); },
    );
  }

  /// Re-reads today's status (notices & poll are already live streams).
  Future<void> refresh(String uid) => _loadTodayStatus(uid);

  @override
  void dispose() {
    _noticesSub?.cancel();
    _pollSub?.cancel();
    super.dispose();
  }

  Future<void> _loadTodayStatus(String uid) async {
    _loadingStatus = true;
    notifyListeners();
    try {
      final result = await _service.getTodayStatus(uid);
      _todayStatus = result?.status;
    } catch (e) {
      if (kDebugMode) debugPrint('getTodayStatus error: $e');
    } finally {
      _loadingStatus = false;
      notifyListeners();
    }
  }

  Future<void> setStatus(String uid, StatusType status) async {
    if (uid.isEmpty) return;
    final previous = _todayStatus;
    _todayStatus = status; // optimistic
    notifyListeners();
    try {
      await _service.setTodayStatus(uid, status);
    } catch (e) {
      _todayStatus = previous; // revert on failure
      notifyListeners();
      if (kDebugMode) debugPrint('setStatus error: $e');
      AppMessenger.error("Couldn't update your status");
    }
  }

  /// Tapping the already-selected status clears it for today.
  Future<void> clearStatus(String uid) async {
    if (uid.isEmpty) return;
    final previous = _todayStatus;
    _todayStatus = null;
    notifyListeners();
    try {
      await _service.clearTodayStatus(uid);
    } catch (e) {
      _todayStatus = previous;
      notifyListeners();
      AppMessenger.error("Couldn't clear your status");
    }
  }

  Future<void> postNotice({
    required String uid,
    required String authorName,
    required String title,
    required String body,
  }) async {
    if (uid.isEmpty) return;
    _postingNotice = true;
    notifyListeners();
    try {
      final notice = Notice(
        id: '',
        title: title,
        body: body,
        authorName: authorName,
        createdAt: DateTime.now(),
      );
      await _service.postNotice(notice, uid);
      AppMessenger.success('Notice posted');
    } catch (e) {
      if (kDebugMode) debugPrint('postNotice error: $e');
      AppMessenger.error("Couldn't post notice");
    } finally {
      _postingNotice = false;
      notifyListeners();
    }
  }

  Future<void> deleteNotice(String id) async {
    try {
      await _service.deleteNotice(id);
      AppMessenger.success('Notice deleted');
    } catch (e) {
      AppMessenger.error("Couldn't delete notice");
    }
  }

  Future<void> setNoticePinned(String id, bool pinned) async {
    try {
      await _service.setNoticePinned(id, pinned);
      AppMessenger.success(pinned ? 'Notice pinned' : 'Notice unpinned');
    } catch (e) {
      AppMessenger.error("Couldn't update notice");
    }
  }

  Future<void> createPoll({
    required String uid,
    required String authorName,
    required List<String> options,
  }) async {
    if (uid.isEmpty) return;
    final poll = LunchPoll(
      id: LunchPoll.todayId(),
      date: LunchPoll.todayId(),
      createdByName: authorName,
      options: options
          .asMap()
          .entries
          .map((e) => PollOption(
                id: 'opt_${e.key}', // stable id, independent of label
                label: e.value,
                votes: [],
              ))
          .toList(),
      createdAt: DateTime.now(),
    );
    try {
      await _service.createPoll(poll, uid);
      AppMessenger.success('Poll created');
    } on StateError {
      AppMessenger.info('A poll already exists for today');
    } catch (e) {
      if (kDebugMode) debugPrint('createPoll error: $e');
      AppMessenger.error("Couldn't create poll");
    }
  }

  /// Toggle a vote: re-tapping your current choice retracts it.
  Future<void> vote({
    required String uid,
    required String optionId,
  }) async {
    if (uid.isEmpty) return;
    final poll = _todayPoll;
    if (poll == null) return;
    if (poll.closed) {
      AppMessenger.info('This poll is closed');
      return;
    }
    final previous = poll.userVoteId(uid);
    final retract = previous == optionId;
    try {
      await _service.vote(
        pollId: poll.id,
        uid: uid,
        optionId: retract ? null : optionId,
        previousOptionId: previous,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('vote error: $e');
      AppMessenger.error('Vote failed — check your connection');
    }
  }

  Future<void> closePoll(bool closed) async {
    final poll = _todayPoll;
    if (poll == null) return;
    try {
      await _service.setPollClosed(poll.id, closed);
      AppMessenger.success(closed ? 'Poll closed' : 'Poll reopened');
    } catch (e) {
      AppMessenger.error("Couldn't update poll");
    }
  }

  Future<void> deletePoll() async {
    final poll = _todayPoll;
    if (poll == null) return;
    try {
      await _service.deletePoll(poll.id);
      AppMessenger.success('Poll deleted');
    } catch (e) {
      AppMessenger.error("Couldn't delete poll");
    }
  }
}
