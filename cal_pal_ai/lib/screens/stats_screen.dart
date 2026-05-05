import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/api_user.dart';
import '../models/meal_record.dart';
import '../services/meal_service.dart';
import '../services/profile_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/mascot.dart';
import '../widgets/primitives.dart';

// Defaults used when the user profile has no resolved targets yet.
const int _defaultTargetKcal = 2000;
const int _defaultTargetCarbsG = 220;
const int _defaultTargetProteinG = 150;
const int _defaultTargetFatG = 65;

const _weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const _monthAbbrev = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];

const double _chartHeight = 130;

/// One row per day in the selected range, oldest-first.
class _DayBucket {
  final DateTime day; // midnight local
  int kcal = 0;
  double protein = 0;
  double carbs = 0;
  double fat = 0;
  int mealCount = 0;
  _DayBucket(this.day);
}

class _MealTypeTotals {
  int breakfast = 0, lunch = 0, snack = 0, dinner = 0;
  int get total => breakfast + lunch + snack + dinner;
}

class StatsScreen extends ConsumerStatefulWidget {
  final VoidCallback onClose;
  const StatsScreen({super.key, required this.onClose});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  int _rangeDays = 7;

  @override
  Widget build(BuildContext context) {
    final meals = ref.watch(recentMealsProvider(_rangeDays)).maybeWhen(
          data: (data) => data,
          orElse: () => const <MealRecord>[],
        );
    final user = ref.watch(currentUserProvider).maybeWhen(
          data: (u) => u,
          orElse: () => null,
        );

    final buckets = _bucketByDay(meals, _rangeDays);
    final hasAnyMeal = buckets.any((b) => b.mealCount > 0);
    final targetKcal = user?.targetCaloriesKcal ?? _defaultTargetKcal;

    return Material(
      color: AppColors.bg,
      child: SafeArea(
        top: false,
        bottom: true,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(onClose: widget.onClose),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AppSegmented(
                    options: const [
                      SegmentedOption(value: '7', label: '7 days'),
                      SegmentedOption(value: '30', label: '30 days'),
                    ],
                    value: _rangeDays.toString(),
                    onChange: (v) => setState(() => _rangeDays = int.parse(v)),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: hasAnyMeal
                    ? Column(children: [
                        _AvgCaloriesCard(
                            buckets: buckets, rangeDays: _rangeDays, targetKcal: targetKcal),
                        const SizedBox(height: 12),
                        _CalorieBarChart(
                            buckets: buckets, rangeDays: _rangeDays, targetKcal: targetKcal),
                        const SizedBox(height: 12),
                        _MacroSplitCard(buckets: buckets, user: user),
                        const SizedBox(height: 12),
                        _MealTypeBreakdownCard(meals: meals),
                      ])
                    : const _EmptyState(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────

List<_DayBucket> _bucketByDay(List<MealRecord> meals, int days) {
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day).subtract(Duration(days: days - 1));
  final buckets = List<_DayBucket>.generate(
      days, (i) => _DayBucket(start.add(Duration(days: i))));
  for (final m in meals) {
    final local = m.consumedAt.toLocal();
    final dayOnly = DateTime(local.year, local.month, local.day);
    final idx = dayOnly.difference(start).inDays;
    if (idx < 0 || idx >= days) continue;
    final b = buckets[idx];
    b.kcal += m.caloriesKcal;
    b.protein += m.proteinG;
    b.carbs += m.carbsG;
    b.fat += m.fatG;
    b.mealCount += 1;
  }
  return buckets;
}

String _formatNum(num n) {
  final s = n.round().toString();
  final buf = StringBuffer();
  for (var k = 0; k < s.length; k++) {
    if (k > 0 && (s.length - k) % 3 == 0) buf.write(',');
    buf.write(s[k]);
  }
  return buf.toString();
}

Widget _circleButton(IconData icon, VoidCallback onTap, {double iconSize = 18}) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.card,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.line),
      ),
      child: Icon(icon, size: iconSize),
    ),
  );
}

// ─── Header ───────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final VoidCallback onClose;
  const _Header({required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 0),
      child: Row(
        children: [
          _circleButton(Icons.chevron_left, onClose, iconSize: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Your rhythm',
              style: AppText.display(
                  size: 28, weight: FontWeight.w600, letterSpacing: -0.6),
            ),
          ),
          _circleButton(Icons.ios_share, () {}, iconSize: 16),
        ],
      ),
    );
  }
}

