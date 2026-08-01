import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/responsive.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/status_style.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../auth/providers/auth_provider.dart';
import '../../calendar/providers/calendar_provider.dart';
import '../../calendar/widgets/calendar_card.dart';
import '../../plans/models/plan.dart';
import '../../plans/providers/plans_provider.dart';
import '../models/daily_status.dart';
import '../models/lunch_poll.dart';
import '../models/notice.dart';
import '../providers/dashboard_provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uid = context.read<AuthProvider>().user?.uid ?? '';
      context.read<DashboardProvider>().init(uid);
      context.read<PlansProvider>().init();
      context.read<CalendarProvider>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final dashboard = context.watch<DashboardProvider>();
    final plans = context.watch<PlansProvider>();
    final user = auth.user;
    final uid = user?.uid ?? '';
    final dark = Theme.of(context).brightness == Brightness.dark;
    final isAdmin = user?.isAdmin == true;
    final nextPlan = plans.upcoming.isEmpty ? null : plans.upcoming.first;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButtonLocation: const FrameFabLocation(),
      floatingActionButton: user?.isAdmin == true
          ? FloatingActionButton.extended(
              onPressed: () => _showAdminActions(context),
              backgroundColor: AppColors.teal,
              foregroundColor: AppColors.bgDeep,
              icon: const Icon(Icons.add),
              label: const Text('Create'),
            )
          : null,
      body: RefreshIndicator(
        color: AppColors.teal,
        backgroundColor: dark ? AppColors.surfaceSheet : Colors.white,
        onRefresh: () => context.read<DashboardProvider>().refresh(uid),
        child: LayoutBuilder(builder: (context, box) {
          final header = EntranceFade(
            child: _Header(
              name: user?.name ?? '',
              photoUrl: user?.photoUrl,
              hasNotices: dashboard.notices.isNotEmpty,
              onBell: () => _showNotices(context, isAdmin: isAdmin),
            ),
          );
          final statusCard = EntranceFade(
            delay: const Duration(milliseconds: 70),
            child: _StatusCard(
              current: dashboard.todayStatus,
              loading: dashboard.loadingStatus,
              onSelect: (s) {
                HapticFeedback.selectionClick();
                context.read<DashboardProvider>().setStatus(uid, s);
              },
              onClear: () {
                HapticFeedback.selectionClick();
                context.read<DashboardProvider>().clearStatus(uid);
              },
            ),
          );
          final upNext = nextPlan == null
              ? null
              : EntranceFade(
                  delay: const Duration(milliseconds: 110),
                  child: _UpNextCard(
                    plan: nextPlan,
                    uid: uid,
                    onRsvp: () {
                      HapticFeedback.selectionClick();
                      final u = context.read<AuthProvider>().user;
                      if (u == null) return;
                      context.read<PlansProvider>().toggleRsvp(
                            nextPlan.id,
                            Participant(
                                uid: u.uid, name: u.name, photoUrl: u.photoUrl),
                          );
                    },
                  ),
                );
          final statRow = EntranceFade(
            delay: const Duration(milliseconds: 150),
            child: _StatRow(
              km: plans.myDistanceThisMonth(uid),
              joined: plans.joinedThisMonth(uid),
              upcoming: plans.upcomingCount,
            ),
          );
          final poll = EntranceFade(
            delay: const Duration(milliseconds: 200),
            child: _LunchPollCard(
              poll: dashboard.todayPoll,
              uid: uid,
              isAdmin: isAdmin,
              onCreate: () => _showCreatePollSheet(context),
              onVote: (optionId) {
                HapticFeedback.selectionClick();
                context
                    .read<DashboardProvider>()
                    .vote(uid: uid, optionId: optionId);
              },
              onToggleClosed: (closed) =>
                  context.read<DashboardProvider>().closePoll(closed),
              onDelete: () => _confirmDeletePoll(context),
            ),
          );
          final notices = EntranceFade(
            delay: const Duration(milliseconds: 250),
            child: _NoticesSection(
              notices: dashboard.notices,
              isAdmin: isAdmin,
              onCreate: () => _showPostNoticeSheet(context),
              onPin: (n) => context
                  .read<DashboardProvider>()
                  .setNoticePinned(n.id, !n.pinned),
              onDelete: (n) => _confirmDeleteNotice(context, n),
            ),
          );
          const calendar = EntranceFade(
            delay: Duration(milliseconds: 180),
            child: CalendarCard(),
          );

          final topPad = MediaQuery.of(context).padding.top;
          if (box.maxWidth < Breakpoints.twoColumn) {
            // Phone / narrow: the classic single feed, width-capped on tablets.
            return ListView(
              padding: frameInsets(box.maxWidth,
                  maxWidth: Breakpoints.feed, top: topPad + 16),
              children: [
                header,
                const SizedBox(height: 22),
                statusCard,
                if (upNext != null) ...[const SizedBox(height: 14), upNext],
                const SizedBox(height: 14),
                statRow,
                const SizedBox(height: 22),
                calendar,
                const SizedBox(height: 22),
                poll,
                const SizedBox(height: 26),
                notices,
              ],
            );
          }

          // Desktop: header across the top, then a two-column board —
          // actions (status, up next, poll) left; overview (stats,
          // notices) right.
          return ListView(
              padding: frameInsets(box.maxWidth,
                  horizontal: 32, top: topPad + 28),
              children: [
                header,
                const SizedBox(height: 28),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 7,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          statusCard,
                          if (upNext != null) ...[
                            const SizedBox(height: 18),
                            upNext,
                          ],
                          const SizedBox(height: 18),
                          poll,
                        ],
                      ),
                    ),
                    const SizedBox(width: 22),
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          statRow,
                          const SizedBox(height: 22),
                          calendar,
                          const SizedBox(height: 22),
                          notices,
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            );
        }),
      ),
    );
  }

  // ---- admin sheets (re-skinned, same behaviour) ------------------------

  void _showNotices(BuildContext context, {required bool isAdmin}) {
    final dashboard = context.read<DashboardProvider>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => ListenableBuilder(
        listenable: dashboard,
        builder: (ctx, _) {
          final notices = dashboard.notices;
          return Padding(
            padding: EdgeInsets.fromLTRB(
                20, 4, 20, MediaQuery.of(ctx).padding.bottom + 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 14, left: 4),
                  child: Eyebrow('All Notices'),
                ),
                if (notices.isEmpty)
                  const EmptyState(
                    icon: Icons.campaign_outlined,
                    title: 'No notices yet',
                    compact: true,
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: notices.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _NoticeCard(
                        notices[i],
                        isAdmin: isAdmin,
                        onPin: () => dashboard.setNoticePinned(
                            notices[i].id, !notices[i].pinned),
                        onDelete: () => _confirmDeleteNotice(context, notices[i]),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDeleteNotice(BuildContext context, Notice notice) async {
    final dashboard = context.read<DashboardProvider>();
    final ok = await _confirm(context,
        title: 'Delete notice?',
        message: '“${notice.title}” will be removed for everyone.',
        confirmLabel: 'Delete');
    if (ok) dashboard.deleteNotice(notice.id);
  }

  Future<void> _confirmDeletePoll(BuildContext context) async {
    final dashboard = context.read<DashboardProvider>();
    final ok = await _confirm(context,
        title: 'Delete poll?',
        message: "Today's lunch poll and all its votes will be removed.",
        confirmLabel: 'Delete');
    if (ok) dashboard.deletePoll();
  }

  Future<bool> _confirm(BuildContext context,
      {required String title,
      required String message,
      required String confirmLabel}) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFF6B6B),
                foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  void _showAdminActions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.campaign_rounded, color: AppColors.teal),
              title: const Text('Post a notice'),
              subtitle: const Text('Share an update with the team'),
              onTap: () {
                Navigator.pop(ctx);
                _showPostNoticeSheet(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.restaurant_menu_rounded,
                  color: AppColors.gold),
              title: const Text('Create lunch poll'),
              subtitle: const Text("Let the team vote on today's lunch"),
              onTap: () {
                Navigator.pop(ctx);
                _showCreatePollSheet(context);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showPostNoticeSheet(BuildContext context) {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    final auth = context.read<AuthProvider>();
    final dashboard = context.read<DashboardProvider>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 8,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Post Notice', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Title'),
                textCapitalization: TextCapitalization.sentences),
            const SizedBox(height: 12),
            TextField(
                controller: bodyCtrl,
                decoration: const InputDecoration(labelText: 'Message'),
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences),
            const SizedBox(height: 20),
            FilledButton(
              style:
                  FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                await dashboard.postNotice(
                  uid: auth.user?.uid ?? '',
                  authorName: auth.user?.name ?? '',
                  title: titleCtrl.text.trim(),
                  body: bodyCtrl.text.trim(),
                );
              },
              child: const Text('Post notice'),
            ),
          ],
        ),
      ),
    );
  }

  void _showCreatePollSheet(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final dashboard = context.read<DashboardProvider>();
    final controllers = [TextEditingController(), TextEditingController()];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 8,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text("Today's Lunch Poll",
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('Add at least 2 options',
                  style: Theme.of(ctx).textTheme.bodySmall),
              const SizedBox(height: 16),
              ...controllers.asMap().entries.map((e) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      controller: e.value,
                      decoration:
                          InputDecoration(labelText: 'Option ${e.key + 1}'),
                      textCapitalization: TextCapitalization.words,
                    ),
                  )),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Add option'),
                  onPressed: () =>
                      setSheet(() => controllers.add(TextEditingController())),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50)),
                onPressed: () async {
                  final opts = controllers
                      .map((c) => c.text.trim())
                      .where((t) => t.isNotEmpty)
                      .toList();
                  if (opts.length < 2) return;
                  Navigator.pop(ctx);
                  await dashboard.createPoll(
                    uid: auth.user?.uid ?? '',
                    authorName: auth.user?.name ?? '',
                    options: opts,
                  );
                },
                child: const Text('Create poll'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(
      {required this.name,
      required this.photoUrl,
      required this.hasNotices,
      required this.onBell});
  final String name;
  final String? photoUrl;
  final bool hasNotices;
  final VoidCallback onBell;

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    final first = name.split(' ').first;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Eyebrow(greeting),
              const SizedBox(height: 6),
              Text('${first.isEmpty ? 'there' : first}.',
                  style: Theme.of(context).textTheme.displaySmall),
            ],
          ),
        ),
        _GlassIcon(
            icon: Icons.notifications_none_rounded,
            dot: hasNotices,
            onTap: onBell),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.teal.withValues(alpha: 0.5), width: 1.5),
          ),
          child: UserAvatar(name: name, photoUrl: photoUrl, radius: 22),
        ),
      ],
    );
  }
}

