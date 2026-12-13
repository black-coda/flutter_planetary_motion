import 'package:planetary_motion/sim/constants.dart';
import 'package:test/test.dart';

void main() {
  group('units', () {
    test('day and astronomical unit', () {
      expect(secondsPerDay, 86400.0);
      expect(kilometresPerAu, 149597870.7);
      expect(metresPerAu, 149597870700.0);
      expect(metresPerAu, closeTo(kilometresPerAu * 1000, 1e-6));
      expect(daysPerJulianCentury, 36525.0);
      expect(julianDateJ2000, 2451545.0);
    });
  });

  group('gravitational parameters', () {
    test('muSun matches the Gaussian gravitational constant squared', () {
      // k^2 = 2.95912208066e-4 AU^3/day^2, the value JPL's elements are
      // built on. This is the anchor that proves the km^3/s^2 conversion.
      expect(muSun, closeTo(2.95912208e-4, 1e-8));
    });

    test('the Earth row is the Earth and Moon together', () {
      expect(gmEarthMoon, closeTo(398600.435507 + 4902.800118, 1e-9));
    });

    test('conversion preserves ratios between bodies', () {
      expect(muJupiter / muSun, closeTo(gmJupiter / gmSun, 1e-12));
      expect(muEarthMoon / muSun, closeTo(gmEarthMoon / gmSun, 1e-12));
    });

    test('conversion is linear', () {
      expect(
        gravitationalParameterToAu(2 * gmSun),
        closeTo(2 * muSun, 1e-18),
      );
      expect(gravitationalParameterToAu(0), 0);
    });

    test('masses order as expected', () {
      expect(muSun, greaterThan(muJupiter));
      expect(muJupiter, greaterThan(muSaturn));
      expect(muSaturn, greaterThan(muNeptune));
      expect(muNeptune, greaterThan(muUranus));
      expect(muUranus, greaterThan(muEarthMoon));
      expect(muEarthMoon, greaterThan(muVenus));
      expect(muVenus, greaterThan(muMars));
      expect(muMars, greaterThan(muMercury));
      expect(muMercury, greaterThan(0));
    });

    test('every body has a positive gravitational parameter', () {
      final all = [
        muSun,
        muMercury,
        muVenus,
        muEarthMoon,
        muMars,
        muJupiter,
        muSaturn,
        muUranus,
        muNeptune,
      ];
      for (final mu in all) {
        expect(mu, greaterThan(0));
      }
    });
  });
}
