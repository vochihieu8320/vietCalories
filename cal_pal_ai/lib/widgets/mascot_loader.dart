import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'mascot.dart';

/// A unified, branded loading placeholder used in `.when(loading: ...)` and
/// similar AsyncValue spots across the app. Shows the curious avocado
/// mascot above a thin 3-dot pulsing indicator and an optional [label].
///
/// The dots are the *primary* motion cue (cycling opacity 0.3 → 1 → 0.3 over
/// ~1.2s with a 200ms phase offset between dots). The mascot's existing
/// gentle bob is intentional brand flavor underneath; we don't add any
/// further mascot-level animation here so the two motions don't fight.
class MascotLoader extends StatelessWidget {
  final String? label;
  final double size;
  final bool compact;

  const MascotLoader({
    super.key,
    this.label,
    this.size = 80,
    this.compact = false,
  });

  /// Convenience for `Center(child: MascotLoader(label: ...))` — handy for
  /// `loading: () => MascotLoader.center(label: '…')` callsites.
  static Widget center({String? label}) =>
      Center(child: MascotLoader(label: label));

  @override
  Widget build(BuildContext context) {
    final mascotSize = compact ? 56.0 : size;
    final showLabel = !compact && label != null && label!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Mascot(
            mood: MascotMood.curious,
            size: mascotSize,
            animate: true,
          ),
          const SizedBox(height: 8),
          const _DotsRow(),
          if (showLabel) ...[
            const SizedBox(height: 10),
            Text(
              label!,
              textAlign: TextAlign.center,
              style: AppText.body(size: 13, color: AppColors.ink3),
            ),
          ],
        ],
      ),
    );
  }
}

/// Three small green dots cycling opacity 0.3 → 1 → 0.3 with a 200ms phase
/// offset between dots. One controller drives all three to keep things
/// cheap and perfectly in sync.
class _DotsRow extends StatefulWidget {
  const _DotsRow();

  @override
  State<_DotsRow> createState() => _DotsRowState();
}

class _DotsRowState extends State<_DotsRow>
    with SingleTickerProviderStateMixin {
  static const _loop = Duration(milliseconds: 1200);
  static const _phaseStepMs = 200;

  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: _loop,
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  // Dot opacity at controller value [t] (0..1) for a given [phase] offset
  // (0..1). Triangle wave clamped to [0.3, 1.0] so each dot fades up and
  // back down once per loop.
  double _opacityFor(double t, double phase) {
    final p = (t + phase) % 1.0;
    final tri = p < 0.5 ? p * 2.0 : (1.0 - p) * 2.0; // 0..1..0
    return 0.3 + tri * 0.7; // 0.3..1.0..0.3
  }

  @override
  Widget build(BuildContext context) {
    const dotSize = 6.0;
    const gap = 6.0;
    final phaseStep = _phaseStepMs / _loop.inMilliseconds; // ~0.1667

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = _ctrl.value;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final o = _opacityFor(t, i * phaseStep);
            return Padding(
              padding: EdgeInsets.only(right: i == 2 ? 0 : gap),
              child: Opacity(
                opacity: o,
                child: Container(
                  width: dotSize,
                  height: dotSize,
                  decoration: const BoxDecoration(
                    color: AppColors.green,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
