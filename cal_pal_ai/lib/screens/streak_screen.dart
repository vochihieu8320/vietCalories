import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/meal_record.dart';
import '../services/meal_service.dart';
import '../services/streak.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/mascot.dart';
import '../widgets/mascot_loader.dart';

/// Streak overview: mascot + current streak count + longest run within the
/// last 30 days + a 30-day calendar grid (green for logged days, ink3-soft
/// otherwise, today outlined).
class StreakScreen extends ConsumerWidget {
  // ignore: unused_element_parameter
  final VoidCallback onClose;
  // Kept so main.dart keeps compiling — intentionally unused now.
  // ignore: unused_element_parameter
  final VoidCallback onShare;

  const StreakScreen({
    super.key,
    required this.onClose,
    required this.onShare,
  });

  static const int _totalDays = 30;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mealsAsync = ref.watch(recentMealsProvider(_totalDays));

    return Container(
      color: AppColors.bg,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
          child: mealsAsync.maybeWhen(
            data: (meals) => _StreakBody(
              meals: meals,
              onClose: onClose,
              totalDays: _totalDays,
            ),
            orElse: () => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(onClose: onClose),
                const SizedBox(height: 40),
                MascotLoader.center(label: 'Loading streak…'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StreakBody extends StatelessWidget {
  final List<MealRecord> meals;
  final VoidCallback onClose;
  final int totalDays;

  const _StreakBody({
    required this.meals,
    required this.onClose,
    required this.totalDays,
  });

  @override
  Widget build(BuildContext context) {
    final streak = computeStreakDays(meals);
    final longest = _longestRun(meals, totalDays);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(onClose: onClose),
        const SizedBox(height: 16),
        const Center(
          child: Mascot(size: 120, mood: MascotMood.excited),
        ),
        const SizedBox(height: 16),
        if (streak == 0)
          Center(
            child: Text(
              'Log a meal to start your streak!',
              textAlign: TextAlign.center,
              style: AppText.body(
                size: 18,
                weight: FontWeight.w600,
                color: AppColors.ink2,
              ),
            ),
          )
        else
          Center(
            child: Text(
              '$streak day streak',
              textAlign: TextAlign.center,
              style: AppText.display(
                size: 56,
                weight: FontWeight.w700,
                letterSpacing: -1.5,
                height: 1,
              ),
            ),
          ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            'Longest: $longest days',
            style: AppText.body(
              size: 15,
              weight: FontWeight.w600,
              color: AppColors.ink3,
            ),
          ),
        ),
        const SizedBox(height: 28),
        const _WeekdayLabels(),
        const SizedBox(height: 8),
        _CalendarGrid(meals: meals, totalDays: totalDays),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onClose;
  const _Header({required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: onClose,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.card,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.line),
            ),
            child: const Icon(Icons.chevron_left, size: 18),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          'Streak',
          style: AppText.display(
            size: 28,
            weight: FontWeight.w600,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}

class _WeekdayLabels extends StatelessWidget {
  const _WeekdayLabels();

  @override
  Widget build(BuildContext context) {
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Row(
      children: [
        for (final l in labels)
          Expanded(
            child: Center(
              child: Text(
                l,
                style: AppText.caption(
                  letterSpacing: 0.6,
                  color: AppColors.ink3,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CalendarGrid extends StatelessWidget {
  final List<MealRecord> meals;
  final int totalDays;

  const _CalendarGrid({required this.meals, required this.totalDays});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final start = todayDate.subtract(Duration(days: totalDays - 1));

    final loggedDays = <int>{};
    for (final m in meals) {
      final d = m.consumedAt.toLocal();
      final diff = DateTime(d.year, d.month, d.day).difference(start).inDays;
      if (diff >= 0 && diff < totalDays) loggedDays.add(diff);
    }

    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: totalDays,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1,
      ),
      itemBuilder: (_, i) {
        final logged = loggedDays.contains(i);
        final isToday = i == totalDays - 1;
        return Center(
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: logged ? AppColors.green : AppColors.bgSoft,
              borderRadius: BorderRadius.circular(10),
              border: isToday
                  ? Border.all(color: AppColors.ink, width: 1.5)
                  : null,
            ),
          ),
        );
      },
    );
  }
}

int _longestRun(List<MealRecord> meals, int totalDays) {
  final today = DateTime.now();
  final start = DateTime(today.year, today.month, today.day)
      .subtract(Duration(days: totalDays - 1));
  final loggedDays = <int>{};
  for (final m in meals) {
    final d = m.consumedAt.toLocal();
    final diff = DateTime(d.year, d.month, d.day).difference(start).inDays;
    if (diff >= 0 && diff < totalDays) loggedDays.add(diff);
  }
  int longest = 0, current = 0;
  for (int i = 0; i < totalDays; i++) {
    if (loggedDays.contains(i)) {
      current++;
      longest = max(longest, current);
    } else {
      current = 0;
    }
  }
  return longest;
}
