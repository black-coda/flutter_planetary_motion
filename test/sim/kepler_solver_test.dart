import 'dart:math' as math;

import 'package:planetary_motion/sim/kepler_solver.dart';
import 'package:test/test.dart';

void main() {
  group('residual', () {
    // architecture.md section 12: |E - e sin E - M| < 1e-10 for these
    // eccentricities, across the whole range of anomalies.
    test('stays under 1e-10 for every eccentricity and anomaly', () {
      const eccentricities = [0.0, 0.2, 0.9, 0.99];

      for (final e in eccentricities) {
        for (var mean = -math.pi + 0.01; mean < math.pi; mean += 0.01) {
          final eccentric = solveKepler(mean, e);
          final residual = eccentric - e * math.sin(eccentric) - mean;
          expect(
            residual.abs(),
            lessThan(1e-10),
            reason: 'e=$e, M=$mean, E=$eccentric',
          );
        }
      }
    });

    test('handles the awkward cases at the ends of the range', () {
      const edgeCases = [
        (0.0, 0.99),
        (math.pi - 1e-9, 0.99),
        (-(math.pi - 1e-9), 0.99),
        (0.0, 0.0),
        (math.pi / 2, 0.99),
      ];

      for (final (mean, e) in edgeCases) {
        final eccentric = solveKepler(mean, e);
        final residual = eccentric - e * math.sin(eccentric) - mean;
        expect(residual.abs(), lessThan(1e-10),
            reason: 'e=$e, M=$mean');
      }
    });
  });

  group('behaviour', () {
    test('a circle solves exactly', () {
      expect(solveKepler(1.234, 0), 1.234);
      expect(solveKepler(-2.5, 0), -2.5);
      expect(solveKepler(0, 0.9), 0);
    });

    test('keeps the sign of the mean anomaly', () {
      expect(solveKepler(1.0, 0.5), greaterThan(0));
      expect(solveKepler(-1.0, 0.5), lessThan(0));
    });

    test('wraps anomalies beyond one turn', () {
      expect(
        solveKepler(2 * math.pi + 0.5, 0.3),
        closeTo(solveKepler(0.5, 0.3), 1e-15),
      );
      expect(
        solveKepler(-2 * math.pi - 0.5, 0.3),
        closeTo(solveKepler(-0.5, 0.3), 1e-15),
      );
    });

    test('grows the anomaly as eccentricity grows', () {
      // At a fixed mean anomaly a more eccentric orbit sits further past
      // periapsis, because near periapsis it moves faster.
      final nearPeriapsis = solveKepler(0.4, 0.9) - solveKepler(0.4, 0.1);
      expect(nearPeriapsis, greaterThan(0));
    });
  });

  group('validation', () {
    test('rejects an eccentricity outside [0, 1)', () {
      expect(() => solveKepler(0.5, 1.0), throwsArgumentError);
      expect(() => solveKepler(0.5, 1.5), throwsArgumentError);
      expect(() => solveKepler(0.5, -0.1), throwsArgumentError);
    });
  });
}
