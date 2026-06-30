import '../core/ephemeris.dart';
import '../models/horoscope_chart.dart';
import 'swe_api_client.dart';

/// ホロスコープ計算サービス
/// Swiss Ephemeris APIサーバー（ポート5050）から正確な天体位置を取得する。
/// サーバーが起動していない場合はDart内蔵エフェメリスにフォールバックする。
class HoroscopeService {
  /// 出生データからホロスコープチャートを非同期で計算
  static Future<HoroscopeChart> calculate(BirthData birth) async {
    // タイムゾーンオフセットをUTCに変換
    final hourUt = _toHourUt(birth);

    // ① Swiss Ephemeris APIを試みる
    final sweResult = await SweApiClient.fetchChart(
      year:    birth.year,
      month:   birth.month,
      day:     birth.day,
      hourUt:  hourUt,
      lat:     birth.latitude,
      lon:     birth.longitude,
    );

    if (sweResult != null) {
      return _buildFromSweResult(sweResult, birth);
    }

    // ② フォールバック: Dartエフェメリス（精度は低いが動作する）
    return _calculateFallback(birth);
  }

  /// タイムゾーンを考慮してUT時刻（小数）を計算
  static double _toHourUt(BirthData birth) {
    // JSTの場合: UTC = JST - 9
    double tzOffset = 9.0; // デフォルトJST
    if (birth.timezone == 'UTC') tzOffset = 0.0;
    else if (birth.timezone == 'UTC+9' || birth.timezone == 'JST') tzOffset = 9.0;
    else if (birth.timezone == 'UTC+8') tzOffset = 8.0;
    else if (birth.timezone == 'UTC-5') tzOffset = -5.0;
    else if (birth.timezone == 'UTC+1') tzOffset = 1.0;

    double hourLocal = birth.hour + birth.minute / 60.0;
    return hourLocal - tzOffset;
  }

  /// SweApiClientの結果からHoroscopeChartを構築
  static HoroscopeChart _buildFromSweResult(SweChartResult r, BirthData birth) {
    final sun      = r.toPlanetPosition('sun');
    final moon     = r.toPlanetPosition('moon');
    final mercury  = r.toPlanetPosition('mercury');
    final venus    = r.toPlanetPosition('venus');
    final mars     = r.toPlanetPosition('mars');
    final jupiter  = r.toPlanetPosition('jupiter');
    final saturn   = r.toPlanetPosition('saturn');
    final uranus   = r.toPlanetPosition('uranus');
    final neptune  = r.toPlanetPosition('neptune');
    final pluto    = r.toPlanetPosition('pluto');
    final northNode = r.toPlanetPosition('node');
    final chiron   = r.toPlanetPosition('chiron');

    final planets  = [sun, moon, mercury, venus, mars,
                      jupiter, saturn, uranus, neptune, pluto,
                      northNode, chiron];
    final aspects  = SwissEphemeris.calculateAspects(planets);
    final houseCusps = r.houseCuspsList;

    return HoroscopeChart(
      birthData: birth,
      sun: sun, moon: moon, mercury: mercury, venus: venus, mars: mars,
      jupiter: jupiter, saturn: saturn, uranus: uranus, neptune: neptune,
      pluto: pluto, northNode: northNode, chiron: chiron,
      houseCusps: houseCusps,
      aspects: aspects,
    );
  }

  /// Dartエフェメリスによるフォールバック計算（精度は±数度の場合あり）
  static HoroscopeChart _calculateFallback(BirthData birth) {
    final jd  = birth.julianDay;
    final lat = birth.latitude;
    final lon = birth.longitude;

    final sun      = SwissEphemeris.calculateSun(jd);
    final moon     = SwissEphemeris.calculateMoon(jd);
    final mercury  = SwissEphemeris.calculatePlanet(PlanetType.mercury, jd);
    final venus    = SwissEphemeris.calculatePlanet(PlanetType.venus, jd);
    final mars     = SwissEphemeris.calculatePlanet(PlanetType.mars, jd);
    final jupiter  = SwissEphemeris.calculatePlanet(PlanetType.jupiter, jd);
    final saturn   = SwissEphemeris.calculatePlanet(PlanetType.saturn, jd);
    final uranus   = SwissEphemeris.calculatePlanet(PlanetType.uranus, jd);
    final neptune  = SwissEphemeris.calculatePlanet(PlanetType.neptune, jd);
    final pluto    = SwissEphemeris.calculatePlanet(PlanetType.pluto, jd);
    final northNode = SwissEphemeris.calculateNorthNode(jd);
    final chiron   = SwissEphemeris.calculateChiron(jd);

    final planets  = [sun, moon, mercury, venus, mars,
                      jupiter, saturn, uranus, neptune, pluto,
                      northNode, chiron];
    final aspects  = SwissEphemeris.calculateAspects(planets);

    List<double> houseCusps;
    try {
      houseCusps = SwissEphemeris.calculateHouseCusps(jd, lat, lon);
    } catch (_) {
      houseCusps = List.generate(13, (i) => (i * 30.0) % 360);
    }

    return HoroscopeChart(
      birthData: birth,
      sun: sun, moon: moon, mercury: mercury, venus: venus, mars: mars,
      jupiter: jupiter, saturn: saturn, uranus: uranus, neptune: neptune,
      pluto: pluto, northNode: northNode, chiron: chiron,
      houseCusps: houseCusps,
      aspects: aspects,
    );
  }

