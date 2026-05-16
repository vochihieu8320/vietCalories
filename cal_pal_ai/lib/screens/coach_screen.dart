import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../branding.dart';
import '../models/api_user.dart';
import '../models/meal_record.dart';
import '../services/meal_service.dart';
import '../services/profile_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/coach_chat_sheet.dart';
import '../widgets/mascot.dart';
import '../widgets/primitives.dart';

/// Coach destination — replaces the old "Stats" bottom-nav slot.
/// Two tabs: Insights (default, data-rich) and Chat (opens [CoachChatSheet]).
class CoachScreen extends ConsumerStatefulWidget {
  final VoidCallback onClose;
  const CoachScreen({super.key, required this.onClose});

  @override
  ConsumerState<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends ConsumerState<CoachScreen> {
  String _tab = 'insights';

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          _Header(onClose: widget.onClose),
          // Hide the segmented tab control entirely when AI chat is gated off —
          // with only an Insights tab there's nothing to switch between.
          if (kAiChatEnabled)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: AppSegmented(
                  value: _tab,
                  onChange: (v) => setState(() => _tab = v),
                  options: [
                    SegmentedOption(
                        value: 'insights',
                        label: 'coach.insights_tab'.tr()),
                    SegmentedOption(
                        value: 'chat', label: 'coach.chat_tab'.tr()),
                  ],
                ),
              ),
            ),
          Expanded(
            child: switch (_tab) {
              'chat' when kAiChatEnabled => const _ChatTab(),
              _ => const _InsightsTab(),
            },
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onClose;
  const _Header({required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Row(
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
              alignment: Alignment.center,
              child: const Icon(Icons.chevron_left, size: 22, color: AppColors.ink),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.auto_awesome, size: 12, color: AppColors.greenDeep),
                    const SizedBox(width: 4),
                    Text(appName.toUpperCase(), style: AppText.caption(letterSpacing: 1)),
                  ],
                ),
                const SizedBox(height: 2),
                Text('coach.header_title'.tr(),
                    style: AppText.display(
                        size: 24, weight: FontWeight.w600, letterSpacing: -0.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void _openChat(BuildContext context, {String? prompt}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => CoachChatSheet(initialPrompt: prompt),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Insights tab — data-rich design (per /tmp/coach_design.txt mockup).
//   1. Dark "weekly snapshot" hero with best-weekday headline.
//   2. 3-card stat strip (Avg kcal / Protein / Adherence) with trend arrows.
//   3. "Tips for you" list — win / watch / action cards from static rules.
// ─────────────────────────────────────────────────────────────────────────────

const _defaultTargetKcal = 2000;

/// Aggregated per-weekday averages from a list of meals.
class _WeekdayStats {
  /// 1=Mon … 7=Sun → average protein (g) on that weekday.
  final Map<int, double> avgProtein;

  /// 1=Mon … 7=Sun → average kcal on that weekday.
  final Map<int, double> avgKcal;

  /// Distinct calendar days that had at least one meal.
  final int distinctDays;
  const _WeekdayStats({
    required this.avgProtein,
    required this.avgKcal,
    required this.distinctDays,
  });

  static _WeekdayStats from(List<MealRecord> meals) {
    // Bucket by calendar day → totals.
    final perDayKcal = <DateTime, int>{};
    final perDayProtein = <DateTime, double>{};
    for (final m in meals) {
      final d = DateTime(m.consumedAt.year, m.consumedAt.month, m.consumedAt.day);
      perDayKcal[d] = (perDayKcal[d] ?? 0) + m.caloriesKcal;
      perDayProtein[d] = (perDayProtein[d] ?? 0) + m.proteinG;
    }
    // Group days by weekday and average across days.
    final wdKcalSum = <int, double>{};
    final wdProteinSum = <int, double>{};
    final wdCount = <int, int>{};
    perDayKcal.forEach((d, kcal) {
      final wd = d.weekday;
      wdKcalSum[wd] = (wdKcalSum[wd] ?? 0) + kcal;
      wdProteinSum[wd] = (wdProteinSum[wd] ?? 0) + (perDayProtein[d] ?? 0);
      wdCount[wd] = (wdCount[wd] ?? 0) + 1;
    });
    final avgKcal = <int, double>{};
    final avgProtein = <int, double>{};
    wdCount.forEach((wd, n) {
      avgKcal[wd] = wdKcalSum[wd]! / n;
      avgProtein[wd] = wdProteinSum[wd]! / n;
    });
    return _WeekdayStats(
      avgProtein: avgProtein,
      avgKcal: avgKcal,
      distinctDays: perDayKcal.length,
    );
  }

  int? get bestProteinWeekday {
    if (avgProtein.isEmpty) return null;
    int? best;
    var bestVal = -1.0;
    avgProtein.forEach((wd, v) {
      if (v > bestVal) {
        bestVal = v;
        best = wd;
      }
    });
    return best;
  }

  /// Average protein across all *other* weekdays (i.e. not [excludeWd]).
  double avgProteinOtherDays(int excludeWd) {
    final entries = avgProtein.entries.where((e) => e.key != excludeWd).toList();
    if (entries.isEmpty) return 0;
    final sum = entries.fold<double>(0, (a, e) => a + e.value);
    return sum / entries.length;
  }
}

/// Daily totals (one entry per calendar day with meals).
class _DailyTotals {
  final int kcal;
  final double protein;
  const _DailyTotals({required this.kcal, required this.protein});
}

Map<DateTime, _DailyTotals> _bucketDaily(List<MealRecord> meals) {
  final kcal = <DateTime, int>{};
  final protein = <DateTime, double>{};
  for (final m in meals) {
    final d = DateTime(m.consumedAt.year, m.consumedAt.month, m.consumedAt.day);
    kcal[d] = (kcal[d] ?? 0) + m.caloriesKcal;
    protein[d] = (protein[d] ?? 0) + m.proteinG;
  }
  return {
    for (final d in kcal.keys)
      d: _DailyTotals(kcal: kcal[d]!, protein: protein[d] ?? 0),
  };
}

/// Bundle of stats for a window of days.
class _WindowStats {
  final double avgKcal;
  final double avgProtein;
  final double adherence; // 0..1
  final int dayCount;
  const _WindowStats({
    required this.avgKcal,
    required this.avgProtein,
    required this.adherence,
    required this.dayCount,
  });

  static _WindowStats compute(
    List<MealRecord> meals, {
    required DateTime since,
    required DateTime until,
    required int targetKcal,
  }) {
    final inWindow = meals.where((m) {
      return !m.consumedAt.isBefore(since) && m.consumedAt.isBefore(until);
    }).toList();
    final daily = _bucketDaily(inWindow);
    if (daily.isEmpty) {
      return const _WindowStats(
          avgKcal: 0, avgProtein: 0, adherence: 0, dayCount: 0);
    }
    final totalKcal = daily.values.fold<int>(0, (a, b) => a + b.kcal);
    final totalProtein = daily.values.fold<double>(0, (a, b) => a + b.protein);
    final lo = targetKcal * 0.85;
    final hi = targetKcal * 1.15;
    final hits = daily.values.where((d) => d.kcal >= lo && d.kcal <= hi).length;
    return _WindowStats(
      avgKcal: totalKcal / daily.length,
      avgProtein: totalProtein / daily.length,
      adherence: hits / daily.length,
      dayCount: daily.length,
    );
  }
}

class _InsightsTab extends ConsumerWidget {
  const _InsightsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final last7 = ref.watch(recentMealsProvider(7)).maybeWhen(
          data: (m) => m,
          orElse: () => const <MealRecord>[],
        );
    final last14 = ref.watch(recentMealsProvider(14)).maybeWhen(
          data: (m) => m,
          orElse: () => const <MealRecord>[],
        );
    final user = ref.watch(currentUserProvider).maybeWhen(
          data: (u) => u,
          orElse: () => null,
        );

    final targetKcal = user?.targetCaloriesKcal ?? _defaultTargetKcal;
    final wd = _WeekdayStats.from(last7);

    // Split last-14 into current 7 and prior 7 for trend deltas.
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start7 = today.subtract(const Duration(days: 6));
    final endExclusive = today.add(const Duration(days: 1));
    final startPrior = today.subtract(const Duration(days: 13));
    final priorEnd = start7;

    final cur = _WindowStats.compute(
      last7,
      since: start7,
      until: endExclusive,
      targetKcal: targetKcal,
    );
    final prior = _WindowStats.compute(
      last14,
      since: startPrior,
      until: priorEnd,
      targetKcal: targetKcal,
    );
    final hasPrior = prior.dayCount > 0;
    final daysAvailable = _bucketDaily(last14).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
      children: [
        _WeeklySnapshotHero(stats: wd, user: user),
        const SizedBox(height: 14),
        _StatStrip(
          cur: cur,
          prior: prior,
          hasPrior: hasPrior && daysAvailable >= 14,
        ),
        const SizedBox(height: 22),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            'coach.tips_for_you'.tr(),
            style: AppText.caption(size: 11, letterSpacing: 1, color: AppColors.ink3),
          ),
        ),
        _TipsList(cur: cur, weekday: wd, user: user),
      ],
    );
  }
}

