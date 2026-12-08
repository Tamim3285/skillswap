import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../services/db_service.dart';
import '../../services/matching.dart';
import '../../widgets/common.dart';
import '../../widgets/user_card.dart';
import '../user_detail_screen.dart';

/// Browse and search every student profile.
class ExploreTab extends StatefulWidget {
  final AppUser me;
  const ExploreTab({super.key, required this.me});

  @override
  State<ExploreTab> createState() => _ExploreTabState();
}

class _ExploreTabState extends State<ExploreTab> {
  final _search = TextEditingController();
  final _users = DbService.instance.allUsers();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Explore')),
      body: ResponsiveCenter(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: TextField(
                controller: _search,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Search skills or students',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<List<AppUser>>(
                stream: _users,
                builder: (context, snap) {
                  if (snap.hasError) return ErrorText(snap.error);
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final results = snap.data!
                      .where((u) => u.uid != widget.me.uid)
                      .where((u) => userMatchesQuery(u, _query))
                      .toList();

                  if (results.isEmpty) {
                    return EmptyState(
                      icon: Icons.person_search_outlined,
                      title: _query.isEmpty
                          ? 'No other students yet'
                          : 'No results for "$_query"',
                      message: _query.isEmpty
                          ? 'Invite classmates to join SkillSwap!'
                          : 'Try another skill or name.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: results.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final u = results[i];
                      return UserCard(
                        user: u,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                UserDetailScreen(me: widget.me, user: u),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
