// 惑星位置精度テスト
// 参照: NASA JPL Horizons - 1990-01-15 12:00 JST (03:00 UTC)
// JD = 2447907.625
import 'lib/core/ephemeris.dart';

void main() {
  // テスト1: 1990-01-15 12:00 JST = 03:00 UTC
  // JD = 2447907.625
  double jd1 = SwissEphemeris.julianDay(1990, 1, 15, hour: 3.0);
  print('=== テスト1: 1990-01-15 03:00 UTC ===');
  print('JD = $jd1 (期待値: 2447907.625)');
  
  var sun = SwissEphemeris.calculateSun(jd1);
  print('太陽: ${sun.longitude.toStringAsFixed(4)}° (期待値: ~294.5°, 山羊座24°)');
  
  var moon = SwissEphemeris.calculateMoon(jd1);
  print('月: ${moon.longitude.toStringAsFixed(4)}° (期待値: ~163.5°, 乙女座)');

  var mercury = SwissEphemeris.calculatePlanet(PlanetType.mercury, jd1);
  print('水星: ${mercury.longitude.toStringAsFixed(4)}° (期待値: ~280.8°, 山羊座)');

  var venus = SwissEphemeris.calculatePlanet(PlanetType.venus, jd1);
  print('金星: ${venus.longitude.toStringAsFixed(4)}° (期待値: ~324.3°, 水瓶座)');

  var mars = SwissEphemeris.calculatePlanet(PlanetType.mars, jd1);
  print('火星: ${mars.longitude.toStringAsFixed(4)}° (期待値: ~15.7°, 牡羊座)');

  var jupiter = SwissEphemeris.calculatePlanet(PlanetType.jupiter, jd1);
  print('木星: ${jupiter.longitude.toStringAsFixed(4)}° (期待値: ~77.4°, 双子座)');

  var saturn = SwissEphemeris.calculatePlanet(PlanetType.saturn, jd1);
  print('土星: ${saturn.longitude.toStringAsFixed(4)}° (期待値: ~281.2°, 山羊座)');

  var uranus = SwissEphemeris.calculatePlanet(PlanetType.uranus, jd1);
  print('天王星: ${uranus.longitude.toStringAsFixed(4)}° (期待値: ~277.8°, 山羊座)');

  var neptune = SwissEphemeris.calculatePlanet(PlanetType.neptune, jd1);
  print('海王星: ${neptune.longitude.toStringAsFixed(4)}° (期待値: ~283.0°, 山羊座)');

  var pluto = SwissEphemeris.calculatePlanet(PlanetType.pluto, jd1);
  print('冥王星: ${pluto.longitude.toStringAsFixed(4)}° (期待値: ~222.9°, 蠍座)');

  print('\n=== テスト2: 2000-01-01 12:00 UTC (J2000.0) ===');
  double jd2 = SwissEphemeris.julianDay(2000, 1, 1, hour: 12.0);
  print('JD = $jd2 (期待値: 2451545.0)');
  var sun2 = SwissEphemeris.calculateSun(jd2);
  print('太陽: ${sun2.longitude.toStringAsFixed(4)}° (期待値: 280.46°, 山羊座)');
  
  var mars2 = SwissEphemeris.calculatePlanet(PlanetType.mars, jd2);
  print('火星: ${mars2.longitude.toStringAsFixed(4)}° (期待値: ~326.0°, 水瓶座)');
  
  var saturn2 = SwissEphemeris.calculatePlanet(PlanetType.saturn, jd2);
  print('土星: ${saturn2.longitude.toStringAsFixed(4)}° (期待値: ~40.7°, 牡牛座)');
  
  print('\n=== テスト3: 現在日時 2025-06 ===');
  double jd3 = SwissEphemeris.julianDay(2025, 6, 1, hour: 12.0);
  var sun3 = SwissEphemeris.calculateSun(jd3);
  print('太陽: ${sun3.longitude.toStringAsFixed(4)}° ${sun3.sign.japName} (期待値: 双子座付近)');
  var moon3 = SwissEphemeris.calculateMoon(jd3);
  print('月: ${moon3.longitude.toStringAsFixed(4)}° ${moon3.sign.japName}');
}
