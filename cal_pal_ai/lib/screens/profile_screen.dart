import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/api_user.dart';
import '../models/meal_record.dart';
import '../services/meal_service.dart';
import '../services/profile_service.dart';
import '../services/streak.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/mascot_loader.dart';
import '../widgets/primitives.dart';

/// Profile landing screen.
///
/// A read-only overview of the signed-in user (identity, achievement stats,
/// "Your rhythm" link to Stats), plus a grouped settings list. The "Plan"
/// row navigates to [PlanEditScreen] where all editable fields live; this
/// screen no longer hosts pickers, dirty tracking, or a Save button.
///
/// All callbacks are optional so partially-wired call sites keep compiling.
class ProfileScreen extends ConsumerWidget {
  // Tap handlers for the grouped settings list. All optional so the screen
  // renders fine if a callsite hasn't wired everything up yet.
  final VoidCallback? onOpenStats;
  final VoidCallback? onOpenBadges;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onOpenPlan;

  const ProfileScreen({
    super.key,
    this.onOpenStats,
    this.onOpenBadges,
    this.onOpenSettings,
    this.onOpenPlan,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);
    return Container(
      color: AppColors.bg,
      child: SafeArea(
        top: false,
        child: userAsync.when(
          loading: () => MascotLoader.center(label: 'Loading profile…'),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Could not load profile',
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
          data: (u) => _buildBody(context, ref, u),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, ApiUser u) {
    // Pull recent meals for streak (7d) and days-active (30d). 7-day source
    // keeps the streak query cheap; 30-day powers the days-active card.
    final recent7 = ref.watch(recentMealsProvider(7));
    final recent30 = ref.watch(recentMealsProvider(30));

    final streak = recent7.maybeWhen(
      data: (meals) => computeStreakDays(meals),
      orElse: () => 0,
    );
    final daysActive = recent30.maybeWhen(
      data: (meals) => _distinctDays(meals, 30),
      orElse: () => 0,
    );

    final firstName = _firstName(u);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // ── Header (title only — no back, no Save) ──────────────────────
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 56, 20, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('profile.title'.tr(),
              style: AppText.display(
                  size: 28, weight: FontWeight.w600, letterSpacing: -0.6)),
          const SizedBox(height: 2),
          Text('$firstName · ${u.email}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(size: 13, color: AppColors.ink3)),
        ]),
      ),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
          children: [
            _IdentitySection(user: u),
            const SizedBox(height: 18),
            // ── Achievement-style stats row ──────────────────────────
            _AchievementStatsRow(
              streakDays: streak,
              weightKg: u.weightKg,
              targetWeightKg: u.targetWeightKg,
              daysActive: daysActive,
            ),
            const SizedBox(height: 14),
            // ── "Your rhythm" tappable card → opens Stats screen ─────
            _YourRhythmCard(onTap: onOpenStats),
            const SizedBox(height: 22),
            Text('profile.settings'.tr(),
                style: AppText.caption(letterSpacing: 1)),
            const SizedBox(height: 10),
            _SettingsList(
              onOpenPlan: onOpenPlan,
              onOpenAccount: onOpenSettings,
              onOpenBadges: onOpenBadges,
              onOpenLanguage: () => _showLanguagePicker(context),
              onOpenNotifications: () {},
              onOpenAbout: () {},
            ),
          ],
        ),
      ),
    ]);
  }

  String _firstName(ApiUser u) {
    final name = (u.displayName ?? '').trim();
    if (name.isNotEmpty) {
      final parts =
          name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
      if (parts.isNotEmpty) return parts.first;
    }
    final email = u.email.trim();
    if (email.isEmpty) return 'You';
    return email.split('@').first;
  }
}

// ── Identity ──────────────────────────────────────────────────────────────

class _IdentitySection extends StatelessWidget {
  final ApiUser user;
  const _IdentitySection({required this.user});

  String get _initials {
    final name = (user.displayName ?? '').trim();
    if (name.isEmpty) {
      // Fall back to first letter of email so the avatar is never blank.
      final e = user.email.trim();
      return e.isEmpty ? '?' : e.substring(0, 1).toUpperCase();
    }
    final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final displayName = (user.displayName?.trim().isNotEmpty ?? false)
        ? user.displayName!
        : user.email.split('@').first;
    return Row(children: [
      Container(
        width: 64,
        height: 64,
        decoration: const BoxDecoration(
            color: AppColors.green,
            shape: BoxShape.circle,
            boxShadow: AppShadows.pop),
        alignment: Alignment.center,
        child: Text(_initials,
            style: AppText.display(
                size: 24,
                weight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0)),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.display(
                  size: 20, weight: FontWeight.w600, letterSpacing: -0.4)),
          const SizedBox(height: 2),
          Text(user.email,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(size: 13, color: AppColors.ink3)),
        ]),
      ),
    ]);
  }
}

