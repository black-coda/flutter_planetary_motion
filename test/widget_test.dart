import 'package:flutter_test/flutter_test.dart';

import 'package:planetary_motion/main.dart';
import 'package:planetary_motion/render/solar_scene.dart';

void main() {
  testWidgets('app mounts the scene view', (WidgetTester tester) async {
    await tester.pumpWidget(const PlanetaryMotionApp());

    // The scene view owns its own loading state, so it is present from the
    // first frame whether or not the engine's static resources are ready.
    expect(find.byType(SolarSceneView), findsOneWidget);
  });
}