class _GlassIcon extends StatelessWidget {
  const _GlassIcon({required this.icon, this.dot = false, this.onTap});
  final IconData icon;
  final bool dot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return MouseRegion(
      cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
      child: GestureDetector(
      onTap: onTap,
      child: Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppGlass.fill(dark),
        border: Border.all(color: AppGlass.border(dark)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(icon, size: 21, color: Theme.of(context).colorScheme.onSurface),
          if (dot)
            Positioned(
              top: 11,
              right: 12,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                    color: AppColors.gold, shape: BoxShape.circle),
              ),
            ),
        ],
      ),
      ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard(
      {required this.current,
      required this.loading,
      required this.onSelect,
      required this.onClear});

  final StatusType? current;
  final bool loading;
  final ValueChanged<StatusType> onSelect;
  final VoidCallback onClear;

  String get _line => switch (current) {
        StatusType.inOffice => "You're in the Office",
        StatusType.remote => 'Working Remotely',
        StatusType.out => 'On Leave today',
        null => 'Set your status',
      };

  @override
  Widget build(BuildContext context) {
    return AppCard(
      blur: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Eyebrow('Today'),
              const Spacer(),
              Text(DateFormat('EEE, d MMM').format(DateTime.now()),
                  style: AppText.eyebrow(context)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(_line,
                    style: Theme.of(context).textTheme.titleLarge),
              ),
              if (current != null && !loading)
                Text('Tap to clear', style: AppText.eyebrow(context)),
            ],
          ),
          const SizedBox(height: 16),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            Row(
              children: [
                for (final s in StatusType.values) ...[
                  Expanded(
                    child: _StatusSegment(
                      type: s,
                      selected: current == s,
                      onTap: () => current == s ? onClear() : onSelect(s),
                    ),
                  ),
                  if (s != StatusType.values.last) const SizedBox(width: 10),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _UpNextCard extends StatelessWidget {
  const _UpNextCard(
      {required this.plan, required this.uid, required this.onRsvp});
  final Plan plan;
  final String uid;
  final VoidCallback onRsvp;

  @override
  Widget build(BuildContext context) {
    final going = plan.isGoing(uid);
    final rel = _relLabel(plan.date);
    final overdue = plan.date.isBefore(DateTime.now());
    final soon =
        !overdue && plan.date.difference(DateTime.now()).inHours < 3;
    final relColor = (soon || overdue) ? AppColors.gold : AppColors.teal;
    final title = plan.title.isEmpty ? plan.type.label : plan.title;

    return AppCard(
      blur: true,
      glowColor: AppColors.teal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Eyebrow('Up Next'),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: relColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: relColor.withValues(alpha: 0.4)),
                ),
                child: Text(rel,
                    style: TextStyle(
                        fontFamily: AppText.label,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: AppColors.onLight(context, relColor))),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: plan.type.color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border:
                      Border.all(color: plan.type.color.withValues(alpha: 0.4)),
                ),
                child: Icon(plan.type.icon,
                    color: AppColors.onLight(context, plan.type.color), size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 2),
                    Text(DateFormat('EEE, d MMM · h:mm a').format(plan.date),
                        style: AppText.eyebrow(context)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(plan.goingCount == 0 ? 'No one yet' : '${plan.goingCount} going',
                  style: AppText.eyebrow(context)),
              const Spacer(),
              going
                  ? OutlinedButton.icon(
                      onPressed: onRsvp,
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text("You're in"),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.onLight(context, AppColors.teal),
                        side: BorderSide(
                            color: AppColors.teal.withValues(alpha: 0.6)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999)),
                      ),
                    )
                  : FilledButton(
                      onPressed: onRsvp,
                      style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999)),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 22, vertical: 10)),
                      child: const Text("I'm in"),
                    ),
            ],
          ),
        ],
      ),
    );
  }

  String _relLabel(DateTime d) {
    final now = DateTime.now();
    final diff = d.difference(now);
    if (diff.isNegative) return 'Overdue';
    if (diff.inHours < 3) return 'Soon';
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final days = day.difference(today).inDays;
    if (days == 0) return 'Today';
    if (days == 1) return 'Tomorrow';
    return 'In $days days';
  }
}

