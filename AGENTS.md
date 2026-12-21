# planetary_motion

Flutter app that draws planetary orbits in 3D with `flutter_scene`. `architecture.md` is the plan and the source of truth for structure, physics and milestones — read §4 (layers), §5 (units) and §6 (core types) before changing anything.

## Commands

- `flutter analyze` — baseline is clean; keep it that way.
- `dart test test/sim/` — fast loop for physics. Sim tests use `package:test`, not `flutter_test`, because `lib/sim/` is pure Dart.
- `flutter test` — everything, including `test/widget_test.dart`.
- `flutter run -d macos` / `flutter build web` — the only two targets that exist (`macos/` and `web/`). Don't add platform folders unasked.

## Non-negotiable constraints

- **`flutter_scene: 0.24.6`, exact, no caret.** 0.25.0 flips world handedness, which would invalidate the y/z swap `render/` relies on. Don't bump it.
- **Layer rule (`architecture.md` §4):** `sim/` imports nothing from Flutter, `flutter_scene` or `vector_math` — use `Vec3d`. `render/` reads sim state and never mutates it. UI talks to the controller only.
- **Units:** AU, days, `mu` in AU³/day². `Vec3d` is double-precision on purpose; `vector_math`'s `Vector3` is float32 and belongs in `render/` only.
- **JPL numbers are copied from https://ssd.jpl.nasa.gov/astro_par.html, never from memory.** Conversion: `mu = GM * 86400² / 149597870.7³`, already in `constants.dart`.
- Doc comments use British spelling (`normalise`, `colour`, `barycentre`) and cite `architecture.md` section numbers.

## Where things stand

- Milestone 0 done: `render/solar_scene.dart` draws a sun sphere with an orbit camera. `Scene()` is constructed inside a try/catch because it throws without Impeller (macOS needs `FLTEnableFlutterGPU`, already set in `macos/Runner/Info.plist`).
- `sim/` foundation is done and tested: `Vec3d`, `Body`/`BodyState`, `SystemState`, `Propagator` (date-driven `advance(state, dtDays)`), `OrbitalElements.stateAt`/`fromState`, `solveKepler`, `toJulianDate`/`toCalendarDate`.
- `two_body_propagator.dart` and `nbody_propagator.dart` are **empty on purpose** — milestone 1 fills them. The other files under `controller/`, `data/`, `ui/` and most of `render/` are empty placeholders from the layout in §4: fill them, don't delete them.
- `assets/data/planets_j2000.json` is empty and **not registered in `pubspec.yaml`** (the `assets:` block is still commented out). Register it before loading it.

## Gotchas

- `main.dart` imports `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`. Match that in new UI code.
- Widget tests can't exercise real rendering — there is no Impeller under `flutter test`. Real behaviour is verified in `dart test test/sim/`; keep physics tests there.
- `OrbitalElements` validates with `assert`, so bad values are only rejected in debug/test builds. Validate JSON input where it is parsed.
- `fromState` throws `ArgumentError` for unbound orbits or zero angular momentum. A circular orbit has no periapsis, so `meanAnomalyAtEpochRad` does not round trip when `e == 0`; §12 scopes the round trip to `e > 0, i > 0`.
- Keep `BodyState.copyState` — it was added by hand; `copy()` is what the sim uses.