// ─── Weekly snapshot hero (dark gradient) ────────────────────────────────────

class _WeeklySnapshotHero extends StatelessWidget {
  final _WeekdayStats stats;
  final ApiUser? user;
  const _WeeklySnapshotHero({required this.stats, required this.user});

  static const _ink = Color(0xFF1B1A17);
  static const _ink2 = Color(0xFF2B2822);
  static const _cream = Color(0xFFFFF8EA);
  static const _greenLight = Color(0xFFA5E0AD);

  static const _weekdayPlural = {
    1: 'Mondays', 2: 'Tuesdays', 3: 'Wednesdays', 4: 'Thursdays',
    5: 'Fridays', 6: 'Saturdays', 7: 'Sundays',
  };

  @override
  Widget build(BuildContext context) {
    final hasEnough = stats.distinctDays >= 3 && stats.bestProteinWeekday != null;
    final String headlinePrefix;
    final String? headlineHighlight;
    final String body;
    final String prompt;
    if (!hasEnough) {
      headlinePrefix = 'coach.log_more_days'.tr();
      headlineHighlight = null;
      body = 'coach.log_more_body'.tr();
      prompt = 'How can I build a logging habit?';
    } else {
      final wd = stats.bestProteinWeekday!;
      final dayName = _weekdayPlural[wd]!;
      final best = stats.avgProtein[wd] ?? 0;
      final other = stats.avgProteinOtherDays(wd);
      headlinePrefix = 'coach.ate_best_on'.tr();
      headlineHighlight = dayName;
      body = other > 0
          ? '$dayName protein averages ${best.toInt()}g vs. ${other.toInt()}g on other days. Wanna copy that rhythm?'
          : '$dayName protein averages ${best.toInt()}g — your strongest day so far. Wanna copy that rhythm?';
      prompt = 'Help me copy my $dayName eating rhythm to other days.';
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_ink, _ink2],
          ),
          boxShadow: AppShadows.md,
        ),
        child: Stack(
          children: [
            // Soft green radial glow in the top-right.
            Positioned(
              top: -40,
              right: -40,
              child: Container(
                width: 180,
                height: 180,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Color(0x4D2F9E44), Color(0x002F9E44)],
                    stops: [0.0, 0.7],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // WEEKLY SNAPSHOT pill.
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0x402F9E44),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.auto_awesome, size: 11, color: _greenLight),
                        const SizedBox(width: 6),
                        Text(
                          'coach.weekly_snapshot'.tr(),
                          style: AppText.body(
                            size: 10,
                            weight: FontWeight.w800,
                            color: _greenLight,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Headline.
                  RichText(
                    text: TextSpan(
                      style: AppText.display(
                        size: 24,
                        weight: FontWeight.w600,
                        color: _cream,
                        letterSpacing: -0.5,
                        height: 1.15,
                      ),
                      children: [
                        TextSpan(text: headlinePrefix),
                        if (headlineHighlight != null)
                          TextSpan(
                            text: headlineHighlight,
                            style: AppText.display(
                              size: 24,
                              weight: FontWeight.w700,
                              color: _greenLight,
                              letterSpacing: -0.5,
                              height: 1.15,
                            ),
                          ),
                        const TextSpan(text: '.'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Body copy.
                  Text(
                    body,
                    style: AppText.body(
                      size: 14,
                      weight: FontWeight.w500,
                      color: _cream.withValues(alpha: 0.8),
                      height: 1.5,
                    ),
                  ),
                  // Hero CTAs ("Show me how" / "Log a meal") open the AI chat
                  // sheet, so they're hidden when chat is gated off.
                  if (kAiChatEnabled) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        AppButton(
                          variant: ButtonVariant.green,
                          size: ButtonSize.sm,
                          onPressed: () => _openChat(context, prompt: prompt),
                          child: Text(hasEnough ? 'Show me how' : 'Log a meal'),
                        ),
                        const SizedBox(width: 8),
                        _GhostLightButton(
                          label: 'coach.dismiss'.tr(),
                          onPressed: () {},
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GhostLightButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  const _GhostLightButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(
          label,
          style: AppText.body(
            size: 13,
            weight: FontWeight.w600,
            color: const Color(0xB3FFF8EA),
            letterSpacing: -0.1,
          ),
        ),
      ),
    );
  }
}

// ─── 3-card stat strip ───────────────────────────────────────────────────────

class _StatStrip extends StatelessWidget {
  final _WindowStats cur;
  final _WindowStats prior;
  final bool hasPrior;
  const _StatStrip({
    required this.cur,
    required this.prior,
    required this.hasPrior,
  });

  static String _fmtThousands(int v) {
    final s = v.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  // Trend label for the strip — kind 'pct' = "(diff/prior)*100%", 'delta' = "diffSuffix".
  static _StatTrend? _trend(double cur, double prior, bool hasPrior, String kind, String suffix) {
    if (!hasPrior) return null;
    if (kind == 'pct' && prior <= 0) return const _StatTrend(label: '—', up: true, good: true);
    final diff = cur - prior;
    final up = diff >= 0;
    final raw = kind == 'pct' ? ((diff / prior) * 100).round() : diff.round();
    return _StatTrend(label: '${up ? '+' : ''}$raw$suffix', up: up, good: up);
  }

  @override
  Widget build(BuildContext context) {
    final has = cur.dayCount > 0;
    return Row(
      children: [
        Expanded(child: _StatCard(
          label: 'coach.stat_avg_kcal'.tr(),
          value: has ? _fmtThousands(cur.avgKcal.round()) : '—',
          trend: _trend(cur.avgKcal, prior.avgKcal, hasPrior, 'pct', '%'),
        )),
        const SizedBox(width: 8),
        Expanded(child: _StatCard(
          label: 'coach.stat_protein'.tr(),
          value: has ? '${cur.avgProtein.round()}g' : '—',
          trend: _trend(cur.avgProtein, prior.avgProtein, hasPrior, 'delta', 'g'),
        )),
        const SizedBox(width: 8),
        Expanded(child: _StatCard(
          label: 'coach.stat_adherence'.tr(),
          value: has ? '${(cur.adherence * 100).round()}%' : '—',
          trend: _trend(cur.adherence * 100, prior.adherence * 100, hasPrior, 'delta', '%'),
        )),
      ],
    );
  }
}

class _StatTrend {
  final String label;
  final bool up;
  final bool good;
  const _StatTrend({required this.label, required this.up, required this.good});
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final _StatTrend? trend;
  const _StatCard({required this.label, required this.value, this.trend});

  @override
  Widget build(BuildContext context) {
    final t = trend;
    final tcolor = t == null ? AppColors.ink3 : (t.good ? AppColors.greenDeep : AppColors.fire);
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(),
              style: AppText.caption(size: 10, letterSpacing: 0.6, color: AppColors.ink3)),
          const SizedBox(height: 3),
          Text(value,
              style: AppText.num(size: 18, weight: FontWeight.w700, letterSpacing: -0.3)),
          const SizedBox(height: 2),
          Row(mainAxisSize: MainAxisSize.min, children: [
            if (t != null) ...[
              Icon(t.up ? Icons.arrow_upward : Icons.arrow_downward, size: 10, color: tcolor),
              const SizedBox(width: 2),
              Text(t.label,
                  style: AppText.body(size: 10, weight: FontWeight.w700, color: tcolor)),
            ] else
              Text('—',
                  style: AppText.body(size: 10, weight: FontWeight.w700, color: tcolor)),
          ]),
        ],
      ),
    );
  }
}

// ─── Tips list ───────────────────────────────────────────────────────────────

enum _TipKind { win, watch, action }

class _TipData {
  final _TipKind kind;
  final IconData icon;
  final String tag;
  final String title;
  final String body;
  final String? actionLabel;
  final String? prompt;
  const _TipData({
    required this.kind,
    required this.icon,
    required this.tag,
    required this.title,
    required this.body,
    this.actionLabel,
    this.prompt,
  });
}

class _TipsList extends StatelessWidget {
  final _WindowStats cur;
  final _WeekdayStats weekday;
  final ApiUser? user;
  const _TipsList({required this.cur, required this.weekday, required this.user});

  static const _weekdayName = {
    1: 'Monday',
    2: 'Tuesday',
    3: 'Wednesday',
    4: 'Thursday',
    5: 'Friday',
    6: 'Saturday',
    7: 'Sunday',
  };

  _TipData _win(String title, String body) =>
      _TipData(kind: _TipKind.win, icon: Icons.bolt, tag: 'coach.tag_win'.tr(),
          title: title, body: body);
  _TipData _watch(String title, String body, {String? actionLabel, String? prompt}) =>
      _TipData(kind: _TipKind.watch, icon: Icons.warning_amber_rounded,
          tag: 'coach.tag_watch'.tr(),
          title: title, body: body, actionLabel: actionLabel, prompt: prompt);

  List<_TipData> _build() {
    final targetKcal = user?.targetCaloriesKcal ?? _defaultTargetKcal;
    final targetProtein = user?.targetProteinG ?? 150;
    final tips = <_TipData>[];

    // Win tip — protein on track or hitting kcal goal often.
    if (cur.dayCount > 0 && cur.avgProtein >= targetProtein * 0.9) {
      tips.add(_win('Solid protein streak',
          "You're averaging ${cur.avgProtein.round()}g protein over the last ${cur.dayCount} days — right around your target."));
    } else if (cur.adherence >= 0.7 && cur.dayCount >= 3) {
      tips.add(_win('${(cur.adherence * 100).round()}% on-target days',
          "You're staying within ±15% of your kcal goal most days. Keep that rhythm steady."));
    } else {
      tips.add(_win('Every logged meal counts',
          "Logging is the first habit. Consistency beats perfection — keep snapping photos of meals."));
    }

    // Watch tip — find the highest-kcal weekday and flag it if it's high.
    final wdKcal = weekday.avgKcal;
    if (wdKcal.isEmpty) {
      tips.add(_watch('Not enough data yet',
          "Log a few meals across different days and we'll spot the patterns to watch."));
    } else {
      int? worstWd;
      var worstVal = -1.0;
      wdKcal.forEach((wd, v) {
        if (v > worstVal) { worstVal = v; worstWd = wd; }
      });
      final wname = worstWd != null ? _weekdayName[worstWd] : null;
      if (wname != null && worstVal > targetKcal * 1.1) {
        tips.add(_watch(
          '$wname kcal ran high',
          "Averaged ${worstVal.round()} kcal on ${wname}s — about ${((worstVal / targetKcal - 1) * 100).round()}% over target. Let's plan ahead.",
          actionLabel: 'Plan it',
          prompt: "Help me plan a lighter $wname so I don't go over my kcal target.",
        ));
      } else if (cur.avgProtein < targetProtein * 0.7 && cur.dayCount > 0) {
        tips.add(_watch(
          'Protein running low',
          "Averaging ${cur.avgProtein.round()}g vs. a ${targetProtein}g target. Add a protein anchor to lunch and dinner.",
          actionLabel: 'Show how',
          prompt: 'How do I add 30g more protein per day?',
        ));
      } else {
        tips.add(_watch('Watch the dinner stretch',
            'Late dinners tend to push the daily kcal up. Try eating earlier on busy nights.'));
      }
    }

    // Action tip — concrete swap suggestion.
    tips.add(_TipData(
      kind: _TipKind.action,
      icon: Icons.restaurant_menu,
      tag: 'coach.tag_try'.tr(),
      title: 'Swap rice for greens at dinner',
      body: 'Half the rice, double the rau muống — keeps the meal full but trims ~150 kcal.',
      actionLabel: 'Try it',
      prompt: 'Suggest a rice-for-greens dinner swap I can try tonight.',
    ));
    return tips;
  }

  @override
  Widget build(BuildContext context) {
    final tips = _build();
    return Column(
      children: [
        for (var i = 0; i < tips.length; i++) ...[
          _TipCard(tip: tips[i]),
          if (i != tips.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _TipCard extends StatelessWidget {
  final _TipData tip;
  const _TipCard({required this.tip});

  @override
  Widget build(BuildContext context) {
    final (iconBg, iconFg, tagColor) = switch (tip.kind) {
      _TipKind.win => (AppColors.greenSoft, AppColors.greenDeep, TagColor.green),
      _TipKind.watch => (AppColors.carbsSoft, AppColors.carbs, TagColor.carbs),
      _TipKind.action => (AppColors.waterSoft, AppColors.water, TagColor.water),
    };
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(tip.icon, size: 20, color: iconFg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppTag(text: tip.tag, color: tagColor),
                const SizedBox(height: 6),
                Text(
                  tip.title,
                  style: AppText.body(
                    size: 15,
                    weight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tip.body,
                  style: AppText.body(
                    size: 13,
                    weight: FontWeight.w500,
                    color: AppColors.ink2,
                    height: 1.45,
                  ),
                ),
                // Tip action chips ("Plan it" / "Show how" / "Try it") all
                // open the AI chat sheet, so they're hidden when chat is off.
                if (kAiChatEnabled &&
                    tip.actionLabel != null &&
                    tip.prompt != null) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AppChip(
                      onTap: () => _openChat(context, prompt: tip.prompt),
                      child: Text(tip.actionLabel!),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Chat tab — unchanged.
// ─────────────────────────────────────────────────────────────────────────────

class _ChatTab extends StatelessWidget {
  const _ChatTab();

  @override
  Widget build(BuildContext context) {
    const samples = [
      'How can I hit my protein goal today?',
      'Suggest a 400 kcal dinner',
      'Am I on track this week?',
      "What's a healthy Vietnamese snack?",
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
      children: [
        Center(
          child: Column(children: [
            const Mascot(size: 96, mood: MascotMood.curious),
            const SizedBox(height: 14),
            Text('Chat with $appName',
                style: AppText.display(
                    size: 22, weight: FontWeight.w700, letterSpacing: -0.4)),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'I know your day — calories, macros, meals, water — and can suggest what to eat next.',
                textAlign: TextAlign.center,
                style: AppText.body(size: 14, color: AppColors.ink3, height: 1.4),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 20),
        AppButton(
          variant: ButtonVariant.green,
          size: ButtonSize.lg,
          fullWidth: true,
          onPressed: () => _openChat(context),
          child: const Text('Start a conversation →'),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text('Quick prompts', style: AppText.caption(letterSpacing: 0.8)),
        ),
        for (final s in samples)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _PromptCard(text: s, onTap: () => _openChat(context, prompt: s)),
          ),
      ],
    );
  }
}

class _PromptCard extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const _PromptCard({required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Expanded(
          child: Text(text, style: AppText.body(size: 14, weight: FontWeight.w500)),
        ),
        const Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.ink3),
      ]),
    );
  }
}
