import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/meal_record.dart';
import '../services/meal_service.dart';
import '../services/profile_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/mascot.dart';
import '../widgets/mascot_loader.dart';
import '../widgets/meal_actions_sheet.dart';
import '../widgets/primitives.dart';
import 'meal_edit_screen.dart';

// ── Date / time helpers ──────────────────────────────────────────────
const _weekdaysShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _monthsShort = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _mealTypeOrder = ['breakfast', 'lunch', 'snack', 'dinner'];

String _dateLabel(DateTime date, DateTime today) {
  final d = DateTime(date.year, date.month, date.day);
  final t = DateTime(today.year, today.month, today.day);
  final diff = t.difference(d).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return '${_weekdaysShort[date.weekday - 1]} ${_monthsShort[date.month - 1]} ${date.day}';
}

String _timeLabel(DateTime dt) {
  final local = dt.toLocal();
  final h = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final m = local.minute.toString().padLeft(2, '0');
  return '$h:$m ${local.hour < 12 ? 'AM' : 'PM'}';
}

(String, String) _mealMeta(String mealType) => switch (mealType) {
  'breakfast' => ('☀️', 'Breakfast'),
  'lunch' => ('🥗', 'Lunch'),
  'snack' => ('🍎', 'Snack'),
  _ => ('🌙', 'Dinner'),
};

// Soft accents — picked to match palette tokens where possible.
const _breakfastAccent = Color(0xFFFFE9A8);
const _snackAccent = Color(0xFFFFD8B5);
const _dinnerAccent = Color(0xFFE5DEF8);

Color _mealAccent(String mealType) => switch (mealType) {
  'breakfast' => _breakfastAccent,
  'lunch' => AppColors.greenSoft,
  'snack' => _snackAccent,
  _ => _dinnerAccent,
};

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Format integer with thousand separators, e.g. 1240 → "1,240".
String _fmt(int n) {
  final s = n.toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    final fromEnd = s.length - i;
    buf.write(s[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) buf.write(',');
  }
  return buf.toString();
}

// ── DiaryScreen ─────────────────────────────────────────────────────
class DiaryScreen extends ConsumerStatefulWidget {
  final VoidCallback onAdd;
  final VoidCallback onPhoto; // kept for main.dart signature compat
  final VoidCallback onShare;

  const DiaryScreen({super.key, required this.onAdd, required this.onPhoto, required this.onShare});

  @override
  ConsumerState<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends ConsumerState<DiaryScreen> {
  // 0..6 over the week (Mon..Sun). Initialised to today's index.
  late int _selectedIndex;
  late final DateTime _todayDate;
  late final List<DateTime> _weekDates;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _todayDate = DateTime(now.year, now.month, now.day);
    // Most recent Monday on/before today (Mon=1..Sun=7).
    final monday = _todayDate.subtract(Duration(days: _todayDate.weekday - 1));
    _weekDates = List.generate(7, (i) => monday.add(Duration(days: i)));
    final idx = _weekDates.indexWhere((d) => _sameDay(d, _todayDate));
    _selectedIndex = idx >= 0 ? idx : 6;
  }

  // Bucket meals into the 7 weekday slots by local-day membership.
  List<List<MealRecord>> _bucket(List<MealRecord> meals) {
    final buckets = List.generate(7, (_) => <MealRecord>[]);
    for (final m in meals) {
      final local = m.consumedAt.toLocal();
      for (int i = 0; i < 7; i++) {
        if (_sameDay(local, _weekDates[i])) {
          buckets[i].add(m);
          break;
        }
      }
    }
    return buckets;
  }

