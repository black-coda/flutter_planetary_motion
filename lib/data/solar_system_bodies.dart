

import '../sim/body.dart';
import '../sim/constants.dart';

abstract final class SolarSystemBodies {
  static final Body sun = Body(
    id: 'sun',
    name: 'Sun',
    mu: muSun,
    radiusKm: 696000,
    color: 0xFFFFC733,
  );

  static final Body mercury = Body(
    id: 'mercury',
    name: 'Mercury',
    mu: muMercury,
    radiusKm: 2439.4,
    color: 0xFF999999,
  );

  static final Body venus = Body(
    id: 'venus',
    name: 'Venus',
    mu: muVenus,
    radiusKm: 6051.8,
    color: 0xFFD6A76C,
  );

  static final Body earth = Body(
    id: 'earth',
    name: 'Earth',
    mu: muEarth,
    radiusKm: 6371.0084,
    color: 0xFF3985D6,
  );

  static final Body mars = Body(
    id: 'mars',
    name: 'Mars',
    mu: muMars,
    radiusKm: 3389.5,
    color: 0xFFCD5C45,
  );

  static final Body jupiter = Body(
    id: 'jupiter',
    name: 'Jupiter',
    mu: muJupiter,
    radiusKm: 69911,
    color: 0xFFC99B6B,
  );

  static final Body saturn = Body(
    id: 'saturn',
    name: 'Saturn',
    mu: muSaturn,
    radiusKm: 58232,
    color: 0xFFD8C18A,
  );

  static final Body uranus = Body(
    id: 'uranus',
    name: 'Uranus',
    mu: muUranus,
    radiusKm: 25362,
    color: 0xFF75D5D2,
  );

  static final Body neptune = Body(
    id: 'neptune',
    name: 'Neptune',
    mu: muNeptune,
    radiusKm: 24622,
    color: 0xFF4169E1,
  );

  // static final Body moon = Body(
  //   id: 'moon',
  //   name: 'Moon',
  //   mu: muMoon,
  //   radiusKm: 1737.4,
  //   color: 0xFFBDBDBD,
  // );

  // static final Body pluto = Body(
  //   id: 'pluto',
  //   name: 'Pluto',
  //   mu: muPluto,
  //   radiusKm: 1188.3,
  //   color: 0xFF9C8C7A,
  // );

  static final List<Body> planets = [
    mercury, venus, earth, mars,
    jupiter, saturn, uranus, neptune,
  ];

  static final List<Body> majorBodies = [sun, ...planets];

  // static final List<Body> naturalSatellites = [moon];

  // static final List<Body> dwarfPlanets = [pluto];

  static final List<Body> all = [
    sun,
    ...planets,
    // ...naturalSatellites,
    // ...dwarfPlanets,
  ];
}