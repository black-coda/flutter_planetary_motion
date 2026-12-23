# Planetary motion: architecture and plan

Status: draft 1, 2026-12-13

## 1. Goal

Build a Flutter app that shows orbits in 3D with `flutter_scene`.

1. Simulate two bodies (Sun and one planet, or two stars).
2. Simulate the Sun and the eight planets.
3. Let the planets pull on each other (N-body).

### Out of scope for now

- Moons, asteroids, comets, spacecraft
- Relativity
- Collisions
- Hyperbolic and parabolic orbits
- Mission-grade accuracy

## 2. Decisions

| Topic | Decision | Reason |
|---|---|---|
| Renderer | `flutter_scene` 0.24.6, exact version | The API changes between minor versions. See section 3. |
| Physics | Pure Dart, no Flutter imports | You can test it with `dart test`. |
| Physics engine packages | Do not use Rapier or box3d | They do not model gravity between bodies at this scale. |
| Two-body method | Solve Kepler's equation | It gives the position at any time with no drift. |
| N-body method | Velocity Verlet with a fixed step | It is simple and keeps energy bounded. |
| Precision | `double` for physics | `vector_math` `Vector3` uses 32-bit floats. Use it only for drawing. |
| State management | Riverpod (`flutter_riverpod`) | The controls must rebuild without rebuilding the scene, and the frame loop must read the clock without subscribing to it. |

## 3. flutter_scene notes

Requirements:

- Flutter 3.47.6 or newer. Desktop release builds need 3.47.6.
- Flutter GPU turned on for each native platform. Web needs no setting.

Setup:

```yaml
dependencies:
  flutter_scene: 0.25.1   # no caret
  vector_math: ^2.1.4
```

| Platform | File | Setting |
|---|---|---|
| Android | `AndroidManifest.xml`, inside `<application>` | `<meta-data android:name="io.flutter.embedding.android.EnableFlutterGPU" android:value="true" />` |
| iOS, macOS | `Info.plist` | `<key>FLTEnableFlutterGPU</key><true/>` |
| Windows | `windows/runner/main.cpp` | `project.set_enable_flutter_gpu(true);` |
| Linux | `linux/runner/my_application.cc` | `fl_dart_project_set_enable_flutter_gpu(project, TRUE);` |

During development you can also run `flutter run --enable-flutter-gpu`.

Run `dart run flutter_scene:init` only when you add textures or models.

## 4. Layers

```
UI (widgets, controls, panels)
        |
Controller (clock, play/pause, speed)
        |
Simulation (Dart only: state, propagators, data)
        |
Rendering (flutter_scene nodes, camera, trails)
```

Rules:

1. `sim/` imports no Flutter and no `flutter_scene`.
2. `render/` reads simulation state. It never changes it.
3. UI talks to the controller only.

State lives in two Riverpod providers, both declared in `controller/simulation_controller.dart`:

- `simulationControllerProvider` — the `SimulationController`, created once by the container. Widgets and the scene `ref.read` it; nobody constructs one directly.
- `playbackProvider` — `PlaybackState` (play/pause and days per second). Controls `ref.watch` it to rebuild; the frame loop `ref.read`s it so moving a slider never rebuilds the scene.

`SystemState` is deliberately not a provider. It is mutated in place every frame by `tick`, and a provider there would rebuild the tree sixty times a second.

### Folder layout

```
lib/
  main.dart
  sim/
    vec3d.dart              # 64-bit vector
    constants.dart
    body.dart
    system_state.dart
    propagator.dart         # interface
    kepler_solver.dart
    two_body_propagator.dart
    nbody_propagator.dart
    elements.dart           # elements <-> position and velocity
    julian_date.dart
  data/
    planet_repository.dart
  controller/
    simulation_controller.dart
  render/
    scene_mapping.dart      # physics -> scene coordinates and sizes
    solar_scene.dart        # builds and updates nodes
    body_node.dart
    orbit_line.dart
  ui/
    simulation_page.dart
    control_bar.dart
    body_panel.dart
assets/
  data/planets_j2000.json
  glb/                     # body models: assets/glb/<Body.id>.glb
test/
  sim/
```

## 5. Units and frames

| Quantity | Unit |
|---|---|
| Distance | astronomical unit (AU), 149 597 870 700 m |
| Time | day (86 400 s) |
| Gravity parameter `mu = G*M` | AU³/day² |

Store `mu` for each body. Do not store G and mass separately. JPL measures `GM` much more precisely than G or mass alone.

Conversion: `mu_au = GM_km3s2 * 86400^2 / 149597870.7^3`

