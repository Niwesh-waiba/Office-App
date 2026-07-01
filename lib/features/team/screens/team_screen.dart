import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
      appBar: AppBar(title: const Text('Team')),
      body: !team.loaded
          ? const Center(child: CircularProgressIndicator(color: AppColors.teal))
          : team.members.isEmpty
              ? const EmptyState(
                  icon: Icons.groups_outlined,
                  title: 'No team members yet',
                  subtitle: 'Teammates appear here once they sign in.',
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
                  children: [
                    EntranceFade(child: _StatusSummary(team: team)),
                    const SizedBox(height: 24),
                    const EntranceFade(
                      child: Padding(
                        padding: EdgeInsets.only(left: 4, bottom: 12),
                        child: Eyebrow("Who's where"),
                      ),
                    ),
                    ...team.members.asMap().entries.map(
                          (e) => EntranceFade.staggered(
                            index: e.key,
                            baseMs: 60,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _MemberTile(member: e.value),
                            ),
                          ),
                        ),
                  ],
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
