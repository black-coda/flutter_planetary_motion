import 'dart:math' as math;

import 'package:planetary_motion/sim/vec3d.dart';
import 'package:test/test.dart';

void main() {
  group('arithmetic', () {
    test('adds, subtracts, scales and divides', () {
      const a = Vec3d(1, 2, 3);
      const b = Vec3d(-4, 5, 0.5);

      expect(a + b, const Vec3d(-3, 7, 3.5));
      expect(a - b, const Vec3d(5, -3, 2.5));
      expect(a * 2, const Vec3d(2, 4, 6));
      expect(a / 4, const Vec3d(0.25, 0.5, 0.75));
      expect(-a, const Vec3d(-1, -2, -3));
    });

    test('knows its own length', () {
      const v = Vec3d(3, 4, 0);
      expect(v.lengthSquared, 25);
      expect(v.length, 5);
      expect(Vec3d.zero.length, 0);
    });

    test('measures distance to another vector', () {
      const a = Vec3d(1, 1, 1);
      const b = Vec3d(4, 5, 5);
      expect(a.distanceTo(b), closeTo(math.sqrt(41), 1e-15));
      expect(a.distanceTo(a), 0);
    });
  });

  group('dot and cross', () {
    test('dot product', () {
      expect(Vec3d.unitX.dot(Vec3d.unitY), 0);
      expect(const Vec3d(1, 2, 3).dot(const Vec3d(4, 5, 6)), 32);
    });

    test('cross product follows the right-hand rule', () {
      expect(Vec3d.unitX.cross(Vec3d.unitY), Vec3d.unitZ);
      expect(Vec3d.unitY.cross(Vec3d.unitX), -Vec3d.unitZ);
      expect(Vec3d.unitY.cross(Vec3d.unitZ), Vec3d.unitX);
      expect(
        const Vec3d(1, 2, 3).cross(const Vec3d(4, 5, 6)),
        const Vec3d(-3, 6, -3),
      );
    });

    test('cross product is perpendicular to both inputs', () {
      const a = Vec3d(1.5, -2, 0.25);
      const b = Vec3d(-0.5, 3, 7);
      final c = a.cross(b);
      expect(c.dot(a), closeTo(0, 1e-15));
      expect(c.dot(b), closeTo(0, 1e-15));
    });
  });

  group('normalising', () {
    test('scales to unit length', () {
      final v = Vec3d.zero + const Vec3d(0, 3, 4);
      expect(v.normalized(), const Vec3d(0, 0.6, 0.8));
      expect(Vec3d.unitZ.normalized(), Vec3d.unitZ);
    });

    test('refuses a zero-length vector rather than returning NaN', () {
      expect(
        () => Vec3d.zero.normalized(),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('rotation', () {
    test('rotates about Z, right-hand rule', () {
      final result = Vec3d.unitX.rotatedZ(math.pi / 2);
      expect(result.x, closeTo(0, 1e-15));
      expect(result.y, closeTo(1, 1e-15));
      expect(result.z, closeTo(0, 1e-15));
    });

    test('rotates about X, right-hand rule', () {
      final result = Vec3d.unitY.rotatedX(math.pi / 2);
      expect(result.x, closeTo(0, 1e-15));
      expect(result.y, closeTo(0, 1e-15));
      expect(result.z, closeTo(1, 1e-15));
    });

    test('rotates about Y, right-hand rule', () {
      final result = Vec3d.unitX.rotatedY(math.pi / 2);
      expect(result.x, closeTo(0, 1e-15));
      expect(result.y, closeTo(0, 1e-15));
      expect(result.z, closeTo(-1, 1e-15));
    });

    test('preserves length', () {
      const v = Vec3d(1, 2, 3);
      expect(v.rotatedX(0.7).length, closeTo(v.length, 1e-14));
      expect(v.rotatedY(-1.3).length, closeTo(v.length, 1e-14));
      expect(v.rotatedZ(2.9).length, closeTo(v.length, 1e-14));
    });

    test('a full turn returns the original', () {
      const v = Vec3d(1, 2, 3);
      expect(v.rotatedZ(2 * math.pi).x, closeTo(v.x, 1e-14));
      expect(v.rotatedZ(2 * math.pi).y, closeTo(v.y, 1e-14));
      expect(v.rotatedZ(2 * math.pi).z, closeTo(v.z, 1e-14));
    });
  });

  group('equality', () {
    test('compares componentwise', () {
      expect(const Vec3d(1, 2, 3), const Vec3d(1, 2, 3));
      expect(const Vec3d(1, 2, 3) == const Vec3d(1, 2, 3.5), isFalse);
      final Object notAVector = 'not a vector';
      expect(const Vec3d(1, 2, 3) == notAVector, isFalse);
      expect(const Vec3d(1, 2, 3).hashCode,
          const Vec3d(1, 2, 3).hashCode);
    });

    test('reads back in toString', () {
      expect(const Vec3d(1, 2, 3).toString(), 'Vec3d(1.0, 2.0, 3.0)');
    });
  });
}
