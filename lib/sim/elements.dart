import 'dart:math' as math;

import 'body.dart';
import 'kepler_solver.dart';
import 'vec3d.dart';

/// Keplerian orbital elements, the six numbers that fix an ellipse in space
/// plus the date they are referred to (architecture.md section 6).
///
/// Angles are radians. The frame is ecliptic J2000: +X toward the vernal
/// equinox, +Z toward the north ecliptic pole, +Y completing the right-handed
/// set. Positions come back in AU and velocities in AU/day.
///
/// The constructor canonicalises the angles so that two descriptions of the
/// same orbit compare equal, which is what makes the round trip through
/// [fromState] and back to [stateAt] exact: every angle leaves the
/// constructor in one agreed range and never leaves it again.
final class OrbitalElements {
  OrbitalElements({
    required double semiMajorAxisAu,
    required double eccentricity,
    required double inclinationRad,
    required double longitudeOfAscendingNodeRad,
    required double argumentOfPeriapsisRad,
    required double meanAnomalyAtEpochRad,
    required this.epochJd,
    required double mu,
  }) : assert(
         semiMajorAxisAu > 0,
         'semiMajorAxisAu must be positive, got $semiMajorAxisAu',
       ),
       assert(eccentricity >= 0 && eccentricity < 1, 'eccentricity in [0, 1)'),
       assert(
         inclinationRad >= 0 && inclinationRad <= math.pi,
         'inclination must be in [0, pi]',
       ),
       assert(mu > 0, 'mu must be positive'),
       semiMajorAxisAu = semiMajorAxisAu,
       eccentricity = eccentricity,
       inclinationRad = inclinationRad,
       longitudeOfAscendingNodeRad =
           longitudeOfAscendingNodeRad % (2 * math.pi),
       argumentOfPeriapsisRad = argumentOfPeriapsisRad % (2 * math.pi),
       meanAnomalyAtEpochRad = wrapToPi(meanAnomalyAtEpochRad),
       mu = mu;

  /// Semi-major axis in AU.
  final double semiMajorAxisAu;

  /// Eccentricity, 0 for a circle and just under 1 for a long ellipse.
  final double eccentricity;

  /// Tilt of the orbit from the ecliptic plane, in radians, 0 to pi.
  final double inclinationRad;

  /// Where the orbit crosses the ecliptic going north, measured from the
  /// vernal equinox, in radians, 0 to 2pi.
  final double longitudeOfAscendingNodeRad;

  /// Angle from that crossing point to the closest approach to the central
  /// body, in radians, 0 to 2pi.
  final double argumentOfPeriapsisRad;

  /// Where the body sat along its orbit at [epochJd], in radians, -pi to pi.
  final double meanAnomalyAtEpochRad;

  /// Julian date the elements, [meanAnomalyAtEpochRad] in particular, are
  /// referred to.
  final double epochJd;

  /// Gravitational parameter of the central body plus this body, in
  /// AU^3/day^2. It sets how fast the orbit is traversed.
  final double mu;

  /// Mean motion in radians per day: how fast [meanAnomalyAtEpochRad]
  /// advances.
  ///
  /// n = sqrt(mu / a^3)         how fast the clock hand turns (radians per day)
  /// M = M0 + n * (t - t0)      the clock angle at time t
  double get meanMotion => math.sqrt(mu / math.pow(semiMajorAxisAu, 3));

  /// Sidereal orbital period in days.
  /// Since Mean motion = 2pi / period, period = 2pi / mean motion.
  double get periodDays => 2 * math.pi / meanMotion;

  /// Position and velocity at Julian date [jd].
  ///
  /// stateAt() converts orbital elements into a position and velocity at a specified time.
  /// fromState() converts a position and velocity into orbital elements at a specified time.
  ///
  /// Evaluates the orbit at the date rather than integrating up to it, so
  /// there is no accumulated error no matter how far [jd] is from
  /// [epochJd] (architecture.md section 8).
  ///
  ///
  ///
  ///
  ///
  ///
  BodyState stateAt(double jd) {
    final meanAnomaly = wrapToPi(
      meanAnomalyAtEpochRad + meanMotion * (jd - epochJd),
    );

    /// Solves Kepler's equation `M = E - e*sin(E)` for the eccentric anomaly [E].

    final eccentricAnomaly = solveKepler(meanAnomaly, eccentricity);

    final a = semiMajorAxisAu;
    final e = eccentricity;
    final cosE = math.cos(eccentricAnomaly);
    final sinE = math.sin(eccentricAnomaly);
    final root = math.sqrt(1 - e * e);
    final denominator = 1 - e * cosE;

    // Position and velocity in the perifocal plane: +X toward periapsis, +Z
    // along the angular momentum. Velocity comes from differentiating the
    // position with respect to time, with the eccentric anomaly standing in
    // for time.
    //
    //
    // x = a (cos E - e)
    //  y = a √(1 - e²) sin E
    // Perifocal Position
    final xPerifocal = a * (cosE - e);
    final yPerifocal = a * root * sinE;
    final perifocalPosition = Vec3d(xPerifocal, yPerifocal, 0);

    /// Differentiating from Kepler's equation gives the velocity in the perifocal plane:
    ///
    /// dx/dt = -a sin E dE/dt
    /// dy/dt = a √(1 - e²) cos E dE/dt
    /// dE/dt = n / (1 - e cos E)
    final perifocalVelocity = Vec3d(
      -a * meanMotion * sinE / denominator,
      a * meanMotion * root * cosE / denominator,
      0,
    );

    // Perifocal -> ecliptic: turn to the argument of periapsis, tilt by the
    // inclination, then turn to the ascending node. The rotation is constant
    // in time, so it applies unchanged to velocity.
    Vec3d toEcliptic(Vec3d v) => v
        .rotatedZ(argumentOfPeriapsisRad)
        .rotatedX(inclinationRad)
        .rotatedZ(longitudeOfAscendingNodeRad);

    return BodyState(
      toEcliptic(perifocalPosition),
      toEcliptic(perifocalVelocity),
    );
  }

