import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/horoscope_provider.dart';
import '../models/horoscope_chart.dart';
import '../core/ephemeris.dart';
import '../widgets/horoscope_chart_widget.dart';
import 'birth_input_screen.dart';
import 'planet_detail_screen.dart';
import 'transit_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  bool _showAspects = true;
  bool _showHouses = true;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      context.read<HoroscopeProvider>().setCurrentTab(_tabController.index);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<HoroscopeProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) return _buildLoadingScreen();
        if (provider.natalChart == null) return _buildWelcomeScreen();
        return _buildChartScreen(provider);
      },
    );
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F4EF),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(seconds: 2),
              builder: (_, v, child) => Transform.rotate(
                angle: v * 2 * 3.14159,
                child: child,
              ),
              child: const Text('✨', style: TextStyle(fontSize: 60)),
            ),
            const SizedBox(height: 24),
            const Text('ホロスコープを計算中...',
                style: TextStyle(color: Color(0xFF2D1B4E), fontSize: 18)),
            const SizedBox(height: 16),
            const Text('天文暦データを参照しています',
                style: TextStyle(color: Color(0xFF7B5EA7), fontSize: 13)),
            const SizedBox(height: 24),
            const CircularProgressIndicator(color: Color(0xFF7B5EA7)),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F4EF),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF0EAE2), Color(0xFFF8F4EF), Color(0xFFEDE8E0)],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // PC幅の場合は横並びレイアウト
              final isWide = constraints.maxWidth > 700;
              if (isWide) {
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.all(48),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // 左: ロゴ・タイトル
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text('🔭', style: TextStyle(fontSize: 100)),
                                  const SizedBox(height: 24),
                                  const Text(
                                    'Astro Chart',
                                    style: TextStyle(
                                      color: Color(0xFF7B5EA7),
                                      fontSize: 42,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    '天文暦による精密ホロスコープ',
                                    style: TextStyle(
                                        color: const Color(0xFF2D1B4E).withValues(alpha: 0.7), fontSize: 18),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Swiss Ephemeris準拠計算エンジン搭載',
                                    style: TextStyle(
                                        color: const Color(0xFF3498DB).withValues(alpha: 0.8),
                                        fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 48),
                            // 右: 機能リスト＋ボタン
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildFeatureList(),
                                  const SizedBox(height: 40),
                                  _buildStartButton(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }
              // スマホ: 縦並び
              return Center(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('🔭', style: TextStyle(fontSize: 80)),
                        const SizedBox(height: 24),
                        const Text(
                          'Astro Chart',
                          style: TextStyle(
                            color: Color(0xFF7B5EA7),
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '天文暦による精密ホロスコープ',
                          style: TextStyle(
                              color: const Color(0xFF2D1B4E).withValues(alpha: 0.7), fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Swiss Ephemeris準拠計算エンジン搭載',
                          style: TextStyle(
                              color: const Color(0xFF3498DB).withValues(alpha: 0.8),
                              fontSize: 12),
                        ),
                        const SizedBox(height: 48),
                        _buildFeatureList(),
                        const SizedBox(height: 48),
                        _buildStartButton(),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureList() {
    final features = [
      ('🌍', '10天体 + キロン + ドラゴンヘッド'),
      ('🏠', 'プラシダス12ハウスシステム'),
      ('∠', 'メジャー・マイナーアスペクト'),
      ('🔄', 'トランジット・進行法チャート'),
      ('📖', '惑星ごとの解釈テキスト'),
      ('🇯🇵', '日本語完全対応（JST対応）'),
    ];
    return Column(
      children: features.map((f) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Text(f.$1, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Text(f.$2, style: TextStyle(color: const Color(0xFF2D1B4E).withValues(alpha: 0.85), fontSize: 14)),
          ],
        ),
      )).toList(),
    );
  }

  Widget _buildStartButton() {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const BirthDataInputScreen()),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF9B59B6), Color(0xFF3498DB)]),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF9B59B6).withValues(alpha: 0.5),
              blurRadius: 20, spreadRadius: 2,
            ),
          ],
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('✨', style: TextStyle(fontSize: 22)),
            SizedBox(width: 10),
            Text(
              'ホロスコープを作成する',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartScreen(HoroscopeProvider provider) {
    final chart = provider.activeChart!;
    return Scaffold(
      backgroundColor: const Color(0xFFF8F4EF),
      appBar: _buildAppBar(provider, chart),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 700;
          if (isWide) {
            // PC・タブレット：左右2カラムレイアウト
            return _buildWideLayout(provider);
          }
          // スマホ：縦1カラム（従来レイアウト）
          return Column(
            children: [
              TabBar(
                controller: _tabController,
                indicatorColor: const Color(0xFF7B5EA7),
                labelColor: const Color(0xFF7B5EA7),
                unselectedLabelColor: const Color(0xFF9E8CB0),
                tabs: const [
                  Tab(text: 'ネイタル'),
                  Tab(text: 'トランジット'),
                  Tab(text: '進行法'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildNatalView(provider),
                    TransitScreen(provider: provider, showAspects: _showAspects),
                    _buildProgressedView(provider),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const BirthDataInputScreen()),
        ),
        backgroundColor: const Color(0xFF9B59B6),
        child: const Text('✨', style: TextStyle(fontSize: 22)),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(HoroscopeProvider provider, HoroscopeChart chart) {
    return AppBar(
      backgroundColor: const Color(0xFFF0EAE2),
      elevation: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Astro Chart',
              style: TextStyle(color: Color(0xFF7B5EA7), fontSize: 16, fontWeight: FontWeight.bold)),
          Text(
            chart.birthData.displayDateTime,
            style: TextStyle(color: const Color(0xFF2D1B4E).withValues(alpha: 0.7), fontSize: 11),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(_showAspects ? Icons.hub : Icons.hub_outlined,
              color: const Color(0xFF7B5EA7)),
          onPressed: () => setState(() => _showAspects = !_showAspects),
          tooltip: 'アスペクト表示',
        ),
        IconButton(
          icon: Icon(_showHouses ? Icons.grid_on : Icons.grid_off,
              color: const Color(0xFF7B5EA7)),
          onPressed: () => setState(() => _showHouses = !_showHouses),
          tooltip: 'ハウス表示',
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: Colors.white),
          color: const Color(0xFFFFFFFF),
          onSelected: (v) {
            if (v == 'clear') provider.clear();
          },
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: 'clear',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, color: Color(0xFF2D1B4E), size: 20),
                  SizedBox(width: 8),
                  Text('リセット', style: TextStyle(color: Color(0xFF2D1B4E))),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNatalView(HoroscopeProvider provider) {
    final chart = provider.natalChart!;
    return SingleChildScrollView(
      child: Column(
        children: [
          // チャート（レスポンシブ：最大550px）
          LayoutBuilder(
            builder: (context, constraints) {
              final chartSize = constraints.maxWidth.clamp(0.0, 550.0);
              return Center(
                child: SizedBox(
                  width: chartSize,
                  height: chartSize,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: CustomPaint(
                      painter: HoroscopeChartPainter(
                        chart: chart,
                        showAspects: _showAspects,
                        showHouses: _showHouses,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          // コントロール
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildToggleChip('アスペクト', _showAspects, () => setState(() => _showAspects = !_showAspects)),
                const SizedBox(width: 8),
                _buildToggleChip('ハウス', _showHouses, () => setState(() => _showHouses = !_showHouses)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // サマリーカード
          _buildSummaryCard(chart),
          // 惑星リスト
          _buildPlanetList(chart),
          // アスペクトリスト
          if (_showAspects) _buildAspectList(chart),
          // 元素バランス
          _buildElementBalance(chart),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  // ─────────────────────────────────────
  // PC・タブレット用ワイドレイアウト（完全50:50）
  // ─────────────────────────────────────
  Widget _buildWideLayout(HoroscopeProvider provider) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final halfW = (constraints.maxWidth - 1) / 2;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── 左カラム 50% ──
            SizedBox(
              width: halfW,
              child: Column(
                children: [
                  TabBar(
                    controller: _tabController,
                    indicatorColor: const Color(0xFF7B5EA7),
                    labelColor: const Color(0xFF7B5EA7),
                    unselectedLabelColor: const Color(0xFF9E8CB0),
                    tabs: const [
                      Tab(text: 'ネイタル'),
                      Tab(text: 'トランジット'),
                      Tab(text: '進行法'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildNatalChartOnly(provider, halfW),
                        _buildTransitChartOnly(provider),
                        _buildProgressedChartOnly(provider, halfW),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // 区切り線
            Container(
              width: 1,
              color: const Color(0xFF2D1B4E).withValues(alpha: 0.1),
            ),
            // ── 右カラム 50% ──
            SizedBox(
              width: halfW,
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildNatalInfoOnly(provider),
                  _buildTransitInfoOnly(provider),
                  _buildProgressedInfoOnly(provider),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  // 左カラム：ネイタルチャート円のみ（上下に収まるサイズ）
  Widget _buildNatalChartOnly(HoroscopeProvider provider, double colWidth) {
    final chart = provider.natalChart!;
    // 利用可能な高さからパディング・トグル分を引いた値
    return LayoutBuilder(
      builder: (ctx, cons) {
        // 高さと幅の小さい方を基準にして円サイズを決定
        final available = cons.maxHeight > 0
            ? cons.maxHeight - 60   // トグルボタン分を引く
            : colWidth - 32;
        final chartSize = available.clamp(200.0, colWidth - 16);
        return Column(
          children: [
            Expanded(
              child: Center(
                child: SizedBox(
                  width: chartSize,
                  height: chartSize,
                  child: CustomPaint(
                    painter: HoroscopeChartPainter(
                      chart: chart,
                      showAspects: _showAspects,
                      showHouses: _showHouses,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  _buildToggleChip('アスペクト', _showAspects, () => setState(() => _showAspects = !_showAspects)),
                  const SizedBox(width: 8),
                  _buildToggleChip('ハウス', _showHouses, () => setState(() => _showHouses = !_showHouses)),
                ],
              ),
            ),
            // ヒント
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.open_in_full, color: const Color(0xFF2D1B4E).withValues(alpha: 0.35), size: 12),
                  const SizedBox(width: 5),
                  Text(
                    'ブラウザの幅を狭めると円が大きくなります',
                    style: TextStyle(color: const Color(0xFF2D1B4E).withValues(alpha: 0.4), fontSize: 10),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  // 左カラム：トランジットチャート円のみ（スライダー付き）
  Widget _buildTransitChartOnly(HoroscopeProvider provider) {
    return LayoutBuilder(
      builder: (ctx, cons) {
        return TransitScreen(
          provider: provider,
          showAspects: _showAspects,
          wideMode: true,
          colWidth: cons.maxWidth,
        );
      },
    );
  }

  // 左カラム：進行法チャート円のみ（上下に収まるサイズ）
  Widget _buildProgressedChartOnly(HoroscopeProvider provider, double colWidth) {
    final chart = provider.progressedChart!;
    return LayoutBuilder(
      builder: (ctx, cons) {
        final available = cons.maxHeight > 0 ? cons.maxHeight - 16 : colWidth - 32;
        final chartSize = available.clamp(200.0, colWidth - 16);
        return Center(
          child: SizedBox(
            width: chartSize,
            height: chartSize,
            child: CustomPaint(
              painter: HoroscopeChartPainter(chart: chart, showAspects: true, showHouses: true),
            ),
          ),
        );
      },
    );
  }

  // 右カラム：ネイタル情報のみ
  Widget _buildNatalInfoOnly(HoroscopeProvider provider) {
    final chart = provider.natalChart!;
    return SingleChildScrollView(
      child: Column(
        children: [
          _buildSummaryCard(chart),
          _buildPlanetList(chart),
          if (_showAspects) _buildAspectList(chart),
          _buildElementBalance(chart),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  // 右カラム：トランジット情報のみ
  Widget _buildTransitInfoOnly(HoroscopeProvider provider) {
    final transit = provider.transitChart;
    final natal   = provider.natalChart;
    if (transit == null || natal == null) return const SizedBox();
    return TransitScreen(provider: provider, showAspects: _showAspects, wideMode: true, infoOnly: true);
  }

  // 右カラム：進行法情報のみ
  Widget _buildProgressedInfoOnly(HoroscopeProvider provider) {
    final chart = provider.progressedChart!;
    final birth = provider.birthData!;
    final age = DateTime.now().difference(
        DateTime(birth.year, birth.month, birth.day)).inDays / 365.25;
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF2ECC71).withValues(alpha: 0.2),
                  const Color(0xFF1ABC9C).withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF2ECC71).withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('📊 二次進行法（Secondary Progressions）',
                    style: TextStyle(color: Color(0xFF2ECC71), fontSize: 14, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('現在の年齢: ${age.toStringAsFixed(1)}歳',
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                Text('1日＝1年の換算 · 内面的な成長と変化を示します',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
              ],
            ),
          ),
          _buildPlanetList(chart),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildProgressedView(HoroscopeProvider provider) {
    final chart = provider.progressedChart!;
    final birth = provider.birthData!;
    final age = DateTime.now().difference(
        DateTime(birth.year, birth.month, birth.day)).inDays / 365.25;

    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF2ECC71).withValues(alpha: 0.2),
                  const Color(0xFF1ABC9C).withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF2ECC71).withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('📊 二次進行法（Secondary Progressions）',
                    style: TextStyle(color: Color(0xFF2ECC71), fontSize: 14, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(
                  '現在の年齢: ${age.toStringAsFixed(1)}歳',
                  style: const TextStyle(color: Color(0xFF2D1B4E), fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  '1日＝1年の換算 · 内面的な成長と変化を示します',
                  style: TextStyle(color: const Color(0xFF2D1B4E).withValues(alpha: 0.7), fontSize: 12),
                ),
              ],
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final chartSize = constraints.maxWidth.clamp(0.0, 550.0);
              return Center(
                child: SizedBox(
                  width: chartSize,
                  height: chartSize,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: CustomPaint(
                      painter: HoroscopeChartPainter(chart: chart, showAspects: true, showHouses: true),
                    ),
                  ),
                ),
              );
            },
          ),
          _buildPlanetList(chart),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(HoroscopeChart chart) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF9B59B6).withValues(alpha: 0.3),
            const Color(0xFF3498DB).withValues(alpha: 0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF7B5EA7).withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSignBadge('☉ 太陽', chart.sunSign),
              _buildSignBadge('☽ 月', chart.moonSign),
              _buildSignBadge('ASC', chart.ascSign),
            ],
          ),
          const Divider(color: Color(0xFF2D1B4E), height: 24,),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildInfoChip('場所', chart.birthData.locationName),
              _buildInfoChip('時刻', '${chart.birthData.hour.toString().padLeft(2,'0')}:${chart.birthData.minute.toString().padLeft(2,'0')} JST'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSignBadge(String label, ZodiacSign sign) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: const Color(0xFF2D1B4E).withValues(alpha: 0.6), fontSize: 11)),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: sign.signColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: sign.signColor.withValues(alpha: 0.6)),
          ),
          child: Text(
            '${sign.symbol} ${sign.japName}',
            style: TextStyle(
                color: sign.signColor, fontSize: 13, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoChip(String label, String value) {
    return Row(
      children: [
        Text('$label: ', style: TextStyle(color: const Color(0xFF2D1B4E).withValues(alpha: 0.6), fontSize: 12)),
        Text(value, style: const TextStyle(color: Color(0xFF2D1B4E), fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildToggleChip(String label, bool isOn, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isOn
              ? const Color(0xFF7B5EA7).withValues(alpha: 0.15)
              : const Color(0xFF2D1B4E).withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isOn ? const Color(0xFF7B5EA7) : const Color(0xFF2D1B4E).withValues(alpha: 0.2),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isOn ? const Color(0xFF7B5EA7) : const Color(0xFF9E8CB0),
            fontSize: 12,
            fontWeight: isOn ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildPlanetList(HoroscopeChart chart) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2D1B4E).withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Text('🪐 ', style: TextStyle(fontSize: 18)),
                const Text('惑星配置',
                    style: TextStyle(
                        color: Color(0xFF7B5EA7),
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
                const Spacer(),
                // AI鑑定用コピーボタン
                GestureDetector(
                  onTap: () => _copyHoroscopeText(chart),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF9B59B6).withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF9B59B6).withValues(alpha: 0.6)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.copy, color: Color(0xFFDA70D6), size: 14),
                        SizedBox(width: 4),
                        Text('AI鑑定用コピー',
                            style: TextStyle(
                                color: Color(0xFFDA70D6),
                                fontSize: 11,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          ...chart.allPlanets.map((p) => _buildPlanetRow(p, chart)),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  /// ホロスコープ情報をAI鑑定用テキストとしてクリップボードにコピー
  void _copyHoroscopeText(HoroscopeChart chart) {
    final buf = StringBuffer();
    final bd = chart.birthData;

    buf.writeln('=== ホロスコープ データ ===');
    buf.writeln('生年月日: ${bd.year}年${bd.month}月${bd.day}日');
    buf.writeln('出生時刻: ${bd.hour.toString().padLeft(2,'0')}:${bd.minute.toString().padLeft(2,'0')} JST');
    buf.writeln('出生地: ${bd.locationName}');
    buf.writeln('ハウスシステム: プラシーダス');
    buf.writeln('');
    buf.writeln('--- 天体配置 ---');

    for (final p in chart.allPlanets) {
      final house = chart.getPlanetHouse(p);
      final retro = p.isRetrograde ? '（逆行）' : '';
      buf.writeln('${p.name}: ${p.sign.japName} ${p.degreeString}  第${house}ハウス$retro');
    }

    buf.writeln('');
    buf.writeln('--- アングル ---');
    final ascDeg = chart.ascendant % 30;
    final ascMin = ((ascDeg - ascDeg.floor()) * 60).round();
    buf.writeln('ASC（アセンダント）: ${chart.ascSign.japName} ${ascDeg.floor().toString().padLeft(2,'0')}°${ascMin.toString().padLeft(2,'0')}\'');

    final mcLon = chart.mc;
    final mcSign = SwissEphemeris.getZodiacSign(mcLon);
    final mcDeg = mcLon % 30;
    final mcMin = ((mcDeg - mcDeg.floor()) * 60).round();
    buf.writeln('MC（ミッドヘブン）: ${mcSign.japName} ${mcDeg.floor().toString().padLeft(2,'0')}°${mcMin.toString().padLeft(2,'0')}\'');

    buf.writeln('');
    buf.writeln('--- ハウスカスプ ---');
    for (int i = 1; i <= 12; i++) {
      if (i < chart.houseCusps.length) {
        final lon = chart.houseCusps[i];
        final sign = SwissEphemeris.getZodiacSign(lon);
        final deg = lon % 30;
        final min = ((deg - deg.floor()) * 60).round();
        buf.writeln('第${i}ハウス: ${sign.japName} ${deg.floor().toString().padLeft(2,'0')}°${min.toString().padLeft(2,'0')}\'');
      }
    }

    Clipboard.setData(ClipboardData(text: buf.toString()));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'AI鑑定用テキストをコピーしました！\nそのままAIチャットに貼り付けてください',
                style: TextStyle(fontSize: 13),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF9B59B6),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Widget _buildPlanetRow(PlanetPosition planet, HoroscopeChart chart) {
    final house = chart.getPlanetHouse(planet);
    final planetColor = _getPlanetColor(planet.name);
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PlanetDetailScreen(planet: planet, chart: chart)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(planet.symbol,
                  style: TextStyle(fontSize: 20, color: planetColor)),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 60,
              child: Text(planet.name,
                  style: const TextStyle(color: Color(0xFF2D1B4E), fontSize: 13, fontWeight: FontWeight.w500)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Row(
                children: [
                  Text(
                    planet.sign.symbol,
                    style: TextStyle(fontSize: 16, color: planet.sign.signColor),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    planet.sign.japName,
                    style: TextStyle(
                        color: planet.sign.signColor.withValues(alpha: 0.9),
                        fontSize: 12),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    planet.degreeString,
                    style: TextStyle(color: const Color(0xFF2D1B4E).withValues(alpha: 0.8), fontSize: 12),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF7B5EA7).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text('H$house',
                  style: TextStyle(color: const Color(0xFF7B5EA7).withValues(alpha: 0.8), fontSize: 11)),
            ),
            if (planet.isRetrograde) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF6B6B).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text('℞',
                    style: TextStyle(color: Color(0xFFFF6B6B), fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ],
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: Color(0xFF9E8CB0), size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildAspectList(HoroscopeChart chart) {
    final majorAspects = chart.aspects.where((a) => a.type.isMajor).toList()
      ..sort((a, b) => a.orb.compareTo(b.orb));

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2D1B4E).withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Text('∠ ', style: TextStyle(fontSize: 18, color: Color(0xFF2D1B4E))),
                Text('アスペクト（主要）',
                    style: TextStyle(
                        color: Color(0xFF7B5EA7),
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          ...majorAspects.take(15).map((a) => _buildAspectRow(a)),
          if (majorAspects.length > 15)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'その他 ${majorAspects.length - 15} 個のアスペクト',
                style: TextStyle(color: const Color(0xFF2D1B4E).withValues(alpha: 0.4), fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAspectRow(Aspect aspect) {
    final color = Color(aspect.type.color);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Text(aspect.planet1.symbol, style: TextStyle(fontSize: 18, color: _getPlanetColor(aspect.planet1.name))),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withValues(alpha: 0.5)),
            ),
            child: Text(
              aspect.type.symbol,
              style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 6),
          Text(aspect.planet2.symbol, style: TextStyle(fontSize: 18, color: _getPlanetColor(aspect.planet2.name))),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${aspect.planet1.name} ${aspect.type.name} ${aspect.planet2.name}',
                  style: const TextStyle(color: Color(0xFF2D1B4E), fontSize: 12),
                ),
                Text(
                  'オーブ: ${aspect.orb.toStringAsFixed(1)}°',
                  style: TextStyle(color: color.withValues(alpha: 0.7), fontSize: 11),
                ),
              ],
            ),
          ),
          // 強度バー
          SizedBox(
            width: 60,
            child: LinearProgressIndicator(
              value: 1.0 - (aspect.orb / aspect.type.orb),
              backgroundColor: const Color(0xFF2D1B4E).withValues(alpha: 0.08),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildElementBalance(HoroscopeChart chart) {
    final elements = chart.elementBalance;
    final total = elements.values.fold(0, (a, b) => a + b);
    const elementColors = {
      '火': Color(0xFFE74C3C),
      '地': Color(0xFF27AE60),
      '風': Color(0xFFF39C12),
      '水': Color(0xFF2980B9),
    };
    const elementEmojis = {'火': '🔥', '地': '🌍', '風': '💨', '水': '💧'};

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2D1B4E).withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('⚗️ 元素バランス',
              style: TextStyle(color: Color(0xFF7B5EA7), fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ...['火', '地', '風', '水'].map((elem) {
            final count = elements[elem] ?? 0;
            final ratio = total > 0 ? count / total : 0.0;
            final color = elementColors[elem]!;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Text('${elementEmojis[elem]} $elem', style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: ratio,
                      backgroundColor: const Color(0xFF2D1B4E).withValues(alpha: 0.08),
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('$count', style: TextStyle(color: const Color(0xFF2D1B4E).withValues(alpha: 0.7), fontSize: 12)),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Color _getPlanetColor(String name) {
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
    return colors[name] ?? const Color(0xFF2D1B4E);
  }
}
