import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../theme.dart';
import 'common.dart';

/// A student in the Explore and Matches lists.
class UserCard extends StatelessWidget {
  final AppUser user;
  final VoidCallback onTap;

  /// Optional match details shown under the name.
  final List<String> theyCanTeachMe;
  final List<String> iCanTeachThem;

  const UserCard({
    super.key,
    required this.user,
    required this.onTap,
    this.theyCanTeachMe = const [],
    this.iCanTeachThem = const [],
  });

  bool get _isMatch => theyCanTeachMe.isNotEmpty || iCanTeachThem.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final teach = user.teachSkills.take(3).join(', ');
    final learn = user.learnSkills.take(3).join(', ');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              UserAvatar(name: user.name, seed: user.uid),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name,
                        style: Theme.of(context).textTheme.titleMedium),
                    if (user.department.isNotEmpty)
                      Text(user.department,
                          style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 6),
                    if (_isMatch) ...[
                      if (theyCanTeachMe.isNotEmpty)
                        _line(Icons.school_outlined, AppColors.teal,
                            'Can teach you: ${theyCanTeachMe.join(', ')}'),
                      if (iCanTeachThem.isNotEmpty)
                        _line(Icons.lightbulb_outline, AppColors.purple,
                            'Wants to learn your: ${iCanTeachThem.join(', ')}'),
                    ] else ...[
                      if (teach.isNotEmpty)
                        _line(Icons.school_outlined, AppColors.teal,
                            'Can teach: $teach'),
                      if (learn.isNotEmpty)
                        _line(Icons.lightbulb_outline, AppColors.purple,
                            'Wants: $learn'),
                    ],
                  ],
                ),
              ),
              if (theyCanTeachMe.isNotEmpty && iCanTeachThem.isNotEmpty)
                const Tooltip(
                  message: 'Mutual swap',
                  child: Icon(Icons.swap_horiz_rounded, color: AppColors.amber),
                )
              else
                const Icon(Icons.chevron_right, color: AppColors.grey),
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(IconData icon, Color color, String text) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: color, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}
