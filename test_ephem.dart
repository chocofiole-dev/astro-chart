import 'lib/core/ephemeris.dart';

void main() {
  // 1990年1月1日 12:00 JST = 03:00 UTC
  double jd = SwissEphemeris.julianDay(1990, 1, 1, hour: 3.0);
  print('JD = $jd  (期待値: 2447892.625)');
  
  var sun = SwissEphemeris.calculateSun(jd);
  print('太陽: ${sun.longitude.toStringAsFixed(2)}°  期待値: 280.73° (山羊座10°43\')');
  
  var moon = SwissEphemeris.calculateMoon(jd);
  print('月: ${moon.longitude.toStringAsFixed(2)}°  期待値: 83.51° (双子座23°31\')');
  
  var mercury = SwissEphemeris.calculatePlanet(PlanetType.mercury, jd);
  print('水星: ${mercury.longitude.toStringAsFixed(2)}°  期待値: 268.52° (山羊座8°31\')');
  
  var venus = SwissEphemeris.calculatePlanet(PlanetType.venus, jd);
  print('金星: ${venus.longitude.toStringAsFixed(2)}°  期待値: 253.84° (射手座13°50\')');
  
  var mars = SwissEphemeris.calculatePlanet(PlanetType.mars, jd);
  print('火星: ${mars.longitude.toStringAsFixed(2)}°  期待値: 354.01° (魚座24°0\')');
  
  var jupiter = SwissEphemeris.calculatePlanet(PlanetType.jupiter, jd);
  print('木星: ${jupiter.longitude.toStringAsFixed(2)}°  期待値: 77.82° (双子座17°49\')');
  
  var saturn = SwissEphemeris.calculatePlanet(PlanetType.saturn, jd);
  print('土星: ${saturn.longitude.toStringAsFixed(2)}°  期待値: 281.71° (山羊座11°43\')');
  
  var uranus = SwissEphemeris.calculatePlanet(PlanetType.uranus, jd);
  print('天王星: ${uranus.longitude.toStringAsFixed(2)}°  期待値: 277.94° (山羊座7°56\')');
  
  var neptune = SwissEphemeris.calculatePlanet(PlanetType.neptune, jd);
  print('海王星: ${neptune.longitude.toStringAsFixed(2)}°  期待値: 283.22° (山羊座13°13\')');
  
  var pluto = SwissEphemeris.calculatePlanet(PlanetType.pluto, jd);
  print('冥王星: ${pluto.longitude.toStringAsFixed(2)}°  期待値: 222.82° (蠍座12°49\')');
}
