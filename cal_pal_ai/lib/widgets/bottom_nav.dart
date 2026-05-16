import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

enum NavTab { home, diary, add, coach, profile }

class BottomNav extends StatelessWidget {
  final NavTab active;
  final ValueChanged<NavTab> onChange;

  const BottomNav({super.key, required this.active, required this.onChange});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFFAF6EF),
          border: Border(top: BorderSide(color: AppColors.lineSoft)),
        ),
        // SafeArea handles the device's gesture-nav inset so labels never sit
        // under the home indicator, no matter the phone.
        child: SafeArea(
          top: false,
          bottom: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _navButton(NavTab.home, Icons.home_outlined, 'nav.home'.tr()),
                _navButton(NavTab.diary, Icons.menu_book_outlined, 'nav.diary'.tr()),
                _centerButton(),
                _navButton(NavTab.coach, Icons.chat_bubble_outline, 'nav.coach'.tr()),
                _navButton(NavTab.profile, Icons.person_outline, 'nav.profile'.tr()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navButton(NavTab tab, IconData icon, String label) {
    final on = active == tab;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChange(tab),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: on ? AppColors.ink : AppColors.ink3),
              const SizedBox(height: 4),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                  style: AppText.body(
                      size: 11.5,
                      weight: FontWeight.w700,
                      color: on ? AppColors.ink : AppColors.ink3,
                      letterSpacing: 0.2)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _centerButton() {
    return GestureDetector(
      onTap: () => onChange(NavTab.add),
      child: Transform.translate(
        offset: const Offset(0, -24),
        child: Container(
          width: 54,
          height: 54,
          decoration: const BoxDecoration(
            color: AppColors.green,
            shape: BoxShape.circle,
            boxShadow: AppShadows.pop,
          ),
          child: const Icon(Icons.add, color: Colors.white, size: 26),
        ),
      ),
    );
  }
}
