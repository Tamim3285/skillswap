import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../theme.dart';

/// Keeps content readable on wide desktop windows.
class ResponsiveCenter extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = 760,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(
          width: double.infinity,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Coloured initials avatar (profile photos are a planned improvement).
class UserAvatar extends StatelessWidget {
  final String name;
  final String seed;
  final double radius;

  const UserAvatar({
    super.key,
    required this.name,
    required this.seed,
    this.radius = 24,
  });

  static const _palette = [
    AppColors.purple,
    AppColors.teal,
    AppColors.amber,
    AppColors.navy,
    Color(0xFFE5677A),
    Color(0xFF4A90D9),
  ];

  @override
  Widget build(BuildContext context) {
    final color = _palette[seed.hashCode.abs() % _palette.length];
    final initials = AppUser(uid: seed, name: name, email: '').initials;
    return CircleAvatar(
      radius: radius,
      backgroundColor: color,
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: radius * 0.7,
        ),
      ),
    );
  }
}

enum SkillKind { teach, learn }

class SkillChip extends StatelessWidget {
  final String label;
  final SkillKind kind;
  final bool highlighted;
  final VoidCallback? onDeleted;

  const SkillChip({
    super.key,
    required this.label,
    required this.kind,
    this.highlighted = false,
    this.onDeleted,
  });

  @override
  Widget build(BuildContext context) {
    final base = kind == SkillKind.teach ? AppColors.teal : AppColors.purple;
    return Chip(
      label: Text(label),
      labelStyle: TextStyle(
        color: highlighted ? Colors.white : base,
        fontWeight: FontWeight.w600,
      ),
      backgroundColor: highlighted ? base : base.withValues(alpha: 0.12),
      deleteIconColor: highlighted ? Colors.white : base,
      onDeleted: onDeleted,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}

/// Shows a labelled row of skill chips. Skills in [highlight] are filled in.
class SkillWrap extends StatelessWidget {
  final String title;
  final List<String> skills;
  final SkillKind kind;
  final Set<String> highlight;

  const SkillWrap({
    super.key,
    required this.title,
    required this.skills,
    required this.kind,
    this.highlight = const {},
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: AppColors.grey)),
        const SizedBox(height: 6),
        if (skills.isEmpty)
          const Text('None yet')
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final s in skills)
                SkillChip(
                  label: s,
                  kind: kind,
                  highlighted: highlight.contains(normalizeSkill(s)),
                ),
            ],
          ),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: AppColors.lavender,
              child: Icon(icon, size: 34, color: AppColors.purple),
            ),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

class ErrorText extends StatelessWidget {
  final Object? error;
  const ErrorText(this.error, {super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Could not load data.\n$error',
          textAlign: TextAlign.center,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ),
    );
  }
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// The "SKILL SWAP" logo mark used on the auth screens.
class SkillSwapLogo extends StatelessWidget {
  final double size;
  const SkillSwapLogo({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.purple,
            borderRadius: BorderRadius.circular(size * 0.28),
          ),
          child: Icon(Icons.swap_horiz_rounded,
              color: Colors.white, size: size * 0.6),
        ),
        const SizedBox(height: 12),
        RichText(
          text: const TextSpan(
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
            children: [
              TextSpan(text: 'Skill', style: TextStyle(color: AppColors.navy)),
              TextSpan(text: 'Swap', style: TextStyle(color: AppColors.purple)),
            ],
          ),
        ),
        const SizedBox(height: 4),
        const Text('LEARN • TEACH • CONNECT',
            style: TextStyle(
                letterSpacing: 2,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.teal)),
      ],
    );
  }
}
