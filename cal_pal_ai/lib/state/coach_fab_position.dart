import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Edge of the screen the floating coach FAB is pinned to after the user
/// drops it. We always snap to whichever edge was nearest on release so the
/// button stays out of the way of content but remains within thumb reach.
enum CoachFabEdge { left, right, top, bottom }

/// Position of the floating coach FAB. The semantics of [offset] depend on
/// which [edge] the button is snapped to:
///   - `left`/`right`: vertical distance from the top of the screen.
///   - `top`/`bottom`:  horizontal distance from the left of the screen.
///
/// An [offset] of `-1` is a sentinel meaning "no user drag yet" — the host
/// widget should fall back to the original visual default
/// (`right: 16, bottom: 96`) because we can't compute a sensible top-relative
/// offset until we have a `MediaQuery` in scope.
class CoachFabPosition {
  final CoachFabEdge edge;
  final double offset;

  const CoachFabPosition({required this.edge, required this.offset});

  /// Sentinel initial value — defers to the legacy default in the widget
  /// tree until the user drags the FAB for the first time.
  static const CoachFabPosition initial =
      CoachFabPosition(edge: CoachFabEdge.right, offset: -1);
}

/// Notifier holding the FAB position. Riverpod 3 dropped `StateProvider`,
/// so we expose a tiny [Notifier] with a single `set` method. Lives for the
/// app session only — no disk persistence on purpose; this is a quick
/// affordance, not a saved preference.
class CoachFabPositionNotifier extends Notifier<CoachFabPosition> {
  @override
  CoachFabPosition build() => CoachFabPosition.initial;

  void set(CoachFabPosition value) => state = value;
}

final coachFabPositionProvider =
    NotifierProvider<CoachFabPositionNotifier, CoachFabPosition>(
        CoachFabPositionNotifier.new);
