import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class Ring extends StatelessWidget {
  final double size;
  final double stroke;
  final double value;
  final double max;
  final Color color;
  final Color track;
  final Widget? child;
  final bool rounded;

  const Ring({
    super.key,
    this.size = 160,
    this.stroke = 14,
    this.value = 0,
    this.max = 100,
    this.color = AppColors.green,
    this.track = AppColors.line,
    this.child,
    this.rounded = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              progress: (value / max).clamp(0.0, 1.0),
              stroke: stroke,
              color: color,
              track: track,
              rounded: rounded,
            ),
          ),
          if (child != null) child!,
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final double stroke;
  final Color color;
  final Color track;
  final bool rounded;

  _RingPainter({
    required this.progress,
    required this.stroke,
    required this.color,
    required this.track,
    required this.rounded,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, trackPaint);

    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = rounded ? StrokeCap.round : StrokeCap.butt;

    final sweep = 2 * math.pi * progress;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.track != track ||
      old.stroke != stroke;
}

class TriRing extends StatelessWidget {
  final double size;
  final double protein;
  final double carbs;
  final double fat;
  final double targetProtein;
  final double targetCarbs;
  final double targetFat;
  final Widget? center;

  const TriRing({
    super.key,
    this.size = 180,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.targetProtein,
    required this.targetCarbs,
    required this.targetFat,
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    const stroke = 12.0;
    const gap = 4.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Ring(
            size: size,
            stroke: stroke,
            value: protein,
            max: targetProtein,
            color: AppColors.protein,
            track: AppColors.proteinSoft,
          ),
          Ring(
            size: size - 2 * (stroke + gap),
            stroke: stroke,
            value: carbs,
            max: targetCarbs,
            color: AppColors.carbs,
            track: AppColors.carbsSoft,
          ),
          Ring(
            size: size - 4 * (stroke + gap),
            stroke: stroke,
            value: fat,
            max: targetFat,
            color: AppColors.fat,
            track: AppColors.fatSoft,
          ),
          if (center != null) center!,
        ],
      ),
    );
  }
}
