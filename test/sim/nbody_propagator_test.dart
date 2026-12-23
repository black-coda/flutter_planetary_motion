import 'dart:math' as math;

import 'package:planetary_motion/sim/body.dart';
import 'package:planetary_motion/sim/constants.dart';
import 'package:planetary_motion/sim/elements.dart';
import 'package:planetary_motion/sim/nbody_propagator.dart';
import 'package:planetary_motion/sim/system_state.dart';
import 'package:planetary_motion/sim/two_body_propagator.dart';
import 'package:planetary_motion/sim/vec3d.dart';
import 'package:test/test.dart';

void main() {
  final sun = Body(id: 'sun', name: 'Sun', mu: muSun);
  final earth = Body(id: 'earth', name: 'Earth', mu: muEarthMoon);
  final mercury = Body(id: 'mercury', name: 'Mercury', mu: muMercury);
  final jupiter = Body(id: 'jupiter', name: 'Jupiter', mu: muJupiter);

  // The section 7.5 presets: Sun and Earth (e = 0.0167), Sun and Mercury
  // with the J2000 elements from the approximate positions table.
  TwoBodyPropagator earthOrbit() => TwoBodyPropagator(
        OrbitalElements(
          semiMajorAxisAu: 1.0,
          eccentricity: 0.0167,
          inclinationRad: 0.5,
          longitudeOfAscendingNodeRad: 1.0,
          argumentOfPeriapsisRad: 0.7,
          meanAnomalyAtEpochRad: 0.3,
          epochJd: julianDateJ2000,
          mu: muSun + muEarthMoon,
        ),
      );

  TwoBodyPropagator mercuryOrbit() => TwoBodyPropagator(
        OrbitalElements(
          semiMajorAxisAu: 0.38709927,
          eccentricity: 0.20563593,
          inclinationRad: 7.00497902 * math.pi / 180,
          longitudeOfAscendingNodeRad: 48.33076593 * math.pi / 180,
          argumentOfPeriapsisRad: 29.12478043 * math.pi / 180,
          meanAnomalyAtEpochRad: 174.79530560 * math.pi / 180,
          epochJd: julianDateJ2000,
          mu: muSun + muMercury,
        ),
      );

  /// The system's conserved energy in mu-weighted units (sections 9 and 12):
  /// multiplying every term by G turns masses into gravitational parameters,
  /// so this value is G times the physical energy. Only its relative change
  /// over a run is checked.
  double systemEnergy(SystemState state) {
    var energy = 0.0;
    for (var i = 0; i < state.states.length; i++) {
      energy +=
          0.5 * state.bodies[i].mu * state.states[i].velocity.lengthSquared;
    }
    for (var i = 0; i < state.states.length; i++) {
      for (var j = i + 1; j < state.states.length; j++) {
        energy -= state.bodies[i].mu *
            state.bodies[j].mu /
            state.states[i].position.distanceTo(state.states[j].position);
      }
    }
    return energy;
  }

  group('velocity Verlet', () {
    test('matches the analytic two-body after one Earth orbit', () {
      // Section 7.4: run NBodyPropagator with the same two bodies and compare
      // against the Kepler solution. Step h = 0.125 day (section 9.3).
      final analytic = earthOrbit();
      final initial =
          analytic.systemAt(julianDateJ2000, body1: sun, body2: earth);
      final integrated = initial.copy();
      final expected = initial.copy();

      NBodyPropagator(maxStepDays: 0.125)
          .advance(integrated, analytic.elements.periodDays);
      analytic.advance(expected, analytic.elements.periodDays);

      expect(integrated.jd, expected.jd);
      for (var i = 0; i < integrated.states.length; i++) {
        final id = integrated.bodies[i].id;
        expect(
          integrated.states[i].position
              .distanceTo(expected.states[i].position),
          lessThan(2e-5),
          reason: '$id after one orbit',
        );
      }
    });

    test('keeps the energy of a Mercury system over 100 orbits', () {
      final analytic = mercuryOrbit();
      final state =
          analytic.systemAt(julianDateJ2000, body1: sun, body2: mercury);
      final initialEnergy = systemEnergy(state);

      NBodyPropagator(maxStepDays: 0.125)
          .advance(state, 100 * analytic.elements.periodDays);

      final finalEnergy = systemEnergy(state);
      expect(
        ((finalEnergy - initialEnergy) / initialEnergy).abs(),
        lessThan(5e-5),
        reason: 'relative energy error after 100 Mercury orbits',
      );
    });

    test('forward then backward returns to the start', () {
      // Three bodies, so every pair in the force sum is exercised. Each body
      // starts on a near-circular orbit about the Sun (sections 7.5 and 12).
      final state = SystemState(
        jd: julianDateJ2000,
        bodies: [sun, earth, jupiter],
        states: [
          BodyState(Vec3d.zero, Vec3d.zero),
          BodyState(
            const Vec3d(1, 0, 0),
            Vec3d(0, math.sqrt((muSun + muEarthMoon) / 1.0), 0),
          ),
          BodyState(
            const Vec3d(5.2, 0, 0),
            Vec3d(0, math.sqrt((muSun + muJupiter) / 5.2), 0),
          ),
        ],
      );
      final start = state.copy();
      final nbody = NBodyPropagator(maxStepDays: 0.125);

      nbody.advance(state, 300);
      nbody.advance(state, -300);

      expect(state.jd, start.jd);
      for (var i = 0; i < state.states.length; i++) {
        final id = state.bodies[i].id;
        expect(
          state.states[i].position.distanceTo(start.states[i].position),
          lessThan(1e-9),
          reason: '$id position after rewinding',
        );
        expect(
          state.states[i].velocity.distanceTo(start.states[i].velocity),
          lessThan(1e-9),
          reason: '$id velocity after rewinding',
        );
      }
    });

    test('keeps the barycentre at the origin', () {
      // Section 9.4 starts the system with zero momentum; Verlet must not
      // let it drift (section 12, barycentre row).
      final analytic = earthOrbit();
      final state =
          analytic.systemAt(julianDateJ2000, body1: sun, body2: earth);
      final mu = analytic.elements.mu;

      NBodyPropagator(maxStepDays: 0.125).advance(state, 200);

      final weighted = state.states[0].position * state.bodies[0].mu +
          state.states[1].position * state.bodies[1].mu;
      expect(weighted.length / mu, lessThan(1e-12));
    });
  });
}
