import '../core/ephemeris.dart';

/// ホロスコープデータモデル
class HoroscopeChart {
  final BirthData birthData;
  final PlanetPosition sun;
  final PlanetPosition moon;
  final PlanetPosition mercury;
  final PlanetPosition venus;
  final PlanetPosition mars;
  final PlanetPosition jupiter;
  final PlanetPosition saturn;
  final PlanetPosition uranus;
  final PlanetPosition neptune;
  final PlanetPosition pluto;
  final PlanetPosition northNode;
  final PlanetPosition chiron;
  final List<double> houseCusps;
  final List<Aspect> aspects;

  HoroscopeChart({
    required this.birthData,
    required this.sun,
    required this.moon,
    required this.mercury,
    required this.venus,
    required this.mars,
    required this.jupiter,
    required this.saturn,
    required this.uranus,
    required this.neptune,
    required this.pluto,
    required this.northNode,
    required this.chiron,
    required this.houseCusps,
    required this.aspects,
  });

  List<PlanetPosition> get allPlanets => [
        sun, moon, mercury, venus, mars,
        jupiter, saturn, uranus, neptune, pluto,
        northNode, chiron,
      ];

  double get ascendant => houseCusps.isNotEmpty ? houseCusps[1] : 0;
  double get mc => houseCusps.length > 10 ? houseCusps[10] : 0;

  int getPlanetHouse(PlanetPosition planet) {
    if (houseCusps.length < 13) return 1;
    for (int i = 1; i <= 12; i++) {
      int next = i < 12 ? i + 1 : 1;
      double cuspStart = houseCusps[i];
      double cuspEnd = houseCusps[next];
      if (cuspEnd < cuspStart) {
        if (planet.longitude >= cuspStart || planet.longitude < cuspEnd) return i;
      } else {
        if (planet.longitude >= cuspStart && planet.longitude < cuspEnd) return i;
      }
    }
    return 1;
  }

  ZodiacSign get ascSign => SwissEphemeris.getZodiacSign(ascendant);
  ZodiacSign get sunSign => sun.sign;
  ZodiacSign get moonSign => moon.sign;

  Map<String, int> get elementBalance {
    Map<String, int> balance = {'火': 0, '地': 0, '風': 0, '水': 0};
    for (var p in [sun, moon, mercury, venus, mars, jupiter, saturn]) {
      balance[p.sign.element] = (balance[p.sign.element] ?? 0) + 1;
    }
    return balance;
  }

  Map<String, int> get qualityBalance {
    Map<String, int> balance = {'活動': 0, '固定': 0, '柔軟': 0};
    for (var p in [sun, moon, mercury, venus, mars, jupiter, saturn]) {
      balance[p.sign.quality] = (balance[p.sign.quality] ?? 0) + 1;
    }
    return balance;
  }
}

/// 出生データ（日本時間JST対応）
class BirthData {
  final int year;
  final int month;
  final int day;
  final int hour;   // JST（日本標準時）での時刻
  final int minute;
  final double latitude;
  final double longitude;
  final String locationName;
  final String timezone; // 'Asia/Tokyo' = JST(UTC+9)

  const BirthData({
    required this.year,
    required this.month,
    required this.day,
    this.hour = 12,
    this.minute = 0,
    this.latitude = 35.6762,
    this.longitude = 139.6503,
    this.locationName = '東京',
    this.timezone = 'Asia/Tokyo',
  });

  /// タイムゾーンオフセット（時間）を返す
  double get timezoneOffsetHours {
    switch (timezone) {
      case 'Asia/Tokyo':
      case 'Asia/Seoul':
        return 9.0;
      case 'Asia/Shanghai':
      case 'Asia/Singapore':
        return 8.0;
      case 'Asia/Kolkata':
        return 5.5;
      case 'Europe/London':
        return 0.0;
      case 'Europe/Paris':
      case 'Europe/Berlin':
      case 'Europe/Rome':
      case 'Europe/Madrid':
        return 1.0;
      case 'America/New_York':
        return -5.0;
      case 'America/Chicago':
        return -6.0;
      case 'America/Denver':
        return -7.0;
      case 'America/Los_Angeles':
        return -8.0;
      case 'Australia/Sydney':
        return 10.0;
      case 'Pacific/Auckland':
        return 12.0;
      default:
        return 9.0; // デフォルトはJST
    }
  }

  /// UTC時刻に変換してユリウス日を計算
  double get julianDay {
    // JSTなら -9して UTC に変換
    double utcHour = hour + minute / 60.0 - timezoneOffsetHours;
    int utcDay = day;
    int utcMonth = month;
    int utcYear = year;

    // 日付をまたぐ場合の処理
    if (utcHour < 0) {
      utcHour += 24;
      utcDay -= 1;
      if (utcDay < 1) {
        utcMonth -= 1;
        if (utcMonth < 1) {
          utcMonth = 12;
          utcYear -= 1;
        }
        utcDay = _daysInMonth(utcYear, utcMonth);
      }
    } else if (utcHour >= 24) {
      utcHour -= 24;
      utcDay += 1;
      int maxDay = _daysInMonth(utcYear, utcMonth);
      if (utcDay > maxDay) {
        utcDay = 1;
        utcMonth += 1;
        if (utcMonth > 12) {
          utcMonth = 1;
          utcYear += 1;
        }
      }
    }

    return SwissEphemeris.julianDay(utcYear, utcMonth, utcDay, hour: utcHour);
  }