  @override
  Widget build(BuildContext context) {
    final mealsAsync = ref.watch(recentMealsProvider(7));
    final user = ref.watch(currentUserProvider);
    final int targetKcal = user.maybeWhen(data: (u) => u.targetCaloriesKcal ?? 2000, orElse: () => 2000);
    final int targetProtein = user.maybeWhen(data: (u) => u.targetProteinG ?? 150, orElse: () => 150);
    final int targetCarbs = user.maybeWhen(data: (u) => u.targetCarbsG ?? 220, orElse: () => 220);
    final int targetFat = user.maybeWhen(data: (u) => u.targetFatG ?? 65, orElse: () => 65);

    return Material(
      color: AppColors.bg,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(),
            mealsAsync.when(
              loading: () => Padding(
                padding: const EdgeInsets.only(top: 40),
                child: MascotLoader.center(label: 'Pulling your meals…'),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.fromLTRB(20, 40, 20, 0),
                child: _errorCard(message: err.toString(), onRetry: () => ref.invalidate(recentMealsProvider)),
              ),
              data: (allMeals) => _body(allMeals, targetKcal, targetProtein, targetCarbs, targetFat),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_monthsShort[_todayDate.month - 1]} ${_todayDate.year}',
                  style: AppText.body(size: 14, weight: FontWeight.w500, color: AppColors.ink3),
                ),
                const SizedBox(height: 2),
                Text('Your diary', style: AppText.display(size: 28, weight: FontWeight.w600, letterSpacing: -0.6)),
              ],
            ),
          ),
          _circleButton(Icons.ios_share, widget.onShare),
          const SizedBox(width: 8),
          _circleButton(Icons.calendar_today, () {}),
        ],
      ),
    );
  }

  Widget _circleButton(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.card,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.line),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 18, color: AppColors.ink2),
    ),
  );

  Widget _body(List<MealRecord> allMeals, int targetKcal, int targetProtein, int targetCarbs, int targetFat) {
    final buckets = _bucket(allMeals);
    final hasAny = buckets.any((b) => b.isNotEmpty);
    final selectedMeals = buckets[_selectedIndex];
    final selectedDate = _weekDates[_selectedIndex];
    final byType = <String, List<MealRecord>>{};
    for (final m in selectedMeals) {
      byType.putIfAbsent(m.mealType, () => []).add(m);
    }
    for (final list in byType.values) {
      list.sort((a, b) => a.consumedAt.compareTo(b.consumedAt));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
          child: _weekScrubber(
            weekDates: _weekDates,
            today: _todayDate,
            selectedIndex: _selectedIndex,
            buckets: buckets,
            onSelect: (i) => setState(() => _selectedIndex = i),
          ),
        ),
        if (!hasAny)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: _emptyState(onAdd: widget.onAdd, big: true),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: _daySummaryCard(
              date: selectedDate,
              today: _todayDate,
              meals: selectedMeals,
              targetKcal: targetKcal,
              targetProtein: targetProtein,
              targetCarbs: targetCarbs,
              targetFat: targetFat,
            ),
          ),
          if (selectedMeals.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: _emptyState(onAdd: widget.onAdd, big: false),
            )
          else
            for (final type in _mealTypeOrder)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: _mealTypeSection(
                  mealType: type,
                  meals: byType[type] ?? const <MealRecord>[],
                  onAdd: widget.onAdd,
                  ref: ref,
                ),
              ),
        ],
      ],
    );
  }
}

// ── Week scrubber ───────────────────────────────────────────────────
Widget _weekScrubber({
  required List<DateTime> weekDates,
  required DateTime today,
  required int selectedIndex,
  required List<List<MealRecord>> buckets,
  required ValueChanged<int> onSelect,
}) {
  final children = <Widget>[];
  for (int i = 0; i < 7; i++) {
    final date = weekDates[i];
    final isSel = i == selectedIndex;
    final isToday = _sameDay(date, today);
    final dayKcal = buckets[i].fold<int>(0, (s, m) => s + m.caloriesKcal);
    final hasMeals = buckets[i].isNotEmpty;
    if (i > 0) children.add(const SizedBox(width: 6));
    children.add(Expanded(child: _dayPill(date, isSel, isToday, dayKcal, hasMeals, () => onSelect(i))));
  }
  // IntrinsicHeight gives the Row a finite height = tallest pill, so
  // CrossAxisAlignment.stretch can size each Expanded pill to match.
  // Without this, the Row inside a SingleChildScrollView gets h=Infinity
  // and stretch throws "BoxConstraints forces an infinite height".
  return IntrinsicHeight(
    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  );
}

