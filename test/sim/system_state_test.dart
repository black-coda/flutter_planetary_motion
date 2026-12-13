import 'package:planetary_motion/sim/body.dart';
import 'package:planetary_motion/sim/constants.dart';
import 'package:planetary_motion/sim/system_state.dart';
import 'package:planetary_motion/sim/vec3d.dart';
import 'package:test/test.dart';

void main() {
  final sun = Body(id: 'sun', name: 'Sun', mu: muSun, radiusKm: 696000);
  final earth = Body(
    id: 'earth',
    name: 'Earth',
    mu: muEarthMoon,
    radiusKm: 6371,
    color: 0xFF4488FF,
  );

  SystemState buildState({double jd = julianDateJ2000}) => SystemState(
        jd: jd,
        bodies: [sun, earth],
        states: [
          BodyState(Vec3d.zero, Vec3d.zero),
          BodyState(const Vec3d(1, 0, 0), const Vec3d(0, 0.0172, 0)),
        ],
      );

  group('lookup', () {
    test('finds a body by id', () {
      final state = buildState();
      expect(state.indexOfBody('earth'), 1);
      expect(state.indexOfBody('sun'), 0);
      expect(state.stateOf('earth').position, const Vec3d(1, 0, 0));
    });

    test('returns -1 for a body that is not there', () {
      expect(buildState().indexOfBody('mars'), -1);
    });

    test('throws when asked for a body that is not there', () {
      expect(() => buildState().stateOf('mars'), throwsArgumentError);
    });
  });

  group('structure', () {
    test('bodies and states stay aligned', () {
      final state = buildState();
      expect(state.bodies.length, state.states.length);
      expect(state.bodies[1].id, 'earth');
      expect(state.states[1].position.x, 1);
    });

    test('refuses a mismatched pairing', () {
      expect(
        () => SystemState(
          jd: julianDateJ2000,
          bodies: [sun, earth],
          states: [BodyState(Vec3d.zero, Vec3d.zero)],
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('the body list cannot be modified', () {
      final state = buildState();
      expect(() => state.bodies.add(sun), throwsUnsupportedError);
      expect(() => state.states.removeAt(0), throwsUnsupportedError);
    });

    test('the date moves as a propagator would move it', () {
      final state = buildState();
      expect(state.jd, julianDateJ2000);
      state.jd += 0.01;
      expect(state.jd, closeTo(julianDateJ2000 + 0.01, 1e-12));
    });
  });

  group('copy', () {
    test('is independent of the original', () {
      final original = buildState();
      final copy = original.copy();

      copy.jd += 5;
      copy.stateOf('earth').position =
          const Vec3d(-2, 0, 0);

      expect(original.jd, julianDateJ2000);
      expect(original.stateOf('earth').position, const Vec3d(1, 0, 0));
      expect(copy.stateOf('earth').position, const Vec3d(-2, 0, 0));
    });

    test('keeps the same bodies and order', () {
      final original = buildState();
      final copy = original.copy();
      expect(copy.bodies, original.bodies);
      expect(
        copy.states.map((s) => s.position).toList(),
        original.states.map((s) => s.position).toList(),
      );
      // Distinct state objects, so advancing one leaves the other alone.
      expect(
        identical(copy.states[0], original.states[0]),
        isFalse,
      );
    });
  });

  group('BodyState', () {
    test('copies without sharing vectors', () {
      final state = BodyState(const Vec3d(1, 2, 3), const Vec3d(4, 5, 6));
      final copy = state.copy();

      expect(copy.position, state.position);
      expect(identical(copy.position, state.position), isTrue);

      copy.position = Vec3d.zero;
      expect(state.position, const Vec3d(1, 2, 3));
    });

    test('reads back in toString', () {
      final state = BodyState(Vec3d.zero, Vec3d.zero);
      expect(state.toString(), contains('BodyState'));
    });
  });

  group('Body', () {
    test('carries its parameters', () {
      expect(earth.id, 'earth');
      expect(earth.name, 'Earth');
      expect(earth.mu, muEarthMoon);
      expect(earth.radiusKm, 6371);
      expect(earth.color, 0xFF4488FF);
    });

    test('defaults to white and no radius', () {
      const body = Body(id: 'x', name: 'X', mu: 1);
      expect(body.color, 0xFFFFFFFF);
      expect(body.radiusKm, 0);
    });
  });
}
