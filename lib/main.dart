import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planetary_motion/render/solar_scene.dart';

void main() {
  // The provider container owns the simulation controller for the app's
  // lifetime; the UI and the scene both read it from here (architecture.md
  // section 4).
  runApp(const ProviderScope(child: PlanetaryMotionApp()));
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
      home: ColoredBox(
        color: Colors.black,
        child: SolarSceneView(),
      ),
    );
  }
}
