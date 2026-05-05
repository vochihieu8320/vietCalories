import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

// ── Card ──
class AppCard extends StatelessWidget {
  final Widget child;
  final bool padded;
  final bool tint;
  final EdgeInsets? padding;
  final VoidCallback? onTap;
  final List<BoxShadow> shadows;

  const AppCard({
    super.key,
    required this.child,
    this.padded = true,
    this.tint = false,
    this.padding,
    this.onTap,
    this.shadows = AppShadows.sm,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padded ? (padding ?? const EdgeInsets.all(18)) : EdgeInsets.zero,
      decoration: BoxDecoration(
        color: tint ? AppColors.cardTint : AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.line),
        boxShadow: shadows,
      ),
      child: child,
    );
    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: box);
    }
    return box;
  }
}

// ── MacroBar ──
class MacroBar extends StatelessWidget {
  final String label;
  final double value;
  final double max;
  final String unit;
  final Color color;
  final bool small;

  const MacroBar({
    super.key,
    required this.label,
    required this.value,
    required this.max,
    this.unit = 'g',
    this.color = AppColors.green,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (value / max).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(label,
                  style: AppText.body(size: 13, weight: FontWeight.w600)),
              RichText(
                text: TextSpan(
                  style: AppText.num(size: 12, weight: FontWeight.w600, color: AppColors.ink3),
                  children: [
                    TextSpan(
                        text: '${value.toInt()}',
                        style: AppText.num(size: 12, weight: FontWeight.w600, color: color)),
                    TextSpan(text: ' / ${max.toInt()}$unit'),
                  ],
                ),
              ),
            ],
          ),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(100),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: small ? 6 : 8,
            backgroundColor: AppColors.bgSoft,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}

// ── Button ──
enum ButtonVariant { primary, green, ghost, outline, soft }

enum ButtonSize { sm, md, lg }

class AppButton extends StatelessWidget {
  final Widget child;
  final ButtonVariant variant;
  final ButtonSize size;
  final VoidCallback? onPressed;
  final bool fullWidth;

  const AppButton({
    super.key,
    required this.child,
    this.variant = ButtonVariant.primary,
    this.size = ButtonSize.md,
    this.onPressed,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final pad = switch (size) {
      ButtonSize.sm => const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ButtonSize.md => const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
      ButtonSize.lg => const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
    };
    final fontSize = switch (size) {
      ButtonSize.sm => 13.0,
      ButtonSize.md => 15.0,
      ButtonSize.lg => 17.0,
    };
    final (bg, fg, shadow, border) = switch (variant) {
      ButtonVariant.primary => (AppColors.ink, AppColors.bg, AppShadows.sm, null),
      ButtonVariant.green => (AppColors.green, Colors.white, AppShadows.pop, null),
      ButtonVariant.ghost => (Colors.transparent, AppColors.ink, <BoxShadow>[], null),
      ButtonVariant.outline => (
          AppColors.card,
          AppColors.ink,
          <BoxShadow>[],
          Border.all(color: AppColors.lineStrong, width: 1.5),
        ),
      ButtonVariant.soft => (AppColors.greenSoft, AppColors.greenDeep, <BoxShadow>[], null),
    };
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: fullWidth ? double.infinity : null,
        padding: pad,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          boxShadow: shadow,
          border: border,
        ),
        child: DefaultTextStyle(
          style: AppText.body(size: fontSize, weight: FontWeight.w600, color: fg, letterSpacing: -0.1),
          textAlign: TextAlign.center,
          child: IconTheme(
            data: IconThemeData(color: fg, size: fontSize + 5),
            child: Row(
              mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [child],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Chip ──
class AppChip extends StatelessWidget {
  final Widget child;
  final bool active;
  final VoidCallback? onTap;
  final Widget? icon;

  const AppChip({super.key, required this.child, this.active = false, this.onTap, this.icon});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.ink : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: active ? AppColors.ink : AppColors.lineStrong,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[icon!, const SizedBox(width: 6)],
            DefaultTextStyle(
              style: AppText.body(
                size: 13,
                weight: FontWeight.w600,
                color: active ? AppColors.bg : AppColors.ink2,
              ),
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Tag ──
enum TagColor { green, protein, carbs, fat, water, fire, neutral }

class AppTag extends StatelessWidget {
  final String text;
  final TagColor color;

  const AppTag({super.key, required this.text, this.color = TagColor.green});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (color) {
      TagColor.green => (AppColors.greenSoft, AppColors.greenDeep),
      TagColor.protein => (AppColors.proteinSoft, AppColors.protein),
      TagColor.carbs => (AppColors.carbsSoft, AppColors.carbs),
      TagColor.fat => (AppColors.fatSoft, AppColors.fat),
      TagColor.water => (AppColors.waterSoft, AppColors.water),
      TagColor.fire => (const Color(0xFFFFEFE0), AppColors.fire),
      TagColor.neutral => (AppColors.bgSoft, AppColors.ink2),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(100)),
      child: Text(text,
          style: AppText.body(size: 11, weight: FontWeight.w700, color: fg, letterSpacing: 0.2)),
    );
  }
}

// ── Caption ──
class AppCaption extends StatelessWidget {
  final String text;
  final Color? color;
  const AppCaption(this.text, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: AppText.caption(color: color ?? AppColors.ink3),
    );
  }
}

// ── FoodTile (emoji) ──
class FoodTile extends StatelessWidget {
  final String emoji;
  final Color color;
  final double size;
  final double rounded;

  const FoodTile({
    super.key,
    required this.emoji,
    this.color = AppColors.greenSoft,
    this.size = 48,
    this.rounded = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(rounded),
      ),
      alignment: Alignment.center,
      child: Text(emoji, style: TextStyle(fontSize: size * 0.55)),
    );
  }
}

// ── Avatar ──
class AppAvatar extends StatelessWidget {
  final String name;
  final double size;
  final Color color;

  const AppAvatar({super.key, required this.name, this.size = 40, this.color = AppColors.green});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        name,
        style: AppText.num(
            size: size * 0.38, weight: FontWeight.w700, color: Colors.white, letterSpacing: 0),
      ),
    );
  }
}

