import 'package:flutter/material.dart';
import '../models/meal_record.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

class MealActionsSheet extends StatelessWidget {
  final MealRecord meal;
  final VoidCallback onLogAgain;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const MealActionsSheet({
    super.key,
    required this.meal,
    required this.onLogAgain,
    required this.onEdit,
    required this.onDelete,
  });

  static Future<void> show(
    BuildContext context, {
    required MealRecord meal,
    required VoidCallback onLogAgain,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => MealActionsSheet(
        meal: meal,
        onLogAgain: onLogAgain,
        onEdit: onEdit,
        onDelete: onDelete,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(0, 12, 0, 12 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            alignment: Alignment.center,
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.line,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          // Dish name header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              meal.dishName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(size: 15, weight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 4),
          // Log again action
          ListTile(
            leading: const Icon(Icons.eco_outlined, color: AppColors.greenDeep),
            title: Text(
              'Log again now',
              style: AppText.body(
                size: 15,
                weight: FontWeight.w600,
                color: AppColors.greenDeep,
              ),
            ),
            subtitle: Text(
              'Same meal, current time',
              style: AppText.body(
                size: 12,
                weight: FontWeight.w500,
                color: AppColors.ink3,
              ),
            ),
            onTap: () {
              Navigator.of(context).pop();
              onLogAgain();
            },
          ),
          // Edit action
          ListTile(
            leading: const Icon(Icons.edit_outlined, color: AppColors.ink2),
            title: Text('Edit', style: AppText.body(size: 15, weight: FontWeight.w600)),
            onTap: () {
              Navigator.of(context).pop();
              onEdit();
            },
          ),
          // Delete action
          ListTile(
            leading: const Icon(Icons.delete_outline, color: AppColors.danger),
            title: Text(
              'Delete',
              style: AppText.body(size: 15, weight: FontWeight.w600, color: AppColors.danger),
            ),
            onTap: () {
              Navigator.of(context).pop();
              onDelete();
            },
          ),
          // Cancel button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                backgroundColor: AppColors.bgSoft,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text('Cancel', style: AppText.body(size: 15, weight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
