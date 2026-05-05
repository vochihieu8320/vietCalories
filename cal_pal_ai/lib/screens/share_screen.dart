import 'package:flutter/material.dart';
import '../branding.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/primitives.dart';
import '../widgets/ring.dart';

enum ShareKind { streak, day, meal }

class ShareScreen extends StatelessWidget {
  final ShareKind kind;
  final VoidCallback onClose;

  const ShareScreen({super.key, required this.kind, required this.onClose});

  @override
  Widget build(BuildContext context) {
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
                  onTap: onClose,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.line),
                    ),
                    child: const Icon(Icons.close, size: 18),
                  ),
                ),
                const SizedBox(width: 10),
                Text('Share',
                    style: AppText.display(
                        size: 22, weight: FontWeight.w600, letterSpacing: -0.4)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              children: [
                Center(child: _card()),
                const SizedBox(height: 24),
                Text('SHARE TO', style: AppText.caption(letterSpacing: 0.8)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _shareIcon('📷', 'Stories'),
                    _shareIcon('📸', 'Instagram'),
                    _shareIcon('💬', 'Messages'),
                    _shareIcon('🔗', 'Copy link'),
                    _shareIcon('•••', 'More'),
                  ],
                ),
                const SizedBox(height: 24),
                AppButton(
                  variant: ButtonVariant.green,
                  size: ButtonSize.lg,
                  fullWidth: true,
                  onPressed: () {},
                  child: const Text('Save to Photos'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _shareIcon(String emoji, String label) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          alignment: Alignment.center,
          child: Text(emoji, style: const TextStyle(fontSize: 26)),
        ),
        const SizedBox(height: 6),
        Text(label, style: AppText.body(size: 11, color: AppColors.ink3)),
      ],
    );
  }

  Widget _card() {
    return switch (kind) {
      ShareKind.streak => _streakCard(),
      ShareKind.day => _dayCard(),
      ShareKind.meal => _mealCard(),
    };
  }

  Widget _streakCard() {
    return Container(
      width: 320,
      height: 540,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.bg, Color(0xFFFFEFE0), Color(0xFFFDE5C9)],
          stops: [0, 0.55, 1],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _logo(),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('🔥', style: TextStyle(fontSize: 88)),
                const SizedBox(height: 4),
                ShaderMask(
                  shaderCallback: (rect) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.fire, Color(0xFFD9470D)],
                  ).createShader(rect),
                  child: Text('30',
                      style: AppText.display(
                          size: 112,
                          weight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: -4,
                          height: 1)),
                ),
                const SizedBox(height: 4),
                Text('DAY STREAK',
                    style: AppText.display(
                        size: 20,
                        weight: FontWeight.w700,
                        letterSpacing: -0.3)),
                const SizedBox(height: 22),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 260),
                  child: Text(
                    '"30 days locked in. $appName\'s practically family at this point."',
                    textAlign: TextAlign.center,
                    style: AppText.body(
                        size: 14,
                        color: AppColors.ink2,
                        height: 1.45,
                        weight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
          _footer(),
        ],
      ),
    );
  }

  Widget _dayCard() {
    return Container(
      width: 320,
      height: 540,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.bg, AppColors.greenSoft, Color(0xFFD7EBD8)],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _logo(),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('TODAY', style: AppText.caption(letterSpacing: 1)),
                const SizedBox(height: 6),
                Ring(
                  size: 180,
                  stroke: 14,
                  value: 1240,
                  max: 2000,
                  color: AppColors.green,
                  track: AppColors.bgSoft,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('1,240',
                          style: AppText.display(
                              size: 38,
                              weight: FontWeight.w700,
                              letterSpacing: -1,
                              color: AppColors.greenDeep)),
                      Text('OF 2,000 KCAL',
                          style: AppText.caption(
                              size: 10, letterSpacing: 0.6)),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    MacroPill(color: AppColors.protein, value: 62, label: 'P'),
                    SizedBox(width: 6),
                    MacroPill(color: AppColors.carbs, value: 140, label: 'C'),
                    SizedBox(width: 6),
                    MacroPill(color: AppColors.fat, value: 38, label: 'F'),
                  ],
                ),
              ],
            ),
          ),
          _footer(),
        ],
      ),
    );
  }

  Widget _mealCard() {
    return Container(
      width: 320,
      height: 540,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE4D4), Color(0xFFFDEFD9)],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _logo(),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 180,
                  height: 180,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [Color(0xFFF5EFE2), Color(0xFFE8DFC8)],
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Text('🍣', style: TextStyle(fontSize: 80)),
                ),
                const SizedBox(height: 24),
                Text('Grilled Salmon Bowl',
                    style: AppText.display(
                        size: 22,
                        weight: FontWeight.w700,
                        letterSpacing: -0.4)),
                const SizedBox(height: 6),
                Text('563 kcal',
                    style: AppText.body(
                        size: 16,
                        weight: FontWeight.w500,
                        color: AppColors.ink2)),
              ],
            ),
          ),
          _footer(),
        ],
      ),
    );
  }

  Widget _logo() {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppColors.green,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: const Text('🥗', style: TextStyle(fontSize: 16)),
        ),
        const SizedBox(width: 8),
        Text(appName,
            style: AppText.display(
                size: 16, weight: FontWeight.w700, letterSpacing: -0.3)),
      ],
    );
  }

  Widget _footer() {
    return Row(
      children: [
        _logo(),
        const Spacer(),
        Text('Get the app',
            style: AppText.body(
                size: 11,
                weight: FontWeight.w600,
                color: AppColors.ink3,
                letterSpacing: 0.3)),
      ],
    );
  }
}