| Body | GM (km³/s²), from JPL |
|---|---|
| Sun | 132712440041.279419 |
| Mercury | 22031.868551 |
| Venus | 324858.592000 |
| Earth + Moon | 403503.235625 |
| Mars system | 42828.375816 |
| Jupiter system | 126712764.100000 |
| Saturn system | 37940584.841800 |
| Uranus system | 5794556.400000 |
| Neptune system | 6836527.100580 |

The Earth + Moon row is the sum of 398600.435507 and 4902.800118.

Physics frame: J2000 ecliptic, right-handed, +z to ecliptic north.

Scene frame (0.25.1): right-handed, +x right, +y up, +z toward the viewer, -z forward.

```dart
// render/scene_mapping.dart
Vector3 toScene(Vec3d p) => Vector3(p.x, p.z, -p.y) * unitsPerAu;
```

Swapping y and z alone gives determinant -1 and mirrors the scene in this right-handed world. Negating y as well gives determinant +1, a proper rotation. Orbits then look counterclockwise from above, as they should. Check this on screen in milestone 2.

## 6. Core types

```dart
class Body {
  final String id;
  final String name;
  final double mu;        // AU^3/day^2
  final double radiusKm;  // drawing only
  final int color;
}

class BodyState {
  Vec3d position;         // AU
  Vec3d velocity;         // AU/day
}

class SystemState {
  double jd;              // Julian date
  final List<Body> bodies;
  final List<BodyState> states;  // same order as bodies
}

abstract interface class Propagator {
  /// Move [state] forward (or backward) by [dtDays].
  void advance(SystemState state, double dtDays);
}
```

`TwoBodyPropagator` and `NBodyPropagator` both implement `Propagator`. The renderer does not know which one runs.

## 7. Phase 1: two-body problem

### 7.1 Theory

The relative vector `r = r2 - r1` obeys:

```
r'' = -mu * r / |r|^3,   mu = mu1 + mu2
```

The centre of mass stays at the origin, so:

```
r1 = -(mu2 / mu) * r
r2 =  (mu1 / mu) * r
```

Velocities split the same way. Both bodies move. This is visible when the masses are similar.

### 7.2 Inputs

| Symbol | Meaning |
|---|---|
| `a` | semi-major axis |
| `e` | eccentricity, `0 <= e < 1` |
| `i` | inclination |
| `Ω` | longitude of ascending node |
| `ω` | argument of periapsis |
| `M0` | mean anomaly at the start time |

### 7.3 Position at time t

1. Mean motion: `n = sqrt(mu / a^3)`
2. Mean anomaly: `M = M0 + n * (t - t0)`, wrapped to `[-π, π]`
3. Solve `M = E - e*sin(E)` for `E` with Newton iteration
4. In the orbit plane:
   - `x = a * (cos E - e)`
   - `y = a * sqrt(1 - e^2) * sin E`
   - `vx = -a * n * sin E / (1 - e*cos E)`
   - `vy =  a * n * sqrt(1 - e^2) * cos E / (1 - e*cos E)`
5. Rotate position and velocity by `Rz(Ω) * Rx(i) * Rz(ω)`

Newton step:

```
E = E - (E - e*sin E - M) / (1 - e*cos E)
```

If `M = 0`, return `E = 0`. If `e < 0.8`, start with `E = M`. If not, start with `E = π * sign(M)`. Stop when the change is below `1e-12`. Stop with an error after 50 iterations.

### 7.4 Numerical check

Also run `NBodyPropagator` with the same two bodies and compare. This tests the integrator before phase 2 uses it.

### 7.5 Presets

| Preset | Purpose |
|---|---|
| Circular, equal masses | Shows the barycentre clearly |
| Sun and Earth | `e = 0.0167` |
| Sun and Mercury | `e = 0.206` |
| High eccentricity, `e = 0.9` | Tests the solver |

### 7.6 Done when

- The two bodies move on ellipses around the barycentre.
- The user can change masses, `a`, `e` and `i`.
- Play, pause, reverse and speed work.
- The tests in section 12 pass.

## 8. Phase 2: planets on Kepler orbits

Each planet gets its own two-body orbit around the Sun. The Sun stays at the origin. Planets do not pull on each other.

### 8.1 Data

Use Table 1 (valid 1800 to 2050) from JPL "Approximate Positions of the Planets": https://ssd.jpl.nasa.gov/planets/approx_pos.html

Copy the values and their rates per century into `assets/data/planets_j2000.json`. Copy them from the page. Do not type them from memory.