// ── Segmented ──
class SegmentedOption {
  final String value;
  final String label;
  const SegmentedOption({required this.value, required this.label});
}

class AppSegmented extends StatelessWidget {
  final List<SegmentedOption> options;
  final String value;
  final ValueChanged<String> onChange;

  const AppSegmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.bgSoft,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: options.map((opt) {
          final selected = value == opt.value;
          return GestureDetector(
            onTap: () => onChange(opt.value),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? AppColors.card : Colors.transparent,
                borderRadius: BorderRadius.circular(100),
                boxShadow: selected ? AppShadows.xs : null,
              ),
              child: Text(
                opt.label,
                style: AppText.body(
                  size: 13,
                  weight: FontWeight.w600,
                  color: selected ? AppColors.ink : AppColors.ink3,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Switch ──
class AppSwitch extends StatelessWidget {
  final bool on;
  final ValueChanged<bool> onChange;

  const AppSwitch({super.key, required this.on, required this.onChange});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChange(!on),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 48,
        height: 28,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: on ? AppColors.green : AppColors.lineStrong,
          borderRadius: BorderRadius.circular(100),
        ),
        child: Align(
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Color(0x33000000), offset: Offset(0, 1), blurRadius: 3)],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Sparkline ──
class Sparkline extends StatelessWidget {
  final List<double> data;
  final double width;
  final double height;
  final Color color;

  const Sparkline({
    super.key,
    required this.data,
    this.width = 80,
    this.height = 28,
    this.color = AppColors.green,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, height),
      painter: _SparklinePainter(data: data, color: color),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> data;
  final Color color;
  _SparklinePainter({required this.data, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    final maxV = data.reduce((a, b) => a > b ? a : b);
    final minV = data.reduce((a, b) => a < b ? a : b);
    final range = (maxV - minV).abs() < 0.001 ? 1.0 : (maxV - minV);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    for (var i = 0; i < data.length; i++) {
      final x = (i / (data.length - 1)) * size.width;
      final y = size.height - ((data[i] - minV) / range) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter old) =>
      old.data != data || old.color != color;
}

// ── MacroPill (small inline label like P 30g) ──
class MacroPill extends StatelessWidget {
  final Color color;
  final dynamic value;
  final String label;

  const MacroPill({super.key, required this.color, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: AppText.body(size: 11, weight: FontWeight.w700, color: color)),
          const SizedBox(width: 4),
          Text('${value}g',
              style: AppText.num(size: 11, weight: FontWeight.w700, color: AppColors.ink, letterSpacing: 0)),
        ],
      ),
    );
  }
}
