import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:planetary_motion/render/scene_mapping.dart';
import 'package:planetary_motion/sim/elements.dart';
import 'package:planetary_motion/sim/vec3d.dart';
import 'package:vector_math/vector_math.dart' show Vector3;

/// Number of points used to approximate the orbital path.
const int orbitSamples = 256;

/// Generates a visual representation of an elliptical orbit.
///
/// The orbital elements define the shape and orientation of the orbit.
///
/// The path is calculated directly from the eccentric anomaly.
/// It does not require numerical integration or repeated Kepler solving.
///
/// [scale] changes the displayed orbit size only.
/// It does not modify the physical orbital elements.
///
/// [width] is measured in [widthMode] units. The default is screen pixels,
/// so the line keeps one on-screen thickness however far the camera zooms;
/// pass [PolylineWidthMode.worldUnits] for a distance in scene units, where
/// the line thins out as the camera pulls back.
///
/// [colour] is authored in sRGB, the same convention as `Body.color`, and
/// [UnlitMaterial.setBaseColor] converts it to the linear values the
/// material works in.
///
/// The path is built in the physics frame, ecliptic J2000, and mapped into
/// the scene frame by [toScene] (architecture.md sections 5 and 10.4), so
/// it stays under the bodies rather than repeating that mapping here.
Node orbitLine(
  OrbitalElements elements, {
  double scale = 1.0,
  Rgba colour = const Rgba.fromArgb32(0xFF5999FF),
  double width = 2.0,
  PolylineWidthMode widthMode = PolylineWidthMode.screenPixels,
  int samples = orbitSamples,
}) {
  if (samples < 3) {
    throw ArgumentError.value(
      samples,
      'samples',
      'At least three samples are required.',
    );
  }

  if (!scale.isFinite || scale <= 0) {
    throw ArgumentError.value(
      scale,
      'scale',
      'Scale must be finite and greater than zero.',
    );
  }

  if (!width.isFinite || width <= 0) {
    throw ArgumentError.value(
      width,
      'width',
      'Width must be finite and greater than zero.',
    );
  }

  final a = elements.semiMajorAxisAu;
  final e = elements.eccentricity;

  final sqrtOneMinusESquared = math.sqrt(1.0 - e * e);

  final points = <Vector3>[];

  for (var k = 0; k < samples; k++) {
    // Eccentric anomaly covers one complete revolution.
    final eccentricAnomaly = 2.0 * math.pi * k / samples;

    final cosE = math.cos(eccentricAnomaly);
    final sinE = math.sin(eccentricAnomaly);

    // Position in the perifocal coordinate system.
    //
    // X points towards periapsis.
    // Y is in the direction of orbital motion at periapsis.
    // Z is perpendicular to the orbital plane.
    final perifocalPosition = Vec3d(
      a * (cosE - e),
      a * sqrtOneMinusESquared * sinE,
      0.0,
    );

    // Convert from the orbital plane to ecliptic J2000.
    //
    // The same three rotations, in the same order, as
    // OrbitalElements.stateAt (section 6), so the line and the body it
    // belongs to can never disagree about where the orbit is.
    //
    // 1. Argument of periapsis.
    // 2. Inclination.
    // 3. Longitude of ascending node.
    final eclipticPosition = perifocalPosition
        .rotatedZ(elements.argumentOfPeriapsisRad)
        .rotatedX(elements.inclinationRad)
        .rotatedZ(elements.longitudeOfAscendingNodeRad);

    // Physics frame to scene frame (section 5), then the share of the
    // relative orbit this body actually sweeps out (section 7.1).
    points.add(toScene(eclipticPosition) * scale);
  }

  // Close the orbital path: PolylineGeometry draws an open polyline, and
  // the eccentric anomaly stops just short of a full turn.
  points.add(points.first.clone());

  return Node(
    name: 'orbit',
    mesh: Mesh(
      PolylineGeometry(points, width: width, widthMode: widthMode),
      UnlitMaterial()..setBaseColor(colour),
    ),
  );
}
