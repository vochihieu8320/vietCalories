import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import '../branding.dart';
import '../data/mock_data.dart';
import '../models/meal_record.dart';
import '../services/meal_service.dart';
import '../services/profile_service.dart';
import '../services/streak.dart';
import '../services/water_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/coach_chat_sheet.dart';
import '../widgets/mascot.dart';
import '../widgets/primitives.dart';
import '../widgets/ring.dart';
import '../widgets/water_log_sheet.dart';

const _weekdays = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
];
const _months = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

String _formatDate(DateTime now) =>
    '${_weekdays[now.weekday - 1]}, ${_months[now.month - 1]} ${now.day}';

String _firstName(String? displayName, String email) {
  if (displayName != null && displayName.trim().isNotEmpty) {
    return displayName.split(' ').first;
  }
  // Fallback to the part of the email before @.
  return email.contains('@') ? email.split('@').first : email;
}

String _aiTipText({
  required int todayCalories,
  required double todayProtein,
  required double todayCarbs,
  required double todayFat,
  required int targetCalories,
  required int targetProtein,
  required int targetCarbs,
}) {
  final proteinShort = (targetProtein - todayProtein).round();
  final carbsShort = (targetCarbs - todayCarbs).round();
  final caloriesShort = targetCalories - todayCalories;

  if (todayCalories == 0) {
    return 'home.nothing_logged'.tr();
  }
  if (proteinShort > 30) {
    return "You're ${proteinShort}g short on protein. Grab some chicken or tofu next.";
  }
  if (carbsShort > 80) {
    return 'Carbs are running low — a bowl of rice would balance it out.';
  }
  if (caloriesShort > 0 && caloriesShort < 200) {
    return "You're $caloriesShort kcal from your goal — finish strong!";
  }
  if (caloriesShort <= 0) {
    return "You hit your calorie goal today. Nice work!";
  }
  return "Looking good — keep logging meals to stay on track.";
}

class HomeScreen extends ConsumerWidget {
  final VoidCallback onAdd;
  final VoidCallback onWater;
  final VoidCallback onDiary;
  final VoidCallback onProfile;

