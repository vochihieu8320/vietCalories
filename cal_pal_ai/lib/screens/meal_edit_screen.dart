import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/meal_record.dart';
import '../services/meal_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/primitives.dart';

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

class MealEditScreen extends ConsumerStatefulWidget {
  final MealRecord meal;
  const MealEditScreen({super.key, required this.meal});

  @override
  ConsumerState<MealEditScreen> createState() => _MealEditScreenState();
}

class _MealEditScreenState extends ConsumerState<MealEditScreen> {
  static const _mealOptions = ['breakfast', 'lunch', 'snack', 'dinner'];

  late final TextEditingController _dishNameCtrl;
  late final TextEditingController _caloriesCtrl;
  late final TextEditingController _proteinCtrl;
  late final TextEditingController _carbsCtrl;
  late final TextEditingController _fatCtrl;

  late String _mealType;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final m = widget.meal;
    _mealType = m.mealType;
    _dishNameCtrl = TextEditingController(text: m.dishName);
    _caloriesCtrl = TextEditingController(text: m.caloriesKcal.toString());
    _proteinCtrl = TextEditingController(text: m.proteinG.toStringAsFixed(1));
    _carbsCtrl = TextEditingController(text: m.carbsG.toStringAsFixed(1));
    _fatCtrl = TextEditingController(text: m.fatG.toStringAsFixed(1));
  }

  @override
  void dispose() {
    _dishNameCtrl.dispose();
    _caloriesCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final original = widget.meal;

    // Only send fields that actually changed
    final String? newDishName = _dishNameCtrl.text.trim() != original.dishName
        ? _dishNameCtrl.text.trim()
        : null;
    final String? newMealType = _mealType != original.mealType ? _mealType : null;
    final int? newCalories =
        int.tryParse(_caloriesCtrl.text.trim()) != original.caloriesKcal
            ? int.tryParse(_caloriesCtrl.text.trim())
            : null;
    final double? newProtein =
        double.tryParse(_proteinCtrl.text.trim()) != original.proteinG
            ? double.tryParse(_proteinCtrl.text.trim())
            : null;
    final double? newCarbs =
        double.tryParse(_carbsCtrl.text.trim()) != original.carbsG
            ? double.tryParse(_carbsCtrl.text.trim())
            : null;
    final double? newFat =
        double.tryParse(_fatCtrl.text.trim()) != original.fatG
            ? double.tryParse(_fatCtrl.text.trim())
            : null;

    try {
      await ref.read(mealServiceProvider).updateMeal(
            original.id,
            mealType: newMealType,
            dishName: newDishName,
            caloriesKcal: newCalories,
            proteinG: newProtein,
            carbsG: newCarbs,
            fatG: newFat,
          );

      // Invalidate both providers so diary and home refresh
      ref.invalidate(todayMealsProvider);
      ref.invalidate(recentMealsProvider);

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bg,
      child: SafeArea(
        child: Column(
          children: [
            // ── Header ──────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Edit meal',
                      style: AppText.display(size: 20, weight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),

            // ── Scrollable form ──────────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Error banner
                    if (_error != null) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.dangerSoft,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Text(
                          _error!,
                          style: AppText.body(
                              size: 13, color: AppColors.danger),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Dish name
                    _FieldLabel('Dish name'),
                    const SizedBox(height: 6),
                    _AppTextField(controller: _dishNameCtrl),
                    const SizedBox(height: 16),

                    // Meal type picker
                    _FieldLabel('Meal'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _mealOptions.map((m) {
                        final selected = m == _mealType;
                        return GestureDetector(
                          onTap: () => setState(() => _mealType = m),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.green
                                  : AppColors.card,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: selected
                                    ? AppColors.green
                                    : AppColors.line,
                              ),
                            ),
                            child: Text(
                              _capitalize(m),
                              style: AppText.body(
                                size: 13,
                                weight: FontWeight.w600,
                                color: selected
                                    ? Colors.white
                                    : AppColors.ink,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // Calories
                    _FieldLabel('Calories (kcal)'),
                    const SizedBox(height: 6),
                    _AppTextField(
                      controller: _caloriesCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: false),
                    ),
                    const SizedBox(height: 16),

                    // Macros row
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _FieldLabel('Protein (g)'),
                              const SizedBox(height: 6),
                              _AppTextField(
                                controller: _proteinCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _FieldLabel('Carbs (g)'),
                              const SizedBox(height: 6),
                              _AppTextField(
                                controller: _carbsCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _FieldLabel('Fat (g)'),
                              const SizedBox(height: 6),
                              _AppTextField(
                                controller: _fatCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ── Save button ──────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: AppButton(
                variant: ButtonVariant.green,
                size: ButtonSize.lg,
                fullWidth: true,
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving…' : 'Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Small helpers ────────────────────────────────

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppText.body(
          size: 12, weight: FontWeight.w600, color: AppColors.ink3),
    );
  }
}

class _AppTextField extends StatelessWidget {
  final TextEditingController controller;
  final TextInputType keyboardType;

  const _AppTextField({
    required this.controller,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: AppText.body(size: 14, weight: FontWeight.w500),
      decoration: InputDecoration(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        filled: true,
        fillColor: AppColors.card,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide:
              const BorderSide(color: AppColors.green, width: 1.5),
        ),
      ),
    );
  }
}
