import 'body.dart';

/// The state of every body at one instant (architecture.md section 6).
///
/// [bodies] and [states] are parallel: `states[i]` belongs to `bodies[i]`.
/// [jd] is the instant they describe and moves forward as a propagator runs.
final class SystemState {
  SystemState({
    required this.jd,
    required List<Body> bodies,
    required List<BodyState> states,
  })  : assert(
          bodies.length == states.length,
          'bodies (${bodies.length}) and states (${states.length}) must align',
        ),
        bodies = List<Body>.unmodifiable(bodies),
        states = List<BodyState>.unmodifiable(states);

  /// Julian date of this state.
  double jd;

  /// The bodies, in a fixed order. Unmodifiable: adding or removing a body
  /// means building a new [SystemState].
  final List<Body> bodies;

  /// One state per body, in the same order as [bodies]. The list is fixed but
  /// the [BodyState] objects it holds are mutable, which is how a propagator
  /// advances the system.
  final List<BodyState> states;

  /// Index of the body with [id], or -1 when there is none.
  int indexOfBody(String id) => bodies.indexWhere((body) => body.id == id);

  /// State of the body with [id].
  ///
  /// Throws if no body carries that id, rather than returning null, because
  /// asking for a body that is not in the system is a programming error.
  BodyState stateOf(String id) {
    final index = indexOfBody(id);
    if (index < 0) {
      throw ArgumentError.value(id, 'id', 'no body with that id in the system');
    }
    return states[index];
  }

  /// A deep copy: the same bodies and a fresh [BodyState] per body, so the
  /// copy can be advanced without disturbing this one.
  SystemState copy() => SystemState(
        jd: jd,
        bodies: bodies,
        states: states.map((state) => state.copy()).toList(),
      );

  @override
  String toString() =>
      'SystemState(jd: $jd, bodies: ${bodies.map((b) => b.id).join(', ')})';
}
