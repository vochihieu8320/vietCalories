import 'dart:io';

import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/analyze_result.dart';
import '../services/analyze_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/mascot_loader.dart';
import '../widgets/primitives.dart';

const _kSheetShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)));

/// Trust gate after a photo capture: shows the AI's confidence, lets the user
/// adjust portion size live, fix the dish name and any macro number, and
/// confirms with an animated success check.
class PhotoConfirmScreen extends ConsumerStatefulWidget {
  final File image;
  final String initialMeal;
  final void Function(AnalyzeResult result, String meal) onSave;
  final VoidCallback onCancel;
  const PhotoConfirmScreen({
    super.key,
    required this.image,
    required this.initialMeal,
    required this.onSave,
    required this.onCancel,
  });
  @override
  ConsumerState<PhotoConfirmScreen> createState() => _PhotoConfirmScreenState();
}

class _PhotoConfirmScreenState extends ConsumerState<PhotoConfirmScreen>
    with TickerProviderStateMixin {
  AnalyzeResult? _result; // immutable original from the AI
  String? _error;
  late String _meal;
  bool _saving = false;
  bool _barsArmed = false;
  double _portion = 1.0;
  String? _userNote;
  // Manual overrides — null means "follow portion × original".
  String? _nameOverride;
  int? _kcalOverride, _proteinOverride, _carbsOverride, _fatOverride;
  late final AnimationController _checkCtrl;
  OverlayEntry? _checkEntry;

  @override
  void initState() {
    super.initState();
    _meal = widget.initialMeal;
    _checkCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1000));
    _runAnalysis();
  }

  @override
  void dispose() {
    _checkEntry?.remove();
    _checkCtrl.dispose();
    super.dispose();
  }

  Future<void> _runAnalysis() async {
    try {
      final res =
          await ref.read(analyzeServiceProvider).analyzePhoto(widget.image);
      if (!mounted) return;
      setState(() => _result = res);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() => _barsArmed = true);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    }
  }

  // ── Effective values (override-aware) ─────────────────────────────────
  String _effName(AnalyzeResult r) => _nameOverride ?? r.dishName;
  int _effKcal(AnalyzeResult r) =>
      _kcalOverride ?? (r.caloriesKcal * _portion).round();
  int _effProtein(AnalyzeResult r) =>
      _proteinOverride ?? (r.proteinG * _portion).round();
  int _effCarbs(AnalyzeResult r) =>
      _carbsOverride ?? (r.carbsG * _portion).round();
  int _effFat(AnalyzeResult r) =>
      _fatOverride ?? (r.fatG * _portion).round();

  bool get _anyOverride =>
      _nameOverride != null ||
      _kcalOverride != null ||
      _proteinOverride != null ||
      _carbsOverride != null ||
      _fatOverride != null;

  void _resetAll() => setState(() {
        _nameOverride = null;
        _kcalOverride = null;
        _proteinOverride = null;
        _carbsOverride = null;
        _fatOverride = null;
      });

  AnalyzeResult _adjusted(AnalyzeResult r) {
    final ai = (r.notes ?? '').trim();
    final user = (_userNote ?? '').trim();
    final combined = [
      if (ai.isNotEmpty) ai,
      if (user.isNotEmpty) 'Note: $user',
    ].join('\n\n');
    return AnalyzeResult(
      success: r.success,
      dishName: _effName(r),
      confidence: r.confidence,
      caloriesKcal: _effKcal(r),
      proteinG: _effProtein(r).toDouble(),
      carbsG: _effCarbs(r).toDouble(),
      fatG: _effFat(r).toDouble(),
      notes: combined.isEmpty ? null : combined,
    );
  }

  Future<void> _handleSave() async {
    if (_result == null || _saving) return;
    setState(() => _saving = true);
    final adjusted = _adjusted(_result!);
    await _showSuccessCheck();
    if (!mounted) return;
    widget.onSave(adjusted, _meal);
  }

  Future<void> _showSuccessCheck() async {
    final overlay = Overlay.of(context, rootOverlay: true);
    final entry =
        OverlayEntry(builder: (_) => _SuccessCheck(controller: _checkCtrl));
    _checkEntry = entry;
    overlay.insert(entry);
    await _checkCtrl.forward();
    if (mounted) {
      _checkEntry?.remove();
      _checkEntry = null;
    }
  }

  // ── Editors ──────────────────────────────────────────────────────────
  Future<void> _editName() async {
    final r = _result;
    if (r == null) return;
    final ctrl = TextEditingController(text: _effName(r));
    final v = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.card,
      shape: _kSheetShape,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 18, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Edit dish name',
              style: AppText.display(size: 18, weight: FontWeight.w600)),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            style: AppText.body(size: 15, weight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: 'Dish name',
              hintStyle: AppText.body(size: 14, color: AppColors.ink3),
              filled: true,
              fillColor: AppColors.bgSoft,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
                child: AppButton(
                    variant: ButtonVariant.outline,
                    fullWidth: true,
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Cancel'))),
            const SizedBox(width: 10),
            Expanded(
                child: AppButton(
                    variant: ButtonVariant.green,
                    fullWidth: true,
                    onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
                    child: const Text('Save'))),
          ]),
        ]),
      ),
    );
    if (!mounted || v == null) return;
    final clean = v.trim();
    setState(() => _nameOverride =
        (clean.isEmpty || clean == r.dishName) ? null : clean);
  }

  Future<void> _editCalories() async {
    final r = _result;
    if (r == null) return;
    final picked = await _showIntPicker(context,
        title: 'Calories',
        unit: 'kcal',
        min: 0,
        max: 5000,
        initial: _effKcal(r));
    if (!mounted || picked == null) return;
    final base = (r.caloriesKcal * _portion).round();
    setState(() => _kcalOverride = picked == base ? null : picked);
  }

  Future<void> _editMacro(_Macro m) async {
    final r = _result;
    if (r == null) return;
    final current = switch (m) {
      _Macro.protein => _effProtein(r),
      _Macro.carbs => _effCarbs(r),
      _Macro.fat => _effFat(r),
    };
    final picked = await _showIntPicker(context,
        title: 'Edit ${m.label}',
        unit: 'g',
        min: 0,
        max: 500,
        initial: current);
    if (!mounted || picked == null) return;
    final baseDouble = switch (m) {
      _Macro.protein => r.proteinG,
      _Macro.carbs => r.carbsG,
      _Macro.fat => r.fatG,
    };
    final base = (baseDouble * _portion).round();
    final override = picked == base ? null : picked;
    setState(() {
      switch (m) {
        case _Macro.protein:
          _proteinOverride = override;
          break;
        case _Macro.carbs:
          _carbsOverride = override;
          break;
        case _Macro.fat:
          _fatOverride = override;
          break;
      }
    });
  }

  // ── Notes (existing) ─────────────────────────────────────────────────
  Widget _noteRow() {
    final has = _userNote != null && _userNote!.isNotEmpty;
    return GestureDetector(
      onTap: _editNote,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.line)),
        child: Row(children: [
          Icon(
              has
                  ? Icons.sticky_note_2_outlined
                  : Icons.add_comment_outlined,
              size: 18,
              color: AppColors.ink3),
          const SizedBox(width: 10),
          Expanded(
            child: Text(has ? _userNote! : 'Add note (optional)',
                style: AppText.body(
                    size: 13,
                    weight: has ? FontWeight.w500 : FontWeight.w600,
                    color: has ? AppColors.ink : AppColors.ink3),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
          ),
          const Icon(Icons.chevron_right, size: 18, color: AppColors.ink3),
        ]),
      ),
    );
  }

  Future<void> _editNote() async {
    final ctrl = TextEditingController(text: _userNote ?? '');
    final r = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.card,
      shape: _kSheetShape,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 18, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Add a note',
              style: AppText.display(size: 18, weight: FontWeight.w600)),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            autofocus: true,
            maxLines: 3,
            style: AppText.body(size: 14),
            decoration: InputDecoration(
              hintText: 'e.g. shared half with my friend',
              hintStyle: AppText.body(size: 14, color: AppColors.ink3),
              filled: true,
              fillColor: AppColors.bgSoft,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
                child: AppButton(
                    variant: ButtonVariant.outline,
                    fullWidth: true,
                    onPressed: () => Navigator.of(ctx).pop(''),
                    child: const Text('Clear'))),
            const SizedBox(width: 10),
            Expanded(
                child: AppButton(
                    variant: ButtonVariant.green,
                    fullWidth: true,
                    onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
                    child: const Text('Save note'))),
          ]),
        ]),
      ),
    );
    if (!mounted || r == null) return;
    setState(() => _userNote = r.isEmpty ? null : r);
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    return Material(
      color: AppColors.bg,
      child: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(children: [
              IconButton(
                  onPressed: widget.onCancel, icon: const Icon(Icons.close)),
              const SizedBox(width: 8),
              Expanded(
                  child: Text('Confirm meal',
                      style: AppText.display(
                          size: 20, weight: FontWeight.w600))),
              if (_anyOverride)
                TextButton.icon(
                  onPressed: _resetAll,
                  icon: const Icon(Icons.refresh,
                      size: 18, color: AppColors.ink2),
                  label: Text('Reset',
                      style: AppText.body(
                          size: 13,
                          weight: FontWeight.w700,
                          color: AppColors.ink2)),
                ),
            ]),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      child: AspectRatio(
                          aspectRatio: 1,
                          child:
                              Image.file(widget.image, fit: BoxFit.cover)),
                    ),
                    if (r != null)
                      Positioned(
                          left: 12,
                          bottom: 12,
                          child: _confidencePill(r.confidence)),
                  ]),
                  const SizedBox(height: 16),
                  if (r == null && _error == null) ...[
                    // Branded mascot loader with rotating analysis copy so the
                    // 3-5s wait feels intentional, not blank.
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: MascotLoader(label: 'Analyzing your meal…'),
                    ),
                  ] else if (_error != null)
                    _errorBox(_error!, () {
                      setState(() => _error = null);
                      _runAnalysis();
                    })
                  else ...[
                    _ResultCard(
                      result: r!,
                      portion: _portion,
                      onPortionChanged: (v) => setState(() => _portion = v),
                      barsArmed: _barsArmed,
                      effName: _effName(r),
                      effKcal: _effKcal(r),
                      effProtein: _effProtein(r),
                      effCarbs: _effCarbs(r),
                      effFat: _effFat(r),
                      kcalEdited: _kcalOverride != null,
                      proteinEdited: _proteinOverride != null,
                      carbsEdited: _carbsOverride != null,
                      fatEdited: _fatOverride != null,
                      nameEdited: _nameOverride != null,
                      onEditName: _editName,
                      onEditKcal: _editCalories,
                      onEditMacro: _editMacro,
                    ),
                    const SizedBox(height: 14),
                    _noteRow(),
                    const SizedBox(height: 16),
                    _mealPicker(_meal, (v) => setState(() => _meal = v)),
                  ],
                ],
              ),
            ),
          ),
          if (r != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: AppButton(
                variant: ButtonVariant.green,
                size: ButtonSize.lg,
                fullWidth: true,
                onPressed: _saving ? null : _handleSave,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: _saving
                      ? const SizedBox(
                          key: ValueKey('spin'),
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              valueColor:
                                  AlwaysStoppedAnimation(Colors.white)))
                      : Text('Add to ${_capitalize(_meal)}',
                          key: const ValueKey('label')),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

enum _Macro {
  protein('Protein'),
  carbs('Carbs'),
  fat('Fat');

  final String label;
  const _Macro(this.label);
}

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

Widget _confidencePill(String confidence) {
  final (dot, bg, fg, label) = switch (confidence) {
    'high' => (AppColors.green, AppColors.greenSoft, AppColors.greenDeep,
        'High confidence'),
    'medium' => (AppColors.fire2, AppColors.warningSoft, AppColors.warning,
        'Medium confidence — double-check below'),
    _ => (AppColors.danger, AppColors.dangerSoft, AppColors.danger,
        'Low confidence — please verify'),
  };
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.sm),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
      const SizedBox(width: 8),
      Text(label,
          style: AppText.body(size: 12, weight: FontWeight.w600, color: fg)),
    ]),
  );
}

