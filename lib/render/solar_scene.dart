import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_scene/scene.dart';
import 'package:planetary_motion/controller/simulation_controller.dart';
import 'package:planetary_motion/render/body_node.dart';
import 'package:planetary_motion/render/orbit_line.dart';
import 'package:planetary_motion/render/scene_mapping.dart';
import 'package:planetary_motion/sim/system_state.dart';
import 'package:vector_math/vector_math.dart' show Vector3;

/// The two-body demo scene: Sun, planet, and the planet's orbit line
/// (architecture.md section 10.1, milestone 2).
///
/// Reads its [SimulationController] and [PlaybackState] from the providers
/// rather than taking them as constructor arguments, so `main` and the widget
/// test need not thread them through (section 4).
class SolarSceneView extends ConsumerStatefulWidget {
  const SolarSceneView({super.key});

  @override
  ConsumerState<SolarSceneView> createState() => _SolarSceneViewState();
}

class _SolarSceneViewState extends ConsumerState<SolarSceneView> {
  Scene? _scene;
  late final OrbitCameraController _orbit;

  /// Read once in [_initialize] and kept: the provider is app-scoped and its
  /// value never changes, so the scene has no reason to re-read it.
  late final SimulationController _controller;

  /// One node per body, parallel to [SystemState.bodies] (section 10.1).
  List<Node> _bodyNodes = const [];

  Object? _error;

  @override
  void initState() {
    super.initState();
    _orbit = OrbitCameraController(
      target: Vector3.zero(),
      distance: 4.0,
      // Level with the target would show the ecliptic edge-on; 0.9 rad
      // raises the eye enough to see the orbit ellipse (section 10.1:
      // azimuth 0 sits on the +z side, where world +x is screen-right).
      polar: 0.9,
    );
    _initialize();
  }

  Future<void> _initialize() async {
    // Safe before the first await: ref.read does not subscribe, and the
    // provider is app-scoped, so this is the same object for the app's life.
    _controller = ref.read(simulationControllerProvider);
    try {
      final scene = Scene();
      await Scene.initializeStaticResources();

      final state = _controller.state;
      // The demo system is Sun first, planet second (section 7.1); the
      // light source is the first body. Bodies are awaited one at a time:
      // each may be loading its model out of assets/glb/ (section 10.1).
      final nodes = <Node>[];
      for (var i = 0; i < state.bodies.length; i++) {
        nodes.add(await bodyNode(state.bodies[i], isSun: i == 0));
      }

      scene.add(_buildCameraNode());
      for (final node in nodes) {
        scene.add(node);
      }

      // One orbit line, built once from the elements (section 10.4). The
      // line is the relative orbit scaled to the planet's share of it —
      // the Sun's own ellipse is its planet's share the other way round
      // and is far too small to see (section 7.1).
      final elements = _controller.elements;
      if (elements != null) {
        scene.add(
          orbitLine(
            elements,
            scale: state.bodies[0].mu / elements.mu,
            // Screen pixels (orbitLine's default widthMode), not scene
            // units: 0.5 would be sub-pixel and shimmer as the camera
            // orbits, so give the line a solid pixel to draw in.
            width: 1.5,
          ),
        );
      }

      // Weak ambient fill so the night side is not black (section 10.5).
      scene.hemisphereLight = HemisphereLight(intensity: 0.2);

      _bodyNodes = nodes;
      _sync(state); // positions before the first frame, not after it
      if (mounted) setState(() => _scene = scene);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  /// Copies simulation positions onto the nodes (section 10.2).
  ///
  /// `node.position` is a setter; its getter returns a copy, so the whole
  /// value is assigned back rather than edited in place.
  void _sync(SystemState state) {
    for (var i = 0; i < _bodyNodes.length; i++) {
      _bodyNodes[i].position = toScene(state.states[i].position);
    }
  }

  Node _buildCameraNode() {
    return Node(name: 'camera')
      ..addComponent(CameraComponent(activateOnMount: true))
      ..addComponent(_orbit);
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    if (error != null) {
      return Center(child: Text('Scene failed to start: $error'));
    }
    final scene = _scene;
    if (scene == null) return const SizedBox.expand();

    return CameraControls(
      controller: _orbit,
      child: SizedBox.expand(
        child: SceneView(
          scene,
          // Section 10.2: advance the physics and copy the result to the
          // nodes in the same frame, so the two can never disagree.
          //
          // ref.read, not ref.watch: playback changes must rebuild the
          // controls, not tear down and rebuild this scene every time a
          // slider moves. Only this closure re-reads the value.
          onTick: (elapsed, deltaSeconds) {
            _controller.tick(deltaSeconds, ref.read(playbackProvider));
            _sync(_controller.state);
          },
        ),
      ),
    );
  }
}
