import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/api_user.dart';
import '../models/user_profile.dart';
import '../services/calorie_calculator.dart';
import '../services/profile_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/mascot_loader.dart';
import '../widgets/primitives.dart';

/// Editable Plan screen.
///
/// Hosts the editable subset of the user's profile that drives calorie /
/// macro targets: gender, height, weight, target weight, activity, goal,
/// pace. Saving recomputes the daily target and PATCHes everything (plus a
/// recomputed water target) to the backend, then pops back to Profile.
///
/// This screen is reached from the Profile screen's "Plan" settings row.
class PlanEditScreen extends ConsumerStatefulWidget {
  /// Called both for the back chevron and after a successful save.
  final VoidCallback onClose;

  const PlanEditScreen({super.key, required this.onClose});

  @override
  ConsumerState<PlanEditScreen> createState() => _PlanEditScreenState();
}

class _PlanEditScreenState extends ConsumerState<PlanEditScreen> {
  // Editable form state. Hydrated from `currentUserProvider` once the future
  // resolves (see `_hydrateFrom`). Defaults mirror the onboarding starting
  // points so a brand-new user with mostly-null fields still gets sensible
  // pickers.
  Gender _gender = Gender.male;
  ActivityLevel _activity = ActivityLevel.moderate;
  Goal _goal = Goal.lose;
  Pace _pace = Pace.steadily;
  double _heightCm = 175;
  double _weightKg = 75.0;
  double _targetWeightKg = 70.0;
  DateTime _dob = DateTime(1997, 8, 17);

  // Snapshot of what's on the server. Drives the dirty-check (Save enabled?)
  // and lets us PATCH the full set of related fields on save.
  ApiUser? _serverUser;
  bool _hydrated = false;
  bool _saving = false;

  void _hydrateFrom(ApiUser u) {
    if (_hydrated) return;
    _hydrated = true;
    _serverUser = u;
    _gender = _parseGender(u.gender) ?? _gender;
    _activity = _parseActivity(u.activityLevel) ?? _activity;
    _goal = _parseGoal(u.goal) ?? _goal;
    _pace = _parsePace(u.pace) ?? _pace;
    _heightCm = u.heightCm ?? _heightCm;
    _weightKg = u.weightKg ?? _weightKg;
    _targetWeightKg = u.targetWeightKg ?? u.weightKg ?? _targetWeightKg;
    _dob = u.dob ?? _dob;
  }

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

  /// True if any editable field differs from the server snapshot.
  bool get _isDirty {
    final u = _serverUser;
    if (u == null) return false;
    return _parseGender(u.gender) != _gender ||
        _parseActivity(u.activityLevel) != _activity ||
        _parseGoal(u.goal) != _goal ||
        _parsePace(u.pace) != _pace ||
        (u.heightCm ?? -1) != _heightCm ||
        (u.weightKg ?? -1) != _weightKg ||
        (u.targetWeightKg ?? -1) != _targetWeightKg;
  }