Widget _dayPill(DateTime date, bool isSel, bool isToday, int dayKcal, bool hasMeals, VoidCallback onTap) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: isSel ? AppColors.ink : AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: isSel ? AppColors.ink : AppColors.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Today dot pinned to top-center; consistent height keeps pills aligned.
          SizedBox(
            height: 6,
            child: isToday
                ? Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: isSel ? AppColors.greenSoft : AppColors.green,
                      shape: BoxShape.circle,
                    ),
                  )
                : null,
          ),
          Text(
            _weekdaysShort[date.weekday - 1],
            style: AppText.body(
              size: 10,
              weight: FontWeight.w700,
              color: isSel ? AppColors.bg : AppColors.ink3,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${date.day}',
            style: AppText.num(
              size: 16,
              weight: FontWeight.w700,
              color: isSel ? AppColors.bg : AppColors.ink,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasMeals ? _fmt(dayKcal) : '—',
            style: AppText.num(
              size: 10,
              weight: FontWeight.w600,
              color: isSel ? AppColors.bg.withValues(alpha: 0.7) : AppColors.ink3,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    ),
  );
}

// ── Day summary card ────────────────────────────────────────────────
Widget _daySummaryCard({
  required DateTime date,
  required DateTime today,
  required List<MealRecord> meals,
  required int targetKcal,
  required int targetProtein,
  required int targetCarbs,
  required int targetFat,
}) {
  final kcal = meals.fold<int>(0, (s, m) => s + m.caloriesKcal);
  final p = meals.fold<double>(0, (s, m) => s + m.proteinG).round();
  final c = meals.fold<double>(0, (s, m) => s + m.carbsG).round();
  final f = meals.fold<double>(0, (s, m) => s + m.fatG).round();

  // Status chip: ±10% of target = "On target" (green); above = orange; below = amber.
  final tolerance = (targetKcal * 0.10).round();
  final delta = kcal - targetKcal;
  final (statusLabel, statusBg, statusFg) = delta.abs() <= tolerance
      ? ('On target', AppColors.greenSoft, AppColors.greenDeep)
      : delta > 0
      ? ('Over by $delta', AppColors.carbsSoft, AppColors.carbs)
      : ('Under by ${-delta}', AppColors.warningSoft, AppColors.warning);

  return AppCard(
    tint: true,
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _dateLabel(date, today).toUpperCase(),
                    style: AppText.caption(size: 11, color: AppColors.ink3, letterSpacing: 0.8),
                  ),
                  const SizedBox(height: 4),
                  RichText(
                    text: TextSpan(
                      style: AppText.display(size: 36, weight: FontWeight.w600, letterSpacing: -0.8),
                      children: [
                        TextSpan(text: _fmt(kcal)),
                        TextSpan(
                          text: '  /${_fmt(targetKcal)} kcal',
                          style: AppText.body(size: 14, weight: FontWeight.w500, color: AppColors.ink3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(AppRadius.pill)),
              child: Text(
                statusLabel,
                style: AppText.body(size: 11, weight: FontWeight.w700, color: statusFg),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 6,
          children: [
            _macroDotChip('P', p, targetProtein, AppColors.protein),
            _macroDotChip('C', c, targetCarbs, AppColors.carbs),
            _macroDotChip('F', f, targetFat, AppColors.fat),
          ],
        ),
      ],
    ),
  );
}

Widget _macroDotChip(String label, int grams, int target, Color color) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      RichText(
        text: TextSpan(
          style: AppText.body(size: 12, weight: FontWeight.w600, color: AppColors.ink2),
          children: [
            TextSpan(text: '$label '),
            TextSpan(
              text: '${grams}g',
              style: AppText.num(size: 12, weight: FontWeight.w700, color: AppColors.ink, letterSpacing: 0),
            ),
            TextSpan(
              text: ' / $target',
              style: AppText.body(size: 11, weight: FontWeight.w500, color: AppColors.ink3),
            ),
          ],
        ),
      ),
    ],
  );
}