class _ResultCard extends StatelessWidget {
  final AnalyzeResult result;
  final double portion;
  final ValueChanged<double> onPortionChanged;
  final bool barsArmed;
  final String effName;
  final int effKcal, effProtein, effCarbs, effFat;
  final bool nameEdited, kcalEdited, proteinEdited, carbsEdited, fatEdited;
  final VoidCallback onEditName, onEditKcal;
  final void Function(_Macro) onEditMacro;
  const _ResultCard({
    required this.result,
    required this.portion,
    required this.onPortionChanged,
    required this.barsArmed,
    required this.effName,
    required this.effKcal,
    required this.effProtein,
    required this.effCarbs,
    required this.effFat,
    required this.nameEdited,
    required this.kcalEdited,
    required this.proteinEdited,
    required this.carbsEdited,
    required this.fatEdited,
    required this.onEditName,
    required this.onEditKcal,
    required this.onEditMacro,
  });
  @override
  Widget build(BuildContext context) {
    return AppCard(
      tint: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          onTap: onEditName,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(children: [
              Flexible(
                  child: Text(effName,
                      style: AppText.display(
                          size: 22, weight: FontWeight.w600))),
              const SizedBox(width: 8),
              Icon(Icons.edit_outlined,
                  size: 16,
                  color:
                      nameEdited ? AppColors.greenDeep : AppColors.ink3),
              if (nameEdited) ...[const SizedBox(width: 6), _editedDot()],
            ]),
          ),
        ),
        const SizedBox(height: 10),
        Text('Portion size',
            style: AppText.body(
                size: 12, weight: FontWeight.w600, color: AppColors.ink3)),
        const SizedBox(height: 8),
        _portionSegmented(portion, onPortionChanged),
        const SizedBox(height: 6),
        Text("Drag or tap to adjust. Edited values stay locked.",
            style: AppText.body(size: 12, color: AppColors.ink3)),
        const SizedBox(height: 14),
        Container(height: 1, color: AppColors.line),
        const SizedBox(height: 14),
        InkWell(
          onTap: onEditKcal,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('Calories',
                      style: AppText.body(
                          size: 12,
                          weight: FontWeight.w600,
                          color: AppColors.ink3)),
                  if (kcalEdited) ...[
                    const SizedBox(width: 6),
                    _editedTag()
                  ],
                  const Spacer(),
                  Text('$effKcal',
                      style:
                          AppText.num(size: 26, weight: FontWeight.w700)),
                  Text(' kcal',
                      style: AppText.body(
                          size: 13,
                          weight: FontWeight.w500,
                          color: AppColors.ink3)),
                  const SizedBox(width: 6),
                  Icon(Icons.edit_outlined,
                      size: 14,
                      color: kcalEdited
                          ? AppColors.greenDeep
                          : AppColors.ink3),
                ]),
          ),
        ),
        const SizedBox(height: 12),
        _MacroRow(
            emoji: '🥩',
            label: 'Protein',
            grams: effProtein,
            color: AppColors.protein,
            armed: barsArmed,
            delayMs: 0,
            edited: proteinEdited,
            onTap: () => onEditMacro(_Macro.protein)),
        const SizedBox(height: 10),
        _MacroRow(
            emoji: '🍚',
            label: 'Carbs',
            grams: effCarbs,
            color: AppColors.carbs,
            armed: barsArmed,
            delayMs: 200,
            edited: carbsEdited,
            onTap: () => onEditMacro(_Macro.carbs)),
        const SizedBox(height: 10),
        _MacroRow(
            emoji: '🥑',
            label: 'Fat',
            grams: effFat,
            color: AppColors.fat,
            armed: barsArmed,
            delayMs: 400,
            edited: fatEdited,
            onTap: () => onEditMacro(_Macro.fat)),
        if (result.notes != null && result.notes!.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(height: 1, color: AppColors.line),
          const SizedBox(height: 10),
          Text(result.notes!,
              style: AppText.body(
                  size: 13, color: AppColors.ink2, height: 1.4)),
        ],
      ]),
    );
  }
}

