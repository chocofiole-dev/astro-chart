import 'dart:math';
import 'package:flutter/material.dart';
import '../core/ephemeris.dart';
import '../models/horoscope_chart.dart';

/// ホロスコープ円形チャート描画 (CustomPainter)
/// 
/// 描画規則（西洋占星術標準）：
/// - ASC（1ハウスカスプ）: 円の左（9時方向）
/// - IC（4ハウスカスプ）: 円の下（6時方向付近）
/// - DSC（7ハウスカスプ）: 円の右（3時方向）
/// - MC（10ハウスカスプ）: 円の上（12時方向付近）
///
/// 変換式: screenDeg = (ASC - eclipticLon + 180) % 360
/// 1〜6ハウス=下半球、7〜12ハウス=上半球
///
/// 円の半径比率:
///   outerR  = 1.00  外周（黄道帯の外縁）
///   zodiacR = 0.85  黄道帯の内縁
///   houseR  = 0.70  ハウス番号・惑星配置
///   innerR  = 0.45  中央円
class HoroscopeChartPainter extends CustomPainter {
  final HoroscopeChart chart;
  final bool showAspects;
  final bool showHouses;

  // 円の比率定数
  static const double _kOuter    = 1.00;  // 外周
  static const double _kZodiac   = 0.85;  // 黄道帯内縁
  static const double _kHouseNum = 0.63;  // ハウス番号
  static const double _kPlanet   = 0.72;  // 惑星シンボル
  static const double _kInner    = 0.45;  // 中央円

  HoroscopeChartPainter({
    required this.chart,
    this.showAspects = true,
    this.showHouses = true,
  });

  /// 黄道経度 → 画面角度（ラジアン）変換
  /// screen = (ASC - lon + 180) % 360
  /// ASC=左(180°), IC=下(90°付近), DSC=右(0°), MC=上(270°付近)
  double _toScreenRad(double eclipticLon) {
    final screenDeg = (chart.ascendant - eclipticLon + 180.0) % 360.0;
    return screenDeg * pi / 180.0;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.46;

    _drawBackground(canvas, center, radius);
    _drawRings(canvas, center, radius);
    _drawZodiacWheel(canvas, center, radius);
    if (showHouses) _drawHouses(canvas, center, radius);
    if (showAspects) _drawAspects(canvas, center, radius);
    _drawPlanets(canvas, center, radius);
    _drawAngleLabels(canvas, center, radius);
    _drawCenterInfo(canvas, center, radius);
  }

  /// 背景
  void _drawBackground(Canvas canvas, Offset center, double radius) {
    final gradient = RadialGradient(
      colors: [
        const Color(0xFFFFFBF7),
        const Color(0xFFF8F4EF),
        const Color(0xFFEDE8E0),
      ],
      stops: const [0.0, 0.6, 1.0],
    );
    final paint = Paint()
      ..shader = gradient.createShader(
          Rect.fromCircle(center: center, radius: radius * 1.2));
    canvas.drawCircle(center, radius * 1.2, paint);
  }

