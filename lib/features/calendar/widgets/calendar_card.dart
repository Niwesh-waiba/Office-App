import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/eyebrow.dart';
import '../models/calendar_event.dart';
import '../providers/calendar_provider.dart';

/// Home-screen Outlook calendar: a month grid with event markers plus the
/// selected day's agenda. Renders the grid unconditionally and adapts the lower
/// section to the connection / loading / error / events state.
class CalendarCard extends StatelessWidget {
  const CalendarCard({super.key});

  @override
  Widget build(BuildContext context) {
    final cal = context.watch<CalendarProvider>();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HeaderRow(cal: cal),
          const SizedBox(height: 16),
          const _WeekdayRow(),
          const SizedBox(height: 4),
          _MonthGrid(cal: cal),
          const SizedBox(height: 14),
          Divider(color: AppGlass.border(_isDark(context)), height: 1),
          const SizedBox(height: 14),
          _AgendaSection(cal: cal),
        ],
      ),
    );
  }

  static bool _isDark(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark;
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.cal});
  final CalendarProvider cal;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isThisMonth = _sameMonth(cal.visibleMonth, DateTime.now());
    return Row(
      children: [
        const Eyebrow('Calendar', icon: Icons.calendar_month_rounded),
        const Spacer(),
        if (!isThisMonth)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: GestureDetector(
              onTap: cal.goToToday,
              child: Text('Today',
                  style: AppText.eyebrow(context, color: AppColors.teal)),
            ),
          ),
        _NavBtn(icon: Icons.chevron_left_rounded, onTap: cal.previousMonth),
        SizedBox(
          width: 130,
          child: Text(
            DateFormat('MMMM yyyy').format(cal.visibleMonth),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: scheme.onSurface, fontWeight: FontWeight.w600),
          ),
        ),
        _NavBtn(icon: Icons.chevron_right_rounded, onTap: cal.nextMonth),
      ],
    );
  }
}

class _NavBtn extends StatelessWidget {
  const _NavBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: onTap,
      radius: 22,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(icon,
            size: 24, color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}

class _WeekdayRow extends StatelessWidget {
  const _WeekdayRow();
  static const _labels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Center(
              child: Text(_labels[i],
                  style: TextStyle(
                    fontFamily: AppText.label,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: (i == 0 || i == 6)
                        ? muted.withValues(alpha: 0.7)
                        : muted,
                  )),
            ),
          ),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.cal});
  final CalendarProvider cal;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(cal.visibleMonth.year, cal.visibleMonth.month, 1);
    final gridStart = first.subtract(Duration(days: first.weekday % 7));
    final days = List.generate(42, (i) => gridStart.add(Duration(days: i)));

    return Column(
      children: [
        for (var w = 0; w < 6; w++)
          Row(
            children: [
              for (var d = 0; d < 7; d++)
                Expanded(
                  child: _DayCell(
                    day: days[w * 7 + d],
                    cal: cal,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.cal});
  final DateTime day;
  final CalendarProvider cal;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final inMonth = day.month == cal.visibleMonth.month;
    final isToday = _isSameDay(day, DateTime.now());
    final isSelected = _isSameDay(day, cal.selectedDay);
    final count = cal.eventCountFor(day);

    final Color numColor;
    if (isSelected) {
      numColor = AppColors.bgDeep;
    } else if (!inMonth) {
      numColor = scheme.onSurfaceVariant.withValues(alpha: 0.4);
    } else if (isToday) {
      numColor = AppColors.onLight(context, AppColors.teal);
    } else {
      numColor = scheme.onSurface;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => cal.selectDay(day),
      child: Container(
        height: 44,
        alignment: Alignment.center,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isSelected ? AppColors.teal : Colors.transparent,
            border: (isToday && !isSelected)
                ? Border.all(color: AppColors.teal.withValues(alpha: 0.8), width: 1.5)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('${day.day}',
                  style: TextStyle(
                    fontFamily: AppText.label,
                    fontSize: 13,
                    fontWeight:
                        (isToday || isSelected) ? FontWeight.w700 : FontWeight.w500,
                    color: numColor,
                  )),
              const SizedBox(height: 2),
              _Dots(count: count, onSelected: isSelected),
            ],
          ),
        ),
      ),
    );
  }
}

/// Up to three event dots under a day number.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.onSelected});
  final int count;
  final bool onSelected;

  @override
  Widget build(BuildContext context) {
    if (count == 0) return const SizedBox(height: 4);
    final color = onSelected ? AppColors.bgDeep : AppColors.gold;
    final shown = count.clamp(1, 3);
    return SizedBox(
      height: 4,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < shown; i++) ...[
            if (i > 0) const SizedBox(width: 2),
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ],
        ],
      ),
    );
  }
}

class _AgendaSection extends StatelessWidget {
  const _AgendaSection({required this.cal});
  final CalendarProvider cal;

  @override
  Widget build(BuildContext context) {
    // Not connected to Outlook → prompt to connect.
    if (cal.state == OutlookState.needsConnect) {
      return _ConnectPrompt(cal: cal);
    }

    final selected = cal.selectedDay;
    final label = DateFormat('EEEE, d MMMM').format(selected);
    final events = cal.selectedDayEvents;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600)),
            ),
            if (cal.loading)
              const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: AppColors.teal))
            else if (events.isNotEmpty)
              Text('${events.length} event${events.length == 1 ? '' : 's'}',
                  style: AppText.eyebrow(context)),
          ],
        ),
        const SizedBox(height: 10),
        if (cal.error != null)
          _InlineError(message: cal.error!, onRetry: cal.load)
        else if (events.isEmpty && !cal.loading)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text('No events',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          )
        else
          ...events.map((e) => _EventTile(event: e)),
      ],
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.event});
  final CalendarEvent event;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final time = event.isAllDay
        ? 'All day'
        : DateFormat('h:mm a').format(event.start);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 3,
            height: 38,
            margin: const EdgeInsets.only(top: 2, right: 12),
            decoration: BoxDecoration(
              color: AppColors.teal,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.subject,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .bodyLarge
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(time, style: AppText.eyebrow(context)),
                    if (event.location != null) ...[
                      Text('  ·  ', style: AppText.eyebrow(context)),
                      Flexible(
                        child: Text(event.location!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.eyebrow(context)),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (event.onlineMeetingUrl != null)
            Padding(
              padding: const EdgeInsets.only(left: 8, top: 2),
              child: Icon(Icons.videocam_rounded,
                  size: 18, color: scheme.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}

class _ConnectPrompt extends StatelessWidget {
  const _ConnectPrompt({required this.cal});
  final CalendarProvider cal;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Icon(Icons.event_available_rounded,
            size: 34, color: AppColors.teal.withValues(alpha: 0.8)),
        const SizedBox(height: 10),
        Text('Connect your Outlook calendar',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text('See your Microsoft 365 events right here on home.',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant)),
        const SizedBox(height: 14),
        cal.loading
            ? const Padding(
                padding: EdgeInsets.all(6),
                child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.teal)),
              )
            : FilledButton.icon(
                onPressed: cal.connect,
                icon: const Icon(Icons.link_rounded, size: 18),
                label: const Text('Connect Outlook'),
              ),
      ],
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(message,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.error)),
        ),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    );
  }
}

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool _sameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;
