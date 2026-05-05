import 'dart:math' as math;
import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../branding.dart';
import '../models/user_profile.dart';
import '../services/calorie_calculator.dart';
import '../services/pace_adjustment_service.dart';
import '../services/profile_service.dart';
import '../services/weeks_to_goal_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/primitives.dart';

const _obSteps = [
  'gender',
  'activity',
  'measure',
  'dob',
  'goal',
  'target',
  'pace',
  'summary',
  'plan',
];

const _monthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

class OnboardingScreen extends ConsumerStatefulWidget {
  final VoidCallback onFinish;
  final VoidCallback onSignIn;
  final String? initialStep;

  const OnboardingScreen({
    super.key,
    required this.onFinish,
    required this.onSignIn,
    this.initialStep,
  });

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late int _idx;

  @override
  void initState() {
    super.initState();
    // Resume from saved step if it's a known step name; otherwise start at the beginning.
    // 'plan' is auto-advancing (intermediate); send the user back to summary so they can re-confirm.
    final saved = widget.initialStep;
    // 'plan' is auto-advancing (intermediate) and 'complete'/'done' mean the
    // user already finished onboarding; in those cases send them back to
    // summary so they can re-confirm and re-save targets.
    const transient = {'plan', 'done', 'complete'};
    if (saved != null && !transient.contains(saved)) {
      final found = _obSteps.indexOf(saved);
      _idx = found >= 0 ? found : 0;
    } else if (saved != null) {
      _idx = _obSteps.indexOf('summary');
      if (_idx < 0) _idx = 0;
    } else {
      _idx = 0;
    }
  }
  Gender _gender = Gender.male;
  ActivityLevel _activity = ActivityLevel.moderate;
  Goal _goal = Goal.lose;
  Pace _pace = Pace.steadily;
  double _heightCm = 175;
  double _weightKg = 75.2;
  double _targetWeightKg = 68.0;
  DateTime _dob = DateTime(1997, 8, 17);
  // Unit display preference. Internal state is always kg/cm; imperial just
  // affects how values are entered and shown.
  bool _isMetric = true;

  UserProfile get _profile => UserProfile(
        gender: _gender,
        dob: _dob,
        heightCm: _heightCm,
        weightKg: _weightKg,
        activity: _activity,
        goal: _goal,
        pace: _pace,
        targetWeightKg: _targetWeightKg,
      );

  int get _age => _profile.ageYears;

  String? get _dobError {
    if (_age < 16) return 'Cal AI is designed for users 16 and older.';
    return null;
  }

  String? get _targetError {
    if (_goal == Goal.lose && _targetWeightKg > _weightKg) {
      return 'Your target weight is higher than your current weight. Did you mean to gain muscle?';
    }
    if (_goal == Goal.gain && _targetWeightKg < _weightKg) {
      return 'Your target weight is lower than your current weight. Did you mean to lose weight?';
    }
    return null;
  }

  void _next() {
    setState(() => _idx = math.min(_idx + 1, _obSteps.length - 1));
    final step = _obSteps[_idx];

    // Persist progress to the backend, fire-and-forget. Failure is non-fatal:
    // the next step or the completion call will eventually catch up.
    ref.read(profileServiceProvider).setOnboardingStep(step).then((u) {
      debugPrint('[ONBOARDING] saved step=$step');
    }).catchError((e) {
      debugPrint('[ONBOARDING] save step=$step failed: $e');
    });
  }

