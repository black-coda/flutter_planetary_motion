import 'dart:math' as math;

import 'package:planetary_motion/sim/vec3d.dart';
import 'package:vector_math/vector_math.dart' show Vector3;

/// Number of scene units per astronomical unit.
const double unitsPerAu = 1.0;

/// Maximum visual radius of the Sun in scene units.
/// this cap keeps it from ever covering Mercury's orbit at 0.39 AU
const double maxSunRadius = 0.15;

/// Converts ecliptic J2000 physics coordinates to scene coordinates.
///
/// Physics frame:
/// - +X: Vernal equinox.
/// - +Y: Ecliptic plane.
/// - +Z: North ecliptic pole.
///
/// flutter_scene frame:
/// - +X: Right.
/// - +Y: Up.
/// - +Z: Towards the viewer.
///
/// This is a proper rotation. It preserves handedness.
Vector3 toScene(Vec3d p) {
  return Vector3(p.x, p.z, -p.y) * unitsPerAu;
}

/// Calculates an exaggerated visual radius.
///
/// This is a rendering value, not a physical radius.
double visualRadius(double radiusKm) {
  return 0.004 * math.sqrt(radiusKm / 1000);
}
