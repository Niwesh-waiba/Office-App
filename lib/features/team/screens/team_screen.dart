import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/responsive.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/status_style.dart';
import '../../../core/widgets/user_avatar.dart';
import '../providers/team_provider.dart';

class TeamScreen extends StatefulWidget {
  const TeamScreen({super.key});

  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TeamProvider>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    final team = context.watch<TeamProvider>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        titleSpacing: 0,
        // Match the title's inset to the width-capped body below it so it
        // doesn't sit orphaned at the pane edge on wide monitors.
        title: LayoutBuilder(builder: (context, c) {
          final pad =
              frameInsets(c.maxWidth, maxWidth: 1100, horizontal: 16, top: 0, bottom: 0);
          return Padding(
            padding: EdgeInsets.only(left: pad.left, right: pad.right),
            child: const Text('Team'),
          );
        }),
      ),
      body: !team.loaded
          ? const Center(child: CircularProgressIndicator(color: AppColors.teal))
          : team.members.isEmpty
              ? const EmptyState(
                  icon: Icons.groups_outlined,
                  title: 'No team members yet',
                  subtitle: 'Teammates appear here once they sign in.',
                )
              : LayoutBuilder(
                  builder: (context, box) => ListView(
                    padding: frameInsets(box.maxWidth, maxWidth: 1100),
                    children: [
                      EntranceFade(child: _StatusSummary(team: team)),
                      const SizedBox(height: 24),
                      const EntranceFade(
                        child: Padding(
                          padding: EdgeInsets.only(left: 4, bottom: 12),
                          child: Eyebrow("Who's where"),
                        ),
                      ),
                      _MemberGrid(members: team.members),
                    ],
                  ),
                ),
    );
  }
}

class _StatusSummary extends StatelessWidget {
  const _StatusSummary({required this.team});
  final TeamProvider team;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      blur: true,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
      child: Row(
        children: [
          for (final style in StatusStyle.all)
            Expanded(
              child: Column(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: style.background,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: style.color.withValues(alpha: 0.4)),
                    ),
                    child: Icon(style.icon,
                        color: AppColors.onLight(context, style.color),
                        size: 22),
                  ),
                  const SizedBox(height: 10),
                  Text('${team.countFor(style.type)}',
                      style: AppText.serif(28,
                          color: Theme.of(context).colorScheme.onSurface)),
                  const SizedBox(height: 2),
                  Eyebrow(style.label),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// One column on phones, two/three columns of member cards on wide screens.
class _MemberGrid extends StatelessWidget {
  const _MemberGrid({required this.members});
  final List<TeamMember> members;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final cols = box.maxWidth >= 920
          ? 3
          : box.maxWidth >= 620
              ? 2
              : 1;
      if (cols == 1) {
        return Column(
          children: [
            for (final e in members.asMap().entries)
              EntranceFade.staggered(
                index: e.key,
                baseMs: 60,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _MemberTile(member: e.value),
                ),
              ),
          ],
        );
      }
      const gap = 12.0;
      final width = (box.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final e in members.asMap().entries)
            SizedBox(
              width: width,
              child: EntranceFade.staggered(
                index: e.key,
                baseMs: 40,
                child: _MemberTile(member: e.value),
              ),
            ),
        ],
      );
    });
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.member});
  final TeamMember member;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = member.status;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          UserAvatar(
              name: member.user.name,
              photoUrl: member.user.photoUrl,
              radius: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.user.name,
                    style: Theme.of(context).textTheme.titleMedium),
                if (member.user.isAdmin)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Eyebrow('Admin',
                        color: AppColors.onLight(context, AppColors.gold)),
                  ),
              ],
            ),
          ),
          if (status == null)
            Text('No status',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant))
          else
            StatusPill(style: StatusStyle.of(status), dense: true),
        ],
      ),
    );
  }
}
