import 'package:flutter/foundation.dart';

import '../../../core/services/graph_token_store.dart';
import '../../auth/services/auth_service.dart';
import '../models/calendar_event.dart';
import '../services/graph_calendar_service.dart';

/// Whether we can currently read the user's Outlook calendar.
enum OutlookState {
  /// Haven't tried yet this session.
  unknown,

  /// Have (or can silently get) a Graph token — events load.
  connected,

  /// Signed in without Microsoft / no Graph access — show a Connect button.
  needsConnect,
}

/// Drives the home-screen Outlook calendar: which month is visible, which day
/// is selected, the events for the visible range, and the connection state.
class CalendarProvider extends ChangeNotifier {
  CalendarProvider({
    required AuthService auth,
    GraphCalendarService? service,
    DateTime? now,
  })  : _auth = auth,
        _service = service ?? GraphCalendarService() {
    final today = now ?? DateTime.now();
    _selectedDay = _dateOnly(today);
    _visibleMonth = DateTime(today.year, today.month);
  }

  final AuthService _auth;
  final GraphCalendarService _service;

  late DateTime _visibleMonth; // first of the visible month
  late DateTime _selectedDay; // midnight, local
  final Map<DateTime, List<CalendarEvent>> _byDay = {};
  OutlookState _state = OutlookState.unknown;
  bool _loading = false;
  String? _error;
  bool _started = false;

  DateTime get visibleMonth => _visibleMonth;
  DateTime get selectedDay => _selectedDay;
  OutlookState get state => _state;
  bool get loading => _loading;
  String? get error => _error;
  bool get everConnected => GraphTokenStore.instance.everConnected;

  List<CalendarEvent> eventsFor(DateTime day) => _byDay[_dateOnly(day)] ?? const [];
  bool hasEvents(DateTime day) => (_byDay[_dateOnly(day)]?.isNotEmpty) ?? false;
  int eventCountFor(DateTime day) => _byDay[_dateOnly(day)]?.length ?? 0;
  List<CalendarEvent> get selectedDayEvents => eventsFor(_selectedDay);

  /// Idempotent first load (safe from initState on every tab re-entry).
  void init() {
    if (_started) return;
    _started = true;
    load();
  }

  // ---- Navigation --------------------------------------------------------

  void selectDay(DateTime day) {
    final d = _dateOnly(day);
    if (d == _selectedDay) return;
    _selectedDay = d;
    // Selecting a day in an adjacent month follows into that month.
    if (d.year != _visibleMonth.year || d.month != _visibleMonth.month) {
      _visibleMonth = DateTime(d.year, d.month);
      notifyListeners();
      load();
    } else {
      notifyListeners();
    }
  }

  void previousMonth() => _jumpMonth(-1);
  void nextMonth() => _jumpMonth(1);

  void goToToday() {
    final today = _dateOnly(DateTime.now());
    _selectedDay = today;
    final sameMonth = today.year == _visibleMonth.year &&
        today.month == _visibleMonth.month;
    _visibleMonth = DateTime(today.year, today.month);
    notifyListeners();
    if (!sameMonth) load();
  }

  void _jumpMonth(int delta) {
    _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    notifyListeners();
    load();
  }

  // ---- Data --------------------------------------------------------------

  /// (Re)load events for the visible month's grid range. Also used for
  /// pull-to-refresh.
  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();

    String? token = await _auth.ensureGraphToken();
    if (token == null) {
      _state = OutlookState.needsConnect;
      _loading = false;
      notifyListeners();
      return;
    }

    final range = _gridRange(_visibleMonth);
    try {
      List<CalendarEvent> events;
      try {
        events = await _service.fetchEvents(
            token: token, start: range.$1, end: range.$2);
      } on GraphAuthException {
        // Cached token was rejected — force a fresh one and retry once.
        token = await _auth.refreshGraphToken();
        if (token == null) {
          _state = OutlookState.needsConnect;
          _loading = false;
          notifyListeners();
          return;
        }
        events = await _service.fetchEvents(
            token: token, start: range.$1, end: range.$2);
      }
      _ingest(events);
      _state = OutlookState.connected;
    } catch (e) {
      if (kDebugMode) debugPrint('calendar load error: $e');
      _error = "Couldn't load your calendar";
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Link/obtain Microsoft access for a user who signed in another way.
  Future<void> connect() async {
    _loading = true;
    _error = null;
    notifyListeners();
    final ok = await _auth.connectOutlook();
    if (!ok) {
      _state = OutlookState.needsConnect;
      _loading = false;
      notifyListeners();
      return;
    }
    await load();
  }

  void _ingest(List<CalendarEvent> events) {
    _byDay.clear();
    for (final e in events) {
      // An event can span days; bucket it under each day it covers within a
      // sane bound (all-day/multi-day events show on every covered date).
      final firstDay = _dateOnly(e.start);
      final lastDay = _dateOnly(e.isAllDay
          ? e.end.subtract(const Duration(seconds: 1)) // Graph end is exclusive
          : e.end);
      var d = firstDay;
      var guard = 0;
      while (!d.isAfter(lastDay) && guard < 60) {
        (_byDay[d] ??= []).add(e);
        d = d.add(const Duration(days: 1));
        guard++;
      }
    }
  }

  /// Full 6-week grid range [start, endExclusive) covering the month, so
  /// leading/trailing days from adjacent months also get event markers.
  (DateTime, DateTime) _gridRange(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    // Sunday-start grid: Dart weekday Mon=1..Sun=7; Sun%7==0.
    final gridStart = first.subtract(Duration(days: first.weekday % 7));
    final gridEnd = gridStart.add(const Duration(days: 42));
    return (gridStart, gridEnd);
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }
}