const _kPortionOptions = <(double, String)>[
  (0.5, '½'),
  (1.0, '1'),
  (1.5, '1½'),
  (2.0, '2'),
];

Widget _portionSegmented(double value, ValueChanged<double> onChanged) {
  return Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
        color: AppColors.bgSoft,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.line)),
    child: Row(
      children: _kPortionOptions.map((opt) {
        final selected = (value - opt.$1).abs() < 0.001;
        return Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(opt.$1),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                  color: selected ? AppColors.green : Colors.transparent,
                  borderRadius: BorderRadius.circular(100),
                  boxShadow: selected ? AppShadows.xs : null),
              alignment: Alignment.center,
              child: Text(opt.$2,
                  style: AppText.num(
                      size: 15,
                      weight: FontWeight.w700,
                      color: selected ? Colors.white : AppColors.ink2,
                      letterSpacing: 0)),
            ),
          ),
        );
      }).toList(),
    ),
  );
}

class _MacroRow extends StatelessWidget {
  final String emoji, label;
  final int grams;
  final Color color;
  final bool armed, edited;
  final int delayMs;
  final VoidCallback onTap;
  const _MacroRow({
    required this.emoji,
    required this.label,
    required this.grams,
    required this.color,
    required this.armed,
    required this.delayMs,
    required this.edited,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final pct = (grams / 100).clamp(0.0, 1.0);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          SizedBox(
              width: 56,
              child: Row(children: [
                Flexible(
                    child: Text(label,
                        style:
                            AppText.body(size: 13, weight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis)),
                if (edited) ...[const SizedBox(width: 4), _editedDot()],
              ])),
          Expanded(
            child: LayoutBuilder(builder: (ctx, c) {
              return Stack(children: [
                Container(
                    height: 8,
                    decoration: BoxDecoration(
                        color: AppColors.bgSoft,
                        borderRadius: BorderRadius.circular(100))),
                AnimatedContainer(
                    duration: Duration(milliseconds: 500 + delayMs),
                    curve: Curves.easeOutCubic,
                    height: 8,
                    width: armed ? c.maxWidth * pct : 0,
                    decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(100))),
              ]);
            }),
          ),
          const SizedBox(width: 10),
          SizedBox(
              width: 52,
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text('${grams}g',
                        style: AppText.num(
                            size: 13,
                            weight: FontWeight.w700,
                            color: AppColors.ink)),
                    const SizedBox(width: 4),
                    Icon(Icons.edit_outlined,
                        size: 12,
                        color: edited
                            ? AppColors.greenDeep
                            : AppColors.ink3),
                  ])),
        ]),
      ),
    );
  }
}