// ── One meal-type section card ──────────────────────────────────────
Widget _mealTypeSection({
  required String mealType,
  required List<MealRecord> meals,
  required VoidCallback onAdd,
  required WidgetRef ref,
}) {
  final meta = _mealMeta(mealType);
  final accent = _mealAccent(mealType);
  final totalKcal = meals.fold<int>(0, (s, m) => s + m.caloriesKcal);
  final isEmpty = meals.isEmpty;
  final cardDecoration = BoxDecoration(
    color: AppColors.card,
    borderRadius: BorderRadius.circular(AppRadius.lg),
    border: Border.all(color: AppColors.line),
  );

  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: Row(
          children: [
            Text(meta.$1, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Text(meta.$2, style: AppText.body(size: 15, weight: FontWeight.w700)),
            const Spacer(),
            if (!isEmpty)
              Text(
                '${_fmt(totalKcal)} kcal',
                style: AppText.num(size: 13, weight: FontWeight.w700, color: AppColors.ink2, letterSpacing: 0),
              ),
          ],
        ),
      ),
      if (isEmpty)
        Container(
          decoration: cardDecoration,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Text(
            'Not logged',
            style: AppText.body(
              size: 13,
              weight: FontWeight.w500,
              color: AppColors.ink3,
            ).copyWith(fontStyle: FontStyle.italic),
          ),
        )
      else
        Container(
          decoration: cardDecoration,
          clipBehavior: Clip.hardEdge,
          child: Column(
            children: [
              ...meals.asMap().entries.map(
                (e) => _MealRow(meal: e.value, showDivider: e.key != meals.length - 1, ref: ref, accent: accent),
              ),
              GestureDetector(
                onTap: onAdd,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: const BoxDecoration(
                    color: AppColors.bgSoft,
                    border: Border(top: BorderSide(color: AppColors.line)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.add, size: 14, color: AppColors.greenDeep),
                      const SizedBox(width: 6),
                      Text(
                        'Add to ${meta.$2.toLowerCase()}',
                        style: AppText.body(size: 13, weight: FontWeight.w600, color: AppColors.greenDeep),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

// ── Single meal row inside a section ────────────────────────────────
class _MealRow extends StatelessWidget {
  final MealRecord meal;
  final bool showDivider;
  final WidgetRef ref;
  final Color accent;

  const _MealRow({required this.meal, required this.showDivider, required this.ref, required this.accent});

  Future<bool> _handleEdit(BuildContext context) async {
    // MealEditScreen invalidates providers on success. Snap back the row.
    await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => MealEditScreen(meal: meal)));
    return false;
  }

  Widget _swipeAction({
    required Alignment align,
    required Color color,
    required IconData icon,
    required String label,
    required bool iconLeading,
  }) {
    final iconW = Icon(icon, color: Colors.white, size: 20);
    final labelW = Text(
      label,
      style: AppText.body(size: 13, weight: FontWeight.w700, color: Colors.white),
    );
    return Container(
      color: color,
      alignment: align,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: iconLeading ? [iconW, const SizedBox(width: 8), labelW] : [labelW, const SizedBox(width: 8), iconW],
      ),
    );
  }

  void _snack(ScaffoldMessengerState m, String text, {bool ok = false}) {
    m.showSnackBar(
      SnackBar(
        backgroundColor: ok ? AppColors.greenDeep : AppColors.danger,
        behavior: SnackBarBehavior.floating,
        content: Text(
          text,
          style: AppText.body(size: 14, weight: FontWeight.w600, color: Colors.white),
        ),
      ),
    );
  }

  Future<bool> _handleLogAgain(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(mealServiceProvider).logAgain(meal);
      ref.invalidate(todayMealsProvider);
      ref.invalidate(recentMealsProvider);
      if (!context.mounted) return false;
      _snack(messenger, '✓ Logged ${meal.dishName} again', ok: true);
    } on DioException catch (e) {
      if (!context.mounted) return false;
      final code = e.response?.statusCode;
      final body = e.response?.data;
      _snack(
        messenger,
        code == 401
            ? 'Session expired — please sign in again.'
            : code != null
            ? 'Request failed ($code): ${body ?? e.message}'
            : 'Network error: ${e.message}',
      );
    } catch (e) {
      if (!context.mounted) return false;
      _snack(messenger, 'Could not log again: $e');
    }
    return false; // Always snap back — we never actually dismiss the row.
  }

  void _handleDelete(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete meal?'),
        content: Text('Delete "${meal.dishName}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              try {
                await ref.read(mealServiceProvider).deleteMeal(meal.id);
                ref.invalidate(todayMealsProvider);
                ref.invalidate(recentMealsProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Meal deleted')));
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              }
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = meal.proteinG.round();
    final c = meal.carbsG.round();
    final f = meal.fatG.round();

    return Dismissible(
      key: ValueKey('meal-${meal.id}'),
      direction: DismissDirection.horizontal,
      // Swipe RIGHT (startToEnd) → "Log again" (green).
      background: _swipeAction(
        align: Alignment.centerLeft,
        color: AppColors.green,
        icon: Icons.refresh,
        label: 'Log again',
        iconLeading: true,
      ),
      // Swipe LEFT (endToStart) → "Edit" (navy).
      secondaryBackground: _swipeAction(
        align: Alignment.centerRight,
        color: AppColors.protein,
        icon: Icons.edit,
        label: 'Edit',
        iconLeading: false,
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          return _handleLogAgain(context);
        }
        return _handleEdit(context);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPress: () {
          MealActionsSheet.show(
            context,
            meal: meal,
            onLogAgain: () => _handleLogAgain(context),
            onEdit: () => _handleEdit(context),
            onDelete: () => _handleDelete(context),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            border: Border(
              left: BorderSide(color: accent, width: 3),
              bottom: showDivider ? const BorderSide(color: AppColors.line) : BorderSide.none,
            ),
          ),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: AppColors.bgSoft, borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: Text(_mealMeta(meal.mealType).$1, style: const TextStyle(fontSize: 22)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(meal.dishName, style: AppText.body(size: 14, weight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                      '${_timeLabel(meal.consumedAt)} · ${p}g P · ${c}g C · ${f}g F',
                      style: AppText.body(size: 12, weight: FontWeight.w500, color: AppColors.ink3),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${meal.caloriesKcal}', style: AppText.num(size: 14, weight: FontWeight.w700)),
                  Text('KCAL', style: AppText.caption(size: 9, color: AppColors.ink3, letterSpacing: 0.6)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Empty state (day-level or week-level, controlled by `big` flag) ─
Widget _emptyState({required VoidCallback onAdd, required bool big}) {
  return Column(
    children: [
      SizedBox(height: big ? 24 : 16),
      const Mascot(size: 96, mood: MascotMood.curious),
      const SizedBox(height: 16),
      Text(
        big ? 'No meals logged yet' : 'Nothing on this day',
        style: AppText.body(size: big ? 18 : 16, weight: FontWeight.w700),
      ),
      if (big) ...[
        const SizedBox(height: 6),
        Text(
          'Snap a photo to log your first meal.',
          style: AppText.body(size: 14, weight: FontWeight.w500, color: AppColors.ink3),
        ),
      ],
      SizedBox(height: big ? 24 : 14),
      AppButton(
        variant: ButtonVariant.green,
        size: big ? ButtonSize.md : ButtonSize.sm,
        onPressed: onAdd,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.camera_alt_outlined, size: big ? 18.0 : 16.0, color: Colors.white),
            SizedBox(width: big ? 8 : 6),
            const Text('Snap a meal'),
          ],
        ),
      ),
    ],
  );
}

// ── Error state ─────────────────────────────────────────────────────
Widget _errorCard({required String message, required VoidCallback onRetry}) {
  return AppCard(
    child: Column(
      children: [
        const Icon(Icons.error_outline, color: AppColors.fire, size: 32),
        const SizedBox(height: 8),
        Text('Could not load meals', style: AppText.body(size: 15, weight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(
          message,
          style: AppText.body(size: 12, weight: FontWeight.w400, color: AppColors.ink3),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        AppButton(variant: ButtonVariant.green, size: ButtonSize.sm, onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}
