import 'dart:math' as math;

import 'package:planetary_motion/sim/body.dart';
import 'package:planetary_motion/sim/constants.dart';
import 'package:planetary_motion/sim/elements.dart';
import 'package:planetary_motion/sim/vec3d.dart';
import 'package:test/test.dart';

void main() {
  // A moderately eccentric, inclined orbit: the case where every angle is
  // exercised and none of them is near a boundary where wrapping could hide
  // a mistake (architecture.md section 12).
  OrbitalElements referenceElements() => OrbitalElements(
        semiMajorAxisAu: 1.0,
        eccentricity: 0.2,
        inclinationRad: 0.5,
        longitudeOfAscendingNodeRad: 1.0,
        argumentOfPeriapsisRad: 0.7,
        meanAnomalyAtEpochRad: 0.3,
        epochJd: julianDateJ2000,
        mu: muSun,
      );

  group('stateAt', () {
    test('a circular orbit at 1 AU moves at Earth speed', () {
      final elements = OrbitalElements(
        semiMajorAxisAu: 1.0,
        eccentricity: 0,
        inclinationRad: 0,
        longitudeOfAscendingNodeRad: 0,
        argumentOfPeriapsisRad: 0,
        meanAnomalyAtEpochRad: 0,
        epochJd: julianDateJ2000,
        mu: muSun,
      );

      final state = elements.stateAt(julianDateJ2000);
      final speedAuPerDay = state.velocity.length;
      final speedKmPerSecond =
          speedAuPerDay * kilometresPerAu / secondsPerDay;

      expect(speedKmPerSecond, closeTo(29.78, 0.01));
      expect(state.position.length, closeTo(1.0, 1e-12));
    });

    test('periapsis and apoapsis sit at a(1-e) and a(1+e)', () {
      final atPeriapsis = OrbitalElements(
        semiMajorAxisAu: 1.0,
        eccentricity: 0.2,
        inclinationRad: 0.5,
        longitudeOfAscendingNodeRad: 1.0,
        argumentOfPeriapsisRad: 0.7,
        meanAnomalyAtEpochRad: 0,
        epochJd: julianDateJ2000,
        mu: muSun,
      );
      // Mean anomaly pi, canonicalised to -pi: the far side of the orbit.
      final atApoapsis = OrbitalElements(
        semiMajorAxisAu: 1.0,
        eccentricity: 0.2,
        inclinationRad: 0.5,
        longitudeOfAscendingNodeRad: 1.0,
        argumentOfPeriapsisRad: 0.7,
        meanAnomalyAtEpochRad: math.pi,
        epochJd: julianDateJ2000,
        mu: muSun,
      );

      expect(atPeriapsis.stateAt(julianDateJ2000).position.length,
          closeTo(0.8, 1e-12));
      expect(atApoapsis.stateAt(julianDateJ2000).position.length,
          closeTo(1.2, 1e-12));
    });

    test('speeds up at periapsis and slows at apoapsis', () {
      OrbitalElements withMeanAnomaly(double m) => OrbitalElements(
            semiMajorAxisAu: 1.0,
            eccentricity: 0.2,
            inclinationRad: 0.5,
            longitudeOfAscendingNodeRad: 1.0,
            argumentOfPeriapsisRad: 0.7,
            meanAnomalyAtEpochRad: m,
            epochJd: julianDateJ2000,
            mu: muSun,
          );

      final periapsisSpeed =
          withMeanAnomaly(0).stateAt(julianDateJ2000).velocity.length;
      final apoapsisSpeed =
          withMeanAnomaly(math.pi).stateAt(julianDateJ2000).velocity.length;

      // Vis-viva at r = a(1-e) and r = a(1+e): v_p/v_a = (1+e)/(1-e).
      expect(periapsisSpeed / apoapsisSpeed, closeTo(1.2 / 0.8, 1e-12));
      expect(periapsisSpeed, greaterThan(apoapsisSpeed));
    });

    test('returns to the same state after one period', () {
      final elements = referenceElements();
      final start = elements.stateAt(julianDateJ2000);
      final later = elements.stateAt(julianDateJ2000 + elements.periodDays);

      expect(later.position.distanceTo(start.position), lessThan(1e-9));
      expect(later.velocity.distanceTo(start.velocity), lessThan(1e-9));
    });

    test('moves the body along as the date advances', () {
      final elements = referenceElements();
      final a = elements.stateAt(julianDateJ2000);
      final b = elements.stateAt(julianDateJ2000 + 100);

      expect(b.position.distanceTo(a.position), greaterThan(0.1));
    });

    test('a zero eccentricity orbit has constant speed', () {
      final elements = OrbitalElements(
        semiMajorAxisAu: 1.0,
        eccentricity: 0,
        inclinationRad: 0.5,
        longitudeOfAscendingNodeRad: 1.0,
        argumentOfPeriapsisRad: 0.7,
        meanAnomalyAtEpochRad: 0,
        epochJd: julianDateJ2000,
        mu: muSun,
      );

      final speed = elements.stateAt(julianDateJ2000).velocity.length;
      for (final offset in [0.0, 45.0, 137.0, 300.0]) {
        expect(elements.stateAt(julianDateJ2000 + offset).velocity.length,
            closeTo(speed, 1e-12));
      }
    });
  });

  group('fromState round trip', () {
    test('elements -> state -> elements recovers every element', () {
      final original = referenceElements();
      final state = original.stateAt(julianDateJ2000);
      final recovered =
          OrbitalElements.fromState(state, jd: julianDateJ2000, mu: muSun);

      expect(recovered.semiMajorAxisAu, closeTo(1.0, 1e-9));
      expect(recovered.eccentricity, closeTo(0.2, 1e-9));
      expect(recovered.inclinationRad, closeTo(0.5, 1e-9));
      expect(recovered.longitudeOfAscendingNodeRad, closeTo(1.0, 1e-9));
      expect(recovered.argumentOfPeriapsisRad, closeTo(0.7, 1e-9));
      expect(recovered.meanAnomalyAtEpochRad, closeTo(0.3, 1e-9));
      expect(recovered.epochJd, julianDateJ2000);
      expect(recovered.mu, muSun);
    });

    test('recovers the same orbit from a state far from the epoch', () {
      final original = referenceElements();
      final state = original.stateAt(julianDateJ2000 + 8000);
      final recovered = OrbitalElements.fromState(
        state,
        jd: julianDateJ2000 + 8000,
        mu: muSun,
      );

      expect(recovered.semiMajorAxisAu, closeTo(1.0, 1e-9));
      expect(recovered.eccentricity, closeTo(0.2, 1e-9));
      expect(recovered.inclinationRad, closeTo(0.5, 1e-9));
      expect(recovered.longitudeOfAscendingNodeRad, closeTo(1.0, 1e-9));
      expect(recovered.argumentOfPeriapsisRad, closeTo(0.7, 1e-9));

      // The recovered elements describe the same positions at any date.
      final atEpoch = original.stateAt(julianDateJ2000);
      final fromRecovered = recovered.stateAt(julianDateJ2000);
      expect(
        fromRecovered.position.distanceTo(atEpoch.position),
        lessThan(1e-9),
      );
      expect(
        fromRecovered.velocity.distanceTo(atEpoch.velocity),
        lessThan(1e-9),
      );
    });

    test('recovers an equatorial, eccentric orbit', () {
      // Exactly zero inclination: there is no node line, so the fallback
      // reference direction has to keep the orientation.
      final original = OrbitalElements(
        semiMajorAxisAu: 1.0,
        eccentricity: 0.2,
        inclinationRad: 0,
        longitudeOfAscendingNodeRad: 0,
        argumentOfPeriapsisRad: 1.1,
        meanAnomalyAtEpochRad: 0.4,
        epochJd: julianDateJ2000,
        mu: muSun,
      );

      final recovered = OrbitalElements.fromState(
        original.stateAt(julianDateJ2000),
        jd: julianDateJ2000,
        mu: muSun,
      );

      expect(recovered.semiMajorAxisAu, closeTo(1.0, 1e-9));
      expect(recovered.eccentricity, closeTo(0.2, 1e-9));
      expect(recovered.inclinationRad, closeTo(0, 1e-9));
      expect(recovered.argumentOfPeriapsisRad, closeTo(1.1, 1e-9));
      expect(recovered.meanAnomalyAtEpochRad, closeTo(0.4, 1e-9));

      final originalState = original.stateAt(julianDateJ2000);
      final recoveredState = recovered.stateAt(julianDateJ2000);
      expect(
        recoveredState.position.distanceTo(originalState.position),
        lessThan(1e-9),
      );
    });

    test('recovers a circular, equatorial orbit as far as it is defined', () {
      // A circle has no periapsis and an equatorial orbit no node, so the
      // split of the orbit between argument of periapsis and mean anomaly is
      // arbitrary: the state does not record it. Position and velocity, and
      // the shape and tilt of the orbit, are what remain recoverable.
      final original = OrbitalElements(
        semiMajorAxisAu: 1.0,
        eccentricity: 0,
        inclinationRad: 0,
        longitudeOfAscendingNodeRad: 0,
        argumentOfPeriapsisRad: 0,
        meanAnomalyAtEpochRad: 0.4,
        epochJd: julianDateJ2000,
        mu: muSun,
      );

      final originalState = original.stateAt(julianDateJ2000);
      final recovered = OrbitalElements.fromState(
        originalState,
        jd: julianDateJ2000,
        mu: muSun,
      );

      expect(recovered.semiMajorAxisAu, closeTo(1.0, 1e-9));
      expect(recovered.eccentricity, closeTo(0, 1e-9));
      expect(recovered.inclinationRad, closeTo(0, 1e-9));

      final recoveredState = recovered.stateAt(julianDateJ2000);
      expect(
        recoveredState.position.distanceTo(originalState.position),
        lessThan(1e-9),
      );
      expect(
        recoveredState.velocity.distanceTo(originalState.velocity),
        lessThan(1e-9),
      );
    });

    test('recovers Mercury-like elements: small a, notable e', () {
      final original = OrbitalElements(
        semiMajorAxisAu: 0.38709927,
        eccentricity: 0.20563593,
        inclinationRad: 7.00497902 * math.pi / 180,
        longitudeOfAscendingNodeRad: 48.33076593 * math.pi / 180,
        argumentOfPeriapsisRad: 29.12478043 * math.pi / 180,
        meanAnomalyAtEpochRad: 174.79530560 * math.pi / 180,
        epochJd: julianDateJ2000,
        mu: muSun,
      );

      final recovered = OrbitalElements.fromState(
        original.stateAt(julianDateJ2000),
        jd: julianDateJ2000,
        mu: muSun,
      );

      expect(recovered.semiMajorAxisAu, closeTo(0.38709927, 1e-9));
      expect(recovered.eccentricity, closeTo(0.20563593, 1e-9));
      expect(recovered.inclinationRad,
          closeTo(7.00497902 * math.pi / 180, 1e-9));
      expect(recovered.longitudeOfAscendingNodeRad,
          closeTo(48.33076593 * math.pi / 180, 1e-9));
      expect(recovered.argumentOfPeriapsisRad,
          closeTo(29.12478043 * math.pi / 180, 1e-9));
      expect(recovered.meanAnomalyAtEpochRad,
          closeTo(174.79530560 * math.pi / 180, 1e-9));
    });

    test('rejects a state that is not a bound orbit', () {
      // Escaping: the energy is positive, so no ellipse fits.
      expect(
        () => OrbitalElements.fromState(
          BodyState(const Vec3d(1, 0, 0), const Vec3d(0, 2, 0)),
          jd: julianDateJ2000,
          mu: muSun,
        ),
        throwsArgumentError,
      );

      // Bound but purely radial: there is no orbital plane to tilt.
      expect(
        () => OrbitalElements.fromState(
          BodyState(const Vec3d(1, 0, 0), const Vec3d(0.01, 0, 0)),
          jd: julianDateJ2000,
          mu: muSun,
        ),
        throwsArgumentError,
      );

      // No position at all.
      expect(
        () => OrbitalElements.fromState(
          BodyState(Vec3d.zero, const Vec3d(0, 0.01, 0)),
          jd: julianDateJ2000,
          mu: muSun,
        ),
        throwsArgumentError,
      );
    });
  });

  group('construction', () {
    test('canonicalises angles into their agreed ranges', () {
      final elements = OrbitalElements(
        semiMajorAxisAu: 1.0,
        eccentricity: 0.1,
        inclinationRad: 0.5,
        longitudeOfAscendingNodeRad: -1.0,
        argumentOfPeriapsisRad: 7.0,
        meanAnomalyAtEpochRad: 7.0,
        epochJd: julianDateJ2000,
        mu: muSun,
      );

      expect(elements.longitudeOfAscendingNodeRad,
          closeTo(2 * math.pi - 1.0, 1e-15));
      expect(elements.argumentOfPeriapsisRad,
          closeTo(7.0 - 2 * math.pi, 1e-15));
      expect(elements.meanAnomalyAtEpochRad,
          closeTo(7.0 - 2 * math.pi, 1e-15));
    });

    test('rejects impossible elements', () {
      OrbitalElements build({
        double a = 1.0,
        double e = 0.1,
        double i = 0.5,
        double? mu,
      }) =>
          OrbitalElements(
            semiMajorAxisAu: a,
            eccentricity: e,
            inclinationRad: i,
            longitudeOfAscendingNodeRad: 0,
            argumentOfPeriapsisRad: 0,
            meanAnomalyAtEpochRad: 0,
            epochJd: julianDateJ2000,
            mu: mu ?? muSun,
          );

      expect(() => build(a: 0), throwsA(isA<AssertionError>()));
      expect(() => build(a: -1), throwsA(isA<AssertionError>()));
      expect(() => build(e: 1), throwsA(isA<AssertionError>()));
      expect(() => build(e: -0.1), throwsA(isA<AssertionError>()));
      expect(() => build(i: math.pi + 0.1), throwsA(isA<AssertionError>()));
      expect(() => build(i: -0.1), throwsA(isA<AssertionError>()));
      expect(() => build(mu: 0), throwsA(isA<AssertionError>()));
    });

    test('mean motion and period agree', () {
      final elements = referenceElements();
      expect(elements.periodDays, closeTo(2 * math.pi / elements.meanMotion,
          1e-9));
      // Kepler's third law: T = 2 pi sqrt(a^3 / mu).
      expect(
        elements.periodDays,
        closeTo(2 * math.pi * math.sqrt(1.0 / muSun), 1e-6),
      );
    });
  });
}
