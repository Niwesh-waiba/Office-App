import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/app_messenger.dart';
import '../../../core/responsive.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/plan.dart';
import '../providers/plans_provider.dart';

enum _Board { participation, distance }

class PlansScreen extends StatefulWidget {
  const PlansScreen({super.key});

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  _Board _board = _Board.participation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PlansProvider>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    final plans = context.watch<PlansProvider>();
    final user = context.watch<AuthProvider>().user;
    final uid = user?.uid ?? '';
    final isAdmin = user?.isAdmin == true;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        titleSpacing: 0,
        // Match the title's inset to the width-capped body below it so it
        // doesn't sit orphaned at the pane edge on wide monitors.
        title: LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= Breakpoints.twoColumn;
          final pad = frameInsets(c.maxWidth,
              maxWidth: wide ? Breakpoints.wide : Breakpoints.feed,
              horizontal: wide ? 32 : 16,
              top: 0,
              bottom: 0);
          return Padding(
            padding: EdgeInsets.only(left: pad.left, right: pad.right),
            child: const Text('Activity'),
          );
        }),
      ),
      floatingActionButtonLocation: const FrameFabLocation(),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _showPlanSheet(context),
              backgroundColor: AppColors.teal,
              foregroundColor: AppColors.bgDeep,
              icon: const Icon(Icons.add),
              label: const Text('New plan'),
            )
          : null,
      body: !plans.loaded
          ? const Center(child: CircularProgressIndicator(color: AppColors.teal))
          : LayoutBuilder(builder: (context, box) {
              final hero = EntranceFade(
                child: _Hero(
                  joined: plans.joinedThisMonth(uid),
                  total: plans.totalThisMonth,
                  pct: plans.participationPct(uid),
                  distance: plans.myDistanceThisMonth(uid),
                  mostActive: plans.mostActive,
                ),
              );
              final upcoming = <Widget>[
                EntranceFade(
                  delay: const Duration(milliseconds: 60),
                  child: _SectionRow(
                      title: 'Upcoming',
                      trailing: '${plans.upcomingCount} planned'),
                ),
                if (plans.upcoming.isEmpty)
                  AppCard(
                    child: EmptyState(
                      icon: Icons.event_available_outlined,
                      title: 'No plans coming up',
                      subtitle: isAdmin
                          ? 'Tap “New plan” to rally the team.'
                          : 'An admin will post the next team activity.',
                      compact: true,
                    ),
                  )
                else
                  ...plans.upcoming.asMap().entries.map(
                        (e) => EntranceFade.staggered(
                          index: e.key,
                          baseMs: 70,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _PlanCard(
                              plan: e.value,
                              uid: uid,
                              isAdmin: isAdmin,
                              onRsvp: () => _rsvp(context, e.value),
                              onShowGoing: () => _showGoing(context, e.value),
                              onEdit: () => _showPlanSheet(context, existing: e.value),
                              onComplete: () => _completePlan(context, e.value),
                              onReopen: () =>
                                  context.read<PlansProvider>().reopenPlan(e.value.id),
                              onCancel: () => _confirmCancel(context, e.value),
                              onDelete: () => _confirmDelete(context, e.value),
                            ),
                          ),
                        ),
                      ),
              ];
              final leaderboard = <Widget>[
                const EntranceFade(
                  delay: Duration(milliseconds: 120),
                  child: Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 12),
                    child: Eyebrow('Leaderboard · this month'),
                  ),
                ),
                EntranceFade(
                  delay: const Duration(milliseconds: 140),
                  child: _leaderboard(context, plans, uid),
                ),
              ];
              final recent = <Widget>[
                if (plans.completed.isNotEmpty) ...[
                  const EntranceFade(
                    child: Padding(
                      padding: EdgeInsets.only(left: 4, bottom: 12),
                      child: Eyebrow('Recent'),
                    ),
                  ),
                  ...plans.completed.take(5).map((p) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _PlanCard(
                          plan: p,
                          uid: uid,
                          isAdmin: isAdmin,
                          onRsvp: () {},
                          onShowGoing: () => _showGoing(context, p),
                          onEdit: () {},
                          onComplete: () {},
                          onReopen: () =>
                              context.read<PlansProvider>().reopenPlan(p.id),
                          onCancel: () {},
                          onDelete: () => _confirmDelete(context, p),
                        ),
                      )),
                ],
              ];

              if (box.maxWidth < Breakpoints.twoColumn) {
                return ListView(
                  padding:
                      frameInsets(box.maxWidth, maxWidth: Breakpoints.feed),
                  children: [
                    hero,
                    const SizedBox(height: 24),
                    ...upcoming,
                    const SizedBox(height: 24),
                    ...leaderboard,
                    if (recent.isNotEmpty) const SizedBox(height: 24),
                    ...recent,
                  ],
                );
              }

              // Desktop: hero banner, then plans on the left and the
              // leaderboard alongside.
              return ListView(
                padding: frameInsets(box.maxWidth, horizontal: 32, top: 12),
                children: [
                  hero,
                  const SizedBox(height: 28),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 7,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ...upcoming,
                            if (recent.isNotEmpty) const SizedBox(height: 24),
                            ...recent,
                          ],
                        ),
                      ),
                      const SizedBox(width: 22),
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: leaderboard,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            }),
    );
  }

  void _rsvp(BuildContext context, Plan plan) {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;
    HapticFeedback.selectionClick();
    context.read<PlansProvider>().toggleRsvp(plan.id,
        Participant(uid: user.uid, name: user.name, photoUrl: user.photoUrl));
  }

  Widget _leaderboard(BuildContext context, PlansProvider plans, String uid) {
    final rows = _board == _Board.participation
        ? plans.participationLeaderboard
        : plans.distanceLeaderboard;
    return Column(
      children: [
        _SegToggle(
          left: 'Participation',
          right: 'Distance',
          isLeft: _board == _Board.participation,
          onChanged: (l) => setState(
              () => _board = l ? _Board.participation : _Board.distance),
        ),
        const SizedBox(height: 14),
        if (rows.isEmpty)
          const AppCard(
            child: EmptyState(
              icon: Icons.emoji_events_outlined,
              title: 'Nothing here yet',
              subtitle: 'Completed plans this month rank the team.',
              compact: true,
            ),
          )
        else
          ...rows.asMap().entries.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RankTile(
                  rank: e.key + 1,
                  row: e.value,
                  max: rows.first.value,
                  isDistance: _board == _Board.distance,
                  highlight: e.value.uid == uid,
                ),
              )),
      ],
    );
  }

  Future<void> _completePlan(BuildContext context, Plan plan) async {
    final provider = context.read<PlansProvider>();
    if (!plan.type.isDistance) {
      await provider.completePlan(plan.id);
      return;
    }
    final controller = TextEditingController();
    final km = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Complete plan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
                'How far did the team go on this ${plan.type.label.toLowerCase()}?',
                style: Theme.of(ctx).textTheme.bodyMedium),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))
              ],
              decoration:
                  const InputDecoration(labelText: 'Distance', suffixText: 'km'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(
                ctx, double.tryParse(controller.text.trim()) ?? 0),
            child: const Text('Complete'),
          ),
        ],
      ),
    );
    if (km != null) {
      await provider.completePlan(plan.id, distanceKm: km > 0 ? km : null);
    }
  }

  Future<void> _confirmDelete(BuildContext context, Plan plan) async {
    final provider = context.read<PlansProvider>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete plan?'),
        content: Text('“${_title(plan)}” will be removed for everyone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error,
                foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) await provider.deletePlan(plan.id);
  }

  void _showGoing(BuildContext context, Plan plan) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 4, 20, MediaQuery.of(ctx).padding.bottom + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 14, left: 4),
              child: Eyebrow('Going · ${plan.goingCount}'),
            ),
            if (plan.going.isEmpty)
              const EmptyState(
                icon: Icons.person_outline,
                title: 'No one yet',
                subtitle: 'Be the first to join.',
                compact: true,
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: plan.going.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 6),
                  itemBuilder: (_, i) {
                    final p = plan.going[i];
                    return ListTile(
                      leading: UserAvatar(
                          name: p.name, photoUrl: p.photoUrl, radius: 18),
                      title: Text(p.name.isEmpty ? 'Unknown' : p.name,
                          style: Theme.of(ctx).textTheme.titleSmall),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmCancel(BuildContext context, Plan plan) async {
    final provider = context.read<PlansProvider>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel plan?'),
        content: Text('“${_title(plan)}” will be marked cancelled.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel plan'),
          ),
        ],
      ),
    );
    if (ok == true) await provider.cancelPlan(plan.id);
  }

  void _showPlanSheet(BuildContext context, {Plan? existing}) {
    final user = context.read<AuthProvider>().user;
    final provider = context.read<PlansProvider>();
    final editing = existing != null;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    PlanType type = existing?.type ?? PlanType.futsal;
    DateTime when = existing?.date ?? DateTime.now().add(const Duration(hours: 2));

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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(editing ? 'Edit Plan' : 'New Plan',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 16),
                const Eyebrow('Activity'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: PlanType.values.map((tp) {
                    final sel = tp == type;
                    return ChoiceChip(
                      selected: sel,
                      onSelected: (_) => setSheet(() => type = tp),
                      avatar: Icon(tp.icon,
                          size: 18, color: sel ? Colors.white : tp.color),
                      label: Text(tp.label),
                      labelStyle: TextStyle(
                          color: sel ? Colors.white : null,
                          fontWeight: FontWeight.w600),
                      selectedColor: tp.color,
                      showCheckmark: false,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                TextField(
                    controller: titleCtrl,
                    decoration:
                        InputDecoration(labelText: 'Title', hintText: type.label),
                    textCapitalization: TextCapitalization.sentences),
                const SizedBox(height: 12),
                TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Notes / location (optional)'),
                    textCapitalization: TextCapitalization.sentences),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.schedule_rounded),
                  label: Text(DateFormat('EEE, d MMM · h:mm a').format(when)),
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      alignment: Alignment.centerLeft),
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: when,
                      firstDate:
                          DateTime.now().subtract(const Duration(days: 1)),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (d == null || !ctx.mounted) return;
                    final tm = await showTimePicker(
                        context: ctx, initialTime: TimeOfDay.fromDateTime(when));
                    setSheet(() => when = DateTime(d.year, d.month, d.day,
                        tm?.hour ?? 18, tm?.minute ?? 0));
                  },
                ),
                const SizedBox(height: 18),
                FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50)),
                  onPressed: () async {
                    if (!when.isAfter(DateTime.now())) {
                      AppMessenger.error('Pick a future date & time');
                      return;
                    }
                    final title = titleCtrl.text.trim().isEmpty
                        ? type.label
                        : titleCtrl.text.trim();
                    Navigator.pop(ctx);
                    if (editing) {
                      await provider.updatePlan(existing.id,
                          type: type,
                          title: title,
                          notes: notesCtrl.text.trim(),
                          date: when);
                    } else {
                      await provider.createPlan(Plan(
                        id: '',
                        type: type,
                        title: title,
                        notes: notesCtrl.text.trim(),
                        date: when,
                        createdBy: user?.uid ?? '',
                        createdByName: user?.name ?? '',
                        status: PlanStatus.upcoming,
                        going: const [],
                        createdAt: DateTime.now(),
                      ));
                    }
                  },
                  child: Text(editing ? 'Save changes' : 'Create plan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _title(Plan p) => p.title.isEmpty ? p.type.label : p.title;

class _SectionRow extends StatelessWidget {
  const _SectionRow({required this.title, required this.trailing});
  final String title;
  final String trailing;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Row(
        children: [
          Eyebrow(title),
          const Spacer(),
          Text(trailing, style: AppText.eyebrow(context)),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.joined,
    required this.total,
    required this.pct,
    required this.distance,
    required this.mostActive,
  });
  final int joined;
  final int total;
  final double pct;
  final double distance;
  final RankRow? mostActive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      blur: true,
      glowColor: AppColors.teal,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            height: 92,
            child: Stack(
              alignment: Alignment.center,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: pct),
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => SizedBox(
                    width: 92,
                    height: 92,
                    child: CircularProgressIndicator(
                      value: total == 0 ? 0 : v,
                      strokeWidth: 7,
                      backgroundColor: scheme.onSurface.withValues(alpha: 0.10),
                      valueColor: const AlwaysStoppedAnimation(AppColors.teal),
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(total == 0 ? '—' : '$joined/$total',
                        style: AppText.serif(24, color: scheme.onSurface)),
                    Text('plans', style: AppText.eyebrow(context)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('Your participation'),
                const SizedBox(height: 6),
                Text(
                  total == 0
                      ? 'No plans completed yet'
                      : 'You joined $joined of $total this month',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                Divider(color: scheme.outlineVariant, height: 1),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.emoji_events_rounded,
                        size: 16, color: AppColors.gold),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        mostActive == null
                            ? 'Most active · —'
                            : 'Most active · ${mostActive!.name.split(' ').first}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurface, fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (distance > 0)
                      Text('${distance.toStringAsFixed(1)} km',
                          style: AppText.eyebrow(context,
                              color: AppColors.onLight(context, AppColors.teal))),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegToggle extends StatelessWidget {
  const _SegToggle(
      {required this.left,
      required this.right,
      required this.isLeft,
      required this.onChanged});
  final String left;
  final String right;
  final bool isLeft;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget seg(String label, bool active, VoidCallback tap) => Expanded(
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
            onTap: tap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(vertical: 11),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active
                    ? AppColors.teal.withValues(alpha: 0.16)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                    color: active
                        ? AppColors.teal.withValues(alpha: 0.6)
                        : Colors.transparent),
              ),
              child: Text(label,
                  style: TextStyle(
                      fontFamily: AppText.label,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: active
                          ? AppColors.onLight(context, AppColors.teal)
                          : Theme.of(context).colorScheme.onSurfaceVariant)),
            ),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: dark
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.black.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppGlass.border(dark)),
      ),
      child: Row(children: [
        seg(left, isLeft, () => onChanged(true)),
        seg(right, !isLeft, () => onChanged(false)),
      ]),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.uid,
    required this.isAdmin,
    required this.onRsvp,
    required this.onShowGoing,
    required this.onEdit,
    required this.onComplete,
    required this.onReopen,
    required this.onCancel,
    required this.onDelete,
  });
  final Plan plan;
  final String uid;
  final bool isAdmin;
  final VoidCallback onRsvp;
  final VoidCallback onShowGoing;
  final VoidCallback onEdit;
  final VoidCallback onComplete;
  final VoidCallback onReopen;
  final VoidCallback onCancel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final going = plan.isGoing(uid);
    final isUpcoming = plan.status == PlanStatus.upcoming;
    final completed = plan.status == PlanStatus.completed;
    final overdue = plan.isOverdue; // upcoming but its time passed

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: plan.type.color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: plan.type.color.withValues(alpha: 0.4)),
                ),
                child: Icon(plan.type.icon,
                    color: AppColors.onLight(context, plan.type.color), size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_title(plan),
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (isUpcoming) ...[
                          _RelPill(date: plan.date),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                              DateFormat('EEE, d MMM · h:mm a').format(plan.date),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.eyebrow(context)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (completed && plan.distanceKm != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                      color: AppColors.teal.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                          color: AppColors.teal.withValues(alpha: 0.4))),
                  child: Text('${plan.distanceKm!.toStringAsFixed(1)} km',
                      style: TextStyle(
                          color: AppColors.onLight(context, AppColors.teal),
                          fontWeight: FontWeight.w700,
                          fontSize: 12)),
                ),
              if (isAdmin)
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, color: scheme.onSurfaceVariant),
                  onSelected: (v) {
                    switch (v) {
                      case 'edit':
                        onEdit();
                      case 'complete':
                        onComplete();
                      case 'reopen':
                        onReopen();
                      case 'cancel':
                        onCancel();
                      case 'delete':
                        onDelete();
                    }
                  },
                  itemBuilder: (_) => [
                    if (isUpcoming) ...[
                      const PopupMenuItem(
                          value: 'complete', child: Text('Mark complete')),
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      const PopupMenuItem(value: 'cancel', child: Text('Cancel')),
                    ],
                    if (!isUpcoming)
                      const PopupMenuItem(value: 'reopen', child: Text('Reopen')),
                    if (completed && plan.type.isDistance)
                      const PopupMenuItem(
                          value: 'complete', child: Text('Edit distance')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
            ],
          ),
          if (plan.notes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(plan.notes,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant, height: 1.35)),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              InkWell(
                onTap: onShowGoing,
                borderRadius: BorderRadius.circular(999),
                child: Row(
                  children: [
                    _GoingAvatars(going: plan.going),
                    const SizedBox(width: 10),
                    Text(
                        plan.goingCount == 0
                            ? 'No one yet'
                            : '${plan.goingCount} going',
                        style: AppText.eyebrow(context)),
                  ],
                ),
              ),
              const Spacer(),
              if (isUpcoming && overdue)
                Text('Awaiting wrap-up',
                    style: AppText.eyebrow(context,
                        color: AppColors.onLight(context, AppColors.gold)))
              else if (isUpcoming)
                going
                    ? OutlinedButton.icon(
                        onPressed: onRsvp,
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: const Text("You're in"),
                        style: OutlinedButton.styleFrom(
                          foregroundColor:
                              AppColors.onLight(context, AppColors.teal),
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
                      )
              else if (plan.status == PlanStatus.cancelled)
                Text('Cancelled',
                    style: TextStyle(
                        color: scheme.error, fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}

class _RelPill extends StatelessWidget {
  const _RelPill({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final diff = date.difference(now);
    final overdue = diff.isNegative;
    final soon = !overdue && diff.inHours < 3;
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final days = day.difference(today).inDays;
    final label = overdue
        ? 'Overdue'
        : soon
            ? 'Soon'
            : days == 0
                ? 'Today'
                : days == 1
                    ? 'Tomorrow'
                    : 'In ${days}d';
    final c = (soon || overdue) ? AppColors.gold : AppColors.teal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.withValues(alpha: 0.4)),
      ),
      child: Text(label,
          style: TextStyle(
              fontFamily: AppText.label,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: AppColors.onLight(context, c))),
    );
  }
}