class _StatusSegment extends StatelessWidget {
  const _StatusSegment(
      {required this.type, required this.selected, required this.onTap});
  final StatusType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final st = StatusStyle.of(type);
    final base = st.color;
    final fg = AppColors.onLight(context, base); // legible on light surfaces
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: selected
              ? base.withValues(alpha: 0.16)
              : (dark
                  ? Colors.white.withValues(alpha: 0.04)
                  : Colors.black.withValues(alpha: 0.03)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? base.withValues(alpha: 0.7) : AppGlass.border(dark),
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                      color: base.withValues(alpha: 0.28),
                      blurRadius: 16,
                      spreadRadius: -4,
                      offset: const Offset(0, 6))
                ]
              : null,
        ),
        child: Column(
          children: [
            Icon(st.icon,
                size: 22,
                color: selected
                    ? fg
                    : Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height: 7),
            Text(st.label,
                style: TextStyle(
                  fontFamily: AppText.label,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? fg
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                )),
          ],
        ),
      ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow(
      {required this.km, required this.joined, required this.upcoming});
  final double km;
  final int joined;
  final int upcoming;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
            child: _StatCard(
                label: 'This Month',
                value: km.toStringAsFixed(km % 1 == 0 ? 0 : 1),
                unit: 'km')),
        const SizedBox(width: 12),
        Expanded(
            child: _StatCard(
                label: 'Plans', value: '$joined', unit: 'joined')),
        const SizedBox(width: 12),
        Expanded(
            child: _StatCard(
                label: 'Upcoming', value: '$upcoming', unit: 'events')),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard(
      {required this.label, required this.value, required this.unit});
  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(label),
          const SizedBox(height: 12),
          RichText(
            text: TextSpan(children: [
              TextSpan(
                  text: value,
                  style: AppText.serif(26,
                      color: Theme.of(context).colorScheme.onSurface)),
              TextSpan(
                  text: ' $unit',
                  style: TextStyle(
                      fontFamily: AppText.label,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ]),
          ),
        ],
      ),
    );
  }
}