// ── Achievement stats row ────────────────────────────────────────────────

/// Distinct local days within the last [windowDays] days that have at least
/// one meal logged. Today counts.
int _distinctDays(List<MealRecord> meals, int windowDays) {
  if (meals.isEmpty) return 0;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final earliest = today.subtract(Duration(days: windowDays - 1));
  final set = <DateTime>{};
  for (final m in meals) {
    final d = m.consumedAt.toLocal();
    final day = DateTime(d.year, d.month, d.day);
    if (day.isBefore(earliest) || day.isAfter(today)) continue;
    set.add(day);
  }
  return set.length;
}

class _AchievementStatsRow extends StatelessWidget {
  final int streakDays;
  final double? weightKg;
  final double? targetWeightKg;
  final int daysActive;

  const _AchievementStatsRow({
    required this.streakDays,
    required this.weightKg,
    required this.targetWeightKg,
    required this.daysActive,
  });

  @override
  Widget build(BuildContext context) {
    // Weight delta: target - current. Tinted green when user is heading
    // down toward target (the most common goal). "0" when both fields are
    // unset or essentially equal.
    String dText = '0';
    var dOnTrack = false;
    final w = weightKg, t = targetWeightKg;
    if (w != null && t != null) {
      final d = t - w;
      if (d.abs() >= 0.05) {
        dText = '${d < 0 ? '-' : '+'}${d.abs().toStringAsFixed(1)} kg';
        dOnTrack = d < 0;
      }
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _StatCard(
              tint: const Color(0xFFFFEFE0),
              iconColor: AppColors.fire,
              icon: Icons.local_fire_department_rounded,
              value: '$streakDays',
              label: 'day streak',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _StatCard(
              tint: AppColors.greenSoft,
              iconColor: AppColors.greenDeep,
              icon: Icons.monitor_weight_outlined,
              value: dText,
              valueColor: dOnTrack ? AppColors.greenDeep : AppColors.ink,
              label: 'weight',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _StatCard(
              tint: const Color(0xFFE6EEF8),
              iconColor: AppColors.protein,
              icon: Icons.calendar_month_rounded,
              value: '$daysActive',
              label: '/ 30 days',
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final Color tint;
  final Color iconColor;
  final IconData icon;
  final String value;
  final String label;
  final Color? valueColor;

  const _StatCard({
    required this.tint,
    required this.iconColor,
    required this.icon,
    required this.value,
    required this.label,
    this.valueColor,
  });

  // Wraps text in a full-width FittedBox so wide values like "+3.2 kg"
  // shrink to fit the card on narrow phones instead of overflowing.
  Widget _shrinkText(String text, TextStyle style) => SizedBox(
        width: double.infinity,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: Text(text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              style: style),
        ),
      );

  @override
  Widget build(BuildContext context) {
    // Content-sized so it never overflows. The parent Row uses IntrinsicHeight
    // so the three cards share the tallest one's height regardless of content.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.line),
        boxShadow: AppShadows.sm,
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
              color: tint, borderRadius: BorderRadius.circular(12)),
          alignment: Alignment.center,
          child: Icon(icon, size: 20, color: iconColor),
        ),
        const SizedBox(height: 8),
        _shrinkText(
            value,
            AppText.num(
                size: 20,
                weight: FontWeight.w700,
                color: valueColor ?? AppColors.ink,
                letterSpacing: -0.3)),
        const SizedBox(height: 4),
        _shrinkText(
            label,
            AppText.body(
                size: 10,
                color: AppColors.ink3,
                weight: FontWeight.w600)),
      ]),
    );
  }
}

// ── "Your rhythm" tappable card ───────────────────────────────────────────