Widget _editedDot() => Container(
    width: 8,
    height: 8,
    decoration: const BoxDecoration(
        color: AppColors.greenDeep, shape: BoxShape.circle));

Widget _editedTag() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
        color: AppColors.greenSoft,
        borderRadius: BorderRadius.circular(AppRadius.pill)),
    child: Text('edited',
        style: AppText.body(
            size: 10,
            weight: FontWeight.w700,
            color: AppColors.greenDeep)));

class _SuccessCheck extends StatelessWidget {
  final AnimationController controller;
  const _SuccessCheck({required this.controller});
  @override
  Widget build(BuildContext context) {
    final scale = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 0.0, end: 1.0)
              .chain(CurveTween(curve: Curves.easeOutBack)),
          weight: 20),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 80),
    ]).animate(controller);
    final opacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 20),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 60),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 20),
    ]).animate(controller);
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: controller,
          builder: (_, _) => Container(
            color: Colors.black.withValues(alpha: 0.18 * opacity.value),
            alignment: Alignment.center,
            child: Opacity(
              opacity: opacity.value,
              child: Transform.scale(
                scale: scale.value,
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                      color: AppColors.green,
                      shape: BoxShape.circle,
                      boxShadow: AppShadows.pop),
                  child: const Icon(Icons.check_rounded,
                      color: Colors.white, size: 56),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _kMealOptions = ['breakfast', 'lunch', 'snack', 'dinner'];

Widget _mealPicker(String value, ValueChanged<String> onChanged) {
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('Meal',
        style: AppText.body(
            size: 12, weight: FontWeight.w600, color: AppColors.ink3)),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _kMealOptions.map((m) {
        final s = m == value;
        return GestureDetector(
          onTap: () => onChanged(m),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
                color: s ? AppColors.green : AppColors.card,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                    color: s ? AppColors.green : AppColors.line)),
            child: Text(_capitalize(m),
                style: AppText.body(
                    size: 13,
                    weight: FontWeight.w600,
                    color: s ? Colors.white : AppColors.ink)),
          ),
        );
      }).toList(),
    ),
  ]);
}