  /// リング描画（外周・黄道内縁・中央円）
  void _drawRings(Canvas canvas, Offset center, double radius) {
    final gold = Paint()
      ..color = const Color(0xFF7B5EA7).withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final goldThin = Paint()
      ..color = const Color(0xFF7B5EA7).withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    final goldFaint = Paint()
      ..color = const Color(0xFF7B5EA7).withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    canvas.drawCircle(center, radius * _kOuter,    gold);
    canvas.drawCircle(center, radius * _kZodiac,   goldThin);
    // 中央円の境界線（ハウスラインと同色・同太さ）
    canvas.drawCircle(
      center,
      radius * _kInner,
      Paint()
        ..color = const Color(0xFF7B5EA7).withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  /// 黄道12宮ホイール描画
  void _drawZodiacWheel(Canvas canvas, Offset center, double radius) {
    for (int i = 0; i < 12; i++) {
      final signStartLon = i * 30.0;
      final signEndLon   = (i + 1) * 30.0;
      final signMidLon   = i * 30.0 + 15.0;

      final startRad = _toScreenRad(signStartLon);
      final endRad   = _toScreenRad(signEndLon);

      // サイン背景色（扇形）
      final signColor = ZodiacSign.values[i].signColor;
      final bgPaint = Paint()
        ..color = signColor.withValues(alpha: 0.18)
        ..style = PaintingStyle.fill;

      double sweepRad = endRad - startRad;
      while (sweepRad > pi)  { sweepRad -= 2 * pi; }
      while (sweepRad < -pi) { sweepRad += 2 * pi; }

      final path = Path();
      path.moveTo(
        center.dx + radius * _kZodiac * cos(startRad),
        center.dy + radius * _kZodiac * sin(startRad),
      );
      path.arcTo(
        Rect.fromCircle(center: center, radius: radius * _kOuter),
        startRad, sweepRad, false,
      );
      path.arcTo(
        Rect.fromCircle(center: center, radius: radius * _kZodiac),
        endRad, -sweepRad, false,
      );
      path.close();
      canvas.drawPath(path, bgPaint);

      // サイン区切り線（黄道帯内）
      final linePaint = Paint()
        ..color = const Color(0xFF7B5EA7).withValues(alpha: 0.35)
        ..strokeWidth = 0.8;
      canvas.drawLine(
        center + Offset(radius * _kZodiac * cos(startRad), radius * _kZodiac * sin(startRad)),
        center + Offset(radius * _kOuter  * cos(startRad), radius * _kOuter  * sin(startRad)),
        linePaint,
      );

      // サインシンボル
      final midRad  = _toScreenRad(signMidLon);
      final symbolR = radius * (_kZodiac + _kOuter) / 2;
      _drawText(
        canvas,
        ZodiacSign.values[i].symbol,
        center + Offset(symbolR * cos(midRad), symbolR * sin(midRad)),
        fontSize: radius * 0.065,
        color: ZodiacSign.values[i].signColor.withValues(alpha: 0.9),
      );
    }

    // 度数マーク（黄道外周内側に刻み）
    for (int deg = 0; deg < 360; deg++) {
      if (deg % 30 == 0) continue;
      final rad = _toScreenRad(deg.toDouble());
      double tickLen;
      if (deg % 10 == 0)     { tickLen = 0.04; }
      else if (deg % 5 == 0) { tickLen = 0.025; }
      else                   { tickLen = 0.012; }

      final alpha = deg % 5 == 0 ? 0.45 : 0.15;
      final tickPaint = Paint()
        ..color = const Color(0xFF7B5EA7).withValues(alpha: alpha)
        ..strokeWidth = 0.5;
      canvas.drawLine(
        center + Offset(radius * _kOuter * cos(rad), radius * _kOuter * sin(rad)),
        center + Offset(radius * (_kOuter - tickLen) * cos(rad),
                        radius * (_kOuter - tickLen) * sin(rad)),
        tickPaint,
      );
    }
  }

  /// ハウスライン描画（プラシーダス）
  /// ラインは中央円から黄道帯内縁まで引く
  /// カスプ度数を黄道帯外側に表示
  void _drawHouses(Canvas canvas, Offset center, double radius) {
    if (chart.houseCusps.length < 13) return;

    for (int i = 1; i <= 12; i++) {
      final cuspLon  = chart.houseCusps[i];
      final angleRad = _toScreenRad(cuspLon);
      final isAngle  = (i == 1 || i == 4 || i == 7 || i == 10);

      // ハウスライン（中央円〜黄道帯内縁）
      final linePaint = Paint()
        ..color = isAngle
            ? const Color(0xFFCC4444).withValues(alpha: 0.85)
            : const Color(0xFF7B5EA7).withValues(alpha: 0.5)
        ..strokeWidth = isAngle ? 2.2 : 1.2;

      canvas.drawLine(
        center + Offset(radius * _kInner  * cos(angleRad), radius * _kInner  * sin(angleRad)),
        center + Offset(radius * _kZodiac * cos(angleRad), radius * _kZodiac * sin(angleRad)),
        linePaint,
      );

      // カスプ度数（黄道帯のすぐ外に2行表示）
      // 形式: 度数（整数）/ 分（整数）
      final signIdx  = (cuspLon / 30).floor() % 12;
      final degInSign = cuspLon - signIdx * 30;
      final degInt   = degInSign.floor();
      final minInt   = ((degInSign - degInt) * 60).round();

      final cuspTextR = radius * (_kOuter + 0.07);
      // カスプ度数は全て黒・太字で見やすく
      const degColor = Color(0xFF1A1A1A);

      // 度数と分を2行で表示
      final degStr = degInt.toString().padLeft(2, '0');
      final minStr = minInt.toString().padLeft(2, '0');
      final cuspPos = center + Offset(cuspTextR * cos(angleRad), cuspTextR * sin(angleRad));

      // 1行目: 度数（大きめ・太字）
      _drawText(
        canvas,
        degStr,
        cuspPos + Offset(-radius * 0.028 * sin(angleRad),  radius * 0.028 * cos(angleRad)),
        fontSize: radius * 0.052,
        color: degColor,
        bold: true,
      );
      // 2行目: 分
      _drawText(
        canvas,
        minStr,
        cuspPos + Offset( radius * 0.028 * sin(angleRad), -radius * 0.028 * cos(angleRad)),
        fontSize: radius * 0.044,
        color: degColor.withValues(alpha: 0.8),
      );

      // ハウス番号（ハウスの黄道弧中央）
      final nextHouse = i < 12 ? i + 1 : 1;
      final nextCusp  = chart.houseCusps[nextHouse];
      final arcLen    = _eclipticArcTo(cuspLon, nextCusp);
      var   midLon    = cuspLon + arcLen / 2;
      if (midLon >= 360) { midLon -= 360; }
      final midRad = _toScreenRad(midLon);
      final numR   = radius * _kHouseNum;

      _drawText(
        canvas,
        '$i',
        center + Offset(numR * cos(midRad), numR * sin(midRad)),
        fontSize: radius * 0.050,
        color: const Color(0xFF7B5EA7).withValues(alpha: 0.65),
      );
    }
  }

  /// 黄道上の a→b の弧（順行方向、0〜360°）
  double _eclipticArcTo(double a, double b) {
    double diff = b - a;
    while (diff < 0)   { diff += 360; }
    while (diff > 360) { diff -= 360; }
    return diff;
  }

  /// アスペクトライン（中央円内部）
  void _drawAspects(Canvas canvas, Offset center, double radius) {
    final innerR = radius * (_kInner - 0.01);
    for (final aspect in chart.aspects.where((a) => a.type.isMajor)) {
      final p1Rad = _toScreenRad(aspect.planet1.longitude);
      final p2Rad = _toScreenRad(aspect.planet2.longitude);
      final p1 = center + Offset(innerR * cos(p1Rad), innerR * sin(p1Rad));
      final p2 = center + Offset(innerR * cos(p2Rad), innerR * sin(p2Rad));

      final strength = 1.0 - (aspect.orb / aspect.type.orb);
      final paint = Paint()
        ..color = Color(aspect.type.color).withValues(alpha: 0.35 * strength)
        ..strokeWidth = 1.0 * strength
        ..style = PaintingStyle.stroke;

      canvas.drawLine(p1, p2, paint);
    }
  }

  /// 惑星描画
  /// 黄道帯の内側（houseR付近）に配置
  void _drawPlanets(Canvas canvas, Offset center, double radius) {
    final planetR = radius * _kPlanet;

    // 重なり回避
    final placements = _avoidOverlap(chart.allPlanets);

    for (int i = 0; i < chart.allPlanets.length; i++) {
      final planet     = chart.allPlanets[i];
      final displayLon = placements[i];
      final rad        = _toScreenRad(displayLon);
      final pos        = center + Offset(planetR * cos(rad), planetR * sin(rad));

      // 実際の黄道位置マーカー（黄道帯内縁上のドット）
      final trueRad  = _toScreenRad(planet.longitude);
      final truePos  = center + Offset(radius * (_kZodiac - 0.01) * cos(trueRad),
                                       radius * (_kZodiac - 0.01) * sin(trueRad));

      // 接続線
      final lonDiff0 = (displayLon - planet.longitude).abs();
      final lonDiff  = lonDiff0 > 180 ? 360 - lonDiff0 : lonDiff0;
      if (lonDiff > 2.5) {
        canvas.drawLine(truePos, pos,
          Paint()
            ..color = const Color(0xFF2D1B4E).withValues(alpha: 0.2)
            ..strokeWidth = 0.5,
        );
      }

      // 位置ドット
      canvas.drawCircle(truePos, 2.0,
          Paint()..color = _planetColor(planet).withValues(alpha: 0.85));

      // 惑星シンボル背景（小円）
      canvas.drawCircle(pos, radius * 0.042,
          Paint()..color = const Color(0xFFF8F4EF).withValues(alpha: 0.92));

      // 惑星シンボル
      _drawText(
        canvas,
        planet.symbol,
        pos,
        fontSize: radius * 0.055,
        color: _planetColor(planet),
        bold: true,
      );

      // 惑星の度数（シンボルの下に黒・大きめ）
      final signIdx   = (planet.longitude / 30).floor() % 12;
      final degInSign = planet.longitude - signIdx * 30;
      final degInt    = degInSign.floor();
      final minInt    = ((degInSign - degInt) * 60).round();
      _drawText(
        canvas,
        '${degInt.toString().padLeft(2, '0')}°${minInt.toString().padLeft(2, '0')}',
        pos + Offset(0, radius * 0.062),
        fontSize: radius * 0.036,
        color: const Color(0xFF1A1A1A),
      );

      // 逆行マーク
      if (planet.isRetrograde) {
        _drawText(
          canvas,
          '℞',
          pos + Offset(radius * 0.038, -radius * 0.038),
          fontSize: radius * 0.030,
          color: const Color(0xFFFF6B6B),
        );
      }
    }
  }

  /// ASC/DSC/MC/IC ラベルと度数
  void _drawAngleLabels(Canvas canvas, Offset center, double radius) {
    final asc = chart.ascendant;
    final mc  = chart.mc;
    final dsc = (asc + 180) % 360.0;
    final ic  = (mc  + 180) % 360.0;

    _drawAngleLabel(canvas, center, radius, asc, 'Asc',  color: const Color(0xFFCC4444));
    _drawAngleLabel(canvas, center, radius, dsc, 'Dsc',  color: const Color(0xFFCC4444));
    _drawAngleLabel(canvas, center, radius, mc,  'Mc',   color: const Color(0xFF2E8B57));
    _drawAngleLabel(canvas, center, radius, ic,  'Ic',   color: const Color(0xFF2E8B57));
  }

  void _drawAngleLabel(Canvas canvas, Offset center, double radius,
      double eclipticLon, String label,
      {Color color = const Color(0xFFFF8080)}) {
    final rad = _toScreenRad(eclipticLon);
    // ラベルは黄道帯内縁のすぐ内側
    final labelR = radius * (_kZodiac - 0.06);
    final pos    = center + Offset(labelR * cos(rad), labelR * sin(rad));
    _drawText(canvas, label, pos, fontSize: radius * 0.048, color: color, bold: true);
  }

  /// 中央情報（中央円内）
  void _drawCenterInfo(Canvas canvas, Offset center, double radius) {
    final innerR = radius * _kInner;
    canvas.drawCircle(center, innerR,
        Paint()..color = const Color(0xFFFFFBF7).withValues(alpha: 0.95));

    final sunSign  = chart.sun.sign;
    final moonSign = chart.moon.sign;
    final ascSign  = chart.ascSign;

    _drawText(canvas, '☉ ${sunSign.symbol}',
        center + Offset(0, -radius * 0.17),
        fontSize: radius * 0.068, color: const Color(0xFFB8860B), bold: true);
    _drawText(canvas, '☽ ${moonSign.symbol}',
        center + Offset(0, -radius * 0.055),
        fontSize: radius * 0.062, color: const Color(0xFF5B8DB8), bold: true);
    _drawText(canvas, 'ASC ${ascSign.symbol}',
        center + Offset(0, radius * 0.062),
        fontSize: radius * 0.057, color: const Color(0xFFCC4444), bold: true);
    _drawText(
      canvas,
      '${chart.birthData.year}年',
      center + Offset(0, radius * 0.165),
      fontSize: radius * 0.046,
      color: const Color(0xFF2D1B4E).withValues(alpha: 0.55),
    );
  }

  /// 重なり回避（黄道経度ベース）
  List<double> _avoidOverlap(List<PlanetPosition> planets) {
    List<double> angles = planets.map((p) => p.longitude).toList();
    const minDist = 7.5;
    for (int iter = 0; iter < 60; iter++) {
      bool changed = false;
      for (int i = 0; i < angles.length; i++) {
        for (int j = i + 1; j < angles.length; j++) {
          double diff = angles[j] - angles[i];
          while (diff > 180)  { diff -= 360; }
          while (diff < -180) { diff += 360; }
          if (diff.abs() < minDist) {
            final push = (minDist - diff.abs()) / 2 + 0.1;
            if (diff >= 0) {
              angles[i] -= push;
              angles[j] += push;
            } else {
              angles[i] += push;
              angles[j] -= push;
            }
            changed = true;
          }
        }
      }
      if (!changed) break;
    }
    return angles;
  }

  Color _planetColor(PlanetPosition planet) {
    const colors = {
      '太陽': Color(0xFFFFD700),
      '月': Color(0xFFADD8E6),
      '水星': Color(0xFFB0C4DE),
      '金星': Color(0xFF90EE90),
      '火星': Color(0xFFFF6347),
      '木星': Color(0xFFFFA500),
      '土星': Color(0xFF9370DB),
      '天王星': Color(0xFF40E0D0),
      '海王星': Color(0xFF6495ED),
      '冥王星': Color(0xFFDC143C),
      'ドラゴンヘッド': Color(0xFFFFFFFF),
      'キロン': Color(0xFFDA70D6),
    };
    return colors[planet.name] ?? Colors.white;
  }

  void _drawText(Canvas canvas, String text, Offset pos,
      {double fontSize = 12, Color color = Colors.white, bool bold = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          color: color,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(HoroscopeChartPainter oldDelegate) =>
      chart != oldDelegate.chart ||
      showAspects != oldDelegate.showAspects ||
      showHouses != oldDelegate.showHouses;
}
