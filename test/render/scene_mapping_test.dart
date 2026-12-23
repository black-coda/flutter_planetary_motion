import 'package:planetary_motion/render/scene_mapping.dart';
import 'package:planetary_motion/sim/vec3d.dart';
import 'package:test/test.dart';
import 'package:vector_math/vector_math.dart' show Vector3;

// The mapping is pure Dart (vector_math only, no flutter_scene), so these
// run in `dart test` alongside the sim tests. They are the machine-checkable
// half of architecture.md section 13's milestone 2 check; the other half is
// looking at the running app.
void main() {
  group('toScene', () {
    test('is a proper rotation, not a mirror (determinant +1)', () {
      // The columns of the map are the images of the physics basis vectors.
      final x = toScene(Vec3d.unitX);
      final y = toScene(Vec3d.unitY);
      final z = toScene(Vec3d.unitZ);
      final determinant = x.dot(y.cross(z));
      expect(determinant, closeTo(1.0, 1e-12));
    });

    test('maps the physics frame onto the scene frame of section 5', () {
      // +x stays right.
      expectVector(toScene(Vec3d.unitX), Vector3(1, 0, 0));
      // The ecliptic north pole (+z) becomes scene up (+y): the solar
      // system is seen from above the ecliptic.
      expectVector(toScene(Vec3d.unitZ), Vector3(0, 1, 0));
      // +y completes the right-handed turn into -z (away from the viewer).
      expectVector(toScene(Vec3d.unitY), Vector3(0, 0, -1));
    });

    test(
      'milestone 2: (1,0,0) and (0,1,0) are a quarter turn apart, '
      'counterclockwise from above',
 () {
        // Section 13: put a planet at physics (1, 0, 0) and another at
        // physics (0, 1, 0), with the camera above. Seen from +y looking
        // down, screen-right is +x and screen-up is -z, so a scene point
        // projects to (x, -z).
        final a = toScene(const Vec3d(1, 0, 0));
        final b = toScene(const Vec3d(0, 1, 0));
        final aRight = a.x, aUp = -a.z;
        final bRight = b.x, bUp = -b.z;

        // Counterclockwise means the cross product of the two screen
        // vectors is positive; a mirrored mapping makes it negative.
        final cross = aRight * bUp - aUp * bRight;
        expect(cross, greaterThan(0),
            reason: 'mirrored mapping: the turn is clockwise');

        // A quarter turn: perpendicular, and equally far from the Sun.
        expect(a.dot(b), closeTo(0, 1e-12));
        expect(a.length, closeTo(b.length, 1e-12));
      },
    );

    test('scales linearly with unitsPerAu', () {
      // toScene multiplies by unitsPerAu, currently 1.0 (section 10.3).
      expect(unitsPerAu, 1.0);
      final p = toScene(const Vec3d(2, 3, 4));
      expectVector(p, Vector3(2 * unitsPerAu, 4 * unitsPerAu, -3 * unitsPerAu));
    });
  });

  group('visualRadius', () {
    test('gives the sizes section 10.3 quotes', () {
      // "a Sun radius near 0.11 units and an Earth radius near 0.01 units"
      expect(visualRadius(696000), closeTo(0.11, 0.005));
      expect(visualRadius(6371), closeTo(0.01, 0.001));
    });

    test('the Sun cap keeps it clear of Mercury\'s orbit at 0.39 AU', () {
      // The cap itself lives in body_node.dart; here: even an absurdly
      // large body must be checked against it before drawing, and the
      // natural Sun radius already sits under it.
      expect(visualRadius(696000), lessThan(maxSunRadius));
      expect(maxSunRadius, lessThan(0.39 * unitsPerAu));
    });
  });
}

void expectVector(Vector3 actual, Vector3 expected) {
  expect(actual.x, closeTo(expected.x, 1e-12), reason: 'x');
  expect(actual.y, closeTo(expected.y, 1e-12), reason: 'y');
  expect(actual.z, closeTo(expected.z, 1e-12), reason: 'z');
}
