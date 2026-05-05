import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Mood the mascot expresses. Drives the inner emoji + the small accent tag
/// pinned to the upper-right of the tile. The tile shape itself never changes.
enum MascotMood { happy, sleepy, sweaty, excited, curious }

class _MoodLook {
  final String emoji;
  final String accentEmoji;
  final Color accentColor;
  const _MoodLook({
    required this.emoji,
    required this.accentEmoji,
    required this.accentColor,
  });
}

const Map<MascotMood, _MoodLook> _moodLooks = {
  MascotMood.happy: _MoodLook(
    emoji: '🥑',
    accentEmoji: '✨',
    accentColor: AppColors.fire,
  ),
  MascotMood.sleepy: _MoodLook(
    emoji: '😴',
    accentEmoji: '🌙',
    accentColor: AppColors.water,
  ),
  MascotMood.sweaty: _MoodLook(
    emoji: '🥑',
    accentEmoji: '💧',
    accentColor: AppColors.water,
  ),
  MascotMood.excited: _MoodLook(
    emoji: '🥑',
    accentEmoji: '🎉',
    accentColor: AppColors.fire,
  ),
  MascotMood.curious: _MoodLook(
    emoji: '🥑',
    accentEmoji: '❓',
    accentColor: AppColors.greenDeep,
  ),
};

/// A reusable avocado-mascot tile that matches the brand hero on the splash
/// + sign-in (rounded green tile, tilted -6°, soft shadow, optional sparkle
/// accent). Reacts to a [MascotMood] by swapping the inner emoji and the
/// accent tag. When [animate] is true, the tile gently bobs and blinks.
class Mascot extends StatefulWidget {
  final MascotMood mood;
  final double size;
  final bool showSparkle;
  final bool animate;

  const Mascot({
    super.key,
    this.mood = MascotMood.happy,
    this.size = 120,
    this.showSparkle = true,
    this.animate = true,
  });

  @override
  State<Mascot> createState() => _MascotState();
}

class _MascotState extends State<Mascot>
    with TickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
  );

  Timer? _blinkTimer;
  final math.Random _rng = math.Random();

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _bob.repeat();
      _scheduleNextBlink();
    }
  }

  @override
  void didUpdateWidget(covariant Mascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate != oldWidget.animate) {
      if (widget.animate) {
        _bob.repeat();
        _scheduleNextBlink();
      } else {
        _bob.stop();
        _blinkTimer?.cancel();
        _blinkTimer = null;
        _blink.value = 0;
      }
    }
  }

  void _scheduleNextBlink() {
    _blinkTimer?.cancel();
    // Blink every 4–6 seconds with random jitter.
    final ms = 4000 + _rng.nextInt(2000);
    _blinkTimer = Timer(Duration(milliseconds: ms), () async {
      if (!mounted || !widget.animate) return;
      await _blink.forward(from: 0);
      if (!mounted) return;
      await _blink.reverse();
      if (!mounted) return;
      _scheduleNextBlink();
    });
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _bob.dispose();
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = _moodLooks[widget.mood] ?? _moodLooks[MascotMood.happy]!;
    final size = widget.size;
    // Accent square is ~25% of tile size, with a sensible floor/ceiling so it
    // still reads at small sizes (e.g. the 64px home greeting placement).
    final accentSize = (size * 0.25).clamp(22.0, 36.0);
    // The tile is tilted -6°; we leave a little headroom around it for the
    // accent and the bob translation so nothing clips at small sizes.
    final pad = accentSize / 2 + 6;

    return SizedBox(
      width: size + pad * 2,
      height: size + pad * 2,
      child: AnimatedBuilder(
        animation: Listenable.merge([_bob, _blink]),
        builder: (context, _) {
          final t = _bob.value; // 0..1
          // Sine-wave bob: ±3px vertical translate.
          final bobDy = widget.animate
              ? math.sin(t * 2 * math.pi) * 3
              : 0.0;
          // Brief vertical squash during a blink (scaleY -> 0.92).
          final scaleY = 1.0 - (_blink.value * 0.08);
          // Accent rotation oscillates ±6° at the same cadence as the bob.
          final accentRot = widget.animate
              ? math.sin(t * 2 * math.pi) * 6
              : 0.0;

          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Brand tile
              Transform.translate(
                offset: Offset(0, bobDy),
                child: Transform.rotate(
                  angle: -6 * math.pi / 180,
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.diagonal3Values(1, scaleY, 1),
                    child: Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        color: AppColors.green,
                        borderRadius:
                            BorderRadius.circular(AppRadius.xl),
                        boxShadow: AppShadows.pop,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        look.emoji,
                        style: TextStyle(fontSize: size * 0.55),
                      ),
                    ),
                  ),
                ),
              ),
              // Accent tag (top-right, slightly outside the tile)
              if (widget.showSparkle)
                Positioned(
                  top: pad - accentSize * 0.35,
                  right: pad - accentSize * 0.35,
                  child: Transform.translate(
                    offset: Offset(0, bobDy * 0.6),
                    child: Transform.rotate(
                      angle: (12 + accentRot) * math.pi / 180,
                      child: Container(
                        width: accentSize,
                        height: accentSize,
                        decoration: BoxDecoration(
                          color: look.accentColor,
                          borderRadius:
                              BorderRadius.circular(accentSize * 0.32),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 10,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          look.accentEmoji,
                          style: TextStyle(fontSize: accentSize * 0.55),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
