// 惑星位置精度テスト - 1990-01-15 12:00 UTC
// NASA JPL Horizons 参照値
import 'lib/core/ephemeris.dart';

void main() {
  // 1990-01-15 12:00 UTC  JD=2447907.0
  double jd1 = SwissEphemeris.julianDay(1990, 1, 15, hour: 12.0);
  print('=== 1990-01-15 12:00 UTC ===');
  print('JD = $jd1 (期待値: 2447907.0)');
  
  var sun = SwissEphemeris.calculateSun(jd1);
  print('太陽:   ${_fmt(sun.longitude)} | 期待: 294.48° | 誤差: ${_err(sun.longitude, 294.48)}°');
  
  var moon = SwissEphemeris.calculateMoon(jd1);
  print('月:     ${_fmt(moon.longitude)} | 期待: 163.62° | 誤差: ${_err(moon.longitude, 163.62)}°');

  var mercury = SwissEphemeris.calculatePlanet(PlanetType.mercury, jd1);
  print('水星:   ${_fmt(mercury.longitude)} | 期待: 280.82° | 誤差: ${_err(mercury.longitude, 280.82)}°');

  var venus = SwissEphemeris.calculatePlanet(PlanetType.venus, jd1);
  print('金星:   ${_fmt(venus.longitude)} | 期待: 324.31° | 誤差: ${_err(venus.longitude, 324.31)}°');

  var mars = SwissEphemeris.calculatePlanet(PlanetType.mars, jd1);
  print('火星:   ${_fmt(mars.longitude)} | 期待:  15.71° | 誤差: ${_err(mars.longitude, 15.71)}°');

  var jupiter = SwissEphemeris.calculatePlanet(PlanetType.jupiter, jd1);
  print('木星:   ${_fmt(jupiter.longitude)} | 期待:  77.44° | 誤差: ${_err(jupiter.longitude, 77.44)}°');

  var saturn = SwissEphemeris.calculatePlanet(PlanetType.saturn, jd1);
  print('土星:   ${_fmt(saturn.longitude)} | 期待: 281.22° | 誤差: ${_err(saturn.longitude, 281.22)}°');

  var uranus = SwissEphemeris.calculatePlanet(PlanetType.uranus, jd1);
  print('天王星: ${_fmt(uranus.longitude)} | 期待: 277.82° | 誤差: ${_err(uranus.longitude, 277.82)}°');

  var neptune = SwissEphemeris.calculatePlanet(PlanetType.neptune, jd1);
  print('海王星: ${_fmt(neptune.longitude)} | 期待: 282.97° | 誤差: ${_err(neptune.longitude, 282.97)}°');

  var pluto = SwissEphemeris.calculatePlanet(PlanetType.pluto, jd1);
  print('冥王星: ${_fmt(pluto.longitude)} | 期待: 222.91° | 誤差: ${_err(pluto.longitude, 222.91)}°');
  
  print('\n=== 診断: ヘリオ座標確認 ===');
  // 地球の位置を確認（太陽の反対側になるはず）
  // 太陽が山羊座24°=294° → 地球ヘリオは 294-180=114° 近辺
  print('太陽黄経: ${_fmt(sun.longitude)} → 地球ヘリオは約${(sun.longitude + 180) % 360}°');
}

String _fmt(double v) => v.toStringAsFixed(4).padLeft(10);
double _err(double calc, double expected) {
  double d = (calc - expected).abs();
  if (d > 180) d = 360 - d;
  return double.parse(d.toStringAsFixed(2));
}