  /// Tapping "Looks good" on the summary step. Persists the resolved profile +
  /// daily targets, marks onboarding complete, refreshes the cached user, and
  /// redirects to home (via the brief plan-animation step). The save is awaited
  /// so we can show the user a clear error if it fails instead of silently
  /// dropping their targets.
  Future<void> _saveProfileAndFinish() async {
    final result = calculate(_profile);
    // Hydration default: 35 ml per kg of body weight, clamped to 1.5–4.0 L.
    final waterMl = (_weightKg * 35).round().clamp(1500, 4000);

    // Show the plan-generating animation while we save.
    setState(() => _idx = _obSteps.indexOf('plan'));

    try {
      await ref.read(profileServiceProvider).patchMe(
            gender: _gender.name,
            dob: _dob,
            heightCm: _heightCm,
            weightKg: _weightKg,
            targetWeightKg: _targetWeightKg,
            activityLevel: _activity.name,
            goal: _goal.name,
            pace: _pace.name,
            targetCaloriesKcal: result.dailyTargetKcal.round(),
            targetProteinG: result.proteinG,
            targetCarbsG: result.carbsG,
            targetFatG: result.fatG,
            targetWaterMl: waterMl,
            onboardingStep: 'complete',
            onboardingCompletedAt: DateTime.now(),
          );
      debugPrint('[ONBOARDING] saved profile + targets + completed');
    } catch (e) {
      debugPrint('[ONBOARDING] save profile failed: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not save your plan: $e'),
        backgroundColor: AppColors.fire,
      ));
      // Send the user back to the summary so they can retry.
      setState(() => _idx = _obSteps.indexOf('summary'));
      return;
    }

    // Refresh the cached user so home picks up the new targets immediately.
    ref.invalidate(currentUserProvider);
    // Briefly hold on the plan animation so it doesn't flash by, then go home.
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    widget.onFinish();
  }

  void _back() {
    setState(() => _idx = math.max(0, _idx - 1));
  }

  @override
  Widget build(BuildContext context) {
    final step = _obSteps[_idx];
    return switch (step) {
      'welcome' => _Welcome(onNext: _next, onSignIn: widget.onSignIn),
      'gender' => _GenderStep(
          stepIdx: 1,
          value: _gender,
          onChange: (v) => setState(() => _gender = v),
          onBack: _back,
          onNext: _next,
        ),
      'activity' => _ActivityStep(
          stepIdx: 2,
          value: _activity,
          onChange: (v) => setState(() => _activity = v),
          onBack: _back,
          onNext: _next,
        ),
      'measure' => _MeasureStep(
          stepIdx: 3,
          heightCm: _heightCm,
          weightKg: _weightKg,
          isMetric: _isMetric,
          onHeightChange: (v) => setState(() => _heightCm = v),
          onWeightChange: (v) => setState(() => _weightKg = v),
          onUnitChange: (v) => setState(() => _isMetric = v),
          onBack: _back,
          onNext: _next,
        ),
      'dob' => _DobStep(
          stepIdx: 4,
          dob: _dob,
          ageYears: _age,
          errorMessage: _dobError,
          onChange: (v) => setState(() => _dob = v),
          onBack: _back,
          onNext: _next,
        ),
      'goal' => _GoalStep(
          stepIdx: 5,
          value: _goal,
          onChange: (v) => setState(() {
            _goal = v;
            // Snap target to a sensible value for the new goal so the picker
            // bounds in the next step never start with an invalid selection.
            if (v == Goal.maintain) {
              _targetWeightKg = _weightKg;
            } else if (v == Goal.lose && _targetWeightKg >= _weightKg) {
              _targetWeightKg = (_weightKg - 5.0).clamp(30.0, 300.0);
            } else if (v == Goal.gain && _targetWeightKg <= _weightKg) {
              _targetWeightKg = (_weightKg + 5.0).clamp(30.0, 300.0);
            }
          }),
          onBack: _back,
          onNext: _next,
        ),
      'target' => _TargetStep(
          stepIdx: 6,
          goal: _goal,
          currentWeightKg: _weightKg,
          targetWeightKg: _targetWeightKg,
          errorMessage: _targetError,
          onChange: (v) => setState(() => _targetWeightKg = v),
          onBack: _back,
          onNext: _next,
        ),
      'pace' => _PaceStep(
          stepIdx: 7,
          value: _pace,
          goal: _goal,
          currentWeightKg: _weightKg,
          targetWeightKg: _targetWeightKg,
          onChange: (v) => setState(() => _pace = v),
          onBack: _back,
          onNext: _next,
        ),
      'summary' => _SummaryStep(
          stepIdx: 8,
          result: calculate(_profile),
          targetWeightKg: _targetWeightKg,
          onBack: _back,
          onNext: _saveProfileAndFinish,
        ),
      'plan' => const _PlanGenerating(),
      _ => const SizedBox.shrink(),
    };
  }
}

// ─── Shared shell ──
class _StepShell extends StatelessWidget {
  final int stepIdx;
  final String title;
  final String? subtitle;
  final Widget child;
  final String cta;
  final VoidCallback? onCta;
  final VoidCallback? onBack;
  final bool disabled;
  final String? errorMessage;

