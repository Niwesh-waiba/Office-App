import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/calendar_event.dart';

/// Thrown when Graph rejects the token (401/403) so callers can trigger a
/// reauth-and-retry instead of surfacing a generic error.
class GraphAuthException implements Exception {
  const GraphAuthException(this.statusCode);
  final int statusCode;
  @override
  String toString() => 'GraphAuthException($statusCode)';
}

/// Reads Outlook events from Microsoft Graph. Stateless — the caller supplies a
/// valid access token per call.
class GraphCalendarService {
  GraphCalendarService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  static const _base = 'https://graph.microsoft.com/v1.0';

  /// Events overlapping [start, end) via the calendarView endpoint (which
  /// expands recurring series into individual occurrences). Sorted by start.
  Future<List<CalendarEvent>> fetchEvents({
    required String token,
    required DateTime start,
    required DateTime end,
  }) async {
    final params = {
      'startDateTime': start.toUtc().toIso8601String(),
      'endDateTime': end.toUtc().toIso8601String(),
      r'$select':
          'id,subject,start,end,isAllDay,location,organizer,webLink,onlineMeeting,isCancelled',
      r'$orderby': 'start/dateTime',
      r'$top': '200',
    };
    final uri = Uri.parse('$_base/me/calendarView').replace(
      queryParameters: params,
    );

    final res = await _client.get(uri, headers: {
      'Authorization': 'Bearer $token',
      // Ask Graph for UTC (a name it always recognizes); the client converts
      // timed events to the device's local zone.
      'Prefer': 'outlook.timezone="UTC"',
    });

    if (res.statusCode == 401 || res.statusCode == 403) {
      throw GraphAuthException(res.statusCode);
    }
    if (res.statusCode != 200) {
      throw Exception('Graph calendarView failed (${res.statusCode})');
    }

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (body['value'] as List?) ?? const [];
    return list
        .map((e) => CalendarEvent.fromGraph(Map<String, dynamic>.from(e as Map)))
        .where((e) => !e.isCancelled)
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
  }

  void dispose() => _client.close();
}