class _LunchPollCard extends StatelessWidget {
  const _LunchPollCard(
      {required this.poll,
      required this.uid,
      required this.isAdmin,
      required this.onCreate,
      required this.onVote,
      required this.onToggleClosed,
      required this.onDelete});
  final LunchPoll? poll;
  final String uid;
  final bool isAdmin;
  final VoidCallback onCreate;
  final ValueChanged<String> onVote;
  final ValueChanged<bool> onToggleClosed;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = poll;
    final closed = p?.closed == true;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Eyebrow('Today’s Lunch Poll',
                  icon: Icons.restaurant_menu_rounded),
              const Spacer(),
              if (closed) ...[
                const _MiniPill(label: 'Closed', color: AppColors.gold),
                const SizedBox(width: 8),
              ],
              if (p != null)
                Text('${p.totalVotes} votes', style: AppText.eyebrow(context)),
              if (p != null && isAdmin)
                _AdminMenu(
                  items: [
                    _MenuItem(
                      value: 'toggle',
                      icon: closed
                          ? Icons.lock_open_rounded
                          : Icons.lock_outline_rounded,
                      label: closed ? 'Reopen poll' : 'Close poll',
                    ),
                    const _MenuItem(
                      value: 'delete',
                      icon: Icons.delete_outline_rounded,
                      label: 'Delete poll',
                      danger: true,
                    ),
                  ],
                  onSelected: (v) {
                    if (v == 'toggle') onToggleClosed(!closed);
                    if (v == 'delete') onDelete();
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (p == null)
            Column(
              children: [
                EmptyState(
                  icon: Icons.how_to_vote_outlined,
                  title: 'No poll yet today',
                  subtitle: isAdmin
                      ? 'Start one and let the team vote.'
                      : 'Check back when an admin starts one.',
                  compact: true,
                ),
                if (isAdmin)
                  FilledButton.tonalIcon(
                    onPressed: onCreate,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Create poll'),
                  ),
              ],
            )
          else
            ...p.options.map((o) => _PollOption(
                  option: o,
                  total: p.totalVotes,
                  selected: p.userVoteId(uid) == o.id,
                  locked: closed,
                  onTap: () => onVote(o.id),
                )),
        ],
      ),
    );
  }
}

