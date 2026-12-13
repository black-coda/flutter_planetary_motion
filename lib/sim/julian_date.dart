import 'constants.dart';

/// A Gregorian calendar date and time of day.
///
/// [second] is a `double` because Julian dates carry sub-second precision and
/// the round trip would otherwise lose it.
typedef CalendarDate = ({
  int year,
  int month,
  int day,
  int hour,
  int minute,
  double second,
});

/// Converts a Gregorian calendar date to a Julian date.
///
/// The conversion is Fliegel and Van Flandern's integer algorithm, which is
/// exact for whole days; the time of day is added as a fraction of a day.
///
/// `2000-01-01 12:00` returns [julianDateJ2000], 2451545.0.
///
/// This treats the Julian date as a plain count of days. It does not apply
/// Delta T, so it maps civil clock time rather than terrestrial time; for
/// displaying dates that difference is far below anything the simulation
/// shows.
double toJulianDate(
  int year,
  int month,
  int day, {
  int hour = 0,
  int minute = 0,
  double second = 0,
}) {
  if (month < 1 || month > 12) {
    throw ArgumentError.value(month, 'month', 'must be in 1..12');
  }
  if (day < 1 || day > 31) {
    throw ArgumentError.value(day, 'day', 'must be in 1..31');
  }
  if (hour < 0 || hour > 23) {
    throw ArgumentError.value(hour, 'hour', 'must be in 0..23');
  }
  if (minute < 0 || minute > 59) {
    throw ArgumentError.value(minute, 'minute', 'must be in 0..59');
  }
  if (second < 0 || second >= 60) {
    throw ArgumentError.value(second, 'second', 'must be in [0, 60)');
  }

  // Fliegel and Van Flandern: days from the epoch to noon of this date.
  final shift = (14 - month) ~/ 12;
  final shiftedYear = year + 4800 - shift;
  final shiftedMonth = month + 12 * shift - 3;
  final julianDayNumber =
      day +
      (153 * shiftedMonth + 2) ~/ 5 +
      365 * shiftedYear +
      shiftedYear ~/ 4 -
      shiftedYear ~/ 100 +
      shiftedYear ~/ 400 -
      32045;

  final secondsOfDay = hour * 3600 + minute * 60 + second;
  return julianDayNumber + secondsOfDay / secondsPerDay - 0.5;
}

/// Converts a Julian date back to a Gregorian calendar date and time.
///
/// The inverse of [toJulianDate]. Seconds are rounded to the microsecond,
/// which is finer than the precision a double-precision Julian date holds at
/// modern epochs (about 40 microseconds), so a round trip is exact to within
/// that.
///
/// Before 4713 BC the integer arithmetic behind this stops being valid, and
/// dates that far back are outside what the simulation ever asks for.
CalendarDate toCalendarDate(double jd) {
  // The Julian day number of the civil date containing `jd`, and how far past
  // midnight that instant is.
  var julianDayNumber = (jd + 0.5).floor();
  var secondsOfDay = ((jd + 0.5 - julianDayNumber) * secondsPerDay * 1e6)
      .round() / 1e6;

  // Rounding can push the fraction to a full day; roll it into the date.
  if (secondsOfDay >= secondsPerDay) {
    secondsOfDay -= secondsPerDay;
    julianDayNumber += 1;
  }

  final date = _gregorianFromJulianDayNumber(julianDayNumber);
  final hour = secondsOfDay ~/ 3600;
  final minute = (secondsOfDay % 3600) ~/ 60;
  final second = secondsOfDay - hour * 3600 - minute * 60;

  return (
    year: date.year,
    month: date.month,
    day: date.day,
    hour: hour,
    minute: minute,
    second: second,
  );
}

/// Integer decomposition of a Julian day number into a Gregorian date.
({int year, int month, int day}) _gregorianFromJulianDayNumber(int jdn) {
  final f = jdn + 1401 + (((4 * jdn + 274277) ~/ 146097) * 3) ~/ 4 - 38;
  final e = 4 * f + 3;
  final g = (e % 1461) ~/ 4;
  final h = 5 * g + 2;
  final day = h % 153 ~/ 5 + 1;
  final month = (h ~/ 153 + 2) % 12 + 1;
  final year = e ~/ 1461 - 4716 + (14 - month) ~/ 12;
  return (year: year, month: month, day: day);
}
