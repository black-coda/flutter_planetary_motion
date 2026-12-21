import 'vec3d.dart';

/// A gravitating body: fixed parameters, paired positionally with a
/// [BodyState] inside a [SystemState] (architecture.md section 6).
final class Body {
  const Body({
    required this.id,
    required this.name,
    required this.mu,
    this.radiusKm = 0,
    this.color = 0xFFFFFFFF,
  });

  /// Stable identifier used by the UI and by [SystemState.stateOf].
  final String id;

  final String name;

  /// Gravitational parameter `mu = G*M` in AU^3/day^2.
  final double mu;

  /// Mean radius in kilometres. Used only to size the body when drawing it;
  /// it never enters the physics.
  final double radiusKm;

  /// Opaque 32-bit ARGB colour, kept as an `int` so `sim/` needs no Flutter
  /// types. `render/` converts it.
  final int color;
}

/// Position and velocity of one body at a single instant.
/// This is analogous to Orbital state vectors [https://en.wikipedia.org/wiki/Orbital_state_vectors]
///
/// The fields are mutable because `Propagator.advance` updates a
/// [SystemState] in place. The [Vec3d] values themselves are immutable:
/// advancing replaces them rather than editing them.
final class BodyState {
  BodyState(this.position, this.velocity);

  /// Position in AU, relative to the frame the owning [SystemState] uses.
  Vec3d position;

  /// Velocity in AU/day.
  Vec3d velocity;

  /// An independent copy. Used by compare mode (section 9.6) and when handing
  /// state to an isolate.
  BodyState copy() => BodyState(position, velocity);

  BodyState copyState(BodyState? newState) =>
      BodyState(newState?.position ?? position, newState?.velocity ?? velocity);

  @override
  String toString() => 'BodyState(position: $position, velocity: $velocity)';
}
