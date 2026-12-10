import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/anjaneya_widgets.dart';
import 'user_profile.dart';

/// Minimal 3-step gym profile setup (first-launch onboarding) and editor.
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({
    super.key,
    this.initialProfile,
    this.isEditing = false,
    this.onCompleted,
  });

  final UserProfile? initialProfile;
  final bool isEditing;
  final VoidCallback? onCompleted;

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  static const List<String> _genders = ['Male', 'Female', 'Other'];
  static const List<(int, String, String)> _weekdays = [
    (DateTime.monday, 'M', 'Mon'),
    (DateTime.tuesday, 'T', 'Tue'),
    (DateTime.wednesday, 'W', 'Wed'),
    (DateTime.thursday, 'T', 'Thu'),
    (DateTime.friday, 'F', 'Fri'),
    (DateTime.saturday, 'S', 'Sat'),
    (DateTime.sunday, 'S', 'Sun'),
  ];

  int _step = 0;
  bool _saving = false;
  String? _validationError;

  late final TextEditingController _nameCtrl;
  late final TextEditingController _ageCtrl;
  late final TextEditingController _heightCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _targetWeightCtrl;
  late final TextEditingController _bodyFatCtrl;

  late String _gender;
  late FitnessGoal _goal;
  late ExperienceLevel _experience;
  late ActivityLevel _activity;
  late TrainingSplit _split;
  late Set<int> _restDays;
  late bool _applySuggestedTargets;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProfile;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _ageCtrl = TextEditingController(text: p != null ? '${p.age}' : '');
    _heightCtrl = TextEditingController(
      text: p != null ? _fmtNum(p.heightCm) : '',
    );
    _weightCtrl = TextEditingController(
      text: p != null ? _fmtNum(p.currentWeightKg) : '',
    );
    _targetWeightCtrl = TextEditingController(
      text: p != null ? _fmtNum(p.targetWeightKg) : '',
    );
    _bodyFatCtrl = TextEditingController(
      text: p?.bodyFatPct != null ? _fmtNum(p!.bodyFatPct!) : '',
    );

    _gender = p?.gender ?? 'Male';
    _goal = p?.goal ?? FitnessGoal.muscleGain;
    _experience = p?.experienceLevel ?? ExperienceLevel.intermediate;
    _activity = p?.activityLevel ?? ActivityLevel.moderate;
    _split = p?.trainingSplit ?? TrainingSplit.ppl;
    _restDays = p != null ? {...p.restDays} : {DateTime.sunday};
    _applySuggestedTargets = !widget.isEditing;
  }

  String _fmtNum(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _targetWeightCtrl.dispose();
    _bodyFatCtrl.dispose();
    super.dispose();
  }

  bool _validateStep0() {
    final name = _nameCtrl.text.trim();
    final age = int.tryParse(_ageCtrl.text.trim());
    final height = double.tryParse(_heightCtrl.text.trim());
    final weight = double.tryParse(_weightCtrl.text.trim());
    final target = double.tryParse(_targetWeightCtrl.text.trim());
    final bfRaw = _bodyFatCtrl.text.trim();
    final bf = bfRaw.isEmpty ? null : double.tryParse(bfRaw);

    if (name.isEmpty) {
      setState(() => _validationError = 'Please enter your name.');
      return false;
    }
    if (age == null || age < 12 || age > 100) {
      setState(() => _validationError = 'Enter a valid age (12–100).');
      return false;
    }
    if (height == null || height < 100 || height > 250) {
      setState(() => _validationError = 'Enter height in cm (100–250).');
      return false;
    }
    if (weight == null || weight < 25 || weight > 300) {
      setState(() => _validationError = 'Enter current weight in kg.');
      return false;
    }
    if (target != null && (target < 25 || target > 300)) {
      setState(() => _validationError = 'Enter a valid target weight in kg.');
      return false;
    }
    if (bfRaw.isNotEmpty && (bf == null || bf < 3 || bf > 65)) {
      setState(() => _validationError = 'Body fat % should be between 3 and 65.');
      return false;
    }
    setState(() => _validationError = null);
    return true;
  }

  UserProfile _buildProfile(DateTime now) {
    final todayKey = formatLoggedDate(now);
    final weight = double.parse(_weightCtrl.text.trim());
    final target =
        double.tryParse(_targetWeightCtrl.text.trim()) ?? weight;
    final bfRaw = _bodyFatCtrl.text.trim();
    final bf = bfRaw.isEmpty ? null : double.tryParse(bfRaw);

    return UserProfile(
      name: _nameCtrl.text.trim(),
      age: int.parse(_ageCtrl.text.trim()),
      gender: _gender,
      heightCm: double.parse(_heightCtrl.text.trim()),
      currentWeightKg: weight,
      targetWeightKg: target,
      bodyFatPct: bf,
      goal: _goal,
      activityLevel: _activity,
      experienceLevel: _experience,
      trainingSplit: _split,
      restDays: _restDays,
      signupDate: widget.initialProfile?.signupDate ?? todayKey,
      lastCheckInDate: widget.initialProfile?.lastCheckInDate ?? todayKey,
    );
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!_validateStep0()) {
      setState(() => _step = 0);
      return;
    }

    setState(() => _saving = true);
    try {
      final controller = AppScope.of(context);
      final profile = _buildProfile(controller.now);
      await controller.saveUserProfile(
        profile,
        logInitialCheckIn: !widget.isEditing,
        applySuggestedTargets: _applySuggestedTargets,
      );
      if (!mounted) return;
      if (widget.onCompleted != null) {
        widget.onCompleted!();
      } else if (widget.isEditing) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _handleNext() {
    if (_step == 0 && !_validateStep0()) return;
    if (_step < 2) {
      setState(() {
        _validationError = null;
        _step += 1;
      });
    } else {
      _submit();
    }
  }

  @override
  Widget build(BuildContext context) {
    final stepTitles = [
      'YOUR PROFILE',
      'TRAINING FOCUS',
      'REST DAYS',
    ];
    final stepSubtitles = [
      'Set your baseline so Anjaneya can track your growth over time.',
      'Tailor your split and optional daily calorie & protein targets.',
      'Mark your designated rest days. They show in purple and protect your streak.',
    ];

    return Scaffold(
      backgroundColor: AnjaneyaColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AnjaneyaSpace.lg,
                AnjaneyaSpace.sm,
                AnjaneyaSpace.lg,
                AnjaneyaSpace.xs,
              ),
              child: Row(
                children: [
                  if (_step > 0)
                    IconButton(
                      tooltip: 'Previous step',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() {
                        _validationError = null;
                        _step -= 1;
                      }),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        size: 20,
                        color: AnjaneyaColors.textSecondary,
                      ),
                    )
                  else if (widget.isEditing)
                    IconButton(
                      tooltip: 'Close',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: AnjaneyaColors.textSecondary,
                      ),
                    ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.isEditing
                              ? 'EDIT PROFILE · STEP ${_step + 1} OF 3'
                              : 'WELCOME TO ANJANEYA · STEP ${_step + 1} OF 3',
                          style: AnjaneyaTypography.microLabel.copyWith(
                            color: AnjaneyaColors.accent,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          stepTitles[_step],
                          style: AnjaneyaTypography.displayTitle,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AnjaneyaSpace.lg,
                vertical: AnjaneyaSpace.xs,
              ),
              child: Row(
                children: List.generate(3, (i) {
                  final active = i <= _step;
                  return Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      height: 3,
                      margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                      decoration: BoxDecoration(
                        color: active
                            ? AnjaneyaColors.accent
                            : AnjaneyaColors.trackMuted,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AnjaneyaSpace.lg,
                  AnjaneyaSpace.sm,
                  AnjaneyaSpace.lg,
                  AnjaneyaSpace.xl,
                ),
                children: [
                  Text(
                    stepSubtitles[_step],
                    style: AnjaneyaTypography.bodyMuted,
                  ),
                  const SizedBox(height: AnjaneyaSpace.lg),
                  if (_validationError != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AnjaneyaSpace.md,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AnjaneyaColors.dangerTint,
                        borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
                        border: Border.all(
                          color: AnjaneyaColors.danger.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        _validationError!,
                        style: AnjaneyaTypography.body.copyWith(
                          color: AnjaneyaColors.danger,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(height: AnjaneyaSpace.md),
                  ],
                  if (_step == 0) _buildBasicsStep(),
                  if (_step == 1) _buildTrainingStep(),
                  if (_step == 2) _buildRestDaysStep(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AnjaneyaSpace.lg,
                AnjaneyaSpace.xs,
                AnjaneyaSpace.lg,
                AnjaneyaSpace.lg,
              ),
              child: SizedBox(
                width: double.infinity,
                child: AnjaneyaPrimaryPillButton(
                  label: _saving
                      ? 'Saving...'
                      : _step < 2
                          ? 'Continue'
                          : (widget.isEditing
                              ? 'Save Profile'
                              : 'Complete Setup'),
                  onPressed: _saving ? null : _handleNext,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBasicsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel('NAME'),
        const SizedBox(height: 6),
        TextField(
          key: const Key('profile_name_field'),
          controller: _nameCtrl,
          textCapitalization: TextCapitalization.words,
          style: AnjaneyaTypography.body,
          decoration: const InputDecoration(hintText: 'e.g. Aryan'),
        ),
        const SizedBox(height: AnjaneyaSpace.md),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _FieldLabel('AGE'),
                  const SizedBox(height: 6),
                  TextField(
                    key: const Key('profile_age_field'),
                    controller: _ageCtrl,
                    keyboardType: TextInputType.number,
                    style: AnjaneyaTypography.metricValue,
                    decoration: const InputDecoration(
                      hintText: '24',
                      suffixText: 'yrs',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AnjaneyaSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _FieldLabel('HEIGHT'),
                  const SizedBox(height: 6),
                  TextField(
                    key: const Key('profile_height_field'),
                    controller: _heightCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: AnjaneyaTypography.metricValue,
                    decoration: const InputDecoration(
                      hintText: '176',
                      suffixText: 'cm',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AnjaneyaSpace.md),
        const _FieldLabel('GENDER'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _genders.map((g) {
            final selected = _gender == g;
            return _SelectPill(
              label: g,
              selected: selected,
              onTap: () => setState(() => _gender = g),
            );
          }).toList(growable: false),
        ),
        const SizedBox(height: AnjaneyaSpace.md),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _FieldLabel('CURRENT WEIGHT'),
                  const SizedBox(height: 6),
                  TextField(
                    key: const Key('profile_weight_field'),
                    controller: _weightCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: AnjaneyaTypography.metricValue,
                    decoration: const InputDecoration(
                      hintText: '74.5',
                      suffixText: 'kg',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AnjaneyaSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _FieldLabel('TARGET WEIGHT'),
                  const SizedBox(height: 6),
                  TextField(
                    key: const Key('profile_target_weight_field'),
                    controller: _targetWeightCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: AnjaneyaTypography.metricValue,
                    decoration: const InputDecoration(
                      hintText: '78',
                      suffixText: 'kg',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AnjaneyaSpace.md),
        const _FieldLabel('BODY FAT % (OPTIONAL)'),
        const SizedBox(height: 6),
        TextField(
          key: const Key('profile_body_fat_field'),
          controller: _bodyFatCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: AnjaneyaTypography.metricValue,
          decoration: const InputDecoration(
            hintText: 'e.g. 16.5',
            suffixText: '%',
          ),
        ),
      ],
    );
  }

  Widget _buildTrainingStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel('PRIMARY GOAL'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: FitnessGoal.values.map((g) {
            return _SelectPill(
              label: g.label,
              selected: _goal == g,
              onTap: () => setState(() => _goal = g),
            );
          }).toList(growable: false),
        ),
        const SizedBox(height: AnjaneyaSpace.lg),
        const _FieldLabel('EXPERIENCE LEVEL'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ExperienceLevel.values.map((lvl) {
            return _SelectPill(
              label: lvl.label,
              selected: _experience == lvl,
              onTap: () => setState(() => _experience = lvl),
            );
          }).toList(growable: false),
        ),
        const SizedBox(height: AnjaneyaSpace.lg),
        const _FieldLabel('TRAINING SPLIT'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: TrainingSplit.values.map((sp) {
            return _SelectPill(
              label: sp.label,
              selected: _split == sp,
              onTap: () => setState(() => _split = sp),
            );
          }).toList(growable: false),
        ),
        const SizedBox(height: AnjaneyaSpace.lg),
        const _FieldLabel('ACTIVITY LEVEL'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ActivityLevel.values.map((act) {
            return _SelectPill(
              label: act.label,
              selected: _activity == act,
              onTap: () => setState(() => _activity = act),
            );
          }).toList(growable: false),
        ),
        const SizedBox(height: AnjaneyaSpace.lg),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AnjaneyaSpace.md,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: AnjaneyaColors.surface,
            borderRadius: BorderRadius.circular(AnjaneyaRadius.md),
            border: Border.all(color: AnjaneyaColors.hairline),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sync daily macro targets',
                      style: AnjaneyaTypography.body.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Auto-set calories & protein from your goal and body stats.',
                      style: AnjaneyaTypography.bodyMuted.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: _applySuggestedTargets,
                activeThumbColor: AnjaneyaColors.accent,
                activeTrackColor: AnjaneyaColors.accentTint,
                onChanged: (v) => setState(() => _applySuggestedTargets = v),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRestDaysStep() {
    final selectedNames = _weekdays
        .where((w) => _restDays.contains(w.$1))
        .map((w) => w.$3)
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel('SELECT REST DAYS'),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: _weekdays.map((day) {
            final isRest = _restDays.contains(day.$1);
            return InkWell(
              key: Key('rest_day_${day.$1}'),
              borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
              onTap: () {
                setState(() {
                  if (isRest) {
                    _restDays.remove(day.$1);
                  } else {
                    _restDays.add(day.$1);
                  }
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 44,
                height: 54,
                decoration: BoxDecoration(
                  color: isRest
                      ? AnjaneyaColors.heatmapRestDayTint
                      : AnjaneyaColors.surface,
                  borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
                  border: Border.all(
                    color: isRest
                        ? AnjaneyaColors.heatmapRestDay
                        : AnjaneyaColors.hairline,
                    width: isRest ? 1.2 : 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      day.$3.toUpperCase(),
                      style: AnjaneyaTypography.microLabel.copyWith(
                        fontSize: 10,
                        letterSpacing: 0.5,
                        color: isRest
                            ? AnjaneyaColors.heatmapRestDay
                            : AnjaneyaColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isRest
                            ? AnjaneyaColors.heatmapRestDay
                            : Colors.transparent,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(growable: false),
        ),
        const SizedBox(height: AnjaneyaSpace.lg),
        Container(
          padding: const EdgeInsets.all(AnjaneyaSpace.md),
          decoration: BoxDecoration(
            color: AnjaneyaColors.surface,
            borderRadius: BorderRadius.circular(AnjaneyaRadius.md),
            border: Border.all(color: AnjaneyaColors.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: AnjaneyaColors.heatmapRestDay,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    selectedNames.isEmpty
                        ? 'No designated rest days'
                        : 'Rest on ${selectedNames.join(', ')}',
                    style: AnjaneyaTypography.body.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Rest days are shown in purple on your heatmap and skipped in your streak so recovery never resets your progress.',
                style: AnjaneyaTypography.bodyMuted,
              ),
            ],
          ),
        ),
        const SizedBox(height: AnjaneyaSpace.md),
        Container(
          padding: const EdgeInsets.all(AnjaneyaSpace.md),
          decoration: BoxDecoration(
            color: AnjaneyaColors.surface,
            borderRadius: BorderRadius.circular(AnjaneyaRadius.md),
            border: Border.all(color: AnjaneyaColors.hairline),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.event_repeat_rounded,
                size: 18,
                color: AnjaneyaColors.accent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'We will remind you once a week from today to log your weight so your progression graph stays accurate.',
                  style: AnjaneyaTypography.bodyMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: AnjaneyaTypography.microLabel);
  }
}

class _SelectPill extends StatelessWidget {
  const _SelectPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AnjaneyaColors.accentTint : AnjaneyaColors.surface,
          borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
          border: Border.all(
            color: selected ? AnjaneyaColors.accent : AnjaneyaColors.hairline,
          ),
        ),
        child: Text(
          label,
          style: AnjaneyaTypography.body.copyWith(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected
                ? AnjaneyaColors.accent
                : AnjaneyaColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