The table gives `a, e, I, L, ϖ, Ω`. For a date:

```
T = (JD - 2451545.0) / 36525
element = element0 + rate * T
ω = ϖ - Ω
M = L - ϖ      (wrap to -180..180 degrees)
```

Convert degrees to radians. Then use section 7.3.

`ElementsPropagator` can compute this directly from the date. It needs no integration.

### 8.2 Limits

The app must show the date range. Outside 1800 to 2050, show a warning. Table 2 on the same page covers a longer range and needs extra terms.

## 9. Phase 3: N-body

### 9.1 Force

```
a_i = sum over j != i of  mu_j * (r_j - r_i) / |r_j - r_i|^3
```

Cost is O(N²). With 9 bodies this is very small.

### 9.2 Velocity Verlet

```
v += a * h/2
r += v * h
a  = acceleration(r)
v += a * h/2
```

Choose `h`, then split each frame into whole steps:

```dart
final steps = math.max(1, (dt.abs() / maxStep).ceil());
final h = dt / steps;
```

### 9.3 Step size

I ran a two-body test over 100 orbits to measure Verlet.

| Orbit | Step (days) | Max relative energy error | Position error after 100 orbits |
|---|---|---|---|
| Earth | 0.25 | 3.1e-7 | 0.004 AU |
| Mercury | 0.5 | 3.5e-4 | 0.22 AU |
| Mercury | 0.25 | 8.7e-5 | 0.056 AU |
| Mercury | 0.125 | 2.2e-5 | 0.014 AU |
| `e = 0.9`, 10 orbits | 0.25 | 4.6e-2 | 1.98 AU |

Use `maxStep = 0.125` day for the planets. A fixed step fails at high eccentricity. Use N-body mode only for orbits with low eccentricity, such as the planets. For other cases, add an adaptive integrator later.

### 9.4 Initial state

1. Compute heliocentric positions and velocities from the phase 2 elements. Use `mu_sun + mu_planet` for each.
2. Put the Sun at zero with zero velocity.
3. Subtract the `mu`-weighted mean position and velocity from all bodies. The barycentre then stays at the origin.

### 9.5 Speed limit

Allow at most 2000 steps per frame (250 days per frame at 0.125 day). If the user asks for more, cap the speed and say so in the UI. If profiling shows dropped frames, move the integrator to an isolate.

### 9.6 Compare mode

Show phase 2 and phase 3 positions together. Show the distance between them for each planet.

## 10. Rendering

### 10.1 Scene graph

```
Scene
├── camera node (CameraComponent + OrbitCameraController)
├── body node (wrapper: the transform the frame loop moves)
│   └── assets/glb/<Body.id>.glb, or a sphere when there is none
├── orbit lines (PolylineGeometry)
└── trails (TrailComponent)
```

A body is drawn from the model in `assets/glb/<Body.id>.glb` when the app ships one — `sun.glb` and `earth.glb` today — and from a `SphereGeometry` otherwise, so a body whose model has not been authored yet still appears. `render/body_node.dart` holds the map of bodies that have a model, and warns to the console when a listed model then fails to load.

The model arrives at its authored size, so it is scaled to `visualRadius` (section 10.3) and centred on a wrapper node's origin. Both the scale and the centring offset go on the wrapper, never onto the model, so the model's own transform — the Sun's 1000x and its quarter turn — stays as authored; the wrapper is the node the frame loop moves each frame. The Sun still carries the scene's `PointLightComponent`, and a model supplies its own material, so a modelled Sun glows from its emissive texture and a modelled planet is lit by that light.

A camera aims along its node's local -Z with local +Y up; `Node.forward` and directional, spot and rect area lights aim along local -Z too. The default camera sits at (0, 0, 5), and `OrbitCameraController` uses azimuth 0 on the +Z side, where world +X is on the right of the screen.

### 10.2 Frame loop

```dart
SceneView(
  scene,
  onTick: (elapsed, deltaSeconds) {
    // ref.read, not ref.watch: a control change rebuilds the controls only.
    controller.tick(deltaSeconds, ref.read(playbackProvider));  // advance physics
    solarScene.sync(controller.state);                          // copy positions to nodes
  },
)
```

`tick` computes `dtDays = min(deltaSeconds, 0.1) * playback.daysPerSecond`. The limit stops a large jump after the app was paused. It returns immediately when `playback.playing` is false.

Wrap `SceneView` in `CameraControls(controller: ...)` for drag, pinch and scroll.

Assign `node.position = toScene(p)`. Do not edit the value that the getter returns, because it is a copy.

