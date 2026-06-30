import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/horoscope_chart.dart';
import '../providers/horoscope_provider.dart';

class BirthDataInputScreen extends StatefulWidget {
  const BirthDataInputScreen({super.key});
  @override
  State<BirthDataInputScreen> createState() => _BirthDataInputScreenState();
}

class _BirthDataInputScreenState extends State<BirthDataInputScreen> {
  int _selectedYear = DateTime.now().year - 30;
  int _selectedMonth = 1;
  int _selectedDay = 1;
  int _selectedHour = 12;
  int _selectedMinute = 0;
  CityData _selectedCity = majorCities[0]; // 東京
  bool _showTimeInput = true;
  String _citySearch = '';
  final TextEditingController _cityController = TextEditingController(text: '東京');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F4EF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF0EAE2),
        elevation: 0,
        title: const Text('出生データ入力',
            style: TextStyle(color: Color(0xFF2D1B4E), fontWeight: FontWeight.bold)),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Color(0xFF2D1B4E)),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF0EAE2), Color(0xFFF8F4EF), Color(0xFFF8F4EF)],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildDateSection(),
              const SizedBox(height: 20),
              _buildTimeSection(),
              const SizedBox(height: 20),
              _buildLocationSection(),
              const SizedBox(height: 32),
              _buildCalculateButton(),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF7B5EA7).withValues(alpha: 0.3)),
        boxShadow: [BoxShadow(color: const Color(0xFF2D1B4E).withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0,2))],
      ),
      child: Row(
        children: [
          const Text('✨', style: TextStyle(fontSize: 32)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('出生データを入力してください',
                    style: TextStyle(color: Color(0xFF2D1B4E), fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  '正確な時刻と場所で精密なチャートを計算します\n(時刻はJST・日本標準時で入力)',
                  style: TextStyle(color: Color(0xFF5A4A6A), fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateSection() {
    return _buildCard(
      title: '📅 生年月日',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _buildYearPicker()),
              const SizedBox(width: 8),
              Expanded(child: _buildMonthPicker()),
              const SizedBox(width: 8),
              Expanded(child: _buildDayPicker()),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF7B5EA7).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$_selectedYear年$_selectedMonth月$_selectedDay日',
              style: const TextStyle(
                  color: Color(0xFF7B5EA7),
                  fontSize: 18,
                  fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildYearPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('年', style: TextStyle(color: Color(0xFF5A4A6A), fontSize: 12)),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF7B5EA7).withValues(alpha: 0.3)),
            boxShadow: [BoxShadow(color: const Color(0xFF2D1B4E).withValues(alpha: 0.06), blurRadius: 4)],
          ),
          child: InkWell(
            onTap: () => _showYearPicker(),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              child: Text(
                '$_selectedYear',
                style: const TextStyle(color: Color(0xFF2D1B4E), fontSize: 16, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMonthPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('月', style: TextStyle(color: Color(0xFF5A4A6A), fontSize: 12)),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF7B5EA7).withValues(alpha: 0.3)),
            boxShadow: [BoxShadow(color: const Color(0xFF2D1B4E).withValues(alpha: 0.06), blurRadius: 4)],
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _selectedMonth,
              dropdownColor: Colors.white,
              isExpanded: true,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              items: List.generate(12, (i) => DropdownMenuItem(
                value: i + 1,
                child: Text('${i + 1}月', style: const TextStyle(color: Color(0xFF2D1B4E), fontSize: 14)),
              )),
              onChanged: (v) {
                setState(() {
                  _selectedMonth = v!;
                  _adjustDay();
                });
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDayPicker() {
    int maxDay = _daysInMonth(_selectedYear, _selectedMonth);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('日', style: TextStyle(color: Color(0xFF5A4A6A), fontSize: 12)),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF7B5EA7).withValues(alpha: 0.3)),
            boxShadow: [BoxShadow(color: const Color(0xFF2D1B4E).withValues(alpha: 0.06), blurRadius: 4)],
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _selectedDay,
              dropdownColor: Colors.white,
              isExpanded: true,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              items: List.generate(maxDay, (i) => DropdownMenuItem(
                value: i + 1,
                child: Text('${i + 1}日', style: const TextStyle(color: Color(0xFF2D1B4E), fontSize: 14)),
              )),
              onChanged: (v) => setState(() => _selectedDay = v!),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimeSection() {
    return _buildCard(
      title: '🕐 出生時刻（JST・日本標準時）',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: SwitchListTile(
                  title: Text(
                    '時刻不明の場合は正午（12:00）を使用',
                    style: TextStyle(color: Color(0xFF2D1B4E), fontSize: 12),
                  ),
                  value: !_showTimeInput,
                  onChanged: (v) => setState(() => _showTimeInput = !v),
                  activeColor: const Color(0xFF7B5EA7),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
          if (_showTimeInput) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('時', style: TextStyle(color: Color(0xFF5A4A6A), fontSize: 12)),
                      const SizedBox(height: 4),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF7B5EA7).withValues(alpha: 0.3)),
                          boxShadow: [BoxShadow(color: const Color(0xFF2D1B4E).withValues(alpha: 0.06), blurRadius: 4)],
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _selectedHour,
                            dropdownColor: Colors.white,
                            isExpanded: true,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            items: List.generate(24, (i) => DropdownMenuItem(
                              value: i,
                              child: Text('${i.toString().padLeft(2, '0')}時',
                                  style: const TextStyle(color: Color(0xFF2D1B4E))),
                            )),
                            onChanged: (v) => setState(() => _selectedHour = v!),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('分', style: TextStyle(color: Color(0xFF5A4A6A), fontSize: 12)),
                      const SizedBox(height: 4),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF7B5EA7).withValues(alpha: 0.3)),
                          boxShadow: [BoxShadow(color: const Color(0xFF2D1B4E).withValues(alpha: 0.06), blurRadius: 4)],
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _selectedMinute,
                            dropdownColor: Colors.white,
                            isExpanded: true,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            items: List.generate(60, (i) => DropdownMenuItem(
                              value: i,
                              child: Text('${i.toString().padLeft(2, '0')}分',
                                  style: const TextStyle(color: Color(0xFF2D1B4E))),
                            )),
                            onChanged: (v) => setState(() => _selectedMinute = v!),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF3498DB).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.info_outline, color: Color(0xFF3498DB), size: 16),
                  const SizedBox(width: 8),
                  Text(
                    '${_selectedHour.toString().padLeft(2, '0')}:${_selectedMinute.toString().padLeft(2, '0')} JST → UTC ${(_selectedHour - 9).toString().padLeft(2, '0')}:${_selectedMinute.toString().padLeft(2, '0')} UTC',
                    style: const TextStyle(color: Color(0xFF3498DB), fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLocationSection() {
    return _buildCard(
      title: '📍 出生地（日本の都市から選択）',
      child: Column(
        children: [
          // 都市検索
          TextField(
            controller: _cityController,
            style: const TextStyle(color: Color(0xFF2D1B4E)),
            decoration: InputDecoration(
              hintText: '都市名を入力（例：大阪、名古屋）',
              hintStyle: const TextStyle(color: Color(0xFF9E8CB0)),
              prefixIcon: const Icon(Icons.search, color: Color(0xFF7B5EA7)),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: const Color(0xFF7B5EA7).withValues(alpha: 0.3)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFF7B5EA7)),
              ),
              filled: true,
              fillColor: Colors.white,
            ),
            onChanged: (v) => setState(() => _citySearch = v.toLowerCase()),
          ),
          const SizedBox(height: 12),
          // 都市リスト
          SizedBox(
            height: 200,
            child: ListView(
              children: _getFilteredCities().map((city) {
                bool isSelected = _selectedCity.name == city.name;
                return ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  leading: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF7B5EA7).withValues(alpha: 0.15)
                          : const Color(0xFF2D1B4E).withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Center(
                      child: Text(
                        city.country == '日本' ? '🇯🇵' : '🌍',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
                  title: Text(
                    city.name,
                    style: TextStyle(
                      color: isSelected ? const Color(0xFF7B5EA7) : const Color(0xFF2D1B4E),
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    '${city.country} | ${_formatLatLon(city.latitude, city.longitude)}',
                    style: const TextStyle(color: Color(0xFF9E8CB0), fontSize: 11),
                  ),
                  trailing: isSelected ? const Icon(Icons.check_circle, color: Color(0xFF7B5EA7), size: 20) : null,
                  onTap: () {
                    setState(() {
                      _selectedCity = city;
                      _cityController.text = city.name;
                      _citySearch = '';
                    });
                  },
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF7B5EA7).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF7B5EA7).withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_on, color: Color(0xFF7B5EA7), size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_selectedCity.name}（${_formatLatLon(_selectedCity.latitude, _selectedCity.longitude)}）',
                    style: const TextStyle(color: Color(0xFF2D1B4E), fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<CityData> _getFilteredCities() {
    if (_citySearch.isEmpty) return majorCities;
    // 「県」「都」「道」「府」「市」「区」などの行政区分を除いた名前でも検索可能にする
    final query = _citySearch
        .replaceAll('県', '')
        .replaceAll('都', '')
        .replaceAll('道', '')
        .replaceAll('府', '')
        .replaceAll('市', '')
        .replaceAll('区', '')
        .trim();
    return majorCities.where((c) {
      final normalizedName = c.name
          .replaceAll('市', '')
          .replaceAll('区', '')
          .trim();
      return c.name.contains(_citySearch) ||
          c.name.contains(query) ||
          normalizedName.contains(query) ||
          c.nameEn.toLowerCase().contains(_citySearch) ||
          c.country.contains(_citySearch);
    }).toList();
  }

  String _formatLatLon(double lat, double lon) {
    String latStr = lat >= 0 ? 'N${lat.toStringAsFixed(2)}' : 'S${(-lat).toStringAsFixed(2)}';
    String lonStr = lon >= 0 ? 'E${lon.toStringAsFixed(2)}' : 'W${(-lon).toStringAsFixed(2)}';
    return '$latStr $lonStr';
  }

  Widget _buildCalculateButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _calculateChart,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF9B59B6), Color(0xFF3498DB)],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF9B59B6).withValues(alpha: 0.5),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('✨', style: TextStyle(fontSize: 20)),
              SizedBox(width: 8),
              Text(
                'ホロスコープを計算する',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF7B5EA7).withValues(alpha: 0.2)),
        boxShadow: [BoxShadow(color: const Color(0xFF2D1B4E).withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0,2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  color: Color(0xFF7B5EA7), fontSize: 15, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  void _showYearPicker() {
    final int startYear = 1900;
    final int endYear = DateTime.now().year;
    int tempYear = _selectedYear;
    final controller = FixedExtentScrollController(
        initialItem: (_selectedYear - startYear).clamp(0, endYear - startYear));

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setDS) => Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: SizedBox(
            height: 380,
            child: Column(
              children: [
                // タイトル
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Text('生まれた年を選択',
                      style: TextStyle(color: Color(0xFF2D1B4E), fontSize: 17, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 10),
                // 選択中の年を大きく表示（常に見える）
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD700).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFFD700), width: 2),
                  ),
                  child: Center(
                    child: Text(
                      '$tempYear 年',
                      style: const TextStyle(
                        color: Color(0xFFFFD700),
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // ホイール（中央ガイドライン付き）
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // 中央ハイライト帯（固定表示）
                      IgnorePointer(
                        child: Container(
                          height: 46,
                          margin: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFD700).withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: const Color(0xFFFFD700).withValues(alpha: 0.6),
                                width: 1.5),
                          ),
                        ),
                      ),
                      ListWheelScrollView.useDelegate(
                        controller: controller,
                        itemExtent: 46,
                        physics: const FixedExtentScrollPhysics(),
                        perspective: 0.003,
                        diameterRatio: 2.5,
                        onSelectedItemChanged: (i) {
                          setDS(() => tempYear = startYear + i);
                        },
                        childDelegate: ListWheelChildBuilderDelegate(
                          childCount: endYear - startYear + 1,
                          builder: (_, i) {
                            final y = startYear + i;
                            final isSel = y == tempYear;
                            return Center(
                              child: Text(
                                '$y年',
                                style: TextStyle(
                                  color: isSel
                                      ? const Color(0xFF7B5EA7)
                                      : const Color(0xFF9E8CB0),
                                  fontSize: isSel ? 22 : 15,
                                  fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                // 確定ボタン
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() => _selectedYear = tempYear);
                        _adjustDay();
                        Navigator.pop(ctx2);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFD700),
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('$tempYear年に決定',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _adjustDay() {
    int max = _daysInMonth(_selectedYear, _selectedMonth);
    if (_selectedDay > max) setState(() => _selectedDay = max);
  }

  int _daysInMonth(int year, int month) {
    const days = [0, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    if (month == 2 && (year % 4 == 0 && (year % 100 != 0 || year % 400 == 0))) return 29;
    return days[month];
  }

  void _calculateChart() {
    final birth = BirthData(
      year: _selectedYear,
      month: _selectedMonth,
      day: _selectedDay,
      hour: _showTimeInput ? _selectedHour : 12,
      minute: _showTimeInput ? _selectedMinute : 0,
      latitude: _selectedCity.latitude,
      longitude: _selectedCity.longitude,
      locationName: _selectedCity.name,
      timezone: _selectedCity.timezone,
    );
    context.read<HoroscopeProvider>().calculateChart(birth);
    Navigator.of(context).pop();
  }
}
