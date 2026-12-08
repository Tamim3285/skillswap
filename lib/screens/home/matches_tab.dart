import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../services/db_service.dart';
import '../../services/matching.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/user_card.dart';
import '../user_detail_screen.dart';

/// Students with complementary skills, mutual swaps first.
class MatchesTab extends StatefulWidget {
  final AppUser me;
  const MatchesTab({super.key, required this.me});

  @override
  State<MatchesTab> createState() => _MatchesTabState();
}

class _MatchesTabState extends State<MatchesTab> {
  final _users = DbService.instance.allUsers();
  bool _mutualOnly = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your matches')),
      body: ResponsiveCenter(
        child: StreamBuilder<List<AppUser>>(
          stream: _users,
          builder: (context, snap) {
            if (snap.hasError) return ErrorText(snap.error);
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            var matches = findMatches(widget.me, snap.data!);
            if (_mutualOnly) {
              matches = matches.where((m) => m.isMutual).toList();
            }

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.navy,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.swap_horiz_rounded,
                                  color: AppColors.amber, size: 32),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'You teach ${widget.me.teachSkills.join(', ')}\n'
                                  'You want ${widget.me.learnSkills.join(', ')}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      height: 1.4),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilterChip(
                          label: const Text('Mutual swaps only'),
                          selected: _mutualOnly,
                          onSelected: (v) => setState(() => _mutualOnly = v),
                        ),
                      ],
                    ),
                  ),
                ),
                if (matches.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: Icons.auto_awesome_outlined,
                      title: 'No matches yet',
                      message:
                          'Add more skills to your profile, or check back as more students join.',
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverList.separated(
                      itemCount: matches.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final m = matches[i];
                        return UserCard(
                          user: m.user,
                          theyCanTeachMe: m.theyCanTeachMe,
                          iCanTeachThem: m.iCanTeachThem,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  UserDetailScreen(me: widget.me, user: m.user),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
