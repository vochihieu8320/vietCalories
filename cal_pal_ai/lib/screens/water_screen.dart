import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/primitives.dart';

class WaterScreen extends StatefulWidget {
  final VoidCallback onClose;
  const WaterScreen({super.key, required this.onClose});

  @override
  State<WaterScreen> createState() => _WaterScreenState();
}

class _WaterScreenState extends State<WaterScreen> {
  int _cups = 6;
  static const _target = 10;

  @override
  Widget build(BuildContext context) {
    final ml = _cups * 250;
    final targetMl = _target * 250;

    return Container(
      color: AppColors.bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 56, 20, 0),
            child: Row(
              children: [
                GestureDetector(
                  onTap: widget.onClose,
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
                const SizedBox(width: 10),
                Text('Water',
                    style: AppText.display(
                        size: 22, weight: FontWeight.w600, letterSpacing: -0.4)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              children: [
                // Big progress
                AppCard(
                  tint: true,
                  padded: false,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.lg - 1),
                    child: Stack(
                      children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 240 * (_cups / _target),
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0x333AA8C9), Color(0x593AA8C9)],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            children: [
                              const Icon(Icons.water_drop,
                                  size: 48, color: AppColors.water),
                              const SizedBox(height: 8),
                              RichText(
                                text: TextSpan(
                                  style: AppText.display(
                                      size: 56,
                                      weight: FontWeight.w600,
                                      letterSpacing: -1.5,
                                      color: AppColors.water,
                                      height: 1),
                                  children: [
                                    TextSpan(text: (ml / 1000).toStringAsFixed(1)),
                                    TextSpan(
                                      text: 'L',
                                      style: AppText.body(
                                          size: 18,
                                          weight: FontWeight.w500,
                                          color: AppColors.ink3),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'of ${(targetMl / 1000).toStringAsFixed(1)}L target · $_cups of $_target cups',
                                style: AppText.body(
                                    size: 14, color: AppColors.ink3),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text('Tap to log',
                          style: AppText.body(size: 15, weight: FontWeight.w700)),
                    ),
                    Text('250ml per cup',
                        style: AppText.body(size: 12, color: AppColors.ink3)),
                  ],
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    childAspectRatio: 0.75,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: 10,
                  itemBuilder: (_, i) {
                    final filled = i < _cups;
                    return GestureDetector(
                      onTap: () => setState(() => _cups = filled ? i : i + 1),
                      child: Container(
                        decoration: BoxDecoration(
                          color: filled ? AppColors.waterSoft : AppColors.bgSoft,
                          border: Border.all(
                              color: filled ? AppColors.water : AppColors.line,
                              width: 2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        clipBehavior: Clip.hardEdge,
                        child: Stack(
                          children: [
                            if (filled)
                              Positioned(
                                bottom: 0,
                                left: 0,
                                right: 0,
                                height: 50,
                                child: Container(
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        AppColors.water,
                                        Color(0xFF2893B0)
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Icon(
                                  Icons.water_drop,
                                  size: 20,
                                  color: filled ? Colors.white : AppColors.ink4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        variant: ButtonVariant.outline,
                        size: ButtonSize.sm,
                        fullWidth: true,
                        onPressed: () {},
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add, size: 14),
                            SizedBox(width: 4),
                            Text('Custom'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppButton(
                        variant: ButtonVariant.outline,
                        size: ButtonSize.sm,
                        fullWidth: true,
                        onPressed: () {},
                        child: const Text('☕ Coffee'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppButton(
                        variant: ButtonVariant.outline,
                        size: ButtonSize.sm,
                        fullWidth: true,
                        onPressed: () {},
                        child: const Text('🍵 Tea'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.waterSoft,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('💧', style: TextStyle(fontSize: 24)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          "4 more cups and you hit today's goal. You've been averaging 1.6L this week — let's push for 2.5L?",
                          style: AppText.body(
                              size: 13,
                              color: AppColors.ink2,
                              height: 1.45),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