  const HomeScreen({
    super.key,
    required this.onAdd,
    required this.onWater,
    required this.onDiary,
    required this.onProfile,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ignore: avoid_print
    print('[HOME] build');

    // Read today's meals (refreshes when ref.invalidate(todayMealsProvider) fires).
    final mealsAsync = ref.watch(todayMealsProvider);
    final meals = mealsAsync.maybeWhen(
      data: (data) => data,
      orElse: () => const <MealRecord>[],
    );
    final waterAsync = ref.watch(todayWaterProvider);
    final waterMl = waterAsync.maybeWhen(
      data: (data) => data.totalMl,
      orElse: () => 0,
    );
    final userAsync = ref.watch(currentUserProvider);
    final firstName = userAsync.maybeWhen(
      data: (u) => _firstName(u.displayName, u.email),
      orElse: () => 'there',
    );
    // Targets come from the user's onboarding result. New / not-yet-onboarded
    // users get the same defaults as the prior MockUser values, so the home
    // screen always renders sensible numbers.
    final user = userAsync.maybeWhen(data: (u) => u, orElse: () => null);
    final targetCalories = user?.targetCaloriesKcal ?? 2000;
    final targetProtein = user?.targetProteinG ?? 150;
    final targetCarbs = user?.targetCarbsG ?? 220;
    final targetFat = user?.targetFatG ?? 65;
    final targetWater = user?.targetWaterMl ?? 2500;

    final todayCalories = meals.fold<int>(0, (s, m) => s + m.caloriesKcal);
    final todayProtein = meals.fold<double>(0, (s, m) => s + m.proteinG);
    final todayCarbs = meals.fold<double>(0, (s, m) => s + m.carbsG);
    final todayFat = meals.fold<double>(0, (s, m) => s + m.fatG);
    final kcalLeft = (targetCalories - todayCalories).clamp(0, 99999);
    final waterPct = waterMl / targetWater;
    final dateStr = _formatDate(DateTime.now());
    final tipText = _aiTipText(
      todayCalories: todayCalories,
      todayProtein: todayProtein,
      todayCarbs: todayCarbs,
      todayFat: todayFat,
      targetCalories: targetCalories,
      targetProtein: targetProtein,
      targetCarbs: targetCarbs,
    );

    // Mascot mood reflects today's progress so the greeting feels alive.
    final MascotMood mascotMood;
    if (meals.isEmpty) {
      mascotMood = MascotMood.curious;
    } else if (todayCalories > targetCalories + 200) {
      mascotMood = MascotMood.sweaty;
    } else if (todayCalories >= targetCalories * 0.7 &&
        todayCalories <= targetCalories) {
      mascotMood = MascotMood.happy;
    } else {
      mascotMood = MascotMood.happy;
    }

    return Material(
      color: AppColors.bg,
      child: SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Greeting hero
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 60, 20, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(dateStr,
                          style: AppText.body(
                              size: 14, weight: FontWeight.w500, color: AppColors.ink3)),
                      const SizedBox(height: 4),
                      RichText(
                        text: TextSpan(
                          style: AppText.display(size: 30, weight: FontWeight.w600, height: 1.1),
                          children: [
                            TextSpan(text: 'home.greeting_before'.tr()),
                            TextSpan(
                              text: firstName,
                              style: AppText.display(
                                  size: 30,
                                  weight: FontWeight.w700,
                                  color: AppColors.greenDeep,
                                  height: 1.1),
                            ),
                            TextSpan(text: 'home.greeting_after'.tr()),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                _ProfileButton(onTap: onProfile),
              ],
            ),
          ),

          // VietCalorie says — moved up so the day's most important nudge
          // reads first instead of being buried at the bottom of the scroll.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: _AiTipCard(text: tipText, mood: mascotMood),
          ),

          // Main ring card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: AppCard(
              tint: true,
              padded: false,
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Ring(
                          size: 150,
                          stroke: 14,
                          value: todayCalories.toDouble(),
                          max: targetCalories.toDouble(),
                          color: AppColors.green,
                          track: const Color(0xFFEFE3C8),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('$kcalLeft',
                                  style: AppText.display(
                                      size: 38,
                                      weight: FontWeight.w600,
                                      letterSpacing: -1,
                                      height: 1)),
                              const SizedBox(height: 4),
                              Text('home.kcal_left'.tr(),
                                  style: AppText.caption(
                                      size: 11, color: AppColors.ink3, letterSpacing: 0.6)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('home.eaten'.tr(),
                                  style: AppText.body(
                                      size: 12,
                                      weight: FontWeight.w600,
                                      color: AppColors.ink3)),
                              RichText(
                                text: TextSpan(
                                  style: AppText.num(size: 22, weight: FontWeight.w700),
                                  children: [
                                    TextSpan(text: '$todayCalories'),
                                    TextSpan(
                                      text: ' / $targetCalories',
                                      style: AppText.body(
                                          size: 13,
                                          weight: FontWeight.w500,
                                          color: AppColors.ink3),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(height: 1, color: AppColors.line),
                              const SizedBox(height: 10),
                              Text('home.remaining'.tr(),
                                  style: AppText.body(
                                      size: 12,
                                      weight: FontWeight.w600,
                                      color: AppColors.ink3)),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text('$kcalLeft',
                                      style: AppText.num(
                                          size: 18, weight: FontWeight.w700)),
                                  const SizedBox(width: 6),
                                  Text('kcal',
                                      style: AppText.body(
                                          size: 11,
                                          weight: FontWeight.w500,
                                          color: AppColors.ink3)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(height: 1, color: AppColors.line),
                    const SizedBox(height: 18),
                    MacroBar(
                        label: 'home.protein'.tr(),
                        value: todayProtein,
                        max: targetProtein.toDouble(),
                        color: AppColors.protein),
                    const SizedBox(height: 12),
                    MacroBar(
                        label: 'home.carbs'.tr(),
                        value: todayCarbs,
                        max: targetCarbs.toDouble(),
                        color: AppColors.carbs),
                    const SizedBox(height: 12),
                    MacroBar(
                        label: 'home.fat'.tr(),
                        value: todayFat,
                        max: targetFat.toDouble(),
                        color: AppColors.fat),
                  ],
                ),
              ),
            ),
          ),

          // Quick stats row — water only
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: _WaterCard(
                pct: waterPct,
                current: waterMl,
                goal: targetWater,
                onTap: onWater),
          ),

          // Today's plate header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text('home.todays_plate'.tr(),
                      style: AppText.display(
                          size: 22, weight: FontWeight.w600, letterSpacing: -0.4)),
                ),
                GestureDetector(
                  onTap: onDiary,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('common.see_all'.tr(),
                          style: AppText.body(
                              size: 13,
                              weight: FontWeight.w600,
                              color: AppColors.greenDeep)),
                      const Icon(Icons.chevron_right,
                          size: 16, color: AppColors.greenDeep),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: ['breakfast', 'lunch', 'snack', 'dinner'].map((meal) {
                final mealsForType =
                    meals.where((m) => m.mealType == meal).toList();
                final total = mealsForType.fold<int>(
                    0, (s, m) => s + m.caloriesKcal);
                final entry = mealsForType.isEmpty
                    ? null
                    : DiaryEntry(
                        meal: meal,
                        time: '',
                        items: mealsForType
                            .map((m) => DiaryItem(
                                  name: m.dishName,
                                  kcal: m.caloriesKcal,
                                  qty: '',
                                  p: m.proteinG.round(),
                                  c: m.carbsG.round(),
                                  f: m.fatG,
                                  emoji: '🍽',
                                  color: AppColors.bgSoft,
                                ))
                            .toList(),
                      );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _MealCard(
                      meal: meal, total: total, entry: entry, onAdd: onAdd),
                );
              }).toList(),
            ),
          ),

        ],
      ),
    ),
    );
  }
}

