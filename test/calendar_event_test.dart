import 'package:flutter_test/flutter_test.dart';

import 'package:claros_team/features/calendar/models/calendar_event.dart';

void main() {
  group('CalendarEvent.fromGraph', () {
    test('parses a timed event from UTC into local time', () {
      final e = CalendarEvent.fromGraph({
        'id': 'abc',
        'subject': 'Standup',
        'isAllDay': false,
        'start': {'dateTime': '2026-07-31T09:30:00.0000000', 'timeZone': 'UTC'},
        'end': {'dateTime': '2026-07-31T10:00:00.0000000', 'timeZone': 'UTC'},
        'location': {'displayName': 'Room 1'},
        'organizer': {
          'emailAddress': {'name': 'Alex'}
        },
      });

      // 09:30 UTC converted to local == the same instant expressed locally.
      final expectedStart =
          DateTime.utc(2026, 7, 31, 9, 30).toLocal();
      expect(e.subject, 'Standup');
      expect(e.start, expectedStart);
      expect(e.location, 'Room 1');
      expect(e.organizer, 'Alex');
      expect(e.isAllDay, false);
    });

    test('all-day event keeps its calendar date (no timezone shift)', () {
      final e = CalendarEvent.fromGraph({
        'id': 'd1',
        'subject': 'Company holiday',
        'isAllDay': true,
        'start': {'dateTime': '2026-08-01T00:00:00.0000000', 'timeZone': 'UTC'},
        'end': {'dateTime': '2026-08-02T00:00:00.0000000', 'timeZone': 'UTC'},
      });

      expect(e.isAllDay, true);
      // The day bucket must be Aug 1 regardless of the device's UTC offset.
      expect(e.day, DateTime(2026, 8, 1));
    });

    test('missing subject falls back to a placeholder', () {
      final e = CalendarEvent.fromGraph({
        'id': 'x',
        'isAllDay': false,
        'start': {'dateTime': '2026-07-31T12:00:00.0000000'},
        'end': {'dateTime': '2026-07-31T12:30:00.0000000'},
      });
      expect(e.subject, '(No title)');
    });
  });
}