  Future<void> _save() async {
    if (_saving || !_isDirty) return;
    setState(() => _saving = true);
    try {
      final result = calculate(_profile);
      // Hydration default mirrors onboarding: 35 ml per kg, clamped 1.5–4.0 L.
      final waterMl = (_weightKg * 35).round().clamp(1500, 4000);
      await ref.read(profileServiceProvider).patchMe(
            gender: _gender.name,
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
          );
      ref.invalidate(currentUserProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Plan updated'),
        backgroundColor: AppColors.greenDeep,
      ));
      widget.onClose();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not update plan: $e'),
        backgroundColor: AppColors.fire,
      ));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);
    return Container(
      color: AppColors.bg,
      child: SafeArea(
        top: false,
        child: userAsync.when(
          loading: () => MascotLoader.center(label: 'Loading plan…'),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Could not load plan',
                    style: AppText.body(size: 15, weight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text('$e',
                    textAlign: TextAlign.center,
                    style: AppText.body(size: 13, color: AppColors.ink3)),
                const SizedBox(height: 18),
                AppButton(
                  variant: ButtonVariant.outline,
                  onPressed: () => ref.invalidate(currentUserProvider),
                  child: const Text('Retry'),
                ),
              ]),
            ),
          ),
          data: (u) {
            _hydrateFrom(u);
            return _buildBody();
          },
        ),
      ),
    );
  }

  Widget _buildBody() {
    final preview = calculate(_profile);
    final canSave = _isDirty && !_saving;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // ── Header ──────────────────────────────────────────────────────
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 56, 12, 0),
        child: Row(children: [
          GestureDetector(
            onTap: widget.onClose,
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(Icons.chevron_left, size: 26, color: AppColors.ink2),
            ),
          ),
          const SizedBox(width: 4),
          Text('Plan',
              style: AppText.display(
                  size: 28, weight: FontWeight.w600, letterSpacing: -0.6)),
          const Spacer(),
          // Save action — pill that turns green when dirty, gray otherwise.
          GestureDetector(
            onTap: canSave ? _save : null,
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                color: canSave ? AppColors.green : AppColors.bgSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Colors.white)),
                    )
                  : Text('Save',
                      style: AppText.body(
                          size: 13,
                          weight: FontWeight.w700,
                          color: canSave ? Colors.white : AppColors.ink3)),
            ),
          ),
        ]),
      ),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            _PlanRow(
                label: 'Gender',
                value: _genderLabel(_gender),
                emoji: _genderEmoji(_gender),
                onTap: _saving ? null : _pickGender),
            _PlanRow(
                label: 'Height',
                value: '${_heightCm.toStringAsFixed(0)} cm',
                emoji: '📏',
                onTap: _saving ? null : _pickHeight),
            _PlanRow(
                label: 'Current weight',
                value: '${_weightKg.toStringAsFixed(1)} kg',
                emoji: '⚖️',
                onTap: _saving ? null : _pickWeight),
            _PlanRow(
                label: 'Target weight',
                value: '${_targetWeightKg.toStringAsFixed(1)} kg',
                emoji: '🎯',
                onTap: _saving ? null : _pickTargetWeight),
            _PlanRow(
                label: 'Activity level',
                value: _activityLabel(_activity),
                emoji: _activityEmoji(_activity),
                onTap: _saving ? null : _pickActivity),
            _PlanRow(
                label: 'Goal',
                value: _goalLabel(_goal),
                emoji: _goalEmoji(_goal),
                onTap: _saving ? null : _pickGoal),
            _PlanRow(
                label: 'Pace',
                value: _paceLabel(_pace),
                emoji: _paceEmoji(_pace),
                onTap: _saving ? null : _pickPace),
            const SizedBox(height: 16),
            _DailyTargetPreview(result: preview),
          ],
        ),
      ),
    ]);
  }

  // ── Picker handlers ────────────────────────────────────────────────────

  Future<void> _pickGender() async {
    final v = await _showRadioPicker<Gender>(
      context,
      title: 'Gender',
      current: _gender,
      options: const [
        (Gender.male, 'Male'),
        (Gender.female, 'Female'),
        (Gender.other, 'Other'),
      ],
    );
    if (v != null) setState(() => _gender = v);
  }

  Future<void> _pickHeight() async {
    final v = await _showNumPicker(context,
        title: 'Height',
        unit: 'cm',
        min: 100,
        max: 250,
        initial: _heightCm.round(),
        decimal: false);
    if (v != null) setState(() => _heightCm = v.toDouble());
  }

  Future<void> _pickWeight() async {
    final v = await _showNumPicker(context,
        title: 'Current weight',
        unit: 'kg',
        min: 30.0,
        max: 300.0,
        initial: _weightKg,
        decimal: true);
    if (v != null) setState(() => _weightKg = v.toDouble());
  }

  Future<void> _pickTargetWeight() async {
    final v = await _showNumPicker(context,
        title: 'Target weight',
        unit: 'kg',
        min: 30.0,
        max: 300.0,
        initial: _targetWeightKg,
        decimal: true);
    if (v != null) setState(() => _targetWeightKg = v.toDouble());
  }

  Future<void> _pickActivity() async {
    final v = await _showRadioPicker<ActivityLevel>(
      context,
      title: 'Activity level',
      current: _activity,
      options: const [
        (ActivityLevel.sedentary, 'Mostly sitting'),
        (ActivityLevel.light, 'Lightly active'),
        (ActivityLevel.moderate, 'Moderately active'),
        (ActivityLevel.very, 'Very active'),
        (ActivityLevel.extreme, 'Extremely active'),
      ],
    );
    if (v != null) setState(() => _activity = v);
  }

  Future<void> _pickGoal() async {
    final v = await _showRadioPicker<Goal>(
      context,
      title: 'Goal',
      current: _goal,
      options: const [
        (Goal.lose, 'Lose'),
        (Goal.maintain, 'Maintain'),
        (Goal.gain, 'Gain'),
      ],
    );
    if (v != null) setState(() => _goal = v);
  }

  Future<void> _pickPace() async {
    final v = await _showRadioPicker<Pace>(
      context,
      title: 'Pace',
      current: _pace,
      options: const [
        (Pace.slowly, 'Slowly'),
        (Pace.steadily, 'Steadily'),
        (Pace.aggressively, 'Aggressively'),
      ],
    );
    if (v != null) setState(() => _pace = v);
  }
}