String _initialsFor(String? displayName, String email) {
  final name = displayName?.trim() ?? '';
  if (name.isNotEmpty) {
    final words = name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final letters = words.take(2).map((w) => w[0]).join();
    if (letters.isNotEmpty) return letters.toUpperCase();
  }
  final local = email.contains('@') ? email.split('@').first : email;
  if (local.isNotEmpty) return local[0].toUpperCase();
  return '?';
}

class _ProfileButton extends ConsumerWidget {
  final VoidCallback onTap;
  const _ProfileButton({required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);
    final initials = userAsync.maybeWhen(
      data: (u) => _initialsFor(u.displayName, u.email),
      orElse: () => '?',
    );
    final recentMealsAsync = ref.watch(recentMealsProvider(7));
    final streak = recentMealsAsync.maybeWhen(
      data: (data) => computeStreakDays(data),
      orElse: () => 0,
    );

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 50,
        height: 50,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.card,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.line),
                boxShadow: AppShadows.sm,
              ),
              alignment: Alignment.center,
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.green,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(initials,
                    style: AppText.body(
                        size: 14, weight: FontWeight.w700, color: Colors.white)),
              ),
            ),
            if (streak > 0)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.fire,
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: AppColors.bg, width: 2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.local_fire_department, size: 10, color: Colors.white),
                      const SizedBox(width: 2),
                      Text('$streak',
                          style: AppText.body(
                              size: 9, weight: FontWeight.w700, color: Colors.white)),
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

class _WaterCard extends StatelessWidget {
  final double pct;
  final int current;
  final int goal;
  final VoidCallback onTap;

  const _WaterCard({
    required this.pct,
    required this.current,
    required this.goal,
    required this.onTap,
  });

  String _encouragement() {
    if (pct >= 1.0) return "Hydrated! Great job 💧";
    if (pct >= 0.75) return "Almost there — keep going!";
    if (pct >= 0.5) return "Halfway done. Sip on!";
    if (pct >= 0.25) return "Good start, drink more buddy 💧";
    return 'home.water_buddy'.tr();
  }

