import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/water_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'primitives.dart';

/// Bottom sheet that lets the user log a drink. Shows an animated glass that
/// fills up to match the chosen amount, plus a wiggling baby face emoji that
/// drinks while saving.
class WaterLogSheet extends ConsumerStatefulWidget {
  final int dailyGoalMl;
  const WaterLogSheet({super.key, this.dailyGoalMl = 2500});

  @override
  ConsumerState<WaterLogSheet> createState() => _WaterLogSheetState();

  static Future<void> show(BuildContext context, {int dailyGoalMl = 2500}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WaterLogSheet(dailyGoalMl: dailyGoalMl),
    );
  }
}

class _WaterLogSheetState extends ConsumerState<WaterLogSheet>
    with TickerProviderStateMixin {
  static const _amounts = [150, 250, 500, 750];
  int _selected = 250;
  bool _saving = false;
  late AnimationController _bobCtrl;
  late AnimationController _drinkCtrl;

  @override
  void initState() {
    super.initState();
    _bobCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _drinkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void dispose() {
    _bobCtrl.dispose();
    _drinkCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    _drinkCtrl.forward(from: 0);
    try {
      await ref.read(waterServiceProvider).logWater(_selected);
      ref.invalidate(todayWaterProvider);
      // Wait for the gulp animation to feel complete before closing.
      await _drinkCtrl.forward().orCancel.catchError((_) {});
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Save failed: $e'),
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final fillPct = (_selected / 1000).clamp(0.0, 1.0);
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        // Add the system nav-bar inset so the "Drink it!" button isn't covered
        // by the 3-button navigation on Android.
        padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.line,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Drink some water 💧',
              style: AppText.display(size: 20, weight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Hydration squad reporting in',
              style: AppText.body(size: 13, color: AppColors.ink3),
            ),
            const SizedBox(height: 18),
            // Animated glass + baby face
            SizedBox(
              height: 200,
              child: AnimatedBuilder(
                animation: Listenable.merge([_bobCtrl, _drinkCtrl]),
                builder: (_, __) {
                  // Bob makes the baby gently float up/down.
                  final bob = math.sin(_bobCtrl.value * math.pi * 2) * 5;
                  // Drink shrinks the water as the gulp plays.
                  final drinkProgress = _drinkCtrl.value;
                  final liveFill = (fillPct * (1.0 - drinkProgress * 0.85))
                      .clamp(0.0, 1.0);
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      _Glass(fillPct: liveFill),
                      Positioned(
                        top: 0 + bob,
                        child: _BabyFace(drinking: _saving),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            // Amount preset pills
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: _amounts.map((a) {
                final selected = a == _selected;
                return GestureDetector(
                  onTap: _saving ? null : () => setState(() => _selected = a),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.water : AppColors.card,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                          color:
                              selected ? AppColors.water : AppColors.line),
                    ),
                    child: Text(
                      _label(a),
                      style: AppText.body(
                          size: 14,
                          weight: FontWeight.w700,
                          color:
                              selected ? Colors.white : AppColors.ink),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            AppButton(
              variant: ButtonVariant.green,
              size: ButtonSize.lg,
              fullWidth: true,
              onPressed: _saving ? null : _save,
              child: Text(
                _saving ? 'Glug glug…' : 'Drink it! (+${_label(_selected)})',
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _label(int ml) => ml >= 1000
      ? '${(ml / 1000).toStringAsFixed(ml % 1000 == 0 ? 0 : 1)} L'
      : '$ml ml';
}

/// A glass-shaped container with an animated water fill.
class _Glass extends StatelessWidget {
  final double fillPct;
  const _Glass({required this.fillPct});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 110,
      height: 160,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // Water fill (clipped to glass shape via ClipPath)
          ClipPath(
            clipper: _GlassClipper(),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Container(color: AppColors.waterSoft),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                    height: 160 * fillPct,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF6CC8E5), Color(0xFF3AA8C9)],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Glass outline
          CustomPaint(
            size: const Size(110, 160),
            painter: _GlassOutlinePainter(),
          ),
        ],
      ),
    );
  }
}

/// Clip path matching the glass silhouette (slightly tapered cup).
class _GlassClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final inset = w * 0.08; // taper
    final path = Path()
      ..moveTo(inset, 6)
      ..lineTo(w - inset, 6)
      ..lineTo(w - inset * 0.3, h - 6)
      ..quadraticBezierTo(w / 2, h, inset * 0.3, h - 6)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(_GlassClipper oldClipper) => false;
}

class _GlassOutlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final inset = w * 0.08;
    final paint = Paint()
      ..color = const Color(0xFF1B1A17)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(inset, 6)
      ..lineTo(w - inset, 6)
      ..lineTo(w - inset * 0.3, h - 6)
      ..quadraticBezierTo(w / 2, h, inset * 0.3, h - 6)
      ..close();
    canvas.drawPath(path, paint);
    // tiny rim
    canvas.drawLine(Offset(inset - 2, 6), Offset(w - inset + 2, 6),
        paint..strokeWidth = 5);
  }

  @override
  bool shouldRepaint(_GlassOutlinePainter oldDelegate) => false;
}

/// Round cute face with eyes that close while drinking.
class _BabyFace extends StatelessWidget {
  final bool drinking;
  const _BabyFace({required this.drinking});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: const Color(0xFFFFE3C7),
        borderRadius: BorderRadius.circular(32),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            offset: Offset(0, 4),
            blurRadius: 8,
          ),
        ],
      ),
      child: Stack(
        children: [
          // Eyes
          Positioned(
            top: 22,
            left: 14,
            child: _Eye(closed: drinking),
          ),
          Positioned(
            top: 22,
            right: 14,
            child: _Eye(closed: drinking),
          ),
          // Mouth — open and rounded when drinking, smile otherwise
          Positioned(
            bottom: 14,
            left: 0,
            right: 0,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: drinking ? 14 : 18,
                height: drinking ? 14 : 6,
                decoration: BoxDecoration(
                  color: const Color(0xFF8B3A2A),
                  borderRadius:
                      BorderRadius.circular(drinking ? 999 : 4),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Eye extends StatelessWidget {
  final bool closed;
  const _Eye({required this.closed});
  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: 9,
      height: closed ? 2 : 9,
      decoration: BoxDecoration(
        color: const Color(0xFF1B1A17),
        borderRadius: BorderRadius.circular(closed ? 1 : 999),
      ),
    );
  }
}
