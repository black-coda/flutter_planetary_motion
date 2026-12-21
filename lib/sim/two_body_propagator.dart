import 'body.dart';
import 'elements.dart';
import 'propagator.dart';
import 'system_state.dart';
import 'vec3d.dart';

/// Propagates two bodies on their Kepler orbit about the common barycentre
/// (architecture.md section 7).
///
/// [elements] describe the relative orbit `r = r2 - r1`, with gravitational
/// parameter `mu = mu1 + mu2`. The centre of mass stays at the origin, so
/// each body moves on the same ellipse scaled by the other body's share of
/// the mass (section 7.1):
///
/// ```
/// r1 = -(mu2 / mu) * r     r2 = (mu1 / mu) * r
/// ```
///
/// The velocities split the same way. Both bodies move; this is visible when
/// the masses are similar.
///
/// Advancing evaluates the orbit at the target date rather than integrating
/// across the interval (see [Propagator]), so repeated calls accumulate no
/// error and negative steps rewind.
final class TwoBodyPropagator implements Propagator {
  TwoBodyPropagator(this.elements);

  /// The relative orbit. Its [OrbitalElements.mu] is the sum of the two
  /// bodies' gravitational parameters.
  final OrbitalElements elements;

  /// The two-body system at Julian date [jd], both bodies placed about the
  /// barycentre at the origin.
  ///
  /// Use this to start a run or reset one. The bodies' gravitational
  /// parameters must add up to [elements]'s `mu`.
  SystemState systemAt(
    double jd, {
    required Body body1,
    required Body body2,
  }) {
    final state = SystemState(
      jd: jd,
      bodies: [body1, body2],
      states: [
        BodyState(Vec3d.zero, Vec3d.zero),
        BodyState(Vec3d.zero, Vec3d.zero),
      ],
    );
    _writeStates(state, jd);
    return state;
  }

  @override
  void advance(SystemState state, double dtDays) {
    final targetJd = state.jd + dtDays;
    _writeStates(state, targetJd);
    state.jd = targetJd;
  }

  /// Overwrites both bodies' states with the split of the relative orbit at
  /// Julian date [jd].
  void _writeStates(SystemState state, double jd) {
    if (state.bodies.length != 2) {
      throw ArgumentError.value(
        state.bodies.length,
        'state',
        'two-body propagation needs exactly two bodies',
      );
    }
    final mu1 = state.bodies[0].mu;
    final mu2 = state.bodies[1].mu;
    final mu = mu1 + mu2;
    assert(
      (mu - elements.mu).abs() <= 1e-12 * elements.mu,
      'elements.mu (${elements.mu}) must equal mu1 + mu2 ($mu)',
    );

    final relative = elements.stateAt(jd);
    state.states[0].position = relative.position * (-mu2 / mu);
    state.states[0].velocity = relative.velocity * (-mu2 / mu);
    state.states[1].position = relative.position * (mu1 / mu);
    state.states[1].velocity = relative.velocity * (mu1 / mu);
  }
}