class _GoingAvatars extends StatelessWidget {
  const _GoingAvatars({required this.going});
  final List<Participant> going;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (going.isEmpty) {
      return CircleAvatar(
        radius: 14,
        backgroundColor: scheme.surfaceContainerHighest,
        child: Icon(Icons.person_outline, size: 15, color: scheme.onSurfaceVariant),
      );
    }
    final shown = going.take(4).toList();
    final extra = going.length - shown.length;
    final bg = Theme.of(context).brightness == Brightness.dark
        ? AppColors.bg
        : AppColors.lightBg;
    return SizedBox(
      height: 30,
      width: 22.0 * shown.length + (extra > 0 ? 26 : 8),
      child: Stack(
        children: [
          for (int i = 0; i < shown.length; i++)
            Positioned(
              left: i * 18.0,
              child: Container(
                decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
                padding: const EdgeInsets.all(1.5),
                child: UserAvatar(
                    name: shown[i].name,
                    photoUrl: shown[i].photoUrl,
                    radius: 13),
              ),
            ),
          if (extra > 0)
            Positioned(
              left: shown.length * 18.0,
              child: CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.teal.withValues(alpha: 0.18),
                child: Text('+$extra',
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.teal)),
              ),
            ),
        ],
      ),
    );
  }
}

