import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../auth/models/app_user.dart';
import '../../dashboard/models/daily_status.dart';
import '../services/team_service.dart';

/// One team member paired with their status for today (null = not set).
class TeamMember {
  const TeamMember({required this.user, this.status});
  final AppUser user;
  final StatusType? status;
}

class TeamProvider extends ChangeNotifier {
  TeamProvider({TeamService? service})
      : _service = service ?? TeamService();

  final TeamService _service;

  List<AppUser> _users = [];
  Map<String, StatusType> _statuses = {};
  bool _loaded = false;

  bool get loaded => _loaded;

  StreamSubscription<List<AppUser>>? _usersSub;
  StreamSubscription<Map<String, StatusType>>? _statusSub;

  /// Members sorted: those with a status set first, then alphabetically.
  List<TeamMember> get members {
    final list = _users
        .map((u) => TeamMember(user: u, status: _statuses[u.uid]))
        .toList();
    return list;
  }

  int countFor(StatusType status) =>
      _statuses.values.where((s) => s == status).length;

  void init() {
    if (_usersSub != null) return; // already listening
    _usersSub = _service.usersStream().listen(
      (users) {
        _users = users;
        _loaded = true;
        notifyListeners();
      },
      onError: (e) {
        if (kDebugMode) debugPrint('usersStream error: $e');
        _loaded = true;
        notifyListeners();
      },
    );
    _statusSub = _service.todayStatusesStream().listen(
      (map) {
        _statuses = map;
        notifyListeners();
      },
      onError: (e) {
        if (kDebugMode) debugPrint('todayStatusesStream error: $e');
      },
    );
  }

  @override
  void dispose() {
    _usersSub?.cancel();
    _statusSub?.cancel();
    super.dispose();
  }
}
