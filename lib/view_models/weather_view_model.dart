import 'package:flutter/foundation.dart';

import '../models/weather.dart';
import '../services/weather_service.dart';

class WeatherViewModel extends ChangeNotifier {
  WeatherViewModel(this._service);

  final WeatherService _service;
  Weather? _weather;
  String? _error;
  bool _isLoading = false;
  bool _disposed = false;

  Weather? get weather => _weather;
  String? get error => _error;
  bool get isLoading => _isLoading;

  Future<void> loadWeather() async {
    if (_isLoading || _disposed) {
      return;
    }
    _isLoading = true;
    _error = null;
    _weather = null;
    notifyListeners();
    try {
      final result = await _service.fetchWeather();
      if (!_disposed) {
        _weather = result;
      }
    } on WeatherServiceException catch (error) {
      if (!_disposed) {
        _error = error.message;
      }
    } catch (_) {
      if (!_disposed) {
        _error = 'Не удалось загрузить погоду. Попробуйте ещё раз.';
      }
    } finally {
      if (!_disposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _service.dispose();
    super.dispose();
  }
}