class _RankTile extends StatelessWidget {
  const _RankTile({
    required this.rank,
    required this.row,
    required this.max,
    required this.isDistance,
    required this.highlight,
  });
  final int rank;
  final RankRow row;
  final double max;
  final bool isDistance;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final medal = switch (rank) {
      1 => AppColors.gold,
      2 => AppColors.silver,
      3 => AppColors.bronze,
      _ => null,
    };
    final pct = max == 0 ? 0.0 : row.value / max;
    final value = isDistance
        ? '${row.value.toStringAsFixed(1)} km'
        : '${row.value.toInt()} ${row.value.toInt() == 1 ? 'plan' : 'plans'}';
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      glowColor: highlight ? AppColors.teal : null,
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: medal ?? scheme.surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            child: Text('$rank',
                style: TextStyle(
                    color: medal != null ? AppColors.bgDeep : scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w800,
                    fontSize: 13)),
          ),
          const SizedBox(width: 12),
          UserAvatar(name: row.name, photoUrl: row.photoUrl, radius: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(row.name.isEmpty ? 'Unknown' : row.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall),
                    ),
                    Text(value,
                        style: AppText.eyebrow(context,
                            color: AppColors.onLight(context, AppColors.teal))),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: pct),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => LinearProgressIndicator(
                      value: v,
                      minHeight: 6,
                      backgroundColor: scheme.onSurface.withValues(alpha: 0.08),
                      valueColor: const AlwaysStoppedAnimation(AppColors.teal),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