// ─── Empty State ──────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 80),
      child: Column(
        children: [
          const Mascot(size: 96, mood: MascotMood.sleepy, showSparkle: true),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              'No meals yet — log your first one to see your trends',
              textAlign: TextAlign.center,
              style: AppText.body(
                  size: 14,
                  weight: FontWeight.w500,
                  color: AppColors.ink3,
                  height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Average Calories Card (with mini sparkline bar chart) ───────────────

class _AvgCaloriesCard extends StatelessWidget {
  final List<_DayBucket> buckets;
  final int rangeDays;
  final int targetKcal;

  const _AvgCaloriesCard({
    required this.buckets,
    required this.rangeDays,
    required this.targetKcal,
  });

  @override
  Widget build(BuildContext context) {
    final loggedDays = buckets.where((b) => b.mealCount > 0).toList();
    final avg = loggedDays.isEmpty
        ? 0
        : (loggedDays.fold<int>(0, (s, b) => s + b.kcal) / loggedDays.length).round();

    String? compareLine;
    bool overTarget = false;
    if (targetKcal > 0 && avg > 0) {
      final pct = (avg / targetKcal * 100).round();
      if (avg <= targetKcal) {
        compareLine = '$pct% of ${_formatNum(targetKcal)} goal';
      } else {
        overTarget = true;
        compareLine =
            '+${_formatNum(avg - targetKcal)} over ${_formatNum(targetKcal)}';
      }
    }

    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('AVG · LAST $rangeDays DAYS',
                    style: AppText.caption(letterSpacing: 0.8)),
                const SizedBox(height: 4),
                RichText(
                  text: TextSpan(
                    style: AppText.num(
                        size: 30, weight: FontWeight.w700, letterSpacing: -0.6),
                    children: [
                      TextSpan(text: _formatNum(avg)),
                      TextSpan(
                        text: '  kcal/day',
                        style: AppText.body(
                            size: 13,
                            weight: FontWeight.w500,
                            color: AppColors.ink3),
                      ),
                    ],
                  ),
                ),
                if (compareLine != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    compareLine,
                    style: AppText.body(
                        size: 12,
                        weight: FontWeight.w600,
                        color: overTarget ? AppColors.fire : AppColors.greenDeep),
                  ),
                ],
                const SizedBox(height: 2),
                Text('${loggedDays.length} of $rangeDays days logged',
                    style: AppText.body(size: 11, color: AppColors.ink3)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 110,
            height: 56,
            child: _MiniSparkBars(buckets: buckets, targetKcal: targetKcal),
          ),
        ],
      ),
    );
  }
}

/// Tiny inline bar chart for the calorie-summary card. Each day = one bar;
/// green if within target, fire if over, grey track if no meals.
class _MiniSparkBars extends StatelessWidget {
  final List<_DayBucket> buckets;
  final int targetKcal;

  const _MiniSparkBars({required this.buckets, required this.targetKcal});

  @override
  Widget build(BuildContext context) {
    final maxKcal = buckets.fold<int>(0, (m, b) => b.kcal > m ? b.kcal : m);
    final scaleMax = (maxKcal == 0 ? 1 : maxKcal).toDouble();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final b in buckets)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: LayoutBuilder(builder: (_, c) {
                if (b.kcal == 0) {
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        height: 3,
                        decoration: BoxDecoration(
                            color: AppColors.bgSoft,
                            borderRadius: BorderRadius.circular(2)),
                      ),
                    ],
                  );
                }
                final ratio = (b.kcal / scaleMax).clamp(0.0, 1.0);
                final barH = (ratio * c.maxHeight).clamp(3.0, c.maxHeight);
                final over = targetKcal > 0 && b.kcal > targetKcal;
                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      height: barH,
                      decoration: BoxDecoration(
                        color: over ? AppColors.fire : AppColors.green,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
      ],
    );
  }
}

// ─── Calorie Bar Chart ────────────────────────────────────────────────────

class _CalorieBarChart extends StatelessWidget {
  final List<_DayBucket> buckets;
  final int rangeDays;
  final int targetKcal;

  const _CalorieBarChart({
    required this.buckets,
    required this.rangeDays,
    required this.targetKcal,
  });