// ── Plan row ──────────────────────────────────────────────────────────────

class _PlanRow extends StatelessWidget {
  final String label;
  final String value;
  final String emoji;
  final VoidCallback? onTap;

  const _PlanRow({
    required this.label,
    required this.value,
    required this.emoji,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                  color: AppColors.bgSoft,
                  borderRadius: BorderRadius.circular(12)),
              alignment: Alignment.center,
              child: Text(emoji, style: const TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: AppText.body(
                            size: 12,
                            color: AppColors.ink3,
                            weight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(value,
                        style:
                            AppText.body(size: 15, weight: FontWeight.w600)),
                  ]),
            ),
            const Icon(Icons.chevron_right, size: 18, color: AppColors.ink3),
          ]),
        ),
      ),
    );
  }
}

// ── Daily target preview ──────────────────────────────────────────────────

class _DailyTargetPreview extends StatelessWidget {
  final CalorieResult result;
  const _DailyTargetPreview({required this.result});

  String _formatKcal(double kcal) {
    final n = kcal.round();
    final s = n.toString();
    if (s.length <= 3) return s;
    final head = s.substring(0, s.length - 3);
    final tail = s.substring(s.length - 3);
    return '$head,$tail';
  }

  Widget _macroCell(Color color, String label, String value) => Column(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: AppText.caption(
                  size: 10, letterSpacing: 0.5, color: AppColors.ink3)),
          const SizedBox(height: 2),
          Text(value,
              style: AppText.num(
                  size: 18, weight: FontWeight.w700, letterSpacing: 0)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('DAILY TARGET (PREVIEW)',
              style: AppText.caption(letterSpacing: 1)),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(_formatKcal(result.dailyTargetKcal),
                  style: AppText.display(
                      size: 36,
                      weight: FontWeight.w600,
                      letterSpacing: -1,
                      height: 1)),
              const SizedBox(width: 6),
              Text('kcal / day',
                  style: AppText.body(size: 13, color: AppColors.ink3)),
            ],
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
                child: _macroCell(
                    AppColors.protein, 'PROTEIN', '${result.proteinG}g')),
            Expanded(
                child:
                    _macroCell(AppColors.carbs, 'CARBS', '${result.carbsG}g')),
            Expanded(
                child: _macroCell(AppColors.fat, 'FAT', '${result.fatG}g')),
          ]),
        ],
      ),
    );
  }
}

// ── Picker bottom sheets (local copies of onboarding helpers) ─────────────

