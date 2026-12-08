import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../models/swap_request.dart';
import '../../services/db_service.dart';
import '../../theme.dart';
import 'chats_tab.dart';
import 'explore_tab.dart';
import 'matches_tab.dart';
import 'profile_tab.dart';
import 'requests_tab.dart';

/// Main app frame: bottom navigation on phones, a side rail on desktop.
class HomeShell extends StatefulWidget {
  final AppUser me;
  const HomeShell({super.key, required this.me});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  late Stream<List<SwapRequest>> _incoming =
      DbService.instance.incomingRequests(widget.me.uid);

  @override
  void didUpdateWidget(covariant HomeShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.me.uid != widget.me.uid) {
      _incoming = DbService.instance.incomingRequests(widget.me.uid);
    }
  }

  void _goTo(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final pages = [
      ExploreTab(me: widget.me),
      MatchesTab(me: widget.me),
      RequestsTab(me: widget.me, onOpenChats: () => _goTo(3)),
      ChatsTab(me: widget.me),
      ProfileTab(me: widget.me),
    ];

    return StreamBuilder<List<SwapRequest>>(
      stream: _incoming,
      builder: (context, snap) {
        final pending = (snap.data ?? const [])
            .where((r) => r.status == RequestStatus.pending)
            .length;

        Widget requestsIcon(IconData icon) => Badge(
              isLabelVisible: pending > 0,
              label: Text('$pending'),
              backgroundColor: AppColors.amber,
              textColor: AppColors.navy,
              child: Icon(icon),
            );

        final destinations = [
          (const Icon(Icons.search), const Icon(Icons.search), 'Explore'),
          (
            const Icon(Icons.auto_awesome_outlined),
            const Icon(Icons.auto_awesome),
            'Matches'
          ),
          (
            requestsIcon(Icons.swap_horiz_outlined),
            requestsIcon(Icons.swap_horiz),
            'Requests'
          ),
          (
            const Icon(Icons.chat_bubble_outline),
            const Icon(Icons.chat_bubble),
            'Chats'
          ),
          (
            const Icon(Icons.person_outline),
            const Icon(Icons.person),
            'Profile'
          ),
        ];

        final body = IndexedStack(index: _index, children: pages);
        final wide = MediaQuery.sizeOf(context).width >= 800;

        if (wide) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: _goTo,
                  labelType: NavigationRailLabelType.all,
                  leading: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Icon(Icons.swap_horiz_rounded,
                        color: AppColors.purple, size: 36),
                  ),
                  destinations: [
                    for (final d in destinations)
                      NavigationRailDestination(
                        icon: d.$1,
                        selectedIcon: d.$2,
                        label: Text(d.$3),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            ),
          );
        }

        return Scaffold(
          body: body,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _goTo,
            destinations: [
              for (final d in destinations)
                NavigationDestination(
                  icon: d.$1,
                  selectedIcon: d.$2,
                  label: d.$3,
                ),
            ],
          ),
        );
      },
    );
  }
}
