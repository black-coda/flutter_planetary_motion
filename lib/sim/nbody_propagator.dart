import 'dart:math' as math;

import 'body.dart';
import 'propagator.dart';
import 'system_state.dart';
import 'vec3d.dart';

/// Propagates every body under the gravitational pull of every other body
/// (architecture.md section 9), using velocity Verlet with a fixed step.
///
/// Unlike the Kepler-based propagators, this one integrates: [advance] splits
/// its interval into whole steps no longer than [maxStepDays] and integrates
/// across them, so accuracy depends on the step size. The architecture's
/// measurements (section 9.3) make 0.125 day the right default for the
/// planets; a fixed step does not suit highly eccentric orbits.
final class NBodyPropagator implements Propagator {
  NBodyPropagator({this.maxStepDays = 0.125})
      : assert(maxStepDays > 0, 'maxStepDays must be positive');

  /// Longest integration step in days. Intervals longer than this are split
  /// into whole steps no longer than this, all of equal length.
  final double maxStepDays;

  @override
  void advance(SystemState state, double dtDays) {
    if (dtDays == 0) return;

    // Whole steps of equal length, so advancing forward and then backward by
    // the same interval takes the same path in reverse.
    final steps = math.max(1, (dtDays.abs() / maxStepDays).ceil());
    final h = dtDays / steps;
    final half = h / 2;

    final bodies = state.bodies;
    final states = state.states;
    var accelerations = _accelerations(bodies, states);

    // Velocity Verlet (section 9.2):
    //
    //   v += a * h/2
    //   r += v * h
    //   a  = acceleration(r)
    //   v += a * h/2
    for (var step = 0; step < steps; step++) {
      for (var i = 0; i < states.length; i++) {
        states[i].velocity =
            states[i].velocity + accelerations[i] * half;
      }
      for (var i = 0; i < states.length; i++) {
        states[i].position = states[i].position + states[i].velocity * h;
      }
      accelerations = _accelerations(bodies, states);
      for (var i = 0; i < states.length; i++) {
        states[i].velocity =
            states[i].velocity + accelerations[i] * half;
      }
    }

    state.jd += dtDays;
  }

  /// Acceleration of each body, in AU/day^2 (section 9.1):
  ///
  /// ```
  /// a_i = sum over j != i of  mu_j * (r_j - r_i) / |r_j - r_i|^3
  /// ```
  static List<Vec3d> _accelerations(
    List<Body> bodies,
    List<BodyState> states,
  ) {
    final count = states.length;
    final result = List<Vec3d>.filled(count, Vec3d.zero);

    for (var i = 0; i < count; i++) {
      final ri = states[i].position;
      var ax = 0.0;
      var ay = 0.0;
      var az = 0.0;

      for (var j = 0; j < count; j++) {
        if (i == j) continue;
        final dx = states[j].position.x - ri.x;
        final dy = states[j].position.y - ri.y;
        final dz = states[j].position.z - ri.z;
        final distanceSquared = dx * dx + dy * dy + dz * dz;
        if (distanceSquared == 0) {
          throw StateError(
            'bodies ${bodies[i].id} and ${bodies[j].id} coincide; '
            'the force is undefined',
          );
        }
        final factor =
            bodies[j].mu / (distanceSquared * math.sqrt(distanceSquared));
        ax += dx * factor;
        ay += dy * factor;
        az += dz * factor;
      }

      result[i] = Vec3d(ax, ay, az);
    }

    return result;
  }
}