/// Small rounded status pill (e.g. "Closed").
class _MiniPill extends StatelessWidget {
  const _MiniPill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(label,
          style: TextStyle(
              fontFamily: AppText.label,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: AppColors.onLight(context, color))),
    );
  }
}

class _MenuItem {
  const _MenuItem(
      {required this.value,
      required this.icon,
      required this.label,
      this.danger = false});
  final String value;
  final IconData icon;
  final String label;
  final bool danger;
}

/// A glassy "⋯" overflow menu shared by the poll and notice cards.
class _AdminMenu extends StatelessWidget {
  const _AdminMenu({required this.items, required this.onSelected});
  final List<_MenuItem> items;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PopupMenuButton<String>(
      tooltip: 'Manage',
      icon: Icon(Icons.more_horiz_rounded, color: scheme.onSurfaceVariant),
      padding: EdgeInsets.zero,
      onSelected: onSelected,
      itemBuilder: (ctx) => items
          .map((it) => PopupMenuItem<String>(
                value: it.value,
                child: Row(
                  children: [
                    Icon(it.icon,
                        size: 19,
                        color: it.danger
                            ? const Color(0xFFFF6B6B)
                            : scheme.onSurface),
                    const SizedBox(width: 12),
                    Text(it.label,
                        style: TextStyle(
                            color: it.danger
                                ? const Color(0xFFFF6B6B)
                                : scheme.onSurface)),
                  ],
                ),
              ))
          .toList(),
    );
  }
}

