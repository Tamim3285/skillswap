import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/db_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

const kSuggestedSkills = [
  'Python',
  'Java',
  'Flutter',
  'Web Development',
  'Data Structures',
  'Machine Learning',
  'Excel',
  'Graphic Design',
  'Video Editing',
  'Photography',
  'English',
  'Korean',
  'Public Speaking',
  'Guitar',
  'Drawing',
  'Calculus',
];

/// Used both for first-time profile setup and for editing later.
class ProfileEditScreen extends StatefulWidget {
  final AppUser user;
  final bool isOnboarding;

  const ProfileEditScreen({
    super.key,
    required this.user,
    this.isOnboarding = false,
  });

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.name);
  late final _department = TextEditingController(text: widget.user.department);
  late final _bio = TextEditingController(text: widget.user.bio);
  late List<String> _teach = [...widget.user.teachSkills];
  late List<String> _learn = [...widget.user.learnSkills];
  bool _saving = false;

  @override
  void didUpdateWidget(covariant ProfileEditScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Right after sign-up the profile document arrives a moment later.
    if (_name.text.isEmpty && widget.user.name.isNotEmpty) {
      _name.text = widget.user.name;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _department.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_teach.isEmpty || _learn.isEmpty) {
      showSnack(context, 'Add at least one skill to teach and one to learn.');
      return;
    }
    setState(() => _saving = true);
    try {
      await DbService.instance.saveProfile(widget.user.copyWith(
        name: _name.text,
        department: _department.text,
        bio: _bio.text,
        teachSkills: _teach,
        learnSkills: _learn,
      ));
      if (!mounted) return;
      if (!widget.isOnboarding) {
        Navigator.of(context).pop();
        showSnack(context, 'Profile saved');
      }
    } catch (e) {
      if (mounted) showSnack(context, 'Could not save profile: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isOnboarding ? 'Set up your profile' : 'Edit profile'),
        automaticallyImplyLeading: !widget.isOnboarding,
        actions: [
          if (widget.isOnboarding)
            TextButton(
              onPressed: AuthService.instance.signOut,
              child: const Text('Log out'),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: ResponsiveCenter(
            maxWidth: 640,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.isOnboarding) ...[
                    const Text(
                        'Tell other students what you can teach and what you want to learn. '
                        'We\'ll use this to find your best skill matches.'),
                    const SizedBox(height: 20),
                  ],
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Full name'),
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? 'Enter your name'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _department,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Department / major (optional)',
                      hintText: 'e.g. Computer Science',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _bio,
                    maxLines: 3,
                    maxLength: 200,
                    decoration: const InputDecoration(
                      labelText: 'Short bio (optional)',
                      hintText: 'What are you studying? When are you free?',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SkillEditor(
                    title: 'Skills I can teach',
                    kind: SkillKind.teach,
                    skills: _teach,
                    onChanged: (s) => setState(() => _teach = s),
                  ),
                  const SizedBox(height: 24),
                  SkillEditor(
                    title: 'Skills I want to learn',
                    kind: SkillKind.learn,
                    skills: _learn,
                    onChanged: (s) => setState(() => _learn = s),
                  ),
                  const SizedBox(height: 32),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving
                        ? 'Saving...'
                        : widget.isOnboarding
                            ? 'START SWAPPING'
                            : 'SAVE'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Add/remove skills by typing or tapping a suggestion.
class SkillEditor extends StatefulWidget {
  final String title;
  final SkillKind kind;
  final List<String> skills;
  final ValueChanged<List<String>> onChanged;

  const SkillEditor({
    super.key,
    required this.title,
    required this.kind,
    required this.skills,
    required this.onChanged,
  });

  @override
  State<SkillEditor> createState() => _SkillEditorState();
}

class _SkillEditorState extends State<SkillEditor> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  bool _has(String skill) => widget.skills
      .any((s) => normalizeSkill(s) == normalizeSkill(skill));

  void _add(String raw) {
    final skill = raw.trim();
    if (skill.isEmpty || _has(skill)) {
      _input.clear();
      return;
    }
    if (widget.skills.length >= 15) {
      showSnack(context, 'You can list up to 15 skills.');
      return;
    }
    widget.onChanged([...widget.skills, skill]);
    _input.clear();
  }

  void _remove(String skill) =>
      widget.onChanged(widget.skills.where((s) => s != skill).toList());

  @override
  Widget build(BuildContext context) {
    final color =
        widget.kind == SkillKind.teach ? AppColors.teal : AppColors.purple;
    final suggestions = kSuggestedSkills.where((s) => !_has(s)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              widget.kind == SkillKind.teach
                  ? Icons.school_outlined
                  : Icons.lightbulb_outline,
              color: color,
            ),
            const SizedBox(width: 8),
            Text(widget.title, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _input,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onSubmitted: _add,
          decoration: InputDecoration(
            hintText: 'Type a skill and press enter',
            suffixIcon: IconButton(
              icon: Icon(Icons.add_circle, color: color),
              onPressed: () => _add(_input.text),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (widget.skills.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final s in widget.skills)
                SkillChip(
                  label: s,
                  kind: widget.kind,
                  highlighted: true,
                  onDeleted: () => _remove(s),
                ),
            ],
          ),
        const SizedBox(height: 8),
        Text('Suggestions', style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final s in suggestions.take(10))
              ActionChip(
                label: Text(s),
                avatar: const Icon(Icons.add, size: 16),
                onPressed: () => _add(s),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
      ],
    );
  }
}
