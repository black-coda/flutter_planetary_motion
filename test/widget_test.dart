import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:planetary_motion/main.dart';
import 'package:planetary_motion/render/solar_scene.dart';

void main() {
  testWidgets('app mounts the scene view', (WidgetTester tester) async {
    // ProviderScope supplies simulationControllerProvider; a test that needs
    // a particular controller overrides it here instead of passing one in.
    await tester.pumpWidget(const ProviderScope(child: PlanetaryMotionApp()));

    // The scene view owns its own loading state, so it is present from the
    // first frame whether or not the engine's static resources are ready.
    expect(find.byType(SolarSceneView), findsOneWidget);
  });
}