  const _StepShell({
    required this.stepIdx,
    required this.title,
    this.subtitle,
    required this.child,
    this.cta = 'Continue',
    this.onCta,
    this.onBack,
    this.disabled = false,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bg,
      child: SafeArea(
        top: false,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 56),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
            child: Row(
              children: List.generate(9, (i) {
                return Expanded(
                  child: Container(
                    margin: EdgeInsets.only(right: i < 8 ? 4 : 0),
                    height: 3,
                    decoration: BoxDecoration(
                      color: i <= stepIdx ? AppColors.green : AppColors.line,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                );
              }),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Row(
              children: [
                if (onBack != null)
                  GestureDetector(
                    onTap: onBack,
                    child: const Icon(Icons.chevron_left, size: 24, color: AppColors.ink2),
                  ),
                const SizedBox(width: 12),
                Text('${stepIdx + 1} of 9',
                    style: AppText.body(
                        size: 13, weight: FontWeight.w600, color: AppColors.ink3)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              children: [
                Text(title,
                    style: AppText.display(
                        size: 32, weight: FontWeight.w600, letterSpacing: -0.8, height: 1.1)),
                if (subtitle != null) ...[
                  const SizedBox(height: 10),
                  Text(subtitle!,
                      style: AppText.body(
                          size: 15, color: AppColors.ink2, height: 1.5)),
                ],
                const SizedBox(height: 28),
                child,
                if (errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.fire.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('⚠️', style: TextStyle(fontSize: 16)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(errorMessage!,
                              style: AppText.body(size: 13, color: AppColors.fire)),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: AppButton(
              variant: ButtonVariant.green,
              size: ButtonSize.lg,
              fullWidth: true,
              onPressed: disabled ? null : onCta,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(cta),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, size: 18, color: Colors.white),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

// ─── Welcome ──
class _Welcome extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onSignIn;
  const _Welcome({required this.onNext, required this.onSignIn});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF8EA), AppColors.bg],
          stops: [0, 0.6],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 120, 28, 28),
              child: Column(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Transform.rotate(
                        angle: -6 * math.pi / 180,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: AppColors.green,
                            borderRadius: BorderRadius.circular(40),
                            boxShadow: AppShadows.pop,
                          ),
                          alignment: Alignment.center,
                          child: const Text('🥑', style: TextStyle(fontSize: 64)),
                        ),
                      ),
                      Positioned(
                        top: -8,
                        right: -12,
                        child: Transform.rotate(
                          angle: 12 * math.pi / 180,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.fire,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: const Text('✨', style: TextStyle(fontSize: 20)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: AppText.display(
                          size: 42, weight: FontWeight.w600, letterSpacing: -1.2, height: 1),
                      children: [
                        const TextSpan(text: 'Meet '),
                        TextSpan(
                          text: appName,
                          style: AppText.display(
                              size: 42,
                              weight: FontWeight.w700,
                              color: AppColors.green,
                              height: 1),
                        ),
                        const TextSpan(text: '.\nYour tastiest habit.'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 300),
                    child: Text(
                      'Snap a meal, count calories, crush goals. No forms, no guilt — just vibes.',
                      textAlign: TextAlign.center,
                      style: AppText.body(
                          size: 16, color: AppColors.ink2, height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
            child: Column(
              children: [
                AppButton(
                  variant: ButtonVariant.green,
                  size: ButtonSize.lg,
                  fullWidth: true,
                  onPressed: onNext,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text("Let's do this"),
                      const SizedBox(width: 6),
                      const Icon(Icons.chevron_right, size: 18, color: Colors.white),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: onSignIn,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: RichText(
                      text: TextSpan(
                        style: AppText.body(size: 14, color: AppColors.ink2),
                        children: [
                          const TextSpan(text: 'Got an account? '),
                          TextSpan(
                            text: 'Sign in',
                            style: AppText.body(
                                size: 14,
                                weight: FontWeight.w600,
                                color: AppColors.greenDeep),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

// ─── SelectRow ──
class _SelectRow extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  const _SelectRow({required this.selected, required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? AppColors.ink : AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? AppColors.ink : AppColors.line,
            width: 1.5,
          ),
          boxShadow: selected ? AppShadows.md : null,
        ),
        child: DefaultTextStyle(
          style: AppText.body(
              size: 16,
              weight: FontWeight.w600,
              color: selected ? AppColors.bg : AppColors.ink),
          child: Row(
            children: [
              Expanded(child: child),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? AppColors.bg : Colors.transparent,
                  border: Border.all(
                    color: selected ? AppColors.bg : AppColors.lineStrong,
                    width: 2,
                  ),
                ),
                alignment: Alignment.center,
                child: selected
                    ? const Icon(Icons.check, size: 14, color: AppColors.ink)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Gender ──
class _GenderStep extends StatelessWidget {
  final int stepIdx;
  final Gender value;
  final ValueChanged<Gender> onChange;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const _GenderStep({
    required this.stepIdx,
    required this.value,
    required this.onChange,
    required this.onBack,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final opts = <(Gender, String, String)>[
      (Gender.male, 'Male', '♂️'),
      (Gender.female, 'Female', '♀️'),
      (Gender.other, 'Other · Prefer not to say', '⚧'),
    ];
    return _StepShell(
      stepIdx: stepIdx,
      title: "What's your gender?",
      subtitle:
          'Select your gender — we use this only to personalize your calorie burn estimate.',
      onBack: onBack,
      onCta: onNext,
      child: Column(
        children: opts.map((o) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _SelectRow(
              selected: value == o.$1,
              onTap: () => onChange(o.$1),
              child: Row(
                children: [
                  Text(o.$3, style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 14),
                  Expanded(child: Text(o.$2)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─── Activity ──
class _ActivityStep extends StatelessWidget {
  final int stepIdx;
  final ActivityLevel value;
  final ValueChanged<ActivityLevel> onChange;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const _ActivityStep({
    required this.stepIdx,
    required this.value,
    required this.onChange,
    required this.onBack,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final opts = <(ActivityLevel, String, String, String)>[
      (ActivityLevel.sedentary, 'Mostly sitting', 'Desk job, little exercise', '🛋️'),
      (ActivityLevel.light, 'Lightly active', 'Some walking or 1–2 workouts / wk', '🚶'),
      (ActivityLevel.moderate, 'Moderately active', '3–4 workouts / wk', '🏃'),
      (ActivityLevel.very, 'Very active', 'Daily exercise or physical job', '💪'),
      (ActivityLevel.extreme, 'Extremely active', 'Intense training + physical job', '🔥'),
    ];
    return _StepShell(
      stepIdx: stepIdx,
      title: 'How active are you, really?',
      subtitle: 'Be honest — walking the dog counts, just not a lot.',
      onBack: onBack,
      onCta: onNext,
      child: Column(
        children: opts.map((o) {
          final isSelected = value == o.$1;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _SelectRow(
              selected: isSelected,
              onTap: () => onChange(o.$1),
              child: Row(
                children: [
                  Text(o.$4, style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(o.$2,
                            style: AppText.body(size: 16, weight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(o.$3,
                            style: AppText.body(
                                size: 13,
                                color: isSelected ? AppColors.ink4 : AppColors.ink3)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─── Measure ──
class _MeasureStep extends StatelessWidget {
  final int stepIdx;
  final double heightCm;
  final double weightKg;
  final bool isMetric;
  final ValueChanged<double> onHeightChange;
  final ValueChanged<double> onWeightChange;
  final ValueChanged<bool> onUnitChange;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const _MeasureStep({
    required this.stepIdx,
    required this.heightCm,
    required this.weightKg,
    required this.isMetric,
    required this.onHeightChange,
    required this.onWeightChange,
    required this.onUnitChange,
    required this.onBack,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final heightDisplay = isMetric
        ? heightCm.toStringAsFixed(0)
        : _formatFeetInches(heightCm);
    final heightUnit = isMetric ? 'cm' : '';
    final weightDisplay = isMetric
        ? weightKg.toStringAsFixed(1)
        : (weightKg / _kgPerLb).toStringAsFixed(1);
    final weightUnit = isMetric ? 'kg' : 'lb';
    return _StepShell(
      stepIdx: stepIdx,
      title: 'The numbers.',
      subtitle: "We'll do the math so you don't have to.",
      onBack: onBack,
      onCta: onNext,
      child: Column(
        children: [
          _MeasureField(
            label: 'HEIGHT',
            value: heightDisplay,
            unit: heightUnit,
            emoji: '📏',
            onTap: () async {
              final v = await _showHeightInput(
                context,
                isMetric: isMetric,
                heightCm: heightCm,
              );
              if (v != null) onHeightChange(v);
            },
          ),
          const SizedBox(height: 16),
          _MeasureField(
            label: 'CURRENT WEIGHT',
            value: weightDisplay,
            unit: weightUnit,
            emoji: '⚖️',
            onTap: () async {
              final v = await _showWeightInput(
                context,
                isMetric: isMetric,
                weightKg: weightKg,
              );
              if (v != null) onWeightChange(v);
            },
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppChip(
                active: isMetric,
                onTap: () => onUnitChange(true),
                child: const Text('Metric'),
              ),
              const SizedBox(width: 8),
              AppChip(
                active: !isMetric,
                onTap: () => onUnitChange(false),
                child: const Text('Imperial'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Unit conversion helpers ──
const double _kgPerLb = 0.45359237;
const double _cmPerIn = 2.54;

String _formatFeetInches(double cm) {
  final totalInches = (cm / _cmPerIn).round();
  final feet = totalInches ~/ 12;
  final inches = totalInches % 12;
  return "$feet'$inches\"";
}

class _MeasureField extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final String emoji;
  final VoidCallback? onTap;

  const _MeasureField({
    required this.label,
    required this.value,
    required this.unit,
    required this.emoji,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.bgSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(emoji, style: const TextStyle(fontSize: 22)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppText.caption(letterSpacing: 0.8)),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(value,
                          style: AppText.num(
                              size: 28, weight: FontWeight.w700, letterSpacing: -0.5)),
                      const SizedBox(width: 6),
                      Text(unit, style: AppText.body(size: 14, color: AppColors.ink3)),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 18, color: AppColors.ink3),
          ],
        ),
      ),
    );
  }
}

Future<double?> _showDecimalPicker(
  BuildContext context, {
  required String title,
  required String unit,
  required double min,
  required double max,
  required double initial,
}) async {
  // 0.1 step — represent as integer index for picker.
  final minTenths = (min * 10).round();
  final maxTenths = (max * 10).round();
  final initialTenths = (initial * 10).round().clamp(minTenths, maxTenths);
  int selected = initialTenths;
  return showModalBottomSheet<double>(
    context: context,
    backgroundColor: AppColors.bg,
    builder: (ctx) {
      return SafeArea(
        child: SizedBox(
          height: 320,
          child: Column(
            children: [
              _SheetHeader(
                  title: title,
                  onDone: () => Navigator.pop(ctx, selected / 10.0)),
              Expanded(
                child: CupertinoPicker(
                  itemExtent: 40,
                  scrollController: FixedExtentScrollController(
                      initialItem: initialTenths - minTenths),
                  onSelectedItemChanged: (i) => selected = minTenths + i,
                  children: List.generate(
                    maxTenths - minTenths + 1,
                    (i) => Center(
                      child: Text(
                          '${((minTenths + i) / 10.0).toStringAsFixed(1)} $unit',
                          style: AppText.num(size: 22, weight: FontWeight.w600)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Bottom sheet for typing height directly. Returns height in cm,
/// regardless of which unit system the user typed in.
Future<double?> _showHeightInput(
  BuildContext context, {
  required bool isMetric,
  required double heightCm,
}) async {
  final initialText = isMetric
      ? heightCm.toStringAsFixed(0)
      : (heightCm / _cmPerIn).round().toString();
  final controller = TextEditingController(text: initialText);
  // Place the caret at the end so users can edit immediately.
  controller.selection =
      TextSelection.collapsed(offset: controller.text.length);
  return showModalBottomSheet<double>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.bg,
    builder: (ctx) {
      String? errorText;
      return StatefulBuilder(builder: (ctx, setSt) {
        // Parse user input into cm. Imperial accepts "5'9", "5 ft 9", "5'9\"",
        // or a plain number interpreted as total inches.
        double? parseToCm() {
          final raw = controller.text.trim();
          if (raw.isEmpty) return null;
          if (isMetric) {
            final cm = double.tryParse(raw);
            if (cm == null || cm < 100 || cm > 250) return null;
            return cm;
          }
          final ftIn = RegExp(r'''^\s*(\d+)\s*[′'ft]+\s*(\d+)?\s*[″"in]*\s*$''')
              .firstMatch(raw);
          if (ftIn != null) {
            final ft = int.parse(ftIn.group(1)!);
            final inch = int.parse(ftIn.group(2) ?? '0');
            final totalIn = ft * 12 + inch;
            if (totalIn < 40 || totalIn > 98) return null;
            return totalIn * _cmPerIn;
          }
          final inches = double.tryParse(raw);
          if (inches == null || inches < 40 || inches > 98) return null;
          return inches * _cmPerIn;
        }
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Height',
                      style: AppText.body(size: 16, weight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    keyboardType: TextInputType.text,
                    decoration: InputDecoration(
                      hintText: isMetric ? 'e.g. 175' : "e.g. 5'9 or 69",
                      suffixText: isMetric ? 'cm' : 'in / ft\'in',
                      errorText: errorText,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) {
                      if (errorText != null) setSt(() => errorText = null);
                    },
                    onSubmitted: (_) {
                      final v = parseToCm();
                      if (v == null) {
                        setSt(() => errorText = isMetric
                            ? 'Enter 100–250 cm'
                            : "Enter 40–98 in (or 3'4 – 8'2)");
                      } else {
                        Navigator.pop(ctx, v);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    variant: ButtonVariant.green,
                    size: ButtonSize.md,
                    fullWidth: true,
                    onPressed: () {
                      final v = parseToCm();
                      if (v == null) {
                        setSt(() => errorText = isMetric
                            ? 'Enter 100–250 cm'
                            : "Enter 40–98 in (or 3'4 – 8'2)");
                      } else {
                        Navigator.pop(ctx, v);
                      }
                    },
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
          ),
        );
      });
    },
  );
}

/// Bottom sheet for typing weight directly. Returns weight in kg,
/// regardless of which unit system the user typed in.
Future<double?> _showWeightInput(
  BuildContext context, {
  required bool isMetric,
  required double weightKg,
}) async {
  final initialText = isMetric
      ? weightKg.toStringAsFixed(1)
      : (weightKg / _kgPerLb).toStringAsFixed(1);
  final controller = TextEditingController(text: initialText);
  controller.selection =
      TextSelection.collapsed(offset: controller.text.length);
  return showModalBottomSheet<double>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.bg,
    builder: (ctx) {
      String? errorText;
      return StatefulBuilder(builder: (ctx, setSt) {
        double? parseToKg() {
          final raw = controller.text.trim();
          if (raw.isEmpty) return null;
          final n = double.tryParse(raw);
          if (n == null) return null;
          if (isMetric) {
            if (n < 30 || n > 300) return null;
            return n;
          }
          // Imperial: lb. 30 kg ≈ 66 lb · 300 kg ≈ 661 lb.
          if (n < 66 || n > 661) return null;
          return n * _kgPerLb;
        }
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Current weight',
                      style: AppText.body(size: 16, weight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      hintText: isMetric ? 'e.g. 75.2' : 'e.g. 165.8',
                      suffixText: isMetric ? 'kg' : 'lb',
                      errorText: errorText,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) {
                      if (errorText != null) setSt(() => errorText = null);
                    },
                    onSubmitted: (_) {
                      final v = parseToKg();
                      if (v == null) {
                        setSt(() => errorText = isMetric
                            ? 'Enter 30–300 kg'
                            : 'Enter 66–661 lb');
                      } else {
                        Navigator.pop(ctx, v);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    variant: ButtonVariant.green,
                    size: ButtonSize.md,
                    fullWidth: true,
                    onPressed: () {
                      final v = parseToKg();
                      if (v == null) {
                        setSt(() => errorText = isMetric
                            ? 'Enter 30–300 kg'
                            : 'Enter 66–661 lb');
                      } else {
                        Navigator.pop(ctx, v);
                      }
                    },
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
          ),
        );
      });
    },
  );
}

class _SheetHeader extends StatelessWidget {
  final String title;
  final VoidCallback onDone;
  const _SheetHeader({required this.title, required this.onDone});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: AppText.body(size: 16, weight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: onDone,
            child: Text('Done',
                style: AppText.body(
                    size: 15,
                    weight: FontWeight.w700,
                    color: AppColors.greenDeep)),
          ),
        ],
      ),
    );
  }
}

// ─── DOB ──
class _DobStep extends StatelessWidget {
  final int stepIdx;
  final DateTime dob;
  final int ageYears;
  final String? errorMessage;
  final ValueChanged<DateTime> onChange;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const _DobStep({
    required this.stepIdx,
    required this.dob,
    required this.ageYears,
    required this.errorMessage,
    required this.onChange,
    required this.onBack,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final maxYear = DateTime.now().year;
    return _StepShell(
      stepIdx: stepIdx,
      title: "When's your birthday?",
      subtitle: 'Age affects your baseline metabolic rate.',
      onBack: onBack,
      onCta: onNext,
      disabled: errorMessage != null,
      errorMessage: errorMessage,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.line),
            ),
            height: 180,
            child: Row(
              children: [
                Expanded(
                  child: _WheelColumn(
                    initialIndex: dob.month - 1,
                    itemCount: 12,
                    label: (i) => _monthNames[i],
                    onChange: (i) => onChange(_clampDob(
                        DateTime(dob.year, i + 1, dob.day))),
                  ),
                ),
                Expanded(
                  child: _WheelColumn(
                    initialIndex: dob.day - 1,
                    itemCount: _daysInMonth(dob.year, dob.month),
                    label: (i) => '${i + 1}',
                    onChange: (i) => onChange(_clampDob(
                        DateTime(dob.year, dob.month, i + 1))),
                  ),
                ),
                Expanded(
                  child: _WheelColumn(
                    // Year range: 1925 .. current year. Index = year - 1925.
                    initialIndex: dob.year - 1925,
                    itemCount: maxYear - 1925 + 1,
                    label: (i) => '${1925 + i}',
                    onChange: (i) => onChange(_clampDob(
                        DateTime(1925 + i, dob.month, dob.day))),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: AppText.body(size: 13, color: AppColors.ink3),
              children: [
                const TextSpan(text: "You're "),
                TextSpan(
                  text: '$ageYears years old',
                  style: AppText.body(
                      size: 13, weight: FontWeight.w700, color: AppColors.ink),
                ),
                const TextSpan(text: ' 🎂'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static int _daysInMonth(int year, int month) {
    final firstOfNextMonth =
        month == 12 ? DateTime(year + 1, 1, 1) : DateTime(year, month + 1, 1);
    return firstOfNextMonth.subtract(const Duration(days: 1)).day;
  }

  static DateTime _clampDob(DateTime d) {
    // Guard against picking e.g. Feb 30 by clamping the day to that month's max.
    final maxDay = _daysInMonth(d.year, d.month);
    final day = d.day > maxDay ? maxDay : d.day;
    return DateTime(d.year, d.month, day);
  }
}

class _WheelColumn extends StatelessWidget {
  final int initialIndex;
  final int itemCount;
  final String Function(int) label;
  final ValueChanged<int> onChange;

  const _WheelColumn({
    required this.initialIndex,
    required this.itemCount,
    required this.label,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    final maxIndex = itemCount > 0 ? itemCount - 1 : 0;
    final clampedInitial = initialIndex < 0
        ? 0
        : (initialIndex > maxIndex ? maxIndex : initialIndex);
    return CupertinoPicker(
      itemExtent: 36,
      scrollController:
          FixedExtentScrollController(initialItem: clampedInitial),
      selectionOverlay: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.line, width: 1),
            bottom: BorderSide(color: AppColors.line, width: 1),
          ),
        ),
      ),
      onSelectedItemChanged: onChange,
      children: List.generate(
        itemCount,
        (i) => Center(
          child: Text(label(i),
              style: AppText.num(size: 18, weight: FontWeight.w600)),
        ),
      ),
    );
  }
}

// ─── Goal ──
class _GoalStep extends StatelessWidget {
  final int stepIdx;
  final Goal value;
  final ValueChanged<Goal> onChange;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const _GoalStep({
    required this.stepIdx,
    required this.value,
    required this.onChange,
    required this.onBack,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final opts = <(Goal, String, String, String, Color)>[
      (Goal.lose, 'Drop some weight', 'Calorie deficit plan', '📉', AppColors.proteinSoft),
      (Goal.maintain, 'Stay where I am', 'Hold current weight', '⚖️', AppColors.greenSoft),
      (Goal.gain, 'Build muscle', 'Calorie surplus + protein', '💪', AppColors.fatSoft),
    ];
    return _StepShell(
      stepIdx: stepIdx,
      title: 'What are you here for?',
      subtitle: 'You can change this anytime.',
      onBack: onBack,
      onCta: onNext,
      child: Column(
        children: opts.map((o) {
          final isSelected = value == o.$1;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _SelectRow(
              selected: isSelected,
              onTap: () => onChange(o.$1),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: o.$5,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(o.$4, style: const TextStyle(fontSize: 22)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(o.$2,
                            style: AppText.body(size: 16, weight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(o.$3,
                            style: AppText.body(
                                size: 13,
                                color: isSelected ? AppColors.ink4 : AppColors.ink3)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─── Target ──
class _TargetStep extends StatelessWidget {
  final int stepIdx;
  final Goal goal;
  final double currentWeightKg;
  final double targetWeightKg;
  final String? errorMessage;
  final ValueChanged<double> onChange;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const _TargetStep({
    required this.stepIdx,
    required this.goal,
    required this.currentWeightKg,
    required this.targetWeightKg,
    required this.errorMessage,
    required this.onChange,
    required this.onBack,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final delta = targetWeightKg - currentWeightKg;
    final deltaSign = delta > 0 ? '+' : '';
    final deltaColor = delta == 0
        ? AppColors.ink3
        : (delta < 0 ? AppColors.greenDeep : AppColors.fire);
    // Constrain picker range per goal so user can't pick an invalid target:
    //   Lose     → target must be < current
    //   Gain     → target must be > current
    //   Maintain → target locked to current (no picker)
    final pickerMin = goal == Goal.gain
        ? (currentWeightKg + 0.1).clamp(30.0, 300.0)
        : 30.0;
    final pickerMax = goal == Goal.lose
        ? (currentWeightKg - 0.1).clamp(30.0, 300.0)
        : 300.0;
    final isMaintain = goal == Goal.maintain;
    return _StepShell(
      stepIdx: stepIdx,
      title: 'Where you headed?',
      subtitle: isMaintain
          ? "Maintain plan — we'll hold you at your current weight."
          : "This is your goal weight. Don't stress — it's flexible.",
      onBack: onBack,
      onCta: onNext,
      disabled: errorMessage != null,
      errorMessage: errorMessage,
      child: GestureDetector(
        onTap: isMaintain
            ? null
            : () async {
                final v = await _showDecimalPicker(
                  context,
                  title: 'Goal weight',
                  unit: 'kg',
                  min: pickerMin,
                  max: pickerMax,
                  initial: targetWeightKg.clamp(pickerMin, pickerMax),
                );
                if (v != null) onChange(v);
              },
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            children: [
              Text('GOAL WEIGHT', style: AppText.caption(letterSpacing: 0.8)),
              const SizedBox(height: 14),
              Text(targetWeightKg.toStringAsFixed(1),
                  style: AppText.display(
                      size: 64,
                      weight: FontWeight.w600,
                      color: AppColors.greenDeep,
                      letterSpacing: -2,
                      height: 1)),
              const SizedBox(height: 4),
              Text(isMaintain ? 'kilograms · locked to current' : 'kilograms · tap to change',
                  style: AppText.body(size: 13, color: AppColors.ink2)),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.bgSoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _MiniStat(
                        label: 'Current',
                        value: currentWeightKg.toStringAsFixed(1),
                        unit: 'kg',
                      ),
                    ),
                    const Icon(Icons.chevron_right, size: 20, color: AppColors.ink3),
                    Expanded(
                      child: _MiniStat(
                        label: 'Target',
                        value: targetWeightKg.toStringAsFixed(1),
                        unit: 'kg',
                        valueColor: AppColors.greenDeep,
                      ),
                    ),
                    const Icon(Icons.chevron_right, size: 20, color: AppColors.ink3),
                    Expanded(
                      child: _MiniStat(
                        label: 'To go',
                        value: '$deltaSign${delta.toStringAsFixed(1)}',
                        unit: 'kg',
                        valueColor: deltaColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final Color? valueColor;
  const _MiniStat({
    required this.label,
    required this.value,
    required this.unit,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.body(size: 12, color: AppColors.ink3)),
        RichText(
          text: TextSpan(
            style: AppText.num(
                size: 20,
                weight: FontWeight.w700,
                color: valueColor ?? AppColors.ink,
                letterSpacing: 0),
            children: [
              TextSpan(text: value),
              TextSpan(
                text: ' $unit',
                style: AppText.body(
                    size: 13,
                    weight: FontWeight.w500,
                    color: AppColors.ink3),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Pace ──
class _PaceStep extends StatelessWidget {
  final int stepIdx;
  final Pace value;
  final Goal goal;
  final double currentWeightKg;
  final double targetWeightKg;
  final ValueChanged<Pace> onChange;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const _PaceStep({
    required this.stepIdx,
    required this.value,
    required this.goal,
    required this.currentWeightKg,
    required this.targetWeightKg,
    required this.onChange,
    required this.onBack,
    required this.onNext,
  });

  String _weeksLabel(Pace p) {
    final adj = paceAdjustment(goal, p);
    final weeks = computeWeeksToGoal(
      currentWeightKg: currentWeightKg,
      targetWeightKg: targetWeightKg,
      dailyAdjustmentKcal: adj,
    );
    return weeks == null ? 'no timeline' : '$weeks weeks to goal';
  }

  @override
  Widget build(BuildContext context) {
    final opts = <(Pace, String, String, String, bool)>[
      (Pace.slowly, 'Easy does it', '0.25 kg / week', '🐢', false),
      (Pace.steadily, 'Balanced', '0.5 kg / week · recommended', '🚶', true),
      (Pace.aggressively, 'Full send', '1 kg / week · harder', '⚡', false),
    ];
    return _StepShell(
      stepIdx: stepIdx,
      title: 'How fast?',
      subtitle: "Slow and steady sticks. Fast is harder, won't lie.",
      onBack: onBack,
      onCta: onNext,
      child: Column(
        children: opts.map((o) {
          final timeline = _weeksLabel(o.$1);
          final isSelected = value == o.$1;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _SelectRow(
              selected: isSelected,
              onTap: () => onChange(o.$1),
              child: Row(
                children: [
                  Text(o.$4, style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(o.$2,
                                style: AppText.body(size: 16, weight: FontWeight.w600)),
                            if (o.$5) ...[
                              const SizedBox(width: 6),
                              const AppTag(text: 'Pick', color: TagColor.green),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text('${o.$3} · $timeline',
                            style: AppText.body(
                                size: 13,
                                color: isSelected ? AppColors.ink4 : AppColors.ink3)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─── Summary ──
class _SummaryStep extends StatelessWidget {
  final int stepIdx;
  final CalorieResult result;
  final double targetWeightKg;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const _SummaryStep({
    required this.stepIdx,
    required this.result,
    required this.targetWeightKg,
    required this.onBack,
    required this.onNext,
  });

  String _formatKcal(double kcal) {
    final n = kcal.round();
    final s = n.toString();
    if (s.length <= 3) return s;
    final head = s.substring(0, s.length - 3);
    final tail = s.substring(s.length - 3);
    return '$head,$tail';
  }

  String _formatDate(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final macroPct = result.percentages;
    final timeline = result.weeksToGoal == null
        ? 'Maintenance plan'
        : 'Estimated ${result.weeksToGoal} weeks at ${_paceKgPerWeek(result.dailyAdjustmentKcal)} kg / week';
    final goalDate = result.weeksToGoal == null
        ? null
        : DateTime.now().add(Duration(days: result.weeksToGoal! * 7));
    return _StepShell(
      stepIdx: stepIdx,
      title: "Here's your plan.",
      subtitle: 'We built this from your answers. All tweakable later.',
      cta: 'Looks good',
      onBack: onBack,
      onCta: onNext,
      child: Column(
        children: [
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text('DAILY TARGET', style: AppText.caption(letterSpacing: 1)),
                const SizedBox(height: 6),
                Text(_formatKcal(result.dailyTargetKcal),
                    style: AppText.display(
                        size: 56, weight: FontWeight.w600, letterSpacing: -1.5, height: 1)),
                const SizedBox(height: 6),
                Text('calories / day',
                    style: AppText.body(size: 14, color: AppColors.ink3)),
                const SizedBox(height: 18),
                Container(height: 1, color: AppColors.line),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _MacroStat(
                        color: AppColors.protein,
                        label: 'PROTEIN',
                        value: '${result.proteinG}g',
                        pct: '${(macroPct.protein * 100).round()}%',
                      ),
                    ),
                    Expanded(
                      child: _MacroStat(
                        color: AppColors.carbs,
                        label: 'CARBS',
                        value: '${result.carbsG}g',
                        pct: '${(macroPct.carbs * 100).round()}%',
                      ),
                    ),
                    Expanded(
                      child: _MacroStat(
                        color: AppColors.fat,
                        label: 'FAT',
                        value: '${result.fatG}g',
                        pct: '${(macroPct.fat * 100).round()}%',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Breakdown: BMR, TDEE, expected date — so the user can see exactly
          // where the daily target came from. Surfacing these is what bug
          // report row 9 asked for.
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('THE MATH', style: AppText.caption(letterSpacing: 1)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _BreakdownStat(
                        label: 'BMR',
                        value: _formatKcal(result.bmr),
                        unit: 'kcal',
                      ),
                    ),
                    Expanded(
                      child: _BreakdownStat(
                        label: 'TDEE',
                        value: _formatKcal(result.tdee),
                        unit: 'kcal',
                      ),
                    ),
                    Expanded(
                      child: _BreakdownStat(
                        label: 'Adjust',
                        value: result.dailyAdjustmentKcal == 0
                            ? '0'
                            : (result.dailyAdjustmentKcal > 0
                                ? '+${result.dailyAdjustmentKcal}'
                                : '${result.dailyAdjustmentKcal}'),
                        unit: 'kcal',
                        valueColor: result.dailyAdjustmentKcal == 0
                            ? AppColors.ink
                            : (result.dailyAdjustmentKcal < 0
                                ? AppColors.greenDeep
                                : AppColors.fire),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.greenSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: const Text('🎯', style: TextStyle(fontSize: 22)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Goal: ${result.dailyAdjustmentKcal == 0 ? 'Hold ${targetWeightKg.toStringAsFixed(1)} kg' : 'Reach ${targetWeightKg.toStringAsFixed(1)} kg'}',
                          style: AppText.body(size: 14, weight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(timeline,
                          style: AppText.body(size: 12, color: AppColors.ink3)),
                      if (goalDate != null) ...[
                        const SizedBox(height: 2),
                        Text('Expected: ${_formatDate(goalDate)}',
                            style: AppText.body(
                                size: 12,
                                weight: FontWeight.w600,
                                color: AppColors.greenDeep)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (result.floorApplied) ...[
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('⚠️', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Your target has been set to the safe minimum. We recommend consulting a nutritionist for aggressive deficits.',
                      style: AppText.body(size: 13, color: AppColors.ink2, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _paceKgPerWeek(int dailyAdjustmentKcal) {
    // dailyAdj kcal/day × 7 days ÷ 7700 kcal/kg = kg/week
    final v = (dailyAdjustmentKcal.abs() * 7) / 7700;
    return v.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');
  }
}

class _BreakdownStat extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final Color? valueColor;

  const _BreakdownStat({
    required this.label,
    required this.value,
    required this.unit,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: AppText.caption(size: 11, letterSpacing: 0.5, color: AppColors.ink3)),
        const SizedBox(height: 4),
        RichText(
          text: TextSpan(
            style: AppText.num(
                size: 18,
                weight: FontWeight.w700,
                color: valueColor ?? AppColors.ink,
                letterSpacing: 0),
            children: [
              TextSpan(text: value),
              TextSpan(
                text: ' $unit',
                style: AppText.body(
                    size: 11,
                    weight: FontWeight.w500,
                    color: AppColors.ink3),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MacroStat extends StatelessWidget {
  final Color color;
  final String label;
  final String value;
  final String pct;

  const _MacroStat({
    required this.color,
    required this.label,
    required this.value,
    required this.pct,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Column(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: AppText.caption(size: 11, letterSpacing: 0.5, color: AppColors.ink3)),
          const SizedBox(height: 2),
          Text(value,
              style: AppText.num(size: 20, weight: FontWeight.w700, letterSpacing: 0)),
          const SizedBox(height: 1),
          Text(pct,
              style: AppText.body(size: 11, weight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

// ─── Plan generating ──
class _PlanGenerating extends StatefulWidget {
  const _PlanGenerating();

  @override
  State<_PlanGenerating> createState() => _PlanGeneratingState();
}

class _PlanGeneratingState extends State<_PlanGenerating>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        duration: const Duration(milliseconds: 1600), vsync: this)
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.greenSoft, AppColors.bg],
          stops: [0, 0.7],
        ),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (_, __) => Transform.scale(
              scale: 1 + 0.08 * _pulse.value,
              child: Container(
                width: 120,
                height: 120,
                decoration: const BoxDecoration(
                  color: AppColors.green,
                  shape: BoxShape.circle,
                  boxShadow: AppShadows.pop,
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.auto_awesome, size: 52, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 36),
          Text('Cooking up your plan…',
              textAlign: TextAlign.center,
              style: AppText.display(
                  size: 30, weight: FontWeight.w600, letterSpacing: -0.6)),
          const SizedBox(height: 10),
          Text('Crunching numbers. This is the boring bit.',
              textAlign: TextAlign.center,
              style: AppText.body(size: 15, color: AppColors.ink2)),
        ],
      ),
    );
  }
}

