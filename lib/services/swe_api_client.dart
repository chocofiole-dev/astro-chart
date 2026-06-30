import 'dart:convert';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html show window;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../core/ephemeris.dart';

/// Swiss Ephemeris APIサーバーとの通信クライアント
/// ポート5050のPythonサーバー(swe_server.py)から正確な天体位置を取得する
class SweApiClient {
  /// ベースURLを動的に取得（サンドボックス環境対応）
  static String _buildBase() {
    if (kIsWeb) {
      try {
        final origin = html.window.location.origin;
        final uri = Uri.parse(origin);
        final host = uri.host;
        // サンドボックス環境: ポート番号がホスト名のプレフィックスに埋め込まれる
        // 例: https://5060-abc.sandbox.novita.ai → https://5050-abc.sandbox.novita.ai
        if (host.contains('novita.ai') || host.contains('sandbox')) {
          // 先頭のポート番号プレフィックスを5050に置換（シンプルな方法）
          final newHost = host.replaceFirst(RegExp(r'^\d+'), '5050');
          // ポートなし（HTTPS/443）でURLを構築
          return '${uri.scheme}://$newHost';
        }
        // ローカル環境: ポート番号を直接変更
        final newUri = uri.replace(port: 5050);
        return newUri.toString();
      } catch (_) {}
    }
    return 'http://localhost:5050';
  }

  /// /chart エンドポイントを呼び出してホロスコープ全データを取得
  static Future<SweChartResult?> fetchChart({
    required int year,
    required int month,
    required int day,
    required double hourUt,   // UTC時間（小数）
    required double lat,
    required double lon,
  }) async {
    try {
      final base = _buildBase();
      final uri = Uri.parse('$base/chart').replace(queryParameters: {
        'year':    year.toString(),
        'month':   month.toString(),
        'day':     day.toString(),
        'hour_ut': hourUt.toStringAsFixed(6),
        'lat':     lat.toStringAsFixed(6),
        'lon':     lon.toStringAsFixed(6),
      });
      final resp = await http.get(uri).timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final json = jsonDecode(resp.body) as Map<String, dynamic>;
        return SweChartResult.fromJson(json);
      }
    } catch (_) {
      // サーバーが起動していない場合はnullを返す→フォールバックへ
    }
    return null;
  }
}

/// APIレスポンスのデータクラス
class SweChartResult {
  final double jd;
  final Map<String, SwePlanetData> planets;
  final SweHousesData houses;

  SweChartResult({
    required this.jd,
    required this.planets,
    required this.houses,
  });

  factory SweChartResult.fromJson(Map<String, dynamic> json) {
    final planetsJson = json['planets'] as Map<String, dynamic>;
    final planets = <String, SwePlanetData>{};
    for (final entry in planetsJson.entries) {
      if (entry.value is Map) {
        final data = entry.value as Map<String, dynamic>;
        if (!data.containsKey('error')) {
          planets[entry.key] = SwePlanetData.fromJson(data);
        }
      }
    }
    return SweChartResult(
      jd: (json['jd'] as num).toDouble(),
      planets: planets,
      houses: SweHousesData.fromJson(json['houses'] as Map<String, dynamic>),
    );
  }

  /// PlanetPosition に変換（Dart側の型に合わせる）
  PlanetPosition toPlanetPosition(String key) {
    final p = planets[key];
    if (p == null) {
      // フォールバック：不明惑星
      return PlanetPosition(
        name: key, symbol: '?',
        longitude: 0, latitude: 0, distance: 0,
        sign: ZodiacSign.aries, degree: 0, isRetrograde: false,
      );
    }
    return PlanetPosition(
      name:        p.name,
      symbol:      p.symbol,
      longitude:   p.longitude,
      latitude:    p.latitude,
      distance:    p.distance,
      sign:        SwissEphemeris.getZodiacSign(p.longitude),
      degree:      p.longitude % 30,
      isRetrograde: p.isRetrograde,
    );
  }

  /// ハウスカスプリスト（index 0 は未使用、1〜12がカスプ）
  List<double> get houseCuspsList {
    // APIは 0-indexed 12要素を返す → [0]が1H, [1]が2H...
    final raw = houses.cusps;
    if (raw.length < 12) {
      return List.generate(13, (i) => (i * 30.0) % 360);
    }
    // index 0 を未使用のダミーとして先頭に追加
    return [0.0, ...raw];  // [0]=dummy, [1]=1H, ..., [12]=12H
  }
}

class SwePlanetData {
  final double longitude;
  final double latitude;
  final double distance;
  final double speed;
  final bool   isRetrograde;
  final String name;
  final String symbol;
  final int    signIndex;
  final String signJp;
  final double degreeInSign;

  SwePlanetData({
    required this.longitude,
    required this.latitude,
    required this.distance,
    required this.speed,
    required this.isRetrograde,
    required this.name,
    required this.symbol,
    required this.signIndex,
    required this.signJp,
    required this.degreeInSign,
  });

  factory SwePlanetData.fromJson(Map<String, dynamic> j) => SwePlanetData(
    longitude:    (j['longitude']    as num).toDouble(),
    latitude:     (j['latitude']     as num).toDouble(),
    distance:     (j['distance']     as num).toDouble(),
    speed:        (j['speed']        as num).toDouble(),
    isRetrograde: j['isRetrograde']  as bool,
    name:         j['name']          as String,
    symbol:       j['symbol']        as String,
    signIndex:    (j['signIndex']    as num).toInt(),
    signJp:       j['signJp']        as String,
    degreeInSign: (j['degreeInSign'] as num).toDouble(),
  );
}

class SweHousesData {
  final List<double> cusps;  // 12要素（0-indexed: [0]=1H）
  final double asc;
  final double mc;

  SweHousesData({required this.cusps, required this.asc, required this.mc});

  factory SweHousesData.fromJson(Map<String, dynamic> j) {
    final rawCusps = (j['cusps'] as List).map((e) => (e as num).toDouble()).toList();
    return SweHousesData(
      cusps: rawCusps,
      asc:   (j['asc'] as num).toDouble(),
      mc:    (j['mc']  as num).toDouble(),
    );
  }
}
