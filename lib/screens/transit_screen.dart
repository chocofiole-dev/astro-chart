import 'dart:async';
import 'dart:math' show cos, sin, pi;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../providers/horoscope_provider.dart';
import '../models/horoscope_chart.dart';
import '../core/ephemeris.dart';

class TransitScreen extends StatefulWidget {
  final HoroscopeProvider provider;
  final bool showAspects;
  final bool wideMode;
  final bool infoOnly;
  final double colWidth;   // 左カラム幅（PC用）
  const TransitScreen({
    super.key,
    required this.provider,
    this.showAspects = true,
    this.wideMode = false,
    this.infoOnly = false,
    this.colWidth = 0,
  });
  @override
  State<TransitScreen> createState() => _TransitScreenState();
}

class _TransitScreenState extends State<TransitScreen>
    with SingleTickerProviderStateMixin {
  bool _showTransitAspects = true;
  late TabController _tabController;

  // ── タイムスライダー関連 ──
  late DateTime _currentDt;
  late DateTime _originDt;        // スライダーの中心（現在時刻）
  double _sliderValue = 0.0;      // -365 〜 +365 日
  static const double _rangeDay = 365.0;

  // アニメーション再生
  bool _isPlaying = false;
  Timer? _playTimer;
  double _playSpeed = 1.0;        // 再生速度倍率

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _originDt  = DateTime.now();
    _currentDt = widget.provider.transitDateTime;
    // スライダー値を現在のprovider日時から初期化
    final diff = _currentDt.difference(_originDt).inMinutes.toDouble();
    _sliderValue = (diff / (60 * 24)).clamp(-_rangeDay, _rangeDay);
  }

  @override
  void dispose() {
    _playTimer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────
  // スライダー変更
  // ─────────────────────────────────────────────
  void _onSliderChanged(double v) {
    setState(() => _sliderValue = v);
    _updateTransitDate();
  }

  void _updateTransitDate() {
    final newDt = _originDt.add(Duration(minutes: (_sliderValue * 24 * 60).round()));
    setState(() => _currentDt = newDt);
    widget.provider.setTransitDateTime(newDt);
  }

  // ─────────────────────────────────────────────
  // アニメーション再生/停止
  // ─────────────────────────────────────────────
  void _togglePlay() {
    if (_isPlaying) {
      _playTimer?.cancel();
      setState(() => _isPlaying = false);
    } else {
      setState(() => _isPlaying = true);
      // 1秒ごとに_playSpeed日進める
      _playTimer = Timer.periodic(const Duration(milliseconds: 300), (t) {
        setState(() {
          _sliderValue = (_sliderValue + _playSpeed * 0.1).clamp(-_rangeDay, _rangeDay);
          if (_sliderValue >= _rangeDay) {
            _sliderValue = _rangeDay;
            t.cancel();
            _isPlaying = false;
          }
        });
        _updateTransitDate();
      });
    }
  }

  void _resetToNow() {
    _playTimer?.cancel();
    setState(() {
      _isPlaying = false;
      _originDt  = DateTime.now();
      _sliderValue = 0.0;
      _currentDt = _originDt;
    });
    widget.provider.setTransitDateTime(_originDt);
  }

  // ─────────────────────────────────────────────
  // コピー機能
  // ─────────────────────────────────────────────
  void _copyAllTransitPositions(HoroscopeChart transit) {
    final buf = StringBuffer();
    buf.writeln('=== トランジット天体位置 ===');
    buf.writeln('日時: ${_formatDt(_currentDt)}');
    buf.writeln('');
    for (final p in transit.allPlanets) {
      final retro = p.isRetrograde ? ' ℞' : '';
      buf.writeln('${p.symbol} ${p.name}: ${p.sign.japName} ${p.degreeString}$retro');
    }
    Clipboard.setData(ClipboardData(text: buf.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Text('トランジット天体位置をコピーしました'),
          ],
        ),
        backgroundColor: const Color(0xFF3498DB),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _formatDt(DateTime dt) {
    return '${dt.year}/${dt.month.toString().padLeft(2,'0')}/${dt.day.toString().padLeft(2,'0')} '
        '${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
  }

  // ─────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final transit = widget.provider.transitChart;
    final natal   = widget.provider.natalChart;
    if (transit == null || natal == null) {
      return const Center(
        child: Text('ネイタルチャートを先に作成してください',
            style: TextStyle(color: Color(0xFF5A4A6A))),
      );
    }

    final aspects = _calcTransitAspects(transit, natal);

    // PC用ワイドモード: 左=チャート円のみ、右=情報のみ
    if (widget.wideMode && !widget.infoOnly) {
      // 左カラム: チャート円 + スライダー（上下に収まる）
      return Column(
        children: [
          _buildHeader(transit, aspects.length),
          _buildTimeSlider(),
          Expanded(
            child: LayoutBuilder(
              builder: (ctx, cons) {
                final colW = widget.colWidth > 0 ? widget.colWidth : cons.maxWidth;
                final available = cons.maxHeight > 0 ? cons.maxHeight - 16 : colW - 16;
                final chartSize = available.clamp(200.0, colW - 16);
                return Center(
                  child: SizedBox(
                    width: chartSize,
                    height: chartSize,
                    child: CustomPaint(
                      painter: _BiwheelPainter(
                        natal: natal,
                        transit: transit,
                        showAspects: _showTransitAspects && widget.showAspects,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // 凡例を底に固定
          _buildLegend(),
          // ヒント表示
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF2D1B4E).withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF2D1B4E).withValues(alpha: 0.08)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.open_in_full, color: const Color(0xFF2D1B4E).withValues(alpha: 0.35), size: 13),
                  const SizedBox(width: 6),
                  Text(
                    'ブラウザの幅を狭めると円が大きくなります',
                    style: TextStyle(
                      color: const Color(0xFF2D1B4E).withValues(alpha: 0.38),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    if (widget.wideMode && widget.infoOnly) {
      // 右カラム: タブ（アスペクト＋天体位置）
      return Column(
        children: [
          _buildTabBarTwoTab(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildAspectsTab(aspects),
                _buildPlanetsTab(transit, natal),
                _buildChartTab(natal, transit), // dummy 3rd
              ],
            ),
          ),
        ],
      );
    }

    // 通常モード（スマホ）
    return Column(
      children: [
        _buildHeader(transit, aspects.length),
        _buildTimeSlider(),
        _buildTabBar(),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildChartTab(natal, transit),
              _buildAspectsTab(aspects),
              _buildPlanetsTab(transit, natal),
            ],
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // ヘッダー
  // ─────────────────────────────────────────────
  Widget _buildHeader(HoroscopeChart transit, int aspectCount) {
    final isNow = _sliderValue.abs() < 0.01;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF3498DB).withValues(alpha: 0.4)),
        boxShadow: [BoxShadow(color: const Color(0xFF2D1B4E).withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0,2))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('🔄 トランジット',
                        style: TextStyle(
                            color: Color(0xFF5BB8FF),
                            fontSize: 13,
                            fontWeight: FontWeight.bold)),
                    if (!isNow) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF9040).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFFF9040).withValues(alpha: 0.5)),
                        ),
                        child: Text(
                          _sliderValue < 0 ? '過去' : '未来',
                          style: const TextStyle(color: Color(0xFFFFB060), fontSize: 10),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _formatDt(_currentDt),
                  style: TextStyle(
                    color: isNow ? const Color(0xFF2D1B4E) : const Color(0xFFE07820),
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text('有効アスペクト数: $aspectCount',
                    style: TextStyle(color: Color(0xFF9E8CB0), fontSize: 11)),
              ],
            ),
          ),
          // アスペクト表示トグル
          GestureDetector(
            onTap: () => setState(() => _showTransitAspects = !_showTransitAspects),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _showTransitAspects
                    ? const Color(0xFF3498DB).withValues(alpha: 0.25)
                    : Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: _showTransitAspects
                        ? const Color(0xFF3498DB)
                        : Colors.white30),
              ),
              child: Text('アスペクト',
                  style: TextStyle(
                      color: _showTransitAspects
                          ? const Color(0xFF5BB8FF)
                          : const Color(0xFF9E8CB0),
                      fontSize: 11,
                      fontWeight: _showTransitAspects ? FontWeight.bold : FontWeight.normal)),
            ),
          ),
          const SizedBox(width: 8),
          // 今すぐボタン
          GestureDetector(
            onTap: _resetToNow,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF2D1B4E).withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF2D1B4E).withValues(alpha: 0.2)),
              ),
              child: const Text('今',
                  style: TextStyle(color: Color(0xFF5A4A6A), fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // タイムスライダー
  // ─────────────────────────────────────────────
  Widget _buildTimeSlider() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2D1B4E).withValues(alpha: 0.1)),
        boxShadow: [BoxShadow(color: const Color(0xFF2D1B4E).withValues(alpha: 0.04), blurRadius: 6)],
      ),
      child: Column(
        children: [
          // ラベル行
          Row(
            children: [
              Text(
                '−${_rangeDay.toInt()}日',
                style: TextStyle(color: Color(0xFF9E8CB0), fontSize: 10),
              ),
              const Spacer(),
              Text(
                _sliderLabel(),
                style: const TextStyle(color: Color(0xFF5BB8FF), fontSize: 11, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              Text(
                '+${_rangeDay.toInt()}日',
                style: const TextStyle(color: Color(0xFF9E8CB0), fontSize: 10),
              ),
            ],
          ),
          // スライダー本体
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: const Color(0xFF3498DB),
              inactiveTrackColor: const Color(0xFF2D1B4E).withValues(alpha: 0.1),
              thumbColor: const Color(0xFF5BB8FF),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
              trackHeight: 3,
            ),
            child: Slider(
              value: _sliderValue,
              min: -_rangeDay,
              max: _rangeDay,
              onChanged: _onSliderChanged,
            ),
          ),
          // 操作ボタン行
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // -1年
              _timeBtn('−1年', () { setState(() => _sliderValue = (_sliderValue - 365).clamp(-_rangeDay, _rangeDay)); _updateTransitDate(); }),
              // -1月
              _timeBtn('−1月', () { setState(() => _sliderValue = (_sliderValue - 30).clamp(-_rangeDay, _rangeDay)); _updateTransitDate(); }),
              // -1日
              _timeBtn('−1日', () { setState(() => _sliderValue = (_sliderValue - 1).clamp(-_rangeDay, _rangeDay)); _updateTransitDate(); }),
              const SizedBox(width: 6),
              // 再生/停止ボタン
              GestureDetector(
                onTap: _togglePlay,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isPlaying
                        ? const Color(0xFFFF6040).withValues(alpha: 0.2)
                        : const Color(0xFF3498DB).withValues(alpha: 0.2),
                    border: Border.all(
                      color: _isPlaying ? const Color(0xFFFF8060) : const Color(0xFF5BB8FF),
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    _isPlaying ? Icons.pause : Icons.play_arrow,
                    color: _isPlaying ? const Color(0xFFFF8060) : const Color(0xFF5BB8FF),
                    size: 20,
                  ),
                ),
              ),
              // 速度選択
              const SizedBox(width: 4),
              _speedBtn(),
              const SizedBox(width: 6),
              // +1日
              _timeBtn('+1日', () { setState(() => _sliderValue = (_sliderValue + 1).clamp(-_rangeDay, _rangeDay)); _updateTransitDate(); }),
              // +1月
              _timeBtn('+1月', () { setState(() => _sliderValue = (_sliderValue + 30).clamp(-_rangeDay, _rangeDay)); _updateTransitDate(); }),
              // +1年
              _timeBtn('+1年', () { setState(() => _sliderValue = (_sliderValue + 365).clamp(-_rangeDay, _rangeDay)); _updateTransitDate(); }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _timeBtn(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF2D1B4E).withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: const Color(0xFF2D1B4E).withValues(alpha: 0.15)),
        ),
        child: Text(label,
            style: const TextStyle(color: Color(0xFF5A4A6A), fontSize: 10, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _speedBtn() {
    final speeds = [0.5, 1.0, 2.0, 5.0];
    return GestureDetector(
      onTap: () {
        final idx = speeds.indexOf(_playSpeed);
        setState(() => _playSpeed = speeds[(idx + 1) % speeds.length]);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF3498DB).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: const Color(0xFF3498DB).withValues(alpha: 0.3)),
        ),
        child: Text(
          '×${_playSpeed % 1 == 0 ? _playSpeed.toInt() : _playSpeed}',
          style: const TextStyle(color: Color(0xFF5BB8FF), fontSize: 10, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  String _sliderLabel() {
    if (_sliderValue.abs() < 0.01) return '現在';
    final days = _sliderValue.abs().round();
    final sign = _sliderValue > 0 ? '+' : '−';
    if (days >= 365) {
      final y = days ~/ 365;
      final d = days % 365;
      return '$sign${y}年${d > 0 ? ' $d日' : ''}';
    } else if (days >= 30) {
      final m = days ~/ 30;
      final d = days % 30;
      return '$sign${m}ヶ月${d > 0 ? ' $d日' : ''}';
    }
    return '$sign${days}日';
  }

  // 右カラム用2タブバー（アスペクト＋天体位置）
  Widget _buildTabBarTwoTab() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      decoration: BoxDecoration(
        color: const Color(0xFF2D1B4E).withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2D1B4E).withValues(alpha: 0.1)),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: const Color(0xFF3498DB).withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(10),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: const Color(0xFF5BB8FF),
        unselectedLabelColor: const Color(0xFF9E8CB0),
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        unselectedLabelStyle: const TextStyle(fontSize: 12),
        tabs: const [
          Tab(text: '∠ アスペクト'),
          Tab(text: '☉ 天体位置'),
          Tab(text: ''),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // タブバー
  // ─────────────────────────────────────────────
  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      decoration: BoxDecoration(
        color: const Color(0xFF2D1B4E).withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2D1B4E).withValues(alpha: 0.1)),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: const Color(0xFF3498DB).withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(10),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: const Color(0xFF5BB8FF),
        unselectedLabelColor: const Color(0xFF9E8CB0),
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        unselectedLabelStyle: const TextStyle(fontSize: 12),
        tabs: const [
          Tab(text: '🌐 チャート'),
          Tab(text: '∠ アスペクト'),
          Tab(text: '☉ 天体位置'),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // タブ1: バイホイールチャート
  // ─────────────────────────────────────────────
  Widget _buildChartTab(HoroscopeChart natal, HoroscopeChart transit) {
    return SingleChildScrollView(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = constraints.maxWidth;
                return SizedBox(
                  width: size,
                  height: size,
                  child: CustomPaint(
                    painter: _BiwheelPainter(
                      natal: natal,
                      transit: transit,
                      showAspects: _showTransitAspects && widget.showAspects,
                    ),
                  ),
                );
              },
            ),
          ),
          _buildLegend(),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2D1B4E).withValues(alpha: 0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _legendItem('外輪', const Color(0xFF5BB8FF), '現在のトランジット'),
          Container(width: 1, height: 30, color: const Color(0xFF2D1B4E).withValues(alpha: 0.1)),
          _legendItem('内輪', const Color(0xFFFFD700), 'ネイタル（出生時）'),
          Container(width: 1, height: 30, color: const Color(0xFF2D1B4E).withValues(alpha: 0.1)),
          _legendItem('ASC→', const Color(0xFFFF8080), '左（9時方向）'),
        ],
      ),
    );
  }

  Widget _legendItem(String label, Color color, String desc) {
    return Column(
      children: [
        Text(label,
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(desc,
            style: const TextStyle(color: Color(0xFF9E8CB0), fontSize: 10)),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // タブ2: アスペクト一覧
  // ─────────────────────────────────────────────
  Widget _buildAspectsTab(List<_TransitAspect> aspects) {
    if (aspects.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('✨', style: TextStyle(fontSize: 40)),
            SizedBox(height: 12),
            Text('現在オーブ内のアスペクトはありません',
                style: TextStyle(color: Color(0xFF5A4A6A), fontSize: 14)),
            SizedBox(height: 4),
            Text('（オーブ範囲内の天体配置が存在しない状態です）',
                style: TextStyle(color: Color(0xFF9E8CB0), fontSize: 12)),
          ],
        ),
      );
    }

    final hardAspects   = aspects.where((a) => a.type == AspectType.opposition || a.type == AspectType.square).toList();
    final softAspects   = aspects.where((a) => a.type == AspectType.trine || a.type == AspectType.sextile).toList();
    final conjunctions  = aspects.where((a) => a.type == AspectType.conjunction).toList();
    final others        = aspects.where((a) =>
        a.type != AspectType.opposition && a.type != AspectType.square &&
        a.type != AspectType.trine && a.type != AspectType.sextile &&
        a.type != AspectType.conjunction).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 80),
      children: [
        if (conjunctions.isNotEmpty) ...[
          _buildAspectSectionHeader('☌ コンジャンクション（合）', const Color(0xFFFFD700), conjunctions.length),
          ...conjunctions.map((a) => _buildAspectCard(a)),
        ],
        if (softAspects.isNotEmpty) ...[
          _buildAspectSectionHeader('✦ ソフトアスペクト', const Color(0xFF90EE90), softAspects.length),
          ...softAspects.map((a) => _buildAspectCard(a)),
        ],
        if (hardAspects.isNotEmpty) ...[
          _buildAspectSectionHeader('✖ ハードアスペクト', const Color(0xFFFF6B6B), hardAspects.length),
          ...hardAspects.map((a) => _buildAspectCard(a)),
        ],
        if (others.isNotEmpty) ...[
          _buildAspectSectionHeader('◇ その他アスペクト', Colors.white54, others.length),
          ...others.map((a) => _buildAspectCard(a)),
        ],
      ],
    );
  }

  Widget _buildAspectSectionHeader(String title, Color color, int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 6),
      child: Row(
        children: [
          Container(width: 3, height: 18, color: color, margin: const EdgeInsets.only(right: 8)),
          Text(title, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('$count件', style: TextStyle(color: color, fontSize: 11)),
          ),
        ],
      ),
    );
  }

  Widget _buildAspectCard(_TransitAspect a) {
    final aspColor = Color(a.type.color);
    final strength = (1.0 - a.orb / a.type.orb).clamp(0.0, 1.0);
    final orbPct   = (strength * 100).round();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [aspColor.withValues(alpha: 0.08), Colors.transparent],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: aspColor.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                _buildPlanetBadge(a.transit, isTransit: true),
                const SizedBox(width: 10),
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: aspColor.withValues(alpha: 0.18),
                    border: Border.all(color: aspColor.withValues(alpha: 0.6), width: 1.5),
                  ),
                  child: Center(
                    child: Text(a.type.symbol,
                        style: TextStyle(color: aspColor, fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 10),
                _buildPlanetBadge(a.natal, isTransit: false),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('強度 $orbPct%',
                        style: TextStyle(color: aspColor, fontSize: 11, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    SizedBox(
                      width: 60,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: strength,
                          backgroundColor: Colors.white12,
                          valueColor: AlwaysStoppedAnimation<Color>(aspColor),
                          minHeight: 6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text('オーブ ${a.orb.toStringAsFixed(1)}°',
                        style: TextStyle(color: Color(0xFF9E8CB0), fontSize: 10)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF2D1B4E).withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'T.${a.transit.name}（${a.transit.sign.japName} ${a.transit.degreeString}）'
                '  ${a.type.japName}  '
                'N.${a.natal.name}（${a.natal.sign.japName} ${a.natal.degreeString}）',
                style: const TextStyle(color: Color(0xFF2D1B4E), fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanetBadge(PlanetPosition planet, {required bool isTransit}) {
    final pColor = isTransit ? _transitColor(planet.name) : _natalColor(planet.name);
    return Column(
      children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isTransit
                ? const Color(0xFFEBF4FF)
                : const Color(0xFFFFF8E1),
            border: Border.all(
                color: isTransit
                    ? const Color(0xFF3498DB).withValues(alpha: 0.6)
                    : const Color(0xFFFFD700).withValues(alpha: 0.5),
                width: 1.5),
          ),
          child: Center(
            child: Text(planet.symbol,
                style: TextStyle(color: pColor, fontSize: 20, fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(height: 3),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: (isTransit ? const Color(0xFF3498DB) : const Color(0xFFFFD700)).withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(isTransit ? 'T' : 'N',
              style: TextStyle(
                  color: isTransit ? const Color(0xFF5BB8FF) : const Color(0xFFFFD700),
                  fontSize: 9,
                  fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // タブ3: 天体位置（コピーボタン付き）
  // ─────────────────────────────────────────────
  Widget _buildPlanetsTab(HoroscopeChart transit, HoroscopeChart natal) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 80),
      children: [
        // コピーボタン
        _buildCopySection(transit),
        const SizedBox(height: 8),
        // ヘッダー
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              _buildColHeader('天体', flex: 2),
              _buildColHeader('T: 現在の位置', flex: 3, color: const Color(0xFF5BB8FF)),
              _buildColHeader('N: ネイタル位置', flex: 3, color: const Color(0xFFFFD700)),
              _buildColHeader('移動量', flex: 2),
            ],
          ),
        ),
        const SizedBox(height: 4),
        ...List.generate(transit.allPlanets.length, (i) {
          final tp = transit.allPlanets[i];
          final natalMatches = natal.allPlanets.where((p) => p.name == tp.name).toList();
          final np = natalMatches.isNotEmpty ? natalMatches.first : null;
          return _buildPlanetRow(tp, np);
        }),
        const SizedBox(height: 16),
        _buildAngleInfo(transit, natal),
      ],
    );
  }

  /// コピーセクション（一括コピー＋個別コピー）
  Widget _buildCopySection(HoroscopeChart transit) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF4FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF3498DB).withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // タイトル＆一括コピー
          Row(
            children: [
              const Icon(Icons.copy, color: Color(0xFF5BB8FF), size: 15),
              const SizedBox(width: 6),
              Text(
                'トランジット天体位置  ${_formatDt(_currentDt)}',
                style: const TextStyle(color: Color(0xFF5BB8FF), fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _copyAllTransitPositions(transit),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3498DB).withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF3498DB).withValues(alpha: 0.5)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.copy_all, color: Color(0xFF5BB8FF), size: 13),
                      SizedBox(width: 4),
                      Text('全部コピー',
                          style: TextStyle(color: Color(0xFF5BB8FF), fontSize: 11, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // 各惑星チップ（タップでコピー）
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: transit.allPlanets.map((p) => _buildPlanetCopyChip(p)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanetCopyChip(PlanetPosition p) {
    final color = _transitColor(p.name);
    final text = '${p.symbol} ${p.sign.japName} ${p.degreeString}${p.isRetrograde ? ' ℞' : ''}';
    return GestureDetector(
      onTap: () {
        Clipboard.setData(ClipboardData(text: '${p.name}: $text'));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${p.name} をコピーしました'),
            backgroundColor: const Color(0xFF3498DB),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            duration: const Duration(seconds: 1),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(p.symbol, style: TextStyle(color: color, fontSize: 15)),
            const SizedBox(width: 4),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 9)),
                Text(
                  '${p.sign.japName} ${p.degreeString}${p.isRetrograde ? ' ℞' : ''}',
                  style: const TextStyle(color: Color(0xFF2D1B4E), fontSize: 10),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColHeader(String text, {int flex = 1, Color color = const Color(0xFF9E8CB0)}) {
    return Expanded(
      flex: flex,
      child: Text(text,
          style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildPlanetRow(PlanetPosition transit, PlanetPosition? natal) {
    String movStr = '';
    Color movColor = Colors.white54;
    if (natal != null) {
      double diff = transit.longitude - natal.longitude;
      while (diff > 180)  diff -= 360;
      while (diff < -180) diff += 360;
      final sign = diff >= 0 ? '+' : '';
      movStr = '$sign${diff.toStringAsFixed(1)}°';
      movColor = diff.abs() < 5 ? Colors.white38 : (diff > 0 ? const Color(0xFF90EE90) : const Color(0xFFFF9090));
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF2D1B4E).withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Text(transit.symbol, style: TextStyle(fontSize: 18, color: _natalColor(transit.name))),
                const SizedBox(width: 4),
                Text(transit.name,
                    style: const TextStyle(color: Color(0xFF2D1B4E), fontSize: 11),
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Text(transit.sign.symbol, style: TextStyle(fontSize: 14, color: transit.sign.signColor)),
                const SizedBox(width: 3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(transit.sign.japName,
                          style: TextStyle(color: transit.sign.signColor.withValues(alpha: 0.9), fontSize: 10)),
                      Text(transit.degreeString,
                          style: const TextStyle(color: Color(0xFF5A4A6A), fontSize: 11)),
                    ],
                  ),
                ),
                if (transit.isRetrograde)
                  const Text('℞', style: TextStyle(color: Color(0xFFFF6B6B), fontSize: 10)),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: natal != null
                ? Row(
                    children: [
                      Text(natal.sign.symbol,
                          style: TextStyle(fontSize: 14, color: natal.sign.signColor.withValues(alpha: 0.7))),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(natal.sign.japName,
                                style: TextStyle(color: natal.sign.signColor.withValues(alpha: 0.7), fontSize: 10)),
                            Text(natal.degreeString,
                                style: const TextStyle(color: Color(0xFF9E8CB0), fontSize: 11)),
                          ],
                        ),
                      ),
                    ],
                  )
                : Text('—', style: const TextStyle(color: Color(0xFF9E8CB0), fontSize: 12)),
          ),
          Expanded(
            flex: 2,
            child: Text(movStr,
                style: TextStyle(color: movColor, fontSize: 11, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildAngleInfo(HoroscopeChart transit, HoroscopeChart natal) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF3498DB).withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('アングル情報',
              style: TextStyle(color: Color(0xFF5BB8FF), fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildAngleTile('ASC', natal.ascendant, natal.ascSign),
              const SizedBox(width: 8),
              _buildAngleTile('MC', natal.mc, SwissEphemeris.getZodiacSign(natal.mc)),
              const SizedBox(width: 8),
              _buildAngleTile('DSC', (natal.ascendant + 180) % 360,
                  SwissEphemeris.getZodiacSign((natal.ascendant + 180) % 360)),
              const SizedBox(width: 8),
              _buildAngleTile('IC', (natal.mc + 180) % 360,
                  SwissEphemeris.getZodiacSign((natal.mc + 180) % 360)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAngleTile(String label, double lon, ZodiacSign sign) {
    final deg = (lon % 30).floor();
    final min = (((lon % 30) - deg) * 60).round();
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F4EF),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(label,
                style: const TextStyle(color: Color(0xFFFF8080), fontSize: 11, fontWeight: FontWeight.bold)),
            Text(sign.symbol, style: TextStyle(fontSize: 16, color: sign.signColor)),
            Text(sign.japName, style: TextStyle(color: sign.signColor.withValues(alpha: 0.8), fontSize: 9)),
            Text('${deg.toString().padLeft(2,'0')}°${min.toString().padLeft(2,'0')}\'',
                style: const TextStyle(color: Color(0xFF5A4A6A), fontSize: 10)),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // アスペクト計算
  // ─────────────────────────────────────────────
  List<_TransitAspect> _calcTransitAspects(HoroscopeChart transit, HoroscopeChart natal) {
    final aspects = <_TransitAspect>[];
    for (final tp in transit.allPlanets) {
      for (final np in natal.allPlanets) {
        double angle = (tp.longitude - np.longitude).abs();
        if (angle > 180) angle = 360 - angle;
        for (final type in AspectType.values.where((a) => a.isMajor)) {
          final orb = (angle - type.exactAngle).abs();
          if (orb <= type.orb * 0.8) {
            aspects.add(_TransitAspect(transit: tp, natal: np, type: type, orb: orb));
          }
        }
      }
    }
    aspects.sort((a, b) => a.orb.compareTo(b.orb));
    return aspects;
  }

  // ─────────────────────────────────────────────
  // カラーヘルパー
  // ─────────────────────────────────────────────
  Color _natalColor(String name) {
    const colors = {
      '太陽': Color(0xFFFFD700), '月': Color(0xFFADD8E6),
      '水星': Color(0xFFB0C4DE), '金星': Color(0xFF90EE90),
      '火星': Color(0xFFFF6347), '木星': Color(0xFFFFA500),
      '土星': Color(0xFF9370DB), '天王星': Color(0xFF40E0D0),
      '海王星': Color(0xFF6495ED), '冥王星': Color(0xFFDC143C),
      'ドラゴンヘッド': Color(0xFFFFFFFF), 'キロン': Color(0xFFDA70D6),
    };
    return colors[name] ?? Colors.white;
  }

  Color _transitColor(String name) {
    const colors = {
      '太陽': Color(0xFFFFE066), '月': Color(0xFFB8E8FF),
      '水星': Color(0xFFCCDDFF), '金星': Color(0xFF80FFB0),
      '火星': Color(0xFFFF8060), '木星': Color(0xFFFFBB44),
      '土星': Color(0xFFBB99FF), '天王星': Color(0xFF55FFEE),
      '海王星': Color(0xFF77AAFF), '冥王星': Color(0xFFFF4466),
      'ドラゴンヘッド': Color(0xFFEEEEEE), 'キロン': Color(0xFFFF99EE),
    };
    return colors[name] ?? const Color(0xFF88CCFF);
  }
}

// ─────────────────────────────────────────────
class _TransitAspect {
  final PlanetPosition transit;
  final PlanetPosition natal;
  final AspectType type;
  final double orb;
  const _TransitAspect({
    required this.transit, required this.natal,
    required this.type, required this.orb,
  });
}

// ─────────────────────────────────────────────────────────────────
/// バイホイール描画
// ─────────────────────────────────────────────────────────────────
class _BiwheelPainter extends CustomPainter {
  final HoroscopeChart natal;
  final HoroscopeChart transit;
  final bool showAspects;

  static const double _kOuter   = 1.00;
  static const double _kZodiac  = 0.845;
  static const double _kTransit = 0.725;
  static const double _kDivider = 0.600;
  static const double _kNatal   = 0.490;
  static const double _kInner   = 0.355;

  const _BiwheelPainter({
    required this.natal,
    required this.transit,
    this.showAspects = true,
  });

  double _toRad(double lon) {
    final deg = (natal.ascendant - lon + 180.0) % 360.0;
    return deg * pi / 180.0;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final R = size.width * 0.46;

    _drawBackground(canvas, center, R);
    _drawZodiacBand(canvas, center, R);
    _drawHouseLines(canvas, center, R);
    _drawDividerRing(canvas, center, R);
    if (showAspects) _drawAspectLines(canvas, center, R);
    _drawNatalPlanets(canvas, center, R);
    _drawTransitPlanets(canvas, center, R);
    _drawRings(canvas, center, R);
    _drawAngleMarkers(canvas, center, R);
    _drawCenterInfo(canvas, center, R);
  }

  void _drawBackground(Canvas canvas, Offset center, double R) {
    canvas.drawCircle(
      center, R * _kOuter,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF1A0533), Color(0xFF0D0221), Colors.black],
          stops: [0.0, 0.6, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: R * 1.1)),
    );
  }

  void _drawZodiacBand(Canvas canvas, Offset center, double R) {
    for (int i = 0; i < 12; i++) {
      final startLon = i * 30.0;
      final endLon   = startLon + 30.0;
      final midLon   = startLon + 15.0;

      final startRad = _toRad(startLon);
      final endRad   = _toRad(endLon);

      double sweep = endRad - startRad;
      while (sweep > pi)  { sweep -= 2 * pi; }
      while (sweep < -pi) { sweep += 2 * pi; }

      final signColor = ZodiacSign.values[i].signColor;
      final path = Path()
        ..moveTo(center.dx + R * _kZodiac * cos(startRad),
                 center.dy + R * _kZodiac * sin(startRad))
        ..arcTo(Rect.fromCircle(center: center, radius: R * _kOuter), startRad, sweep, false)
        ..arcTo(Rect.fromCircle(center: center, radius: R * _kZodiac), endRad, -sweep, false)
        ..close();
      canvas.drawPath(path, Paint()..color = signColor.withValues(alpha: 0.22));

      canvas.drawLine(
        center + Offset(R * _kZodiac * cos(startRad), R * _kZodiac * sin(startRad)),
        center + Offset(R * _kOuter  * cos(startRad), R * _kOuter  * sin(startRad)),
        Paint()
          ..color = const Color(0xFFFFD700).withValues(alpha: 0.40)
          ..strokeWidth = 0.7,
      );

      final midRad  = _toRad(midLon);
      final symbolR = R * (_kZodiac + _kOuter) / 2;
      _drawText(canvas, ZodiacSign.values[i].symbol,
          center + Offset(symbolR * cos(midRad), symbolR * sin(midRad)),
          fontSize: R * 0.060, color: signColor.withValues(alpha: 0.95));
    }
  }

  void _drawHouseLines(Canvas canvas, Offset center, double R) {
    if (natal.houseCusps.length < 13) return;
    for (int i = 1; i <= 12; i++) {
      final rad     = _toRad(natal.houseCusps[i]);
      final isAngle = (i == 1 || i == 4 || i == 7 || i == 10);

      canvas.drawLine(
        center + Offset(R * _kInner  * cos(rad), R * _kInner  * sin(rad)),
        center + Offset(R * _kZodiac * cos(rad), R * _kZodiac * sin(rad)),
        Paint()
          ..color = isAngle
              ? const Color(0xFFFF8080).withValues(alpha: 1.0)
              : const Color(0xFF88CCFF).withValues(alpha: 0.75)
          ..strokeWidth = isAngle ? 2.2 : 1.5,
      );

      final nextCusp = natal.houseCusps[i < 12 ? i + 1 : 1];
      var arc = nextCusp - natal.houseCusps[i];
      if (arc < 0) arc += 360;
      final midRad = _toRad(natal.houseCusps[i] + arc / 2);
      final numR   = R * (_kDivider + _kNatal) / 2;
      _drawText(canvas, '$i',
          center + Offset(numR * cos(midRad), numR * sin(midRad)),
          fontSize: R * 0.042, color: Colors.white.withValues(alpha: 0.45));
    }
  }

  void _drawDividerRing(Canvas canvas, Offset center, double R) {
    canvas.drawCircle(center, R * _kDivider,
        Paint()
          ..color = const Color(0xFF3498DB).withValues(alpha: 0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8);
  }

  void _drawAspectLines(Canvas canvas, Offset center, double R) {
    final innerR = R * (_kInner - 0.01);
    for (final tp in transit.allPlanets) {
      for (final np in natal.allPlanets) {
        double angle = (tp.longitude - np.longitude).abs();
        if (angle > 180) angle = 360 - angle;
        for (final type in AspectType.values.where((a) => a.isMajor)) {
          final orb = (angle - type.exactAngle).abs();
          if (orb <= type.orb * 0.8) {
            final strength = (1.0 - orb / type.orb).clamp(0.0, 1.0);
            canvas.drawLine(
              center + Offset(innerR * cos(_toRad(tp.longitude)), innerR * sin(_toRad(tp.longitude))),
              center + Offset(innerR * cos(_toRad(np.longitude)), innerR * sin(_toRad(np.longitude))),
              Paint()
                ..color = Color(type.color).withValues(alpha: 0.40 * strength)
                ..strokeWidth = 0.8 + strength * 0.7
                ..style = PaintingStyle.stroke,
            );
          }
        }
      }
    }
  }

  void _drawNatalPlanets(Canvas canvas, Offset center, double R) {
    final natalR   = R * _kNatal;
    final adjusted = _avoidOverlap(natal.allPlanets);

    for (int i = 0; i < natal.allPlanets.length; i++) {
      final planet  = natal.allPlanets[i];
      final rad     = _toRad(adjusted[i]);
      final pos     = center + Offset(natalR * cos(rad), natalR * sin(rad));

      final trueRad = _toRad(planet.longitude);
      final dotPos  = center + Offset(R * _kDivider * cos(trueRad), R * _kDivider * sin(trueRad));
      canvas.drawCircle(dotPos, 2.8,
          Paint()..color = _natalPlanetColor(planet.name).withValues(alpha: 0.9));

      final diff = _angleDiff(adjusted[i], planet.longitude);
      if (diff.abs() > 2.5) {
        canvas.drawLine(dotPos, pos,
            Paint()..color = Colors.white.withValues(alpha: 0.18)..strokeWidth = 0.5);
      }

      canvas.drawCircle(pos, R * 0.048,
          Paint()..color = const Color(0xFF0A0118).withValues(alpha: 0.92));

      _drawText(canvas, planet.symbol, pos,
          fontSize: R * 0.058, color: _natalPlanetColor(planet.name), bold: true);

      _drawText(canvas, _degStr(planet.longitude), pos + Offset(0, R * 0.060),
          fontSize: R * 0.026, color: _natalPlanetColor(planet.name).withValues(alpha: 0.55));

      if (planet.isRetrograde) {
        _drawText(canvas, '℞', pos + Offset(R * 0.042, -R * 0.042),
            fontSize: R * 0.028, color: const Color(0xFFFF6B6B));
      }
    }
  }

  void _drawTransitPlanets(Canvas canvas, Offset center, double R) {
    final transitR = R * _kTransit;
    final adjusted = _avoidOverlap(transit.allPlanets);

    for (int i = 0; i < transit.allPlanets.length; i++) {
      final planet = transit.allPlanets[i];
      final rad    = _toRad(adjusted[i]);
      final pos    = center + Offset(transitR * cos(rad), transitR * sin(rad));

      final trueRad = _toRad(planet.longitude);
      final dotPos  = center + Offset(R * _kZodiac * cos(trueRad), R * _kZodiac * sin(trueRad));
      canvas.drawCircle(dotPos, 2.8,
          Paint()..color = const Color(0xFF5BB8FF).withValues(alpha: 0.9));

      final diff = _angleDiff(adjusted[i], planet.longitude);
      if (diff.abs() > 2.5) {
        canvas.drawLine(dotPos, pos,
            Paint()..color = const Color(0xFF3498DB).withValues(alpha: 0.25)..strokeWidth = 0.5);
      }

      canvas.drawCircle(pos, R * 0.058,
          Paint()..color = const Color(0xFF0D2040).withValues(alpha: 0.93));
      canvas.drawCircle(pos, R * 0.058,
          Paint()
            ..color = const Color(0xFF3498DB).withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2);

      _drawText(canvas, planet.symbol, pos,
          fontSize: R * 0.072, color: _transitPlanetColor(planet.name), bold: true);

      _drawText(canvas, _degStr(planet.longitude), pos + Offset(0, R * 0.070),
          fontSize: R * 0.028, color: _transitPlanetColor(planet.name).withValues(alpha: 0.65));

      if (planet.isRetrograde) {
        _drawText(canvas, '℞', pos + Offset(R * 0.052, -R * 0.050),
            fontSize: R * 0.030, color: const Color(0xFFFF6B6B));
      }
    }
  }

  void _drawRings(Canvas canvas, Offset center, double R) {
    final gold  = Paint()..style = PaintingStyle.stroke..color = const Color(0xFFFFD700).withValues(alpha: 0.80)..strokeWidth = 1.8;
    final faint = Paint()..style = PaintingStyle.stroke..color = const Color(0xFFFFD700).withValues(alpha: 0.40)..strokeWidth = 1.0;
    canvas.drawCircle(center, R * _kOuter,  gold);
    canvas.drawCircle(center, R * _kZodiac, faint);
    // 中央円の境界線（ハウスラインと同色・同太さ）
    canvas.drawCircle(
      center, R * _kInner,
      Paint()
        ..color = const Color(0xFF88CCFF).withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  void _drawAngleMarkers(Canvas canvas, Offset center, double R) {
    final asc = natal.ascendant;
    final mc  = natal.mc;
    _drawAngleMark(canvas, center, R, asc,               'ASC', const Color(0xFFFF8080));
    _drawAngleMark(canvas, center, R, (asc + 180) % 360, 'DSC', const Color(0xFFFF8080));
    _drawAngleMark(canvas, center, R, mc,                'MC',  const Color(0xFF90EE90));
    _drawAngleMark(canvas, center, R, (mc  + 180) % 360, 'IC',  const Color(0xFF90EE90));
  }

  void _drawAngleMark(Canvas canvas, Offset center, double R, double lon, String label, Color color) {
    final rad    = _toRad(lon);
    final labelR = R * (_kZodiac - 0.055);
    _drawText(canvas, label,
        center + Offset(labelR * cos(rad), labelR * sin(rad)),
        fontSize: R * 0.043, color: color, bold: true);
  }

  void _drawCenterInfo(Canvas canvas, Offset center, double R) {
    canvas.drawCircle(center, R * _kInner,
        Paint()..color = const Color(0xFF080118).withValues(alpha: 0.93));

    _drawText(canvas, '☉ ${natal.sun.sign.symbol}',
        center + Offset(0, -R * 0.175),
        fontSize: R * 0.062, color: const Color(0xFFFFD700), bold: true);
    _drawText(canvas, '☽ ${natal.moon.sign.symbol}',
        center + Offset(0, -R * 0.065),
        fontSize: R * 0.058, color: const Color(0xFFADD8E6), bold: true);
    _drawText(canvas, 'ASC ${natal.ascSign.symbol}',
        center + Offset(0, R * 0.055),
        fontSize: R * 0.053, color: const Color(0xFFFF8080), bold: true);
    _drawText(canvas, '${natal.birthData.year}年',
        center + Offset(0, R * 0.155),
        fontSize: R * 0.042, color: Colors.white.withValues(alpha: 0.50));
    _drawText(canvas, 'T=外輪  N=内輪',
        center + Offset(0, R * 0.255),
        fontSize: R * 0.032, color: Colors.white.withValues(alpha: 0.35));
  }

  List<double> _avoidOverlap(List<PlanetPosition> planets) {
    final angles = planets.map((p) => p.longitude).toList();
    const minDist = 8.5;
    for (int iter = 0; iter < 80; iter++) {
      bool changed = false;
      for (int i = 0; i < angles.length; i++) {
        for (int j = i + 1; j < angles.length; j++) {
          double diff = angles[j] - angles[i];
          while (diff > 180)  { diff -= 360; }
          while (diff < -180) { diff += 360; }
          if (diff.abs() < minDist) {
            final push = (minDist - diff.abs()) / 2 + 0.15;
            if (diff >= 0) { angles[i] -= push; angles[j] += push; }
            else           { angles[i] += push; angles[j] -= push; }
            changed = true;
          }
        }
      }
      if (!changed) break;
    }
    return angles;
  }

  double _angleDiff(double a, double b) {
    double d = a - b;
    while (d > 180)  { d -= 360; }
    while (d < -180) { d += 360; }
    return d;
  }

  String _degStr(double lon) {
    final signIdx   = (lon / 30).floor() % 12;
    final degInSign = lon - signIdx * 30;
    final deg       = degInSign.floor();
    final min       = ((degInSign - deg) * 60).round();
    return '${deg.toString().padLeft(2, '0')}°${min.toString().padLeft(2, '0')}\'';
  }

  Color _natalPlanetColor(String name) {
    const colors = {
      '太陽': Color(0xFFFFD700), '月': Color(0xFFADD8E6),
      '水星': Color(0xFFB0C4DE), '金星': Color(0xFF90EE90),
      '火星': Color(0xFFFF6347), '木星': Color(0xFFFFA500),
      '土星': Color(0xFF9370DB), '天王星': Color(0xFF40E0D0),
      '海王星': Color(0xFF6495ED), '冥王星': Color(0xFFDC143C),
      'ドラゴンヘッド': Color(0xFFFFFFFF), 'キロン': Color(0xFFDA70D6),
    };
    return colors[name] ?? Colors.white;
  }

  Color _transitPlanetColor(String name) {
    const colors = {
      '太陽': Color(0xFFFFE066), '月': Color(0xFFB8E8FF),
      '水星': Color(0xFFCCDDFF), '金星': Color(0xFF80FFB0),
      '火星': Color(0xFFFF8060), '木星': Color(0xFFFFBB44),
      '土星': Color(0xFFBB99FF), '天王星': Color(0xFF55FFEE),
      '海王星': Color(0xFF77AAFF), '冥王星': Color(0xFFFF4466),
      'ドラゴンヘッド': Color(0xFFEEEEEE), 'キロン': Color(0xFFFF99EE),
    };
    return colors[name] ?? const Color(0xFF88CCFF);
  }

  void _drawText(Canvas canvas, String text, Offset pos,
      {double fontSize = 12, Color color = Colors.white, bool bold = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize, color: color,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          shadows: const [Shadow(color: Colors.black, blurRadius: 4)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_BiwheelPainter old) =>
      natal != old.natal || transit != old.transit || showAspects != old.showAspects;
}