  @override
  Widget build(BuildContext context) {
    final maxKcal = buckets.fold<int>(0, (m, b) => b.kcal > m ? b.kcal : m);
    // Ensure target line stays visible by including it in the scale, then
    // add 10% headroom so the highest bar/line never sits on the top edge.
    final scaleMaxRaw =
        [maxKcal.toDouble(), targetKcal.toDouble(), 1.0].reduce((a, b) => a > b ? a : b);
    final scaleMax = scaleMaxRaw * 1.1;
    final isWeek = rangeDays == 7;
    final targetRatio =
        targetKcal > 0 ? (targetKcal / scaleMax).clamp(0.0, 1.0) : 0.0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('DAILY CALORIES', style: AppText.caption(letterSpacing: 0.8)),
              if (targetKcal > 0)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 14,
                      height: 2,
                      decoration: BoxDecoration(
                          color: AppColors.lineStrong,
                          borderRadius: BorderRadius.circular(1)),
                    ),
                    const SizedBox(width: 6),
                    Text('goal ${_formatNum(targetKcal)}',
                        style: AppText.body(size: 11, color: AppColors.ink3)),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: _chartHeight,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final b in buckets)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: isWeek ? 3 : 1),
                            child: _Bar(
                              kcal: b.kcal,
                              scaleMax: scaleMax,
                              overTarget: targetKcal > 0 && b.kcal > targetKcal,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                // Target line — drawn across the full chart at the target ratio.
                if (targetKcal > 0)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: targetRatio * _chartHeight - 1,
                    child: const _DashedLine(color: AppColors.lineStrong),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 14,
            child: Row(
              children: [
                for (var i = 0; i < buckets.length; i++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: isWeek ? 3 : 1),
                      child: _xLabel(buckets[i].day, i, rangeDays),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _xLabel(DateTime day, int index, int totalDays) {
    final isWeek = totalDays == 7;
    final showLabel = isWeek || index % 3 == 0 || index == totalDays - 1;
    if (!showLabel) return const SizedBox.shrink();
    final text = isWeek
        ? _weekdayLetters[(day.weekday - 1) % 7]
        : '${_monthAbbrev[day.month - 1]} ${day.day}';
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          style: AppText.body(
              size: isWeek ? 11 : 9,
              weight: FontWeight.w600,
              color: AppColors.ink3),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final int kcal;
  final double scaleMax;
  final bool overTarget;

  const _Bar({
    required this.kcal,
    required this.scaleMax,
    required this.overTarget,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, c) {
      final isEmpty = kcal == 0;
      final ratio = (kcal / scaleMax).clamp(0.0, 1.0);
      final barH = isEmpty ? 3.0 : (ratio * c.maxHeight).clamp(3.0, c.maxHeight);
      return Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            width: double.infinity,
            height: barH,
            decoration: BoxDecoration(
              color: isEmpty
                  ? AppColors.bgSoft
                  : (overTarget ? AppColors.fire : AppColors.green),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(6),
                bottom: Radius.circular(2),
              ),
            ),
          ),
        ],
      );
    });
  }
}

/// A flat horizontal dashed line, used for the target overlay.
class _DashedLine extends StatelessWidget {
  final Color color;
  const _DashedLine({required this.color});

  @override
  Widget build(BuildContext context) {
    const dashWidth = 4.0, dashSpace = 3.0, thickness = 1.5;
    return LayoutBuilder(builder: (_, c) {
      final dashCount = (c.maxWidth / (dashWidth + dashSpace)).floor();
      return SizedBox(
        height: thickness,
        child: Row(
          children: List.generate(dashCount, (i) {
            return Padding(
              padding: EdgeInsets.only(right: i == dashCount - 1 ? 0 : dashSpace),
              child: Container(width: dashWidth, height: thickness, color: color),
            );
          }),
        ),
      );
    });
  }
}

// ─── Macro Split Card ─────────────────────────────────────────────────────

class _MacroSplitCard extends StatelessWidget {
  final List<_DayBucket> buckets;
  final ApiUser? user;

  const _MacroSplitCard({required this.buckets, required this.user});

