import 'package:flutter/material.dart';
import '../core/ephemeris.dart';
import '../models/horoscope_chart.dart';

class PlanetDetailScreen extends StatelessWidget {
  final PlanetPosition planet;
  final HoroscopeChart chart;

  const PlanetDetailScreen({
    super.key,
    required this.planet,
    required this.chart,
  });

  @override
  Widget build(BuildContext context) {
    final house = chart.getPlanetHouse(planet);
    final planetColor = _getPlanetColor(planet.name);

    return Scaffold(
      backgroundColor: const Color(0xFF0D0221),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A0533),
        elevation: 0,
        title: Row(
          children: [
            Text(planet.symbol, style: TextStyle(fontSize: 24, color: planetColor)),
            const SizedBox(width: 8),
            Text(planet.name,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A0533), Color(0xFF0D0221), Colors.black],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPositionCard(planetColor, house),
              const SizedBox(height: 20),
              _buildMeaningCard(planetColor),
              const SizedBox(height: 20),
              _buildSignMeaningCard(planetColor),
              const SizedBox(height: 20),
              _buildHouseMeaningCard(house, planetColor),
              const SizedBox(height: 20),
              _buildAspectsCard(planetColor),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPositionCard(Color planetColor, int house) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            planetColor.withValues(alpha: 0.2),
            Colors.transparent,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: planetColor.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Text(planet.symbol, style: TextStyle(fontSize: 56, color: planetColor)),
          const SizedBox(height: 12),
          Text(
            planet.name,
            style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem('星座', '${planet.sign.symbol}\n${planet.sign.japName}',
                  planet.sign.signColor),
              _buildStatItem('度数', planet.degreeString, Colors.white),
              _buildStatItem('ハウス', 'H$house', const Color(0xFF87CEEB)),
              _buildStatItem('黄道経度', '${planet.longitude.toStringAsFixed(2)}°', planetColor),
            ],
          ),
          if (planet.isRetrograde) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFF6B6B).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFF6B6B).withValues(alpha: 0.5)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('℞', style: TextStyle(color: Color(0xFFFF6B6B), fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(width: 8),
                  Text('逆行中', style: TextStyle(color: Color(0xFFFF6B6B), fontSize: 14, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '元素: ${planet.sign.element}　クオリティ: ${planet.sign.quality}',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 11)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center),
      ],
    );
  }

  Widget _buildMeaningCard(Color planetColor) {
    final meanings = _getPlanetMeaning(planet.name);
    return _buildSection(
      title: '${planet.symbol} ${planet.name}の意味',
      color: planetColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(meanings['overview']!, style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 14, height: 1.7)),
          const SizedBox(height: 16),
          _buildKeywords('キーワード', meanings['keywords']!, planetColor),
          if (planet.isRetrograde) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFF6B6B).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFF6B6B).withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('℞ 逆行の解釈',
                      style: TextStyle(color: Color(0xFFFF6B6B), fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(meanings['retrograde'] ?? '逆行中のこの惑星は、内省と再評価のエネルギーをもたらします。',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13, height: 1.6)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSignMeaningCard(Color planetColor) {
    final signMeaning = _getSignMeaning(planet.name, planet.sign);
    return _buildSection(
      title: '${planet.sign.symbol} ${planet.sign.japName}に${planet.name}',
      color: planet.sign.signColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(signMeaning, style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 14, height: 1.7)),
        ],
      ),
    );
  }

  Widget _buildHouseMeaningCard(int house, Color planetColor) {
    final houseMeaning = _getHouseMeaning(planet.name, house);
    return _buildSection(
      title: '第${house}ハウスに${planet.name}',
      color: const Color(0xFF87CEEB),
      child: Text(houseMeaning, style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 14, height: 1.7)),
    );
  }

  Widget _buildAspectsCard(Color planetColor) {
    final myAspects = chart.aspects.where(
      (a) => a.planet1.name == planet.name || a.planet2.name == planet.name
    ).toList();

    if (myAspects.isEmpty) {
      return _buildSection(
        title: '∠ アスペクト',
        color: planetColor,
        child: Text('このチャートでは主要アスペクトはありません',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 13)),
      );
    }

    return _buildSection(
      title: '∠ ${planet.name}のアスペクト',
      color: planetColor,
      child: Column(
        children: myAspects.map((a) {
          final other = a.planet1.name == planet.name ? a.planet2 : a.planet1;
          final color = Color(a.type.color);
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Text(a.type.symbol, style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(width: 10),
                Text(other.symbol, style: TextStyle(fontSize: 20, color: _getPlanetColor(other.name))),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${a.type.name} ${other.name}',
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
                      Text('角度: ${a.actualAngle.toStringAsFixed(1)}° / オーブ: ${a.orb.toStringAsFixed(1)}°',
                          style: TextStyle(color: color.withValues(alpha: 0.7), fontSize: 11)),
                      const SizedBox(height: 4),
                      Text(
                        _getAspectMeaning(a.type, planet.name, other.name),
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12, height: 1.4),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSection({required String title, required Color color, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.bold)),
          const Divider(color: Colors.white12, height: 20),
          child,
        ],
      ),
    );
  }

  Widget _buildKeywords(String label, String keywords, Color color) {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: keywords.split('、').map((k) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Text(k, style: TextStyle(color: color, fontSize: 12)),
      )).toList(),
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
    return colors[name] ?? Colors.white;
  }

  // ===== 解釈テキスト =====
  Map<String, String> _getPlanetMeaning(String name) {
    final meanings = {
      '太陽': {
        'overview': '太陽はあなたの本質的な自己、意識的なエゴ、そして人生の目的を象徴します。あなたが輝こうとする方向性、創造的な自己表現、そして人生全体のテーマを示しています。太陽星座はあなたの根本的な性格と、社会においてどのように自分を表現したいかを示します。',
        'keywords': '自己表現、創造性、意志力、リーダーシップ、父親、権威、生命力、誇り、個性',
        'retrograde': '出生図で太陽は逆行しません。',
      },
      '月': {
        'overview': '月はあなたの感情的な本性、無意識の反応、そして内なるニーズを象徴します。子供時代の経験、母親との関係、安心感を求める方法を示しています。月は日々の気分の変化や、本能的な反応パターンも表します。',
        'keywords': '感情、直感、母性、子育て、習慣、記憶、安心感、潜在意識、敏感性',
        'retrograde': '出生図で月は逆行しません。',
      },
      '水星': {
        'overview': '水星はあなたの思考プロセス、コミュニケーションスタイル、そして情報処理の仕方を象徴します。学習、会話、書くこと、移動など、知的活動全般を支配しています。水星は日常的な知性と論理的思考を示します。',
        'keywords': '思考、コミュニケーション、学習、言語、移動、取引、分析、情報収集、適応力',
        'retrograde': '水星逆行はコミュニケーションの見直しの時。内省的な思考で、過去の情報を再確認する傾向があります。柔軟な思考が必要な場面で、独自の角度から物事を見ることができます。',
      },
      '金星': {
        'overview': '金星はあなたの愛のスタイル、美的センス、そして価値観を象徴します。何に魅力を感じるか、どのように愛情を表現するか、また経済的な感覚も示しています。人間関係において調和と喜びを求める傾向を示します。',
        'keywords': '愛情、美、調和、価値観、芸術、魅力、官能性、関係性、喜び、豊かさ',
        'retrograde': '金星逆行は愛と価値観を見直す時期。過去の関係を振り返り、本当に大切なものを再確認します。愛情表現が内向きになる傾向があります。',
      },
      '火星': {
        'overview': '火星はあなたの欲求、行動力、そして闘争本能を象徴します。何に向かってエネルギーを使うか、どのように目標を追求するか、また性的エネルギーも示しています。チャレンジに立ち向かう力と競争心を表します。',
        'keywords': '行動力、情熱、欲求、競争心、勇気、怒り、性的エネルギー、主張、独立心',
        'retrograde': '火星逆行はエネルギーが内向きに。直接的な行動より内なる動機を見つめ直す時期。慎重な行動が求められ、衝動的な決断を避ける傾向があります。',
      },
      '木星': {
        'overview': '木星はあなたの成長、拡大、そして幸運の領域を象徴します。どこで人生を広げようとするか、信念体系、哲学、そして幸運が訪れる分野を示しています。楽観主義と知恵の探求も木星が支配します。',
        'keywords': '成長、拡大、幸運、哲学、楽観主義、高等教育、海外、信念、寛大さ、豊かさ',
        'retrograde': '木星逆行は外的な拡大より内的な成長に焦点が当たります。精神的・哲学的な探求を通じて知恵を深める傾向があります。',
      },
      '土星': {
        'overview': '土星はあなたの責任、制限、そして試練を通じた成長を象徴します。どこで規律と努力が必要か、また長期的な成果を上げる分野を示しています。土星は厳しい教師ですが、最終的に深い知恵と安定をもたらします。',
        'keywords': '責任、規律、制限、試練、構造、忍耐、成熟、権威、カルマ、長期的成果',
        'retrograde': '土星逆行は社会的なルールより内なる基準に従う傾向があります。自己規律が強く、外部の権威よりも自分自身の良心に従います。',
      },
      '天王星': {
        'overview': '天王星はあなたの革新性、反骨精神、そして突然の変化を象徴します。どこで既成概念を打ち破ろうとするか、独自性と自由への欲求を示しています。世代全体の変革のテーマも表します。',
        'keywords': '革新、自由、独自性、反乱、突破、テクノロジー、突然の変化、解放、天才性',
        'retrograde': '天王星逆行は革命的なエネルギーが内に向かいます。個人的な自由と独自性の追求が内省的な形で表れます。',
      },
      '海王星': {
        'overview': '海王星はあなたの夢、理想、そして霊的な感受性を象徴します。どこで境界を溶かし、より大きなものとつながろうとするかを示しています。創造的な想像力、音楽・芸術への才能、そして幻想と現実の境界も表します。',
        'keywords': '夢、理想、霊性、直感、幻想、芸術、犠牲、境界の溶解、無条件の愛、神秘',
        'retrograde': '海王星逆行は霊的な理想が内向きに。現実と夢想の境界をより明確に認識し、幻想から解放されるプロセスを経験します。',
      },
      '冥王星': {
        'overview': '冥王星はあなたの変容、死と再生、そして深層心理を象徴します。どこで根本的な変化を経験するか、権力との関係、そして魂の深い変革のテーマを示しています。隠れた真実を暴露し、古いものを破壊して新しいものを生み出す力を持ちます。',
        'keywords': '変容、死と再生、権力、深層心理、秘密、強迫、本質的変化、カルマ的テーマ',
        'retrograde': '冥王星逆行は変容のプロセスが内的に進行します。外部の出来事より内面の深い心理的変容が促されます。',
      },
      'ドラゴンヘッド': {
        'overview': '北ノード（ドラゴンヘッド）は今生のカルマ的な使命と魂の成長方向を示します。この領域に向かって努力することが、魂の発展につながります。南ノード（180度反対）は過去生からの才能と安定領域を示しています。',
        'keywords': '魂の使命、カルマ、成長方向、運命、今生のテーマ、精神的進化',
        'retrograde': 'ノードは常に逆行します（平均ノード法）。',
      },
      'キロン': {
        'overview': 'キロン（傷ついた癒し手）は、あなたが最も深く傷ついている領域であると同時に、その傷を癒すことで最大の癒し手になれる領域を示します。この傷は完全には癒えないかもしれませんが、その痛みを通じて深い知恵と共感力を得られます。',
        'keywords': '傷と癒し、師匠、橋渡し、周縁性、受容、智慧、癒しの才能、痛みの転化',
        'retrograde': 'キロン逆行は傷の癒しが内向きのプロセスを経ます。自己理解を深めることで、より普遍的な癒しへと発展します。',
      },
    };
    return meanings[name] ?? {
      'overview': 'この天体はあなたのチャートで重要な役割を果たしています。',
      'keywords': '変容、成長、探求',
    };
  }

  String _getSignMeaning(String planetName, ZodiacSign sign) {
    // 主要な組み合わせの解釈
    final key = '$planetName-${sign.japName}';
    final specificMeanings = {
      '太陽-牡羊座': '強い意志と先駆者精神を持ち、新しいことを始めるのが得意です。情熱的でエネルギッシュ、リーダーシップを発揮します。直接的で率直な自己表現が特徴です。',
      '太陽-牡牛座': '安定と実用性を重視し、物質的な豊かさと感覚的な喜びを大切にします。忍耐強く信頼性が高いですが、変化を嫌う傾向もあります。',
      '太陽-双子座': '好奇心旺盛で多才、コミュニケーション能力に優れています。変化を好み、複数の興味関心を持ちます。機知に富んだ思考と表現力が特徴です。',
      '太陽-蟹座': '感情豊かで直感的、家族や「家」への強い愛着を持ちます。保護本能が強く、深い共感力で周囲を支えます。',
      '太陽-獅子座': '創造的でドラマチック、自己表現への強い欲求を持ちます。寛大で温かいリーダーシップを発揮し、舞台の中心を好みます。',
      '太陽-乙女座': '分析的で実用的、細部への注意力と奉仕精神が高いです。完璧主義的な傾向があり、実際的な問題解決能力に優れています。',
      '太陽-天秤座': '調和と公平さを重視し、美的センスに優れています。関係性の中で自己を表現し、外交的なアプローチを好みます。',
      '太陽-蠍座': '強烈な集中力と変容の力を持ちます。深く掘り下げる洞察力と、心理的な深みへの関心が特徴です。',
      '太陽-射手座': '自由と冒険を愛し、哲学的思考と楽観主義が特徴です。高い理想を持ち、知識と経験の拡大を求めます。',
      '太陽-山羊座': '野心的で規律正しく、長期的な目標に向かって着実に歩みます。責任感が強く、実績を通じた社会的認知を求めます。',
      '太陽-水瓶座': '独創的で人道主義的、社会変革への志を持ちます。個性を大切にしながら、集合的なビジョンに貢献しようとします。',
      '太陽-魚座': '感受性豊かで直感的、スピリチュアルな領域への親和性があります。境界を超えた共感力と、芸術的な感性を持ちます。',
      '月-牡羊座': '感情が即座に湧き上がり、行動的な反応を示します。感情的な独立を重視し、挑戦的な環境で安心感を得る傾向があります。',
      '月-牡牛座': '安定と快適さの中に感情的な安心を見出します。物質的な豊かさと感覚的な喜びが情緒の安定につながります。',
      '月-蟹座': '月が支配する星座で、感情と直感が非常に発達しています。家族と「家」に深い感情的なつながりを感じます。',
      '月-獅子座': '感情を劇的に表現し、認められることで安心感を得ます。温かく創造的な感情表現が特徴です。',
    };

    if (specificMeanings.containsKey(key)) {
      return specificMeanings[key]!;
    }

    // 汎用テキスト
    return '${sign.japName}に位置する${planetName}は、${sign.element}元素と${sign.quality}クオリティのエネルギーで${planetName}の働きを表現します。'
        '${sign.japName}の性質（${_getSignKeywords(sign)}）が${planetName}の機能と融合し、あなたの${_getPlanetArea(planetName)}に独特の色合いをもたらします。';
  }

  String _getSignKeywords(ZodiacSign sign) {
    const keywords = {
      ZodiacSign.aries: '情熱・先駆性・直接性',
      ZodiacSign.taurus: '安定・忍耐・感覚',
      ZodiacSign.gemini: '好奇心・適応性・コミュニケーション',
      ZodiacSign.cancer: '感情・保護・直感',
      ZodiacSign.leo: '創造性・誇り・表現',
      ZodiacSign.virgo: '分析・実用・奉仕',
      ZodiacSign.libra: '調和・公平・美',
      ZodiacSign.scorpio: '深化・変容・洞察',
      ZodiacSign.sagittarius: '自由・理想・探求',
      ZodiacSign.capricorn: '規律・責任・達成',
      ZodiacSign.aquarius: '独創性・革新・人道主義',
      ZodiacSign.pisces: '共感・霊性・融合',
    };
    return keywords[sign] ?? '深い特質';
  }

  String _getPlanetArea(String name) {
    const areas = {
      '太陽': '自己表現と人生の目的',
      '月': '感情生活と安心感',
      '水星': '思考とコミュニケーション',
      '金星': '愛情と価値観',
      '火星': '行動力と欲求',
      '木星': '成長と拡大',
      '土星': '責任と構造',
      '天王星': '革新と自由',
      '海王星': '夢と霊性',
      '冥王星': '変容と権力',
    };
    return areas[name] ?? '人生のテーマ';
  }

  String _getHouseMeaning(String planetName, int house) {
    final houseNames = [
      '', '自己・外見', '資源・価値', '思考・コミュニケーション',
      '家・家族', '創造・子供', '健康・仕事', 'パートナー',
      '変容・共有財産', '哲学・海外', 'キャリア・社会', '友情・理想', '潜在意識・終わり'
    ];

    final houseMeanings = {
      1: '第1ハウス（ASC）はあなたの外見、第一印象、そして人生への取り組み方を示します。',
      2: '第2ハウスは物質的な資源、お金に対する価値観、そして自己価値感を示します。',
      3: '第3ハウスは日常的なコミュニケーション、近距離移動、兄弟姉妹との関係を示します。',
      4: '第4ハウス（IC）は家族のルーツ、住まい、感情的な基盤を示します。',
      5: '第5ハウスは創造的自己表現、恋愛、楽しみ、子供との関わりを示します。',
      6: '第6ハウスは日常の仕事習慣、健康管理、奉仕の精神を示します。',
      7: '第7ハウス（DSC）はパートナーシップ、結婚、対人関係を示します。',
      8: '第8ハウスは変容、共有財産、深い感情的つながり、スピリチュアルな変化を示します。',
      9: '第9ハウスは高等教育、哲学、海外との縁、精神的な探求を示します。',
      10: '第10ハウス（MC）は社会的地位、キャリア、世間からの評価を示します。',
      11: '第11ハウスは友人、グループ活動、社会的理想、将来の希望を示します。',
      12: '第12ハウスは潜在意識、隠れたこと、スピリチュアルな成長を示します。',
    };

    String base = houseMeanings[house] ?? 'このハウスはあなたの人生に重要なテーマを持ちます。';
    return '$base\n\n${house}ハウス（${houseNames[house]}）に${planetName}があることで、この領域に${planetName}のエネルギーが強く働きます。${_getPlanetArea(planetName)}がこの分野で特に重要なテーマとなります。';
  }

  String _getAspectMeaning(AspectType type, String p1, String p2) {
    switch (type) {
      case AspectType.conjunction:
        return '$p1と$p2のエネルギーが融合。強力な集中と統合をもたらします。';
      case AspectType.opposition:
        return '$p1と$p2は緊張と補完関係。統合することで大きな力に。';
      case AspectType.trine:
        return '$p1と$p2は調和的に流れ、才能と恵みをもたらします。';
      case AspectType.square:
        return '$p1と$p2は挑戦的な緊張関係。克服が成長につながります。';
      case AspectType.sextile:
        return '$p1と$p2は好機をもたらし、才能を活かす機会が生まれます。';
      default:
        return '$p1と$p2の特別な関係があります。';
    }
  }
}
