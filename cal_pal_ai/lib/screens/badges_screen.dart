import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/mascot.dart';
import '../widgets/primitives.dart';

/// Placeholder badges screen — feature isn't ready yet, so we present a
/// friendly "coming soon" panel instead of the previous mock grid.
class BadgesScreen extends ConsumerWidget {
  final VoidCallback onClose;
  // ignore: unused_element_parameter
  final VoidCallback? onOpenBadge;

  const BadgesScreen({
    super.key,
    required this.onClose,
    this.onOpenBadge,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      color: AppColors.bg,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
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
                    'Badges',
                    style: AppText.display(
                      size: 28,
                      weight: FontWeight.w600,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              const Center(
                child: Mascot(size: 120, mood: MascotMood.curious),
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  'Badges coming soon',
                  textAlign: TextAlign.center,
                  style: AppText.display(
                    size: 24,
                    weight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 280),
                  child: Text(
                    "We're cooking up rewards for your streaks. Stay tuned.",
                    textAlign: TextAlign.center,
                    style: AppText.body(
                      size: 15,
                      color: AppColors.ink3,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: AppButton(
                  variant: ButtonVariant.green,
                  onPressed: onClose,
                  child: const Text('Got it'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