  int _daysInMonth(int year, int month) {
    const days = [0, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    if (month == 2 &&
        (year % 4 == 0 && (year % 100 != 0 || year % 400 == 0))) {
      return 29;
    }
    return days[month];
  }

  String get displayDateTime {
    String dateStr =
        '$year年${month.toString().padLeft(2, '0')}月${day.toString().padLeft(2, '0')}日';
    String timeStr =
        '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
    String tzLabel = timezone == 'Asia/Tokyo' ? 'JST' : timezone;
    return '$dateStr $timeStr $tzLabel';
  }

  @override
  String toString() => '$displayDateTime $locationName';
}

/// 都市データ
class CityData {
  final String name;
  final String nameEn;
  final double latitude;
  final double longitude;
  final String timezone;
  final String country;

  const CityData({
    required this.name,
    required this.nameEn,
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.country,
  });
}

/// 主要都市リスト
const List<CityData> majorCities = [
  CityData(name: '東京', nameEn: 'Tokyo', latitude: 35.6762, longitude: 139.6503, timezone: 'Asia/Tokyo', country: '日本'),
  CityData(name: '大阪', nameEn: 'Osaka', latitude: 34.6937, longitude: 135.5023, timezone: 'Asia/Tokyo', country: '日本'),
  CityData(name: '名古屋', nameEn: 'Nagoya', latitude: 35.1815, longitude: 136.9066, timezone: 'Asia/Tokyo', country: '日本'),
  CityData(name: '札幌', nameEn: 'Sapporo', latitude: 43.0618, longitude: 141.3545, timezone: 'Asia/Tokyo', country: '日本'),
  CityData(name: '福岡', nameEn: 'Fukuoka', latitude: 33.5904, longitude: 130.4017, timezone: 'Asia/Tokyo', country: '日本'),
  CityData(name: '横浜', nameEn: 'Yokohama', latitude: 35.4437, longitude: 139.6380, timezone: 'Asia/Tokyo', country: '日本'),
  CityData(name: '京都', nameEn: 'Kyoto', latitude: 35.0116, longitude: 135.7681, timezone: 'Asia/Tokyo', country: '日本'),
  CityData(name: '仙台', nameEn: 'Sendai', latitude: 38.2688, longitude: 140.8721, timezone: 'Asia/Tokyo', country: '日本'),
  CityData(name: '広島', nameEn: 'Hiroshima', latitude: 34.3853, longitude: 132.4553, timezone: 'Asia/Tokyo', country: '日本'),
  CityData(name: '那覇', nameEn: 'Naha', latitude: 26.2124, longitude: 127.6809, timezone: 'Asia/Tokyo', country: '日本'),
  CityData(name: '神戸', nameEn: 'Kobe', latitude: 34.6901, longitude: 135.1956, timezone: 'Asia/Tokyo', country: '日本'),
  CityData(name: '金沢', nameEn: 'Kanazawa', latitude: 36.5613, longitude: 136.6562, timezone: 'Asia/Tokyo', country: '日本'),
  CityData(name: '新潟', nameEn: 'Niigata', latitude: 37.9161, longitude: 139.0364, timezone: 'Asia/Tokyo', country: '日本'),
  CityData(name: '鹿児島', nameEn: 'Kagoshima', latitude: 31.5966, longitude: 130.5571, timezone: 'Asia/Tokyo', country: '日本'),
  CityData(name: '熊本市', nameEn: 'Kumamoto', latitude: 32.8031, longitude: 130.7079, timezone: 'Asia/Tokyo', country: '日本'),
  CityData(name: '松山', nameEn: 'Matsuyama', latitude: 33.8416, longitude: 132.7657, timezone: 'Asia/Tokyo', country: '日本'),
  CityData(name: 'ニューヨーク', nameEn: 'New York', latitude: 40.7128, longitude: -74.0060, timezone: 'America/New_York', country: 'アメリカ'),
  CityData(name: 'ロサンゼルス', nameEn: 'Los Angeles', latitude: 34.0522, longitude: -118.2437, timezone: 'America/Los_Angeles', country: 'アメリカ'),
  CityData(name: 'ロンドン', nameEn: 'London', latitude: 51.5074, longitude: -0.1278, timezone: 'Europe/London', country: 'イギリス'),
  CityData(name: 'パリ', nameEn: 'Paris', latitude: 48.8566, longitude: 2.3522, timezone: 'Europe/Paris', country: 'フランス'),
  CityData(name: 'ベルリン', nameEn: 'Berlin', latitude: 52.5200, longitude: 13.4050, timezone: 'Europe/Berlin', country: 'ドイツ'),
  CityData(name: 'シドニー', nameEn: 'Sydney', latitude: -33.8688, longitude: 151.2093, timezone: 'Australia/Sydney', country: 'オーストラリア'),
  CityData(name: '上海', nameEn: 'Shanghai', latitude: 31.2304, longitude: 121.4737, timezone: 'Asia/Shanghai', country: '中国'),
  CityData(name: 'ソウル', nameEn: 'Seoul', latitude: 37.5665, longitude: 126.9780, timezone: 'Asia/Seoul', country: '韓国'),
  CityData(name: 'シンガポール', nameEn: 'Singapore', latitude: 1.3521, longitude: 103.8198, timezone: 'Asia/Singapore', country: 'シンガポール'),
  CityData(name: 'ムンバイ', nameEn: 'Mumbai', latitude: 19.0760, longitude: 72.8777, timezone: 'Asia/Kolkata', country: 'インド'),
  CityData(name: 'バンコク', nameEn: 'Bangkok', latitude: 13.7563, longitude: 100.5018, timezone: 'Asia/Bangkok', country: 'タイ'),
  CityData(name: 'ドバイ', nameEn: 'Dubai', latitude: 25.2048, longitude: 55.2708, timezone: 'Asia/Dubai', country: 'UAE'),
  CityData(name: 'サンパウロ', nameEn: 'São Paulo', latitude: -23.5505, longitude: -46.6333, timezone: 'America/Sao_Paulo', country: 'ブラジル'),
];
