import 'package:flutter/foundation.dart';
import '../models/horoscope_chart.dart';
import '../services/horoscope_service.dart';

class HoroscopeProvider extends ChangeNotifier {
  HoroscopeChart? _natalChart;
  HoroscopeChart? _transitChart;
  HoroscopeChart? _progressedChart;
  BirthData? _birthData;
  bool _isLoading = false;
  String? _error;
  int _currentTab = 0; // 0=ネイタル, 1=トランジット, 2=進行法

  // トランジット日時（デフォルトは現在時刻）
  DateTime _transitDateTime = DateTime.now();
  DateTime get transitDateTime => _transitDateTime;

  HoroscopeChart? get natalChart => _natalChart;
  HoroscopeChart? get transitChart => _transitChart;
  HoroscopeChart? get progressedChart => _progressedChart;
  BirthData? get birthData => _birthData;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get currentTab => _currentTab;

  HoroscopeChart? get activeChart {
    switch (_currentTab) {
      case 1: return _transitChart;
      case 2: return _progressedChart;
      default: return _natalChart;
    }
  }

  void setCurrentTab(int tab) {
    _currentTab = tab;
    notifyListeners();
  }

  Future<void> calculateChart(BirthData birth) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _birthData = birth;
      // Swiss Ephemeris API（非同期）を使って計算
      _natalChart = await HoroscopeService.calculate(birth);
      _transitChart = await HoroscopeService.calculateTransit();
      _progressedChart = await HoroscopeService.calculateSecondaryProgression(birth);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = '計算エラー: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshTransit() async {
    if (_birthData != null) {
      _transitChart = await HoroscopeService.calculateTransitAt(_transitDateTime);
      notifyListeners();
    }
  }

  /// トランジット日時を変更して再計算
  Future<void> setTransitDateTime(DateTime dt) async {
    _transitDateTime = dt;
    _transitChart = await HoroscopeService.calculateTransitAt(dt);
    notifyListeners();
  }

  void clear() {
    _natalChart = null;
    _transitChart = null;
    _progressedChart = null;
    _birthData = null;
    _error = null;
    _currentTab = 0;
    notifyListeners();
  }
}
