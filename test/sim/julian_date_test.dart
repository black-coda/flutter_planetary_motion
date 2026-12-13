import 'package:planetary_motion/sim/constants.dart';
import 'package:planetary_motion/sim/julian_date.dart';
import 'package:test/test.dart';

void main() {
  group('toJulianDate', () {
    test('J2000.0 is 2000-01-01 12:00', () {
      expect(toJulianDate(2000, 1, 1, hour: 12), julianDateJ2000);
      expect(toJulianDate(2000, 1, 1, hour: 12), 2451545.0);
    });

    test('midnight sits half a day earlier', () {
      expect(toJulianDate(2000, 1, 1), 2451544.5);
      expect(toJulianDate(2000, 1, 1) + 0.5, julianDateJ2000);
    });

    test('the Modified Julian Date epoch agrees', () {
      // 1858-11-17 00:00 is MJD 0, an independent anchor from J2000.
      expect(toJulianDate(1858, 11, 17), 2400000.5);
      expect(toJulianDate(1858, 11, 17, hour: 12), 2400001.0);
    });

    test('time of day adds as a fraction of a day', () {
      expect(toJulianDate(2000, 1, 1, hour: 6), 2451544.75);
      expect(toJulianDate(2000, 1, 1, hour: 18), 2451545.25);
      expect(
        toJulianDate(2000, 1, 1, hour: 12, minute: 30),
        closeTo(2451545 + 1800 / 86400, 1e-12),
      );
    });

    test('rejects impossible dates', () {
      expect(() => toJulianDate(2000, 13, 1), throwsArgumentError);
      expect(() => toJulianDate(2000, 0, 1), throwsArgumentError);
      expect(() => toJulianDate(2000, 1, 32), throwsArgumentError);
      expect(() => toJulianDate(2000, 1, 0), throwsArgumentError);
      expect(() => toJulianDate(2000, 1, 1, hour: 24), throwsArgumentError);
      expect(() => toJulianDate(2000, 1, 1, minute: 60), throwsArgumentError);
      expect(() => toJulianDate(2000, 1, 1, second: 60), throwsArgumentError);
      expect(() => toJulianDate(2000, 1, 1, second: -1), throwsArgumentError);
    });
  });

  group('toCalendarDate', () {
    test('reads J2000.0 back as noon', () {
      final date = toCalendarDate(2451545.0);
      expect(date.year, 2000);
      expect(date.month, 1);
      expect(date.day, 1);
      expect(date.hour, 12);
      expect(date.minute, 0);
      expect(date.second, 0);
    });

    test('reads midnight back as the start of the day', () {
      final date = toCalendarDate(2451544.5);
      expect((date.year, date.month, date.day), (2000, 1, 1));
      expect((date.hour, date.minute), (0, 0));
      expect(date.second, 0);
    });

    test('places an instant in the right civil day', () {
      // 2451545.75 is noon plus 18 hours: the small hours of 2 January.
      final date = toCalendarDate(2451545.75);
      expect((date.year, date.month, date.day), (2000, 1, 2));
      expect((date.hour, date.minute), (6, 0));
    });

    test('round trips a leap day', () {
      final jd = toJulianDate(2000, 2, 29, hour: 23, minute: 59, second: 30);
      final date = toCalendarDate(jd);
      expect((date.year, date.month, date.day), (2000, 2, 29));
      expect(date.hour, 23);
      expect(date.minute, 59);
      expect(date.second, closeTo(30, 1e-4));
    });

    test('round trips dates across four centuries', () {
      final cases = <(int, int, int, int, int, double)>[
        (1900, 3, 1, 6, 30, 15.5),
        (1957, 10, 4, 0, 0, 0),
        (1999, 12, 31, 23, 59, 59.5),
        (2000, 1, 1, 0, 0, 0),
        (2026, 6, 15, 12, 0, 0),
        (2050, 12, 31, 18, 45, 10.25),
      ];

      for (final (y, mo, d, h, mi, s) in cases) {
        final jd = toJulianDate(y, mo, d, hour: h, minute: mi, second: s);
        final back = toCalendarDate(jd);
        expect((back.year, back.month, back.day), (y, mo, d),
            reason: 'date $y-$mo-$d');
        expect(back.hour, h, reason: 'hour of $y-$mo-$d');
        expect(back.minute, mi, reason: 'minute of $y-$mo-$d');
        // A double Julian date resolves time to about 40 microseconds.
        expect(back.second, closeTo(s, 1e-4), reason: 'second of $y-$mo-$d');
      }
    });

    test('round trips the Julian date itself', () {
      final cases = [
        toJulianDate(1858, 11, 17),
        toJulianDate(1900, 1, 1),
        toJulianDate(2000, 1, 1, hour: 12),
        toJulianDate(2026, 12, 13, hour: 9, minute: 30, second: 45),
        toJulianDate(2100, 6, 21, hour: 6),
      ];

      for (final jd in cases) {
        final back = toJulianDate(
          toCalendarDate(jd).year,
          toCalendarDate(jd).month,
          toCalendarDate(jd).day,
          hour: toCalendarDate(jd).hour,
          minute: toCalendarDate(jd).minute,
          second: toCalendarDate(jd).second,
        );
        expect(back, closeTo(jd, 1e-8), reason: 'jd $jd');
      }
    });
  });
}
