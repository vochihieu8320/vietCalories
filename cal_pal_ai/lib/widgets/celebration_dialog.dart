import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'primitives.dart';

/// Duolingo-style celebration shown after a meal is logged.
/// Displays the user's current streak with a fire emoji + a tailored message.
class CelebrationDialog extends StatelessWidget {
  final int streak;
  final int mealsToday;
  final String message;
  final String dishName;

  const CelebrationDialog({
    super.key,
    required this.streak,
    required this.mealsToday,
    required this.message,
    required this.dishName,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 60),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          boxShadow: AppShadows.lg,
        ),
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Big fire badge
            Container(
              width: 110,
              height: 110,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFF5A524), Color(0xFFE8541A)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x66E8541A),
                    offset: Offset(0, 12),
                    blurRadius: 32,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Text('🔥', style: TextStyle(fontSize: 60)),
            ),
            const SizedBox(height: 18),
            // Streak number
            Text(
              '$streak',
              style: AppText.display(
                  size: 64,
                  weight: FontWeight.w800,
                  letterSpacing: -2,
                  color: AppColors.fire),
            ),
            const SizedBox(height: 2),
            Text(
              streak == 1 ? 'day streak' : 'day streak',
              style: AppText.body(
                  size: 14,
                  weight: FontWeight.w600,
                  color: AppColors.ink3),
            ),
            const SizedBox(height: 16),
            // Message
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppText.body(
                  size: 14, color: AppColors.ink2, height: 1.45),
            ),
            const SizedBox(height: 8),
            // Tiny "you logged X" pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.greenSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle,
                      size: 14, color: AppColors.greenDeep),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Logged $dishName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                          size: 12,
                          weight: FontWeight.w600,
                          color: AppColors.greenDeep),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            AppButton(
              variant: ButtonVariant.green,
              size: ButtonSize.lg,
              fullWidth: true,
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Keep it up!'),
            ),
          ],
        ),
      ),
    );
  }
}
