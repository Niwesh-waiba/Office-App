/// A single Outlook/Microsoft-365 calendar event, as returned by the Graph
/// `/me/calendarView` endpoint. Times are parsed into local `DateTime`s.
class CalendarEvent {
  final String id;
  final String subject;
  final DateTime start;
  final DateTime end;
  final bool isAllDay;
  final String? location;
  final String? organizer;
  final String? webLink;
  final String? onlineMeetingUrl;
  final bool isCancelled;

  const CalendarEvent({
    required this.id,
    required this.subject,
    required this.start,
    required this.end,
    this.isAllDay = false,
    this.location,
    this.organizer,
    this.webLink,
    this.onlineMeetingUrl,
    this.isCancelled = false,
  });

  /// The calendar day this event belongs to (midnight, local), used as the
  /// grouping key for the month grid.
  DateTime get day => DateTime(start.year, start.month, start.day);

  /// Graph returns times as `{ dateTime, timeZone }`. We request everything in
  /// UTC (`Prefer: outlook.timezone="UTC"`), so [asUtc] timed events are parsed
  /// as UTC and converted to the device's local zone. All-day events carry a
  /// bare calendar date that must NOT be shifted by an offset, so those are read
  /// as plain local wall-clock dates.
  static DateTime _parseGraphDate(Map<String, dynamic>? node,
      {required bool asUtc}) {
    final raw = node?['dateTime'] as String?;
    if (raw == null) return DateTime.now();
    final p = DateTime.tryParse(raw);
    if (p == null) return DateTime.now();
    if (!asUtc) {
      return DateTime(p.year, p.month, p.day, p.hour, p.minute, p.second);
    }
    return DateTime.utc(p.year, p.month, p.day, p.hour, p.minute, p.second)
        .toLocal();
  }

  factory CalendarEvent.fromGraph(Map<String, dynamic> m) {
    final loc = m['location'] as Map<String, dynamic>?;
    final org = m['organizer'] as Map<String, dynamic>?;
    final orgName =
        (org?['emailAddress'] as Map<String, dynamic>?)?['name'] as String?;
    final online = m['onlineMeeting'] as Map<String, dynamic>?;
    final allDay = (m['isAllDay'] as bool?) ?? false;
    return CalendarEvent(
      id: (m['id'] as String?) ?? '',
      subject: ((m['subject'] as String?)?.trim().isNotEmpty ?? false)
          ? (m['subject'] as String).trim()
          : '(No title)',
      start: _parseGraphDate(m['start'] as Map<String, dynamic>?,
          asUtc: !allDay),
      end: _parseGraphDate(m['end'] as Map<String, dynamic>?, asUtc: !allDay),
      isAllDay: allDay,
      location: (loc?['displayName'] as String?)?.trim().isNotEmpty == true
          ? (loc!['displayName'] as String).trim()
          : null,
      organizer: orgName,
      webLink: m['webLink'] as String?,
      onlineMeetingUrl: online?['joinUrl'] as String?,
      isCancelled: (m['isCancelled'] as bool?) ?? false,
    );
  }
}
