/// Units and physical constants for the simulation layer.
///
/// Distance is the astronomical unit, time is the day, and gravity is the
/// gravitational parameter `mu = G*M` in AU^3/day^2 (architecture.md section 5).
///
/// `mu` is stored directly rather than G and mass separately, because JPL
/// measures GM far more precisely than it measures either alone.
library;

// Gravitational acceleration comes directly from Newton's law of universal gravitation combined with Newton's second law of motion.

/// Metres in one astronomical unit (IAU 2012 definition).
const double metresPerAu = 149597870700.0;

/// Kilometres in one astronomical unit.
const double kilometresPerAu = 149597870.7;

/// Seconds in one day.
const double secondsPerDay = 86400.0;

/// Days in one Julian century, the span over which JPL publishes element rates.
const double daysPerJulianCentury = 36525.0;

/// Julian date of the J2000.0 epoch: 2000-01-01 12:00 TT.
const double julianDateJ2000 = 2451545.0;

/// Converts a JPL gravitational parameter in km^3/s^2 to AU^3/day^2.
///
/// `mu_au = GM_km3s2 * 86400^2 / 149597870.7^3`
double gravitationalParameterToAu(double gmKm3s2) =>
    gmKm3s2 *
    secondsPerDay *
    secondsPerDay /
    (kilometresPerAu * kilometresPerAu * kilometresPerAu);

// JPL solar system gravitational parameters, GM in km^3/s^2, from
// https://ssd.jpl.nasa.gov/astro_par.html
//
// Mars through Neptune are system values: the planet plus its moon system.
// The Earth row is the Earth and Moon barycentre, 398600.435507 + 4902.800118.

const double gmSun = 132712440041.279419;
const double gmMercury = 22031.868551;
const double gmVenus = 324858.592000;
const double gmEarthMoon = 403503.235625;
const double gmMars = 42828.375816;
const double gmJupiter = 126712764.100000;
const double gmSaturn = 37940584.841800;
const double gmUranus = 5794556.400000;
const double gmNeptune = 6836527.100580;
const double gmEarth = 398600.435507;


// Gravity parameters in AU^3/day^2, the unit the simulation integrates in.

final double muSun = gravitationalParameterToAu(gmSun);
final double muMercury = gravitationalParameterToAu(gmMercury);
final double muVenus = gravitationalParameterToAu(gmVenus);
final double muEarthMoon = gravitationalParameterToAu(gmEarthMoon);
final double muMars = gravitationalParameterToAu(gmMars);
final double muJupiter = gravitationalParameterToAu(gmJupiter);
final double muSaturn = gravitationalParameterToAu(gmSaturn);
final double muUranus = gravitationalParameterToAu(gmUranus);
final double muNeptune = gravitationalParameterToAu(gmNeptune);
final double muEarth = gravitationalParameterToAu(gmEarth);