Build geometry and materials after `Scene.initializeStaticResources()` completes.

### 10.3 Scale

True scale does not work. The planets are too small to see.

```dart
const unitsPerAu = 1.0;
double visualRadius(double radiusKm) => 0.004 * math.pow(radiusKm / 1000, 0.5);
```

These give a Sun radius near 0.11 units and an Earth radius near 0.01 units. Tune them on screen. Give the Sun its own cap so it never covers Mercury. Show "sizes not to scale" in the UI.

Add a "log distance" view later if the inner planets look too crowded.

### 10.4 Orbit lines and trails

Orbit line (Kepler modes): sample 256 points at equal steps of `E`, and repeat the first point at the end. Build it once. Rebuild it only when the elements change.

`PolylineGeometry` faces the rendering camera by itself; do not call `updateForCamera(camera, viewSize)`, which is deprecated and does nothing. Get a `Camera` from `cameraComponent.toCamera()` when you need one.

Trail (N-body mode): `TrailComponent` follows a node. Its `lifetime` is in real seconds and it has a `maxPoints` limit. Test it at high simulation speed. If the trail looks jagged, keep your own list of positions and draw it with `PolylineGeometry`.

### 10.5 Light

Put a point light in the Sun node. Point light falloff can leave the outer planets dark. Tune `intensity`, `range` and `falloffExponent`, and add weak ambient light.

## 11. UI

| Area | Controls |
|---|---|
| Bottom bar | Play, pause, reverse, speed (days per second), reset |
| Top | Current date, mode (Two-body, Kepler, N-body) |
| Side panel | Two-body inputs, or selected planet data |
| View | Toggle orbit lines, trails, labels; focus on a body |

Focus on a body: move the camera target to its position each frame.

Labels: draw Flutter widgets over the scene with `camera.worldToScreen`.

## 12. Tests

All tests in `test/sim/` run without a GPU.

| Test | Pass condition |
|---|---|
| Kepler residual, `e` in {0, 0.2, 0.9, 0.99}, many `M` | `\|E - e sin E - M\| < 1e-10` |
| Two-body after one period | Return to start within `1e-9` AU |
| Barycentre | `\|mu1*r1 + mu2*r2\| / mu < 1e-12` AU |
| Energy and angular momentum (analytic) | Relative change `< 1e-10` |
| Verlet vs analytic, Earth, 1 orbit, h = 0.125 | Error `< 2e-5` AU |
| Verlet energy, Mercury, 100 orbits, h = 0.125 | Relative error `< 5e-5` |
| Verlet forward then backward | Return to start within `1e-9` AU |
| Elements to state to elements (`e > 0`, `i > 0`) | Same values within `1e-9` |
| Planet positions on 3 dates | Match JPL Horizons within a tolerance you set from the error table on the approximate positions page |

## 13. Milestones

| # | Work | Result |
|---|---|---|
| 0 | New project, turn on Flutter GPU, draw one sphere on each target device | Toolchain works |
| 1 | `sim/` two-body with tests | Correct numbers, no graphics |
| 2 | Two spheres, orbit lines, camera | Two-body demo |
| 3 | Controls and presets | Phase 1 complete |
| 4 | JSON data, date handling, eight planets | Phase 2 complete |
| 5 | N-body propagator, trails, compare mode | Phase 3 complete |
| 6 | Textures, labels, performance | Finish |

Do milestone 0 first. Flutter GPU is the main risk.

Milestone 2 check: put a planet at physics (1, 0, 0) and another at physics (0, 1, 0), with the camera above. They must be a quarter turn apart, counterclockwise. If not, the mapping is mirrored.

## 14. Risks

| Risk | Action |
|---|---|
| Flutter GPU fails on a device | Test in milestone 0 on real hardware |
| `flutter_scene` breaking changes | Pin the version. Keep engine calls inside `render/`. |
| Float32 jitter when the camera is close to a far planet | Make the focused body the scene origin |
| N-body too slow at high speed | Cap steps, then use an isolate |

## 15. Later ideas

- Saturn rings with `RingGeometry`
- The Moon
- Create a custom system from state vectors
- Load start states from JPL Horizons

## References

- flutter_scene: https://pub.dev/packages/flutter_scene and https://github.com/bdero/flutter_scene
- JPL approximate planet positions: https://ssd.jpl.nasa.gov/planets/approx_pos.html
- JPL GM and AU values: https://ssd.jpl.nasa.gov/astro_par.html
- JPL Horizons: https://ssd.jpl.nasa.gov/horizons/
