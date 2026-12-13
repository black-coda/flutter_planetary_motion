import 'system_state.dart';

/// Advances a [SystemState] forward in time (architecture.md section 7).
///
/// The interface is deliberately date-driven: every call moves the state from
/// its current [SystemState.jd] to `jd + dtDays`. All three propagators in
/// the plan fit it.
///
/// * Two-body and the Kepler planet propagators work by *date*. They discard
///   the integrated state and evaluate position analytically at the requested
///   date, so `dtDays` is really "advance to this date", and the step size
///   chosen by the controller affects only how often they are asked.
/// * The N-body propagator *integrates* across the interval with adaptive
///   steps, so its accuracy genuinely depends on `dtDays`.
///
/// The controller (section 8) passes whatever interval the animation clock
/// produces; nothing above `sim/` needs to know which kind is running.
abstract interface class Propagator {
  /// Moves [state] from its current date to `jd + dtDays`, in place.
  ///
  /// The state's [SystemState.jd] is updated to the target date. A negative
  /// [dtDays] rewinds, which phase 1 does not use but the solver tests do.
  void advance(SystemState state, double dtDays);
}