/// Shared numeric picker. [decimal] true = 0.1-step decimal; false = integer.
/// Picker tracks an integer index over [min..max] (in steps), and we map
/// back to int or double on Done.
Future<num?> _showNumPicker(
  BuildContext context, {
  required String title,
  required String unit,
  required num min,
  required num max,
  required num initial,
  required bool decimal,
}) {
  final scale = decimal ? 10 : 1;
  final lo = (min.toDouble() * scale).round();
  final hi = (max.toDouble() * scale).round();
  int sel = (initial.toDouble() * scale).round().clamp(lo, hi);
  String label(int idx) =>
      decimal ? '${(idx / 10.0).toStringAsFixed(1)} $unit' : '$idx $unit';
  num result() => decimal ? sel / 10.0 : sel;
  return showModalBottomSheet<num>(
    context: context,
    backgroundColor: AppColors.bg,
    builder: (ctx) => SafeArea(
      child: SizedBox(
        height: 320,
        child: Column(
          children: [
            _SheetHeader(title: title, onDone: () => Navigator.pop(ctx, result())),
            Expanded(
              child: CupertinoPicker(
                itemExtent: 40,
                scrollController:
                    FixedExtentScrollController(initialItem: sel - lo),
                onSelectedItemChanged: (i) => sel = lo + i,
                children: List.generate(
                  hi - lo + 1,
                  (i) => Center(
                    child: Text(label(lo + i),
                        style: AppText.num(size: 22, weight: FontWeight.w600)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<T?> _showRadioPicker<T>(
  BuildContext context, {
  required String title,
  required T current,
  required List<(T, String)> options,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: AppColors.bg,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 0, 0, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SheetHeader(title: title, onDone: () => Navigator.pop(ctx)),
            ...options.map((o) {
              final sel = o.$1 == current;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.pop(ctx, o.$1),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: sel ? AppColors.ink : AppColors.card,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                        color: sel ? AppColors.ink : AppColors.line, width: 1.5),
                  ),
                  child: Row(children: [
                    Expanded(
                      child: Text(o.$2,
                          style: AppText.body(
                              size: 15,
                              weight: FontWeight.w600,
                              color: sel ? AppColors.bg : AppColors.ink)),
                    ),
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: sel ? AppColors.bg : Colors.transparent,
                        border: Border.all(
                            color: sel ? AppColors.bg : AppColors.lineStrong,
                            width: 2),
                      ),
                      alignment: Alignment.center,
                      child: sel
                          ? const Icon(Icons.check, size: 12, color: AppColors.ink)
                          : null,
                    ),
                  ]),
                ),
              );
            }),
          ],
        ),
      ),
    ),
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

// ── Enum <-> string + label helpers ───────────────────────────────────────

Gender? _parseGender(String? s) => switch (s) {
      'male' => Gender.male,
      'female' => Gender.female,
      'other' => Gender.other,
      _ => null,
    };

ActivityLevel? _parseActivity(String? s) => switch (s) {
      'sedentary' => ActivityLevel.sedentary,
      'light' => ActivityLevel.light,
      'moderate' => ActivityLevel.moderate,
      'very' => ActivityLevel.very,
      'extreme' => ActivityLevel.extreme,
      _ => null,
    };

Goal? _parseGoal(String? s) => switch (s) {
      'lose' => Goal.lose,
      'maintain' => Goal.maintain,
      'gain' => Goal.gain,
      _ => null,
    };

Pace? _parsePace(String? s) => switch (s) {
      'slowly' => Pace.slowly,
      'steadily' => Pace.steadily,
      'aggressively' => Pace.aggressively,
      _ => null,
    };

String _genderLabel(Gender g) => switch (g) {
      Gender.male => 'Male',
      Gender.female => 'Female',
      Gender.other => 'Other',
    };

String _genderEmoji(Gender g) => switch (g) {
      Gender.male => '♂️',
      Gender.female => '♀️',
      Gender.other => '⚧',
    };

String _activityLabel(ActivityLevel a) => switch (a) {
      ActivityLevel.sedentary => 'Mostly sitting',
      ActivityLevel.light => 'Lightly active',
      ActivityLevel.moderate => 'Moderately active',
      ActivityLevel.very => 'Very active',
      ActivityLevel.extreme => 'Extremely active',
    };

String _activityEmoji(ActivityLevel a) => switch (a) {
      ActivityLevel.sedentary => '🛋️',
      ActivityLevel.light => '🚶',
      ActivityLevel.moderate => '🏃',
      ActivityLevel.very => '💪',
      ActivityLevel.extreme => '🔥',
    };

String _goalLabel(Goal g) => switch (g) {
      Goal.lose => 'Lose',
      Goal.maintain => 'Maintain',
      Goal.gain => 'Gain',
    };

String _goalEmoji(Goal g) => switch (g) {
      Goal.lose => '📉',
      Goal.maintain => '⚖️',
      Goal.gain => '💪',
    };

String _paceLabel(Pace p) => switch (p) {
      Pace.slowly => 'Slowly',
      Pace.steadily => 'Steadily',
      Pace.aggressively => 'Aggressively',
    };

String _paceEmoji(Pace p) => switch (p) {
      Pace.slowly => '🐢',
      Pace.steadily => '🚶',
      Pace.aggressively => '⚡',
    };
