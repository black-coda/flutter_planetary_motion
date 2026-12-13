import 'package:material_ui/material_ui.dart';
import 'package:planetary_motion/render/solar_scene.dart';

void main() {
  runApp(const PlanetaryMotionApp());
}

class PlanetaryMotionApp extends StatelessWidget {
  const PlanetaryMotionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Planetary Motion',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      // Space is black, and the scene view is transparent while it loads.
      home: const ColoredBox(
        color: Colors.black,
        child: SolarSceneView(),
      ),
    );
  }
}
