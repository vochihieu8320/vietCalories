import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/coach_fab_position.dart';
import '../theme/app_colors.dart';
import 'coach_chat_sheet.dart';

/// Floating "Ask anywhere" mascot button. Pinned bottom-right by default,
/// but the user can drag it anywhere on screen and it will snap to the
/// nearest edge on release. Position lives in [coachFabPositionProvider]
/// so it survives navigation between nav-bearing screens.
class CoachFab extends ConsumerStatefulWidget {
  const CoachFab({super.key});

  @override
  ConsumerState<CoachFab> createState() => _CoachFabState();
}

class _CoachFabState extends ConsumerState<CoachFab>
    with TickerProviderStateMixin {
  // Treat motion under this many logical pixels as a tap, not a drag — keeps
  // a quick stab on the avocado from accidentally shoving it to a new edge.
  static const double _dragThreshold = 12;
  static const double _fabSize = 56;
  static const double _hitSize = 72;

  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  // Drag state. We only flip [_dragging] true after the user crosses
  // [_dragThreshold] so a normal tap is preserved.
  Offset? _dragGlobalStart;
  Offset _dragCurrent = Offset.zero;
  bool _dragging = false;

  @override
  void dispose() {
    _bob.dispose();
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CoachChatSheet(),
    );
  }

  void _onPanStart(DragStartDetails d) {
    _dragGlobalStart = d.globalPosition;
    _dragCurrent = d.globalPosition;
    _dragging = false;
  }

  void _onPanUpdate(DragUpdateDetails d) {
    final start = _dragGlobalStart;
    if (start == null) return;
    final next = d.globalPosition;
    if (!_dragging && (next - start).distance >= _dragThreshold) {
      setState(() => _dragging = true);
    }
    if (_dragging) {
      setState(() => _dragCurrent = next);
    }
  }

  void _onPanEnd(DragEndDetails _) {
    if (!_dragging) {
      _dragGlobalStart = null;
      return;
    }
    final mq = MediaQuery.of(context);
    final size = mq.size;
    // Where the FAB center currently sits in global coordinates.
    final center = _dragCurrent;
    final dLeft = center.dx;
    final dRight = size.width - center.dx;
    final dTop = center.dy;
    final dBottom = size.height - center.dy;
    final minDist = [dLeft, dRight, dTop, dBottom].reduce(math.min);

    final CoachFabEdge edge;
    final double offset;
    if (minDist == dLeft) {
      edge = CoachFabEdge.left;
      offset = _clampVertical(center.dy - _fabSize / 2, mq);
    } else if (minDist == dRight) {
      edge = CoachFabEdge.right;
      offset = _clampVertical(center.dy - _fabSize / 2, mq);
    } else if (minDist == dTop) {
      edge = CoachFabEdge.top;
      offset = _clampHorizontal(center.dx - _fabSize / 2, size.width);
    } else {
      edge = CoachFabEdge.bottom;
      offset = _clampHorizontal(center.dx - _fabSize / 2, size.width);
    }

    ref
        .read(coachFabPositionProvider.notifier)
        .set(CoachFabPosition(edge: edge, offset: offset));

    setState(() {
      _dragging = false;
      _dragGlobalStart = null;
    });
  }

  double _clampVertical(double v, MediaQueryData mq) {
    final minY = mq.padding.top + 60;
    final maxY = mq.size.height - mq.padding.bottom - 120;
    return v.clamp(minY, math.max(minY, maxY));
  }

  double _clampHorizontal(double v, double screenWidth) {
    return v.clamp(12.0, math.max(12.0, screenWidth - 72));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_bob, _pulse]),
      builder: (_, _) {
        // Suspend the bob while dragging so the FAB tracks the finger
        // exactly — bobbing under the fingertip feels jittery.
        final dy = _dragging ? 0.0 : math.sin(_bob.value * 2 * math.pi) * 3;
        final pulse = _pulse.value;
        final scale = _dragging ? 1.05 : 1.0;
        // Live drag offset: how far the finger has moved since pan start.
        // Without this, the FAB stays anchored to its `Positioned` slot and
        // only jumps on release — which feels stuck/laggy.
        final dragOffset = (_dragging && _dragGlobalStart != null)
            ? _dragCurrent - _dragGlobalStart!
            : Offset.zero;
        final shadow = _dragging
            ? const [
                BoxShadow(
                  color: Color(0x55000000),
                  blurRadius: 28,
                  offset: Offset(0, 14),
                ),
              ]
            : const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ];
        return Transform.translate(
          offset: dragOffset + Offset(0, dy),
          child: Transform.scale(
            scale: scale,
            child: GestureDetector(
              onTap: _open,
              onPanStart: _onPanStart,
              onPanUpdate: _onPanUpdate,
              onPanEnd: _onPanEnd,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: _hitSize,
                height: _hitSize,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    // Pulse ring
                    Container(
                      width: 56 + 18 * pulse,
                      height: 56 + 18 * pulse,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.green
                            .withValues(alpha: (1.0 - pulse) * 0.18),
                      ),
                    ),
                    // The button itself
                    Container(
                      width: _fabSize,
                      height: _fabSize,
                      decoration: BoxDecoration(
                        color: AppColors.green,
                        shape: BoxShape.circle,
                        boxShadow: shadow,
                      ),
                      alignment: Alignment.center,
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          const Text('🥑', style: TextStyle(fontSize: 28)),
                          // Tiny sparkle to telegraph "AI / magic".
                          Positioned(
                            top: -2,
                            right: -2,
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: AppColors.fire,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: AppColors.bg, width: 2),
                              ),
                              alignment: Alignment.center,
                              child: const Text('✨',
                                  style: TextStyle(fontSize: 11)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