  @override
  Widget build(BuildContext context) {
    final logged = buckets.where((b) => b.mealCount > 0).toList();
    final n = logged.isEmpty ? 1 : logged.length;
    final avgProtein = logged.fold<double>(0, (s, b) => s + b.protein) / n;
    final avgCarbs = logged.fold<double>(0, (s, b) => s + b.carbs) / n;
    final avgFat = logged.fold<double>(0, (s, b) => s + b.fat) / n;

    // % of calories: protein 4 kcal/g, carbs 4 kcal/g, fat 9 kcal/g
    final pCal = avgProtein * 4, cCal = avgCarbs * 4, fCal = avgFat * 9;
    final totalCal = pCal + cCal + fCal;
    int pct(double v) => totalCal == 0 ? 0 : (v / totalCal * 100).round();
    final pPct = pct(pCal), cPct = pct(cCal), fPct = pct(fCal);

    final tProtein = user?.targetProteinG ?? _defaultTargetProteinG;
    final tCarbs = user?.targetCarbsG ?? _defaultTargetCarbsG;
    final tFat = user?.targetFatG ?? _defaultTargetFatG;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('MACRO SPLIT · DAILY AVG', style: AppText.caption(letterSpacing: 0.8)),
          const SizedBox(height: 14),
          // Stacked bar (protein | carbs | fat) — proportions = % of total kcal.
          SizedBox(
            height: 10,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(100),
              child: Row(
                children: [
                  if (pPct > 0)
                    Expanded(flex: pPct, child: const ColoredBox(color: AppColors.protein)),
                  if (pPct > 0 && (cPct > 0 || fPct > 0)) const SizedBox(width: 2),
                  if (cPct > 0)
                    Expanded(flex: cPct, child: const ColoredBox(color: AppColors.carbs)),
                  if (cPct > 0 && fPct > 0) const SizedBox(width: 2),
                  if (fPct > 0)
                    Expanded(flex: fPct, child: const ColoredBox(color: AppColors.fat)),
                  if (totalCal == 0)
                    const Expanded(child: ColoredBox(color: AppColors.bgSoft)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _macroCol(AppColors.protein, 'Protein', avgProtein, pPct, tProtein)),
              Expanded(child: _macroCol(AppColors.carbs, 'Carbs', avgCarbs, cPct, tCarbs)),
              Expanded(child: _macroCol(AppColors.fat, 'Fat', avgFat, fPct, tFat)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macroCol(Color color, String label, double grams, int pct, int targetG) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(width: 5),
            Text(label,
                style: AppText.body(
                    size: 11, weight: FontWeight.w600, color: AppColors.ink3)),
          ]),
          const SizedBox(height: 2),
          Text('${grams.round()}g',
              style:
                  AppText.num(size: 18, weight: FontWeight.w700, letterSpacing: 0)),
          Text('$pct% kcal · /${targetG}g',
              style: AppText.body(size: 10, color: AppColors.ink3)),
        ],
      ),
    );
  }
}

// ─── Meal-type Breakdown ──────────────────────────────────────────────────

class _MealTypeBreakdownCard extends StatelessWidget {
  final List<MealRecord> meals;
  const _MealTypeBreakdownCard({required this.meals});

  @override
  Widget build(BuildContext context) {
    final t = _MealTypeTotals();
    for (final m in meals) {
      switch (m.mealType) {
        case 'breakfast':
          t.breakfast += m.caloriesKcal;
        case 'lunch':
          t.lunch += m.caloriesKcal;
        case 'snack':
          t.snack += m.caloriesKcal;
        case 'dinner':
          t.dinner += m.caloriesKcal;
      }
    }
    final total = t.total;
    int pct(int v) => total == 0 ? 0 : (v / total * 100).round();

    final segments = <_MealSeg>[
      _MealSeg('Breakfast', t.breakfast, pct(t.breakfast), const Color(0xFFB7A77A)),
      _MealSeg('Lunch', t.lunch, pct(t.lunch), AppColors.ink2),
      _MealSeg('Snack', t.snack, pct(t.snack), AppColors.ink4),
      _MealSeg('Dinner', t.dinner, pct(t.dinner), AppColors.ink),
    ];
    final visible = segments.where((s) => s.kcal > 0).toList();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('MEAL TYPE · % OF KCAL', style: AppText.caption(letterSpacing: 0.8)),
          const SizedBox(height: 14),
          SizedBox(
            height: 10,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(100),
              child: visible.isEmpty
                  ? const ColoredBox(color: AppColors.bgSoft)
                  : Row(
                      children: [
                        for (var i = 0; i < visible.length; i++) ...[
                          Expanded(
                            flex: visible[i].pct == 0 ? 1 : visible[i].pct,
                            child: ColoredBox(color: visible[i].color),
                          ),
                          if (i < visible.length - 1) const SizedBox(width: 2),
                        ],
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [for (final s in segments) _legendDot(s.color, s.label, s.pct)],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label, int pct) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 6),
        Text(label,
            style: AppText.body(size: 12, weight: FontWeight.w600, color: AppColors.ink2)),
        const SizedBox(width: 4),
        Text('$pct%',
            style: AppText.num(
                size: 12, weight: FontWeight.w700, letterSpacing: 0, color: AppColors.ink3)),
      ],
    );
  }
}

class _MealSeg {
  final String label;
  final int kcal;
  final int pct;
  final Color color;
  const _MealSeg(this.label, this.kcal, this.pct, this.color);
}
