# planetary_motion

Flutter app that draws planetary orbits in 3D with `flutter_scene`. `architecture.md` is the plan and the source of truth for structure, physics and milestones — read §4 (layers), §5 (units) and §6 (core types) before changing anything.

## Commands

- `flutter analyze` — baseline is clean; keep it that way.
- `dart test test/sim/` — fast loop for physics. Sim tests use `package:test`, not `flutter_test`, because `lib/sim/` is pure Dart. `test/render/scene_mapping_test.dart` is pure too and runs the same way.
- `flutter test` — everything, including `test/widget_test.dart`.
- `flutter run -d macos` / `flutter build web` — the only two targets that exist (`macos/` and `web/`). Don't add platform folders unasked.

## Non-negotiable constraints

- **`flutter_scene: 0.25.1`, exact, no caret.** Minor releases can flip world handedness — 0.25.0 did — and `render/scene_mapping.dart`'s `toScene` is written for the right-handed 0.25.x frame. If you bump, re-verify §5's mapping and the §13 milestone 2 mirrored check before trusting anything on screen.
- **Layer rule (`architecture.md` §4):** `sim/` imports nothing from Flutter, `flutter_scene` or `vector_math` — use `Vec3d`. `render/` reads sim state and never mutates it. UI talks to the controller only.
- **State is Riverpod (`flutter_riverpod` ^3.5.0), manual providers, no codegen.** Two providers, both in `controller/simulation_controller.dart`: `simulationControllerProvider` (the engine, app-scoped) and `playbackProvider` (play/pause + days per second). The frame loop **`ref.read`s `playbackProvider`** — never `ref.watch` inside `onTick`, or every slider tick rebuilds the scene. `SystemState` is not a provider: it is mutated in place by `tick`, and wrapping it would rebuild the tree every frame.
- **Units:** AU, days, `mu` in AU³/day². `Vec3d` is double-precision on purpose; `vector_math`'s `Vector3` is float32 and belongs in `render/` only.
- **JPL numbers are copied from https://ssd.jpl.nasa.gov/astro_par.html, never from memory.** Conversion: `mu = GM * 86400² / 149597870.7³`, already in `constants.dart`.
- Doc comments use British spelling (`normalise`, `colour`, `barycentre`) and cite `architecture.md` section numbers.

## Where things stand

- Milestone 0 done: `render/solar_scene.dart` draws a sun sphere with an orbit camera. `Scene()` is constructed inside a try/catch because it throws without Impeller (macOS needs `FLTEnableFlutterGPU`, already set in `macos/Runner/Info.plist`).
- `sim/` foundation is done and tested: `Vec3d`, `Body`/`BodyState`, `SystemState`, `Propagator` (date-driven `advance(state, dtDays)`), `OrbitalElements.stateAt`/`fromState`, `solveKepler`, `toJulianDate`/`toCalendarDate`.
- Milestone 1 done: `two_body_propagator.dart` and `nbody_propagator.dart` are implemented, with `test/sim/two_body_propagator_test.dart` and `test/sim/nbody_propagator_test.dart` covering the §12 rows (78 sim tests green).
- Milestone 2 written, not yet verified on screen: `render/scene_mapping.dart` (`toScene` for the right-handed 0.25.1 frame), `render/body_node.dart`, `render/orbit_line.dart`, `controller/simulation_controller.dart`, and `solar_scene.dart` wiring two bodies plus an orbit line through §10.2's frame loop. The §13 mirrored check is machine-covered by `test/render/scene_mapping_test.dart`; the on-screen half (camera above, quarter turn counterclockwise) still needs a `flutter run`.
- State management is Riverpod: `main.dart` wraps the app in `ProviderScope`, `SolarSceneView` is a `ConsumerStatefulWidget` that reads the controller and playback providers, and `SimulationController.tick(deltaSeconds, playback)` takes `PlaybackState` as an argument instead of holding `playing`/`daysPerSecond` as fields.
- Still empty placeholders from the §4 layout: `data/`, `ui/` (`simulation_page.dart`, `control_bar.dart`, `body_panel.dart`). Fill them, don't delete them.
- Bodies are drawn from `assets/glb/<Body.id>.glb` where `render/body_node.dart` lists one (`sun.glb`, `earth.glb`), scaled to `visualRadius` on a wrapper node, and from a sphere otherwise. Both models are ~500 units across as authored, so the fit is measured from `combinedWorldBounds` rather than hard-coded. **Not yet seen on screen** — it needs a `flutter run`.
- `assets/data/planets_j2000.json` is empty and **not registered in `pubspec.yaml`** — the `assets:` block now lists `assets/glb/` only. Add the JSON to that block before loading it.

## Gotchas

- `main.dart` imports `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`. Match that in new UI code.
- Widget tests can't exercise real rendering — there is no Impeller under `flutter test`. Real behaviour is verified in `dart test test/sim/`; keep physics tests there. Loading a `.glb` is the same case: `Node.fromGlbAsset` needs a GPU and hangs forever without one, which is why `flutter_scene`'s own tests carry `skip: noGpu`. Don't write a test that loads `assets/glb/`; verify it with `flutter run -d macos`.
- `OrbitalElements` validates with `assert`, so bad values are only rejected in debug/test builds. Validate JSON input where it is parsed.
- `fromState` throws `ArgumentError` for unbound orbits or zero angular momentum. A circular orbit has no periapsis, so `meanAnomalyAtEpochRad` does not round trip when `e == 0`; §12 scopes the round trip to `e > 0, i > 0`.
- Keep `BodyState.copyState` — it was added by hand; `copy()` is what the sim uses.