  @override
  Widget build(BuildContext context) {
    final clamped = pct.clamp(0.0, 1.0);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.line),
        boxShadow: AppShadows.sm,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Water-fill background as a horizontal progress bar
          Positioned.fill(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: clamped,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        AppColors.water.withValues(alpha: 0.18),
                        AppColors.water.withValues(alpha: 0.30),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.waterSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.water_drop,
                        size: 22, color: AppColors.water),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RichText(
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          text: TextSpan(
                            style: AppText.num(
                                size: 16,
                                weight: FontWeight.w700,
                                letterSpacing: -0.2),
                            children: [
                              TextSpan(
                                  text: (current / 1000).toStringAsFixed(1)),
                              TextSpan(
                                text: ' / ${goal ~/ 1000}L water',
                                style: AppText.body(
                                    size: 12,
                                    weight: FontWeight.w500,
                                    color: AppColors.ink3),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _encouragement(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                              size: 12,
                              weight: FontWeight.w500,
                              color: AppColors.ink3),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // "+ Add" button — tap calls onTap (water screen) for now
                  Material(
                    color: AppColors.water,
                    shape: const StadiumBorder(),
                    child: InkWell(
                      onTap: onTap,
                      customBorder: const StadiumBorder(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.add,
                                size: 16, color: Colors.white),
                            const SizedBox(width: 4),
                            Text('Add',
                                style: AppText.body(
                                    size: 12,
                                    weight: FontWeight.w600,
                                    color: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TinyStat extends StatelessWidget {
  final Widget icon;
  final String label;
  final String value;
  final String sub;
  final Color bg;
  final VoidCallback onTap;

  const _TinyStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.line),
          boxShadow: AppShadows.sm,
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
              alignment: Alignment.center,
              child: icon,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                          size: 11, weight: FontWeight.w600, color: AppColors.ink3)),
                  RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      style: AppText.num(size: 15, weight: FontWeight.w700, letterSpacing: -0.2),
                      children: [
                        TextSpan(text: value),
                        TextSpan(
                            text: ' $sub',
                            style: AppText.body(
                                size: 11,
                                weight: FontWeight.w500,
                                color: AppColors.ink3)),
                      ],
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

class _MealCard extends StatelessWidget {
  final String meal;
  final int total;
  final DiaryEntry? entry;
  final VoidCallback onAdd;

  const _MealCard({required this.meal, required this.total, required this.entry, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final info = switch (meal) {
      'breakfast' => ('☀️', 'meal.breakfast'.tr(), '7–10 AM'),
      'lunch' => ('🥗', 'meal.lunch'.tr(), '12–2 PM'),
      'snack' => ('🍎', 'meal.snack'.tr(), 'Afternoon'),
      _ => ('🌙', 'meal.dinner'.tr(), '6–9 PM'),
    };
    final hasItems = entry != null && entry!.items.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.line),
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.bgSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(info.$1, style: const TextStyle(fontSize: 20)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(info.$2,
                                style: AppText.body(size: 15, weight: FontWeight.w700)),
                          ),
                          RichText(
                            text: TextSpan(
                              style: AppText.num(size: 14, weight: FontWeight.w700),
                              children: [
                                TextSpan(text: total > 0 ? '$total' : '—'),
                                TextSpan(
                                    text: ' kcal',
                                    style: AppText.body(
                                        size: 11,
                                        weight: FontWeight.w500,
                                        color: AppColors.ink3)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 1),
                      Text(
                        hasItems
                            ? entry!.items.map((i) => i.name).join(' · ')
                            : 'home.not_logged_yet'.tr(),
                        style: AppText.body(
                            size: 12,
                            weight: FontWeight.w500,
                            color: AppColors.ink3),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onAdd,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.bgSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.add, size: 18, color: AppColors.ink2),
                  ),
                ),
              ],
            ),
          ),
          if (hasItems)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Row(
                children: entry!.items.map((item) {
                  return Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.bgSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: item.color,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Text(item.emoji, style: const TextStyle(fontSize: 14)),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 140),
                              child: Text(item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.body(
                                      size: 11, weight: FontWeight.w600)),
                            ),
                            Text('${item.kcal} kcal',
                                style: AppText.body(
                                    size: 10,
                                    weight: FontWeight.w500,
                                    color: AppColors.ink3)),
                          ],
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

/// Headline tip card moved up to the top of the home scroll. Soft green
/// gradient + a small mascot tile so it reads as encouraging coaching, not
/// a heavy dark callout. Tappable → opens the chat sheet pre-filled with
/// the tip so the user can dig in.
class _AiTipCard extends StatelessWidget {
  final String text;
  final MascotMood mood;
  const _AiTipCard({required this.text, required this.mood});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // When the coach feature is gated off, render the tip card as a passive
      // status banner — no tap, no chat sheet.
      onTap: kAiChatEnabled
          ? () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                backgroundColor: Colors.transparent,
                builder: (_) => CoachChatSheet(initialPrompt: text),
              )
          : null,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFE8F5E5), Color(0xFFFFF8EA)],
          ),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.greenSoft),
          boxShadow: AppShadows.sm,
        ),
        child: Row(
          children: [
            Mascot(size: 52, mood: mood, showSparkle: false),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      'home.vietcalorie_says'.tr(namedArgs: {
                        'app': appName.toUpperCase(),
                      }),
                      style: AppText.caption(
                          size: 10,
                          letterSpacing: 0.9,
                          color: AppColors.greenDeep)),
                  const SizedBox(height: 2),
                  Text(text,
                      style: AppText.body(
                          size: 13.5,
                          weight: FontWeight.w600,
                          color: AppColors.ink,
                          height: 1.4)),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.arrow_forward_ios,
                size: 12, color: AppColors.ink3),
          ],
        ),
      ),
    );
  }
}
