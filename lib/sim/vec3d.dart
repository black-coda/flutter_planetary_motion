import 'dart:math' as math;

/// A three-dimensional vector in double precision.
///
/// The simulation layer uses this instead of `vector_math`'s `Vector3`, which
/// is single precision (architecture.md section 2). `vector_math` stays in
/// `render/`, where its precision is enough to draw with.
///
/// Instances are immutable: advancing a body replaces its vector rather than
/// editing it.
final class Vec3d {
  const Vec3d(this.x, this.y, this.z);

  static const Vec3d zero = Vec3d(0, 0, 0);

  static const Vec3d unitX = Vec3d(1, 0, 0);
  static const Vec3d unitY = Vec3d(0, 1, 0);
  static const Vec3d unitZ = Vec3d(0, 0, 1);

  final double x;
  final double y;
  final double z;

  Vec3d operator +(Vec3d other) =>
      Vec3d(x + other.x, y + other.y, z + other.z);

  Vec3d operator -(Vec3d other) =>
      Vec3d(x - other.x, y - other.y, z - other.z);

  Vec3d operator -() => Vec3d(-x, -y, -z);

  Vec3d operator *(double scalar) => Vec3d(x * scalar, y * scalar, z * scalar);

  Vec3d operator /(double scalar) => Vec3d(x / scalar, y / scalar, z / scalar);

  /// Squared magnitude. Prefer it over [length] when only comparing distances.
  double get lengthSquared => x * x + y * y + z * z;

  double get length => math.sqrt(lengthSquared);

  double dot(Vec3d other) => x * other.x + y * other.y + z * other.z;

  /// Right-hand-rule cross product.
  Vec3d cross(Vec3d other) => Vec3d(
        y * other.z - z * other.y,
        z * other.x - x * other.z,
        x * other.y - y * other.x,
      );

  /// This vector scaled to unit length.
  ///
  /// Throws rather than returning NaN, because a zero-length vector reaching a
  /// normalisation is always a bug upstream.
  Vec3d normalized() {
    final magnitude = length;
    if (magnitude == 0) {
      throw ArgumentError('cannot normalise a zero-length vector');
    }
    return this / magnitude;
  }

  double distanceTo(Vec3d other) => (this - other).length;


  /// Rotation in 3D.
  /// Ref: https://en.wikipedia.org/wiki/Rotation_matrix

  /// Rotates about the +X axis by [radians], right-hand rule.
  Vec3d rotatedX(double radians) {
    final c = math.cos(radians);
    final s = math.sin(radians);
    return Vec3d(x, y * c - z * s, y * s + z * c);
  }

  /// Rotates about the +Y axis by [radians], right-hand rule.
  Vec3d rotatedY(double radians) {
    final c = math.cos(radians);
    final s = math.sin(radians);
    return Vec3d(x * c + z * s, y, -x * s + z * c);
  }

  /// Rotates about the +Z axis by [radians], right-hand rule.
  Vec3d rotatedZ(double radians) {
    final c = math.cos(radians);
    final s = math.sin(radians);
    return Vec3d(x * c - y * s, x * s + y * c, z);
  }

  @override
  bool operator ==(Object other) =>
      other is Vec3d && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() => 'Vec3d($x, $y, $z)';
}