class _PollOption extends StatelessWidget {
  const _PollOption(
      {required this.option,
      required this.total,
      required this.selected,
      required this.onTap,
      this.locked = false});
  final PollOption option;
  final int total;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0.0 : option.voteCount / total;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Opacity(
      opacity: locked && !selected ? 0.6 : 1,
      child: MouseRegion(
      cursor: locked ? MouseCursor.defer : SystemMouseCursors.click,
      child: GestureDetector(
      onTap: locked ? null : onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.teal.withValues(alpha: 0.7) : AppGlass.border(dark),
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: pct),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => FractionallySizedBox(
                widthFactor: v.clamp(0.0, 1.0),
                child: Container(
                    height: 46, color: AppColors.teal.withValues(alpha: 0.16)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked,
                      size: 18,
                      color: selected
                          ? AppColors.teal
                          : Theme.of(context).colorScheme.onSurfaceVariant),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(option.label,
                        style: TextStyle(
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w600)),
                  ),
                  Text('${(pct * 100).round()}%',
                      style: TextStyle(
                          fontFamily: AppText.label,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
      ),
    );
  }
}

class _NoticesSection extends StatelessWidget {
  const _NoticesSection(
      {required this.notices,
      required this.isAdmin,
      required this.onCreate,
      required this.onPin,
      required this.onDelete});
  final List<Notice> notices;
  final bool isAdmin;
  final VoidCallback onCreate;
  final ValueChanged<Notice> onPin;
  final ValueChanged<Notice> onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 12),
          child: Eyebrow('Notices'),
        ),
        if (notices.isEmpty)
          AppCard(
            child: Column(
              children: [
                EmptyState(
                  icon: Icons.campaign_outlined,
                  title: 'No notices yet',
                  subtitle: isAdmin
                      ? 'Post the first update for the team.'
                      : 'Team announcements will show up here.',
                  compact: true,
                ),
                if (isAdmin)
                  FilledButton.tonalIcon(
                    onPressed: onCreate,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Post notice'),
                  ),
              ],
            ),
          )
        else
          ...notices.map((n) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _NoticeCard(
                  n,
                  isAdmin: isAdmin,
                  onPin: () => onPin(n),
                  onDelete: () => onDelete(n),
                ),
              )),
      ],
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard(this.notice,
      {this.isAdmin = false, this.onPin, this.onDelete});
  final Notice notice;
  final bool isAdmin;
  final VoidCallback? onPin;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 6, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (notice.pinned) ...[
                const Icon(Icons.push_pin_rounded, size: 15, color: AppColors.gold),
                const SizedBox(width: 6),
              ],
              Expanded(
                  child: Padding(
                padding: EdgeInsets.only(top: isAdmin ? 6 : 0, right: isAdmin ? 0 : 10),
                child: Text(notice.title,
                    style: Theme.of(context).textTheme.titleMedium),
              )),
              if (isAdmin)
                _AdminMenu(
                  items: [
                    _MenuItem(
                      value: 'pin',
                      icon: notice.pinned
                          ? Icons.push_pin_outlined
                          : Icons.push_pin_rounded,
                      label: notice.pinned ? 'Unpin' : 'Pin to top',
                    ),
                    const _MenuItem(
                      value: 'delete',
                      icon: Icons.delete_outline_rounded,
                      label: 'Delete',
                      danger: true,
                    ),
                  ],
                  onSelected: (v) {
                    if (v == 'pin') onPin?.call();
                    if (v == 'delete') onDelete?.call();
                  },
                ),
            ],
          ),
          if (notice.body.isNotEmpty) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Text(notice.body,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant, height: 1.4)),
            ),
          ],
          const SizedBox(height: 10),
          Text('${notice.authorName} · ${_fmt(notice.createdAt)}',
              style: AppText.eyebrow(context)),
        ],
      ),
    );
  }

  String _fmt(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return DateFormat('d MMM').format(dt);
  }
}