  /// Recovers the elements from a position and velocity at Julian date [jd].
  ///
  /// The exact inverse of [stateAt]: feeding its result back into [stateAt]
  /// at the same date returns the same position and velocity. [mu] is the
  /// gravitational parameter the state was produced with.
  ///
  /// Requires a bound orbit. A parabolic or hyperbolic state has no
  /// semi-major axis to report, and a purely radial state has no orbital
  /// plane, so both are programming errors here.
  /// 
  /// 
  /// Given the position and velocity of an object at a particular time, what are its orbital elements?
  static OrbitalElements fromState(
    BodyState state, {
    required double jd,
    required double mu,
  }) {
    final r = state.position;
    final v = state.velocity;
    final distance = r.length;
    if (distance == 0) {
      throw ArgumentError('position is zero-length; no orbit to recover');
    }

    // Specific orbital energy, which sets the size of the ellipse.
    final energy = v.lengthSquared / 2 - mu / distance;
    // This rejects parabolic and hyperbolic trajectories.
    // Bound orbits have negative energy, so the semi-major axis is positive.
    if (energy >= 0) {
      throw ArgumentError.value(
        energy,
        'energy',
        'orbit is not bound; semi-major axis would not be positive',
      );
    }
    // Semi-major axis from the vis-viva equation: a = -mu / (2 * energy).
    final semiMajorAxisAu = -mu / (2 * energy);

    // The eccentricity vector points at periapsis and has length e.

    //angular momentum vector, h = r x v
    final angularMomentum = r.cross(v);
    final angularMomentumMagnitude = angularMomentum.length;
    if (angularMomentumMagnitude == 0) {
      throw ArgumentError('zero angular momentum; orbit is a straight line');
    }
    final eccentricityVector = (v.cross(angularMomentum) / mu) - (r / distance);
    final eccentricity = eccentricityVector.length;

    // Inclination from the tilt of the angular momentum off the +Z pole.
    final zComponent = angularMomentum.z / angularMomentumMagnitude;
    final inclinationRad = math.acos(zComponent.clamp(-1.0, 1.0));
    final angularMomentumDirection = angularMomentum / angularMomentumMagnitude;

    // The ascending node is where the orbit rises through the ecliptic: the
    // direction perpendicular to both the pole and the angular momentum. An
    // exactly equatorial orbit has no such line -- the cross product is the
    // zero vector -- so fall back to the equinox, which keeps the remaining
    // angle carrying the orbit's orientation instead of dropping it.
    final nodeVector = Vec3d.unitZ.cross(angularMomentumDirection);
    final nodeReference = nodeVector.lengthSquared == 0
        ? Vec3d.unitX
        : nodeVector;

    // Each angle is a turn about an axis from one direction to the next, so
    // the other degenerate cases (no eccentricity) fall out as zero rather
    // than needing separate handling.
    final longitudeOfAscendingNodeRad = _angleCounterclockwise(
      Vec3d.unitX,
      nodeVector,
      Vec3d.unitZ,
    );
    final argumentOfPeriapsisRad = _angleCounterclockwise(
      nodeReference,
      eccentricityVector,
      angularMomentumDirection,
    );
    final trueAnomalyRad = _angleCounterclockwise(
      eccentricityVector,
      r,
      angularMomentumDirection,
    );

    // True anomaly -> eccentric anomaly -> mean anomaly, so that the body is
    // where it was at `jd` when the epoch is set to `jd`.
    final e = eccentricity;
    final eccentricAnomalyRad = math.atan2(
      math.sqrt(1 - e * e) * math.sin(trueAnomalyRad),
      e + math.cos(trueAnomalyRad),
    );
    final meanAnomalyAtEpochRad = wrapToPi(
      eccentricAnomalyRad - e * math.sin(eccentricAnomalyRad),
    );

    return OrbitalElements(
      semiMajorAxisAu: semiMajorAxisAu,
      eccentricity: eccentricity,
      inclinationRad: inclinationRad,
      longitudeOfAscendingNodeRad: longitudeOfAscendingNodeRad,
      argumentOfPeriapsisRad: argumentOfPeriapsisRad,
      meanAnomalyAtEpochRad: meanAnomalyAtEpochRad,
      epochJd: jd,
      mu: mu,
    );
  }

  /// The signed turn about [normal] taking [from] to [to], in radians from 0
  /// to 2pi.
  ///
  /// Both directions need only lie in the plane perpendicular to [normal];
  /// neither has to be normalised, so a direction with a tiny magnitude (an
  /// orbit with almost no inclination) still measures correctly.
  static double _angleCounterclockwise(Vec3d from, Vec3d to, Vec3d normal) {
    final sine = normal.dot(from.cross(to));
    final cosine = from.dot(to);
    final radians = math.atan2(sine, cosine);
    return radians < 0 ? radians + 2 * math.pi : radians;
  }

  @override
  String toString() =>
      'OrbitalElements(a: $semiMajorAxisAu AU, '
      'e: $eccentricity, i: $inclinationRad rad, '
      'epoch: $epochJd)';
}
