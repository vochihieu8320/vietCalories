import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../branding.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'coach_chat_sheet.dart';

final _hints = <String>[
  'Ask $appName anything…',
  'Try: How can I hit my protein goal today?',
  'Try: Suggest a 400 kcal dinner',
  'Try: Am I on track this week?',
  "Try: What's a healthy Vietnamese snack?",
];

/// Slim "Ask $appName anything…" input lookalike. Tapping anywhere on the pill
/// opens [CoachChatSheet] as a near-full-height modal sheet, pre-populating the
/// chat input with the currently displayed rotating hint (sans "Try: " prefix).
class CoachBanner extends ConsumerStatefulWidget {
  const CoachBanner({super.key});

  @override
  ConsumerState<CoachBanner> createState() => _CoachBannerState();
}

class _CoachBannerState extends ConsumerState<CoachBanner> {
  int _hintIndex = 0;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      setState(() => _hintIndex = (_hintIndex + 1) % _hints.length);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _stripTryPrefix(String s) {
    const p = 'Try: ';
    return s.startsWith(p) ? s.substring(p.length) : '';
  }

  void _open() {
    final hint = _hints[_hintIndex];
    final initial = _stripTryPrefix(hint);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CoachChatSheet(
        initialPrompt: initial.isEmpty ? null : initial,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hint = _hints[_hintIndex];
    return GestureDetector(
      onTap: _open,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.bgSoft,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.line),
          boxShadow: AppShadows.xs,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.greenSoft,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.auto_awesome,
                size: 18,
                color: AppColors.greenDeep,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.25),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: Text(
                  hint,
                  key: ValueKey(hint),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w500,
                    color: AppColors.ink3,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.green,
                shape: BoxShape.circle,
                boxShadow: AppShadows.pop,
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.arrow_upward_rounded,
                size: 18,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
