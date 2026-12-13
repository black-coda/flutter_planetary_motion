import 'package:flutter/widgets.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' show Vector3, Vector4;

class SolarSceneView extends StatefulWidget {
  const SolarSceneView({super.key});

  @override
  State<SolarSceneView> createState() => _SolarSceneViewState();
}

class _SolarSceneViewState extends State<SolarSceneView> {
  Scene? _scene;
  late final OrbitCameraController _orbit;

  Object? _error;

  @override
  void initState() {
    super.initState();
    _orbit = OrbitCameraController(
      target: Vector3.zero(),
      distance: 4.0,
      polar: 0.3,
    );
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final scene = Scene();
      await Scene.initializeStaticResources();

      scene
        ..add(_buildCameraNode())
        ..add(_buildSunNode());

      if (mounted) setState(() => _scene = scene);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  Node _buildCameraNode() {
    return Node(name: 'camera')
      ..addComponent(CameraComponent(activateOnMount: true))
      ..addComponent(_orbit);
  }

  Node _buildSunNode() {
    return Node(
      name: 'sun',
      mesh: Mesh(
        SphereGeometry(radius: 0.2),
        UnlitMaterial()..baseColorFactor = Vector4(1.0, 0.78, 0.30, 1.0),
      ),
    );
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
      child: SizedBox.expand(child: SceneView(scene)),
    );
  }
}