class _YourRhythmCard extends StatelessWidget {
  final VoidCallback? onTap;
  const _YourRhythmCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.greenSoft, AppColors.cardTint]),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.greenHair),
          boxShadow: AppShadows.sm,
        ),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                color: AppColors.green,
                borderRadius: BorderRadius.circular(14),
                boxShadow: AppShadows.pop),
            alignment: Alignment.center,
            child: const Icon(Icons.bar_chart_rounded,
                size: 22, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Your rhythm',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                      size: 16, weight: FontWeight.w700, color: AppColors.ink)),
              const SizedBox(height: 2),
              Text('See your weekly trends and patterns',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(size: 12, color: AppColors.ink3)),
            ]),
          ),
          const Icon(Icons.chevron_right, size: 22, color: AppColors.greenDeep),
        ]),
      ),
    );
  }
}

// ── Settings list ─────────────────────────────────────────────────────────

class _SettingsList extends StatelessWidget {
  final VoidCallback? onOpenPlan;
  final VoidCallback? onOpenAccount;
  final VoidCallback? onOpenBadges;
  final VoidCallback? onOpenLanguage;
  final VoidCallback? onOpenNotifications;
  final VoidCallback? onOpenAbout;

  const _SettingsList({
    required this.onOpenPlan,
    required this.onOpenAccount,
    required this.onOpenBadges,
    required this.onOpenLanguage,
    required this.onOpenNotifications,
    required this.onOpenAbout,
  });

  @override
  Widget build(BuildContext context) {
    // Current locale code → display name shown in the Language row subtitle.
    final lang = context.locale.languageCode == 'vi'
        ? 'language.vietnamese'.tr()
        : 'language.english'.tr();
    // Plan goes first — it's the highest-touch row now that all editable
    // fields live behind it. Tuple shape: (icon, label, subtitle?, onTap).
    final rows = <(IconData, String, String?, VoidCallback?)>[
      (Icons.tune_rounded, 'profile.plan'.tr(), 'profile.plan_subtitle'.tr(), onOpenPlan),
      (Icons.person_outline_rounded, 'profile.account'.tr(), null, onOpenAccount),
      (Icons.emoji_events_outlined, 'profile.badges'.tr(), null, onOpenBadges),
      (Icons.language_rounded, 'language.title'.tr(), lang, onOpenLanguage),
      (Icons.notifications_none_rounded, 'profile.notifications'.tr(), null, onOpenNotifications),
      (Icons.info_outline_rounded, 'profile.about'.tr(), null, onOpenAbout),
    ];
    return Column(children: [
      for (var i = 0; i < rows.length; i++) ...[
        _SettingsRow(
          icon: rows[i].$1,
          label: rows[i].$2,
          subtitle: rows[i].$3,
          onTap: rows[i].$4,
          isFirst: i == 0,
          isLast: i == rows.length - 1,
        ),
        if (i < rows.length - 1) const SizedBox(height: 2),
      ],
    ]);
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool isFirst;
  final bool isLast;

  const _SettingsRow({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(isFirst ? AppRadius.md : 4),
            bottom: Radius.circular(isLast ? AppRadius.md : 4),
          ),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
                color: AppColors.bgSoft,
                borderRadius: BorderRadius.circular(10)),
            alignment: Alignment.center,
            child: Icon(icon, size: 16, color: AppColors.ink2),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                        size: 14,
                        weight: FontWeight.w600,
                        color: AppColors.ink)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(size: 12, color: AppColors.ink3)),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right, size: 18, color: AppColors.ink3),
        ]),
      ),
    );
  }
}

/// Modal sheet with one row per supported language. Tapping a row calls
/// [BuildContext.setLocale] (provided by easy_localization), which persists
/// the choice and rebuilds the app with the new translations.
void _showLanguagePicker(BuildContext context) {
  final current = context.locale.languageCode;
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('language.choose'.tr(),
                  style: AppText.body(size: 18, weight: FontWeight.w700)),
              const SizedBox(height: 14),
              _LanguageOption(
                label: 'language.vietnamese'.tr(),
                selected: current == 'vi',
                onTap: () async {
                  await context.setLocale(const Locale('vi'));
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
              const SizedBox(height: 8),
              _LanguageOption(
                label: 'language.english'.tr(),
                selected: current == 'en',
                onTap: () async {
                  await context.setLocale(const Locale('en'));
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _LanguageOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _LanguageOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.greenSoft : AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
              color: selected ? AppColors.green : AppColors.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: AppText.body(size: 15, weight: FontWeight.w600)),
            ),
            if (selected)
              const Icon(Icons.check_rounded,
                  size: 20, color: AppColors.greenDeep),
          ],
        ),
      ),
    );
  }
}