Widget _errorBox(String message, VoidCallback onRetry) {
  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(AppRadius.md)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text("Couldn't analyze that photo",
          style: AppText.body(
              size: 14,
              weight: FontWeight.w600,
              color: AppColors.danger)),
      const SizedBox(height: 6),
      Text(message, style: AppText.body(size: 12, color: AppColors.ink2)),
      const SizedBox(height: 10),
      AppButton(
          variant: ButtonVariant.green,
          onPressed: onRetry,
          child: const Text('Try again')),
    ]),
  );
}

// Local int picker (mirrors onboarding_screen.dart's _showIntPicker).
Future<int?> _showIntPicker(BuildContext context,
    {required String title,
    required String unit,
    required int min,
    required int max,
    required int initial}) {
  int selected = initial.clamp(min, max);
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.bg,
    shape: _kSheetShape,
    builder: (ctx) => SafeArea(
      child: SizedBox(
        height: 340,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
            child: Row(children: [
              Expanded(
                  child: Text(title,
                      style:
                          AppText.body(size: 16, weight: FontWeight.w700))),
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('Cancel',
                      style: AppText.body(
                          size: 14,
                          weight: FontWeight.w600,
                          color: AppColors.ink3))),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, selected),
                  child: Text('Done',
                      style: AppText.body(
                          size: 15,
                          weight: FontWeight.w700,
                          color: AppColors.greenDeep))),
            ]),
          ),
          Expanded(
            child: CupertinoPicker(
              itemExtent: 40,
              scrollController:
                  FixedExtentScrollController(initialItem: selected - min),
              onSelectedItemChanged: (i) => selected = min + i,
              children: List.generate(
                  max - min + 1,
                  (i) => Center(
                      child: Text('${min + i} $unit',
                          style: AppText.num(
                              size: 22, weight: FontWeight.w600)))),
            ),
          ),
        ]),
      ),
    ),
  );
}
