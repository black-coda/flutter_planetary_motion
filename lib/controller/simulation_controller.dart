import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:planetary_motion/sim/body.dart';
import 'package:planetary_motion/sim/constants.dart';
import 'package:planetary_motion/sim/elements.dart';
import 'package:planetary_motion/sim/propagator.dart';
import 'package:planetary_motion/sim/system_state.dart';
import 'package:planetary_motion/sim/two_body_propagator.dart';

/// What the clock controls change and what the frame loop reads: whether the
/// simulation advances, and how fast (architecture.md sections 4 and 11).
///
/// Immutable, so [PlaybackNotifier] can notify only the widgets that watch
/// [playbackProvider]. The per-frame `SystemState` deliberately does not live
/// here: it is mutated in place by [SimulationController.tick] and must never
/// trigger a rebuild (section 10.2).
class PlaybackState {
  const PlaybackState({
    required this.playing,
    required this.daysPerSecond,
  });

  /// Whether [SimulationController.tick] advances time at all; the pause
  /// control of section 11 flips this.
  final bool playing;

  /// Simulation days per real second. Negative runs the simulation backwards,
  /// which the reverse control of section 11 will use.
  final double daysPerSecond;

  PlaybackState copyWith({bool? playing, double? daysPerSecond}) =>
      PlaybackState(
        playing: playing ?? this.playing,
        daysPerSecond: daysPerSecond ?? this.daysPerSecond,
      );
}

/// The play, pause and speed controls of section 11.
///
/// The UI writes here with `ref.read(playbackProvider.notifier)` and rebuilds
/// with `ref.watch(playbackProvider)`; the frame loop reads the same provider
/// with `ref.read` so that flipping a control rebuilds the controls and not
/// the scene (architecture.md section 10.2).
class PlaybackNotifier extends Notifier<PlaybackState> {
  @override
  PlaybackState build() => const PlaybackState(
    playing: true,
    daysPerSecond: 10.0,
  );

  void setPlaying(bool playing) => state = state.copyWith(playing: playing);

  void togglePlaying() => setPlaying(!state.playing);

  void setDaysPerSecond(double daysPerSecond) =>
      state = state.copyWith(daysPerSecond: daysPerSecond);
}

/// Play state and speed, shared by the controls and the frame loop
/// (architecture.md section 4).
final playbackProvider =
    NotifierProvider<PlaybackNotifier, PlaybackState>(PlaybackNotifier.new);

/// The clock between the UI and the simulation: the propagator, the system it
/// advances, and the per-frame advance (architecture.md sections 4 and 10.2).
///
/// The UI never constructs this; it comes from [simulationControllerProvider].
/// Play state and speed are [playbackProvider] rather than fields here,
/// because the UI must rebuild when they change while [SimulationController]
/// itself never changes identity. [state] is simulation state that `render/`
/// reads but never changes; the one crossing is section 10.2's frame loop,
/// which calls [tick] from the scene's `onTick` so physics and drawing stay on
/// the same frame.
class SimulationController {
  SimulationController({
    required this.propagator,
    required this.state,
  });

  /// The section 7.5 "Sun and Earth" preset (`e = 0.0167`), the milestone 2
  /// two-body demo (section 13).
  factory SimulationController.sunEarthDemo() {
    final elements = OrbitalElements(
      semiMajorAxisAu: 1.0,
      eccentricity: 0.0167,
      inclinationRad: 0,
      longitudeOfAscendingNodeRad: 0,
      argumentOfPeriapsisRad: 0,
      meanAnomalyAtEpochRad: 0,
      epochJd: julianDateJ2000,
      mu: muSun + muEarthMoon,
    );
    final propagator = TwoBodyPropagator(elements);
    final sun = Body(
      id: 'sun',
      name: 'Sun',
      mu: muSun,
      radiusKm: 696000,
      color: 0xFFFFC733,
    );
    final earth = Body(
      id: 'earth',
      name: 'Earth',
      mu: muEarthMoon,
      radiusKm: 6371,
      color: 0xFF4F86C6,
    );
    return SimulationController(
      propagator: propagator,
      state: propagator.systemAt(julianDateJ2000, body1: sun, body2: earth),
    );
  }

  /// Advances [state] analytically or by integration, as it sees fit
  /// (section 7).
  final Propagator propagator;

  /// The system being simulated. Mutable in place: [tick] moves it forward
  /// and `render/` only reads it (section 4).
  final SystemState state;

  /// Moves the simulation by one frame's worth of time (section 10.2):
  /// `dtDays = min(deltaSeconds, 0.1) * playback.daysPerSecond`.
  ///
  /// [playback] is an argument rather than a field so that this object stays
  /// free of notification: the caller reads [playbackProvider] fresh each
  /// frame, and only widgets watching that provider rebuild when it changes.
  ///
  /// The 0.1 s limit stops a large jump after the app was paused. The
  /// Kepler propagators evaluate at the target date, so the step size
  /// affects only how often they are asked, while the N-body propagator
  /// integrates across the interval and genuinely depends on it.
  void tick(double deltaSeconds, PlaybackState playback) {
    if (!playback.playing) return;
    final dtDays = math.min(deltaSeconds, 0.1) * playback.daysPerSecond;
    if (dtDays == 0) return;
    propagator.advance(state, dtDays);
  }

  /// The Kepler elements behind [state] when the propagator evaluates them
  /// analytically (two-body and Kepler modes, section 7), or null for the
  /// N-body propagator, whose orbit lines would have to be rebuilt from
  /// positions instead.
  OrbitalElements? get elements =>
      propagator is TwoBodyPropagator
          ? (propagator as TwoBodyPropagator).elements
          : null;
}

/// Owned by the provider container for the app's lifetime; the UI and the
/// scene both read it, nothing else creates one (architecture.md section 4).
final simulationControllerProvider = Provider<SimulationController>(
  (ref) => SimulationController.sunEarthDemo(),
);
