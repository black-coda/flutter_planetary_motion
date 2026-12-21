import 'dart:math' as math;

/// Wraps an angle into [-pi, pi).
///
/// Shared by [solveKepler] and the elements round trip, which both need a
/// canonical form to compare angles against.
double wrapToPi(double radians) {
  final wrapped = (radians + math.pi) % (2 * math.pi);
  return (wrapped < 0 ? wrapped + 2 * math.pi : wrapped) - math.pi;
}

/// Solves Kepler's equation `M = E - e*sin(E)` for the eccentric anomaly [E].
///
/// [meanAnomaly] is in radians; [eccentricity] must be in [0, 1). The result
/// carries the same sign as [meanAnomaly], so a body approaching periapsis
/// gets a negative anomaly rather than the equivalent positive one.
///
/// Newton's method converges quickly for every eccentricity the solar system
/// holds. Mercury at e = 0.206 needs two or three iterations, Halley's comet
/// at e = 0.967 a handful more; 50 is a safety net against a bug, not a
/// expected runtime cost.
double solveKepler(double meanAnomaly, double eccentricity) {
  if (eccentricity < 0 || eccentricity >= 1) {
    throw ArgumentError.value(
      eccentricity,
      'eccentricity',
      'must be in [0, 1) for a bound orbit',
    );
  }

  final mean = wrapToPi(meanAnomaly);
  if (mean == 0) return 0;

  // A first guess of E = M is exact for a circle and good enough near it.
  // For a near-parabolic orbit the true E sits close to pi * sign(M) instead.
  var eccentric = eccentricity < 0.8 ? mean : math.pi * mean.sign;

  // Newton's method converges quadratically, so this is reached in a handful
  // of iterations; the cap only catches a regression in the formula above.
  const tolerance = 1e-12;
  const maxIterations = 50;

  /// Newton-Raphson method is used
  /// 
  /// f(E)  = E - e sin E - M
  /// f'(E) = 1 - e cos E
  /// E_new = E - f(E) / f'(E)
  /// 
  for (var i = 0; i < maxIterations; i++) {
    final f = eccentric - eccentricity * math.sin(eccentric) - mean;
    final step = f / (1 - eccentricity * math.cos(eccentric));
    eccentric -= step;
    if (step.abs() < tolerance) return eccentric;
  }

  throw StateError(
    'Kepler solver did not converge: M=$mean, e=$eccentricity',
  );
}
