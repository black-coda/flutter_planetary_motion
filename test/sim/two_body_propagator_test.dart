import 'package:planetary_motion/sim/body.dart';
import 'package:planetary_motion/sim/constants.dart';
import 'package:planetary_motion/sim/elements.dart';
import 'package:planetary_motion/sim/system_state.dart';
import 'package:planetary_motion/sim/two_body_propagator.dart';
import 'package:planetary_motion/sim/vec3d.dart';
import 'package:test/test.dart';

void main() {
  // Sun and an Earth-mass body on a moderately eccentric, inclined orbit
  // (architecture.md sections 7.5 and 12): every angle is exercised and the
  // masses differ enough that both bodies visibly move about the barycentre.
  final sun = Body(id: 'sun', name: 'Sun', mu: muSun);
  final earth = Body(id: 'earth', name: 'Earth', mu: muEarthMoon);

  OrbitalElements elements() => OrbitalElements(
        semiMajorAxisAu: 1.0,
        eccentricity: 0.2,
        inclinationRad: 0.5,
        longitudeOfAscendingNodeRad: 1.0,
        argumentOfPeriapsisRad: 0.7,
        meanAnomalyAtEpochRad: 0.3,
        epochJd: julianDateJ2000,
        mu: muSun + muEarthMoon,
      );

  TwoBodyPropagator propagator() => TwoBodyPropagator(elements());

  group('advance', () {
    test('both bodies return to their starting state after one period', () {
      final p = propagator();
      final state = p.systemAt(julianDateJ2000, body1: sun, body2: earth);
      final start = state.copy();

      p.advance(state, p.elements.periodDays);

      expect(state.jd, closeTo(julianDateJ2000 + p.elements.periodDays, 1e-9));
      for (var i = 0; i < state.states.length; i++) {
        final id = state.bodies[i].id;
        expect(
          state.states[i].position.distanceTo(start.states[i].position),
          lessThan(1e-9),
          reason: '$id position after one period',
        );
        expect(
          state.states[i].velocity.distanceTo(start.states[i].velocity),
          lessThan(1e-9),
          reason: '$id velocity after one period',
        );
      }
    });

    test('the mu-weighted barycentre stays at the origin', () {
      final p = propagator();
      final state = p.systemAt(julianDateJ2000, body1: sun, body2: earth);
      final mu = p.elements.mu;

      var elapsed = 0.0;
      for (final offset in [0.0, 37.5, 200.0, p.elements.periodDays]) {
        p.advance(state, offset - elapsed);
        elapsed = offset;

        final weighted = state.states[0].position * state.bodies[0].mu +
            state.states[1].position * state.bodies[1].mu;
        expect(
          weighted.length / mu,
          lessThan(1e-12),
          reason: 'barycentre after $offset days',
        );
      }
    });

    test('energy and angular momentum of the relative orbit do not drift', () {
      final p = propagator();
      final state = p.systemAt(julianDateJ2000, body1: sun, body2: earth);
      final mu = p.elements.mu;

      BodyState relative() => BodyState(
            state.states[1].position - state.states[0].position,
            state.states[1].velocity - state.states[0].velocity,
          );

      double energyOf(BodyState r) =>
          r.velocity.lengthSquared / 2 - mu / r.position.length;

      final start = relative();
      final energy0 = energyOf(start);
      final momentum0 = start.position.cross(start.velocity);

      // Two years: a span that shares no period with the orbit, so the check
      // cannot pass by landing back at the start (section 12).
      p.advance(state, 730);

      final later = relative();
      final energy1 = energyOf(later);
      final momentum1 = later.position.cross(later.velocity);

      expect((energy1 - energy0).abs() / energy0.abs(), lessThan(1e-10));
      expect(
        (momentum1 - momentum0).length / momentum0.length,
        lessThan(1e-10),
      );
    });

    test('a negative step rewinds to the same state', () {
      final p = propagator();
      final state = p.systemAt(julianDateJ2000, body1: sun, body2: earth);
      final start = state.copy();

      p.advance(state, 500);
      p.advance(state, -500);

      expect(state.jd, start.jd);
      for (var i = 0; i < state.states.length; i++) {
        final id = state.bodies[i].id;
        expect(
          state.states[i].position.distanceTo(start.states[i].position),
          lessThan(1e-12),
          reason: '$id position after rewinding',
        );
        expect(
          state.states[i].velocity.distanceTo(start.states[i].velocity),
          lessThan(1e-12),
          reason: '$id velocity after rewinding',
        );
      }
    });
  });

  group('guards', () {
    test('rejects a system that is not exactly two bodies', () {
      final p = propagator();
      final threeBodies = SystemState(
        jd: julianDateJ2000,
        bodies: [
          sun,
          earth,
          Body(id: 'jupiter', name: 'Jupiter', mu: muJupiter),
        ],
        states: List.filled(3, BodyState(Vec3d.zero, Vec3d.zero)),
      );

      expect(() => p.advance(threeBodies, 1), throwsArgumentError);
    });

    test("rejects bodies whose masses do not add up to the elements' mu", () {
      // The relative orbit was built for muSun + muEarthMoon; mercury's mu
      // does not match it (sections 7.1 and the assert in _writeStates).
      final p = propagator();
      final mismatched = SystemState(
        jd: julianDateJ2000,
        bodies: [sun, Body(id: 'mercury', name: 'Mercury', mu: muMercury)],
        states: List.filled(2, BodyState(Vec3d.zero, Vec3d.zero)),
      );

      expect(() => p.advance(mismatched, 1), throwsA(isA<AssertionError>()));
    });
  });
}
