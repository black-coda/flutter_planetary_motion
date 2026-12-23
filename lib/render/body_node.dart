import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_scene/scene.dart';
import 'package:planetary_motion/render/scene_mapping.dart';
import 'package:planetary_motion/sim/body.dart';
import 'package:vector_math/vector_math.dart' show Vector3, Vector4;

/// Bodies the app ships a `.glb` for, keyed by [Body.id] (section 10.1).
///
/// A body absent from this map is drawn as a sphere, which is the normal
/// case for a body whose model has not been authored yet; a body present
/// here whose model then fails to load is a real fault and says so.
const _models = <String, String>{
  'sun': 'assets/glb/sun.glb',
  'earth': 'assets/glb/earth.glb',
};

/// Builds the node for one [Body] (architecture.md section 10.1).
///
/// The Sun is drawn unlit — it is its own light source — and carries the
/// scene's point light (section 10.5). Every other body is lit by that
/// light, so [isSun] is an explicit argument rather than something inferred
/// from the body's id: any body can be the light source in a two-body
/// preset.
///
/// Where a model exists it is used, scaled to the same
/// [visualRadius] the sphere would have had; where one does not, the sphere
/// is built instead. Colours arrive as packed ARGB from [Body.color];
/// `setBaseColor` decodes them from sRGB to the linear values the lighting
/// maths works in.
Future<Node> bodyNode(Body body, {bool isSun = false}) async {
  final radius = isSun
      // ? math.min(visualRadius(body.radiusKm), maxSunRadius)
      ? visualRadius(body.radiusKm)
      : visualRadius(body.radiusKm);

  final model = await _modelNode(body, radius);
  final node = model ?? _sphereNode(body, radius, isSun: isSun);
  node.name = body.id;

  if (isSun) {
    node.addComponent(
      PointLightComponent(
        PointLight(
          // color: Vector3(1.0, 0.95, 0.85),
          // // Radiance at unit distance; the inverse-square law above does
          // // the rest. Tune on screen (section 10.5).
          // intensity: 5.0,
          // // 0 means no cutoff: pure inverse-square falloff to infinity, so
          // // distant bodies are dim but never fully dark (section 10.5).
          // range: 0.0,
          // falloffExponent: 2.0,
          color: Vector3(
            1.0,
            0.94,
            0.84,
          ), // Near-white in vacuum (no atmosphere tint)
          intensity: 250.0,
          range: 0.0, // Infinite reach
          falloffExponent: 1.5,
        ),
      ),
    );
  }

  return node;
}

/// The [body]'s model fitted to [radius], or null when it has none.
Future<Node?> _modelNode(Body body, double radius) async {
  final assetPath = _models[body.id];
  if (assetPath == null) return null;

  final Node model;
  try {
    model = await Node.fromGlbAsset(assetPath);
  } catch (error) {
    debugPrint(
      '$assetPath failed to load ($error); drawing ${body.id} as a sphere.',
    );
    return null;
  }

  final fitted = _fitModel(model, radius);
  if (fitted == null) {
    debugPrint(
      '$assetPath has no measurable bounds; drawing ${body.id} as a sphere.',
    );
  }
  return fitted;
}

/// Centres [model] on the origin and scales it so its largest extent is
/// [radius] scene units, returning a wrapper node that carries both; null
/// when the model's bounds cannot be measured.
///
/// The scale and the centring offset go on the wrapper rather than onto
/// [model] itself, so the model's own transform — the Sun's 1000x and its
/// quarter turn — stays exactly as authored. The wrapper is the node the
/// frame loop moves each frame (section 10.2), so the model's transform is
/// written once here and never again.
Node? _fitModel(Node model, double radius) {
  final bounds = model.combinedWorldBounds;
  if (bounds == null) return null;

  // Translation shifts a world-space box by exactly itself, so subtracting
  // the box's centre from the model's translation lands that centre on the
  // origin whatever rotation the model carries.
  final size = bounds.max - bounds.min;
  final largest = math.max(size.x, math.max(size.y, size.z));
  if (!(largest > 0)) return null;
  final centre = (bounds.max + bounds.min) * 0.5;
  model.position = model.position - centre;

  return Node()
    ..scale = Vector3.all(2 * radius / largest)
    ..add(model);
}

/// The sphere node for a body with no model (section 10.1).
Node _sphereNode(Body body, double radius, {required bool isSun}) {
  final colour = Rgba.fromArgb32(body.color);
  return Node(
    mesh: Mesh(
      SphereGeometry(radius: radius),
      isSun
          // The Sun's surface is black and its emissive term alone carries
          // the light, tuned bright enough to read against space.
          ? (PhysicallyBasedMaterial()
              ..baseColorFactor = Vector4(0.0, 0.0, 0.0, 1.0)
              ..emissiveFactor = Vector4(4.0, 2.8, 1.4, 1.0))
          : (PhysicallyBasedMaterial()..setBaseColor(colour)),
    ),
  );
}