  /// トランジットチャートを計算（現在時刻）
  static Future<HoroscopeChart> calculateTransit({DateTime? date}) async {
    return calculateTransitAt(date ?? DateTime.now());
  }

  /// トランジットチャートを指定日時で計算
  static Future<HoroscopeChart> calculateTransitAt(DateTime dt) async {
    final utc = dt.toUtc();
    final transitBirth = BirthData(
      year: utc.year, month: utc.month, day: utc.day,
      hour: utc.hour, minute: utc.minute,
      latitude: 35.6762, longitude: 139.6503,
      locationName: 'トランジット', timezone: 'UTC',
    );
    return calculate(transitBirth);
  }

  /// 二次進行法
  static Future<HoroscopeChart> calculateSecondaryProgression(
      BirthData birth, {DateTime? targetDate}) async {
    final target   = targetDate ?? DateTime.now().toLocal();
    final birthJD  = birth.julianDay;
    final birthDate = DateTime(birth.year, birth.month, birth.day);
    final ageInYears = target.difference(birthDate).inDays / 365.25;
    final progressedJD = birthJD + ageInYears;

    // 進行日時を逆算してAPIに渡す
    // JDから年月日時を計算
    final progYear   = birth.year + (ageInYears).floor();
    final progBirth  = BirthData(
      year: progYear, month: birth.month, day: birth.day,
      hour: birth.hour, minute: birth.minute,
      latitude: birth.latitude, longitude: birth.longitude,
      locationName: birth.locationName, timezone: birth.timezone,
    );
    // JDを直接使うためフォールバック計算
    return _calculateFallbackFromJD(progressedJD, birth);
  }

  static HoroscopeChart _calculateFallbackFromJD(double jd, BirthData birth) {
    final sun      = SwissEphemeris.calculateSun(jd);
    final moon     = SwissEphemeris.calculateMoon(jd);
    final mercury  = SwissEphemeris.calculatePlanet(PlanetType.mercury, jd);
    final venus    = SwissEphemeris.calculatePlanet(PlanetType.venus, jd);
    final mars     = SwissEphemeris.calculatePlanet(PlanetType.mars, jd);
    final jupiter  = SwissEphemeris.calculatePlanet(PlanetType.jupiter, jd);
    final saturn   = SwissEphemeris.calculatePlanet(PlanetType.saturn, jd);
    final uranus   = SwissEphemeris.calculatePlanet(PlanetType.uranus, jd);
    final neptune  = SwissEphemeris.calculatePlanet(PlanetType.neptune, jd);
    final pluto    = SwissEphemeris.calculatePlanet(PlanetType.pluto, jd);
    final northNode = SwissEphemeris.calculateNorthNode(jd);
    final chiron   = SwissEphemeris.calculateChiron(jd);
    final planets  = [sun, moon, mercury, venus, mars,
                      jupiter, saturn, uranus, neptune, pluto,
                      northNode, chiron];
    final aspects  = SwissEphemeris.calculateAspects(planets);
    List<double> houseCusps;
    try {
      houseCusps = SwissEphemeris.calculateHouseCusps(jd, birth.latitude, birth.longitude);
    } catch (_) {
      houseCusps = List.generate(13, (i) => (i * 30.0) % 360);
    }
    return HoroscopeChart(
      birthData: birth, sun: sun, moon: moon, mercury: mercury, venus: venus,
      mars: mars, jupiter: jupiter, saturn: saturn, uranus: uranus,
      neptune: neptune, pluto: pluto, northNode: northNode, chiron: chiron,
      houseCusps: houseCusps, aspects: aspects,
    );
  }
}
