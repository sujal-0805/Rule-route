import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:csv/csv.dart';
import 'package:synchronized/synchronized.dart';
import 'flutter_flow/flutter_flow_util.dart';

class FFAppState extends ChangeNotifier {
  static FFAppState _instance = FFAppState._internal();

  factory FFAppState() {
    return _instance;
  }

  FFAppState._internal();

  static void reset() {
    _instance = FFAppState._internal();
  }

  Future initializePersistedState() async {
    secureStorage = FlutterSecureStorage();
    await _safeInitAsync(() async {
      _vehicleType =
          await secureStorage.getString('ff_vehicleType') ?? _vehicleType;
    });
    await _safeInitAsync(() async {
      _language = await secureStorage.getString('ff_language') ?? _language;
    });
    await _safeInitAsync(() async {
      _geminiApiKey =
          await secureStorage.getString('ff_geminiApiKey') ?? _geminiApiKey;
    });
  }

  void update(VoidCallback callback) {
    callback();
    notifyListeners();
  }

  late FlutterSecureStorage secureStorage;

  double _fromLat = 0.0;
  double get fromLat => _fromLat;
  set fromLat(double value) {
    _fromLat = value;
  }

  double _fromLng = 0.0;
  double get fromLng => _fromLng;
  set fromLng(double value) {
    _fromLng = value;
  }

  double _toLat = 0.0;
  double get toLat => _toLat;
  set toLat(double value) {
    _toLat = value;
  }

  double _toLng = 0.0;
  double get toLng => _toLng;
  set toLng(double value) {
    _toLng = value;
  }

  String _fromName = '';
  String get fromName => _fromName;
  set fromName(String value) {
    _fromName = value;
  }

  String _toName = '';
  String get toName => _toName;
  set toName(String value) {
    _toName = value;
  }

  double _distanceKm = 0.0;
  double get distanceKm => _distanceKm;
  set distanceKm(double value) {
    _distanceKm = value;
  }

  int _durationMinutes = 0;
  int get durationMinutes => _durationMinutes;
  set durationMinutes(int value) {
    _durationMinutes = value;
  }

  String _detectedZonesJson = '';
  String get detectedZonesJson => _detectedZonesJson;
  set detectedZonesJson(String value) {
    _detectedZonesJson = value;
  }

  String _violationsJson = '';
  String get violationsJson => _violationsJson;
  set violationsJson(String value) {
    _violationsJson = value;
  }

  String _faqsJson = '';
  String get faqsJson => _faqsJson;
  set faqsJson(String value) {
    _faqsJson = value;
  }

  String _vehicleType = '';
  String get vehicleType => _vehicleType;
  set vehicleType(String value) {
    _vehicleType = value;
    secureStorage.setString('ff_vehicleType', value);
  }

  void deleteVehicleType() {
    secureStorage.delete(key: 'ff_vehicleType');
  }

  String _country = '';
  String get country => _country;
  set country(String value) {
    _country = value;
  }

  String _currency = '';
  String get currency => _currency;
  set currency(String value) {
    _currency = value;
  }

  String _language = '';
  String get language => _language;
  set language(String value) {
    _language = value;
    secureStorage.setString('ff_language', value);
  }

  void deleteLanguage() {
    secureStorage.delete(key: 'ff_language');
  }

  String _geminiApiKey = '';
  String get geminiApiKey => _geminiApiKey;
  set geminiApiKey(String value) {
    _geminiApiKey = value;
    secureStorage.setString('ff_geminiApiKey', value);
  }

  void deleteGeminiApiKey() {
    secureStorage.delete(key: 'ff_geminiApiKey');
  }

  String _routePointsJson = '';
  String get routePointsJson => _routePointsJson;
  set routePointsJson(String value) {
    _routePointsJson = value;
  }
}

void _safeInit(Function() initializeField) {
  try {
    initializeField();
  } catch (_) {}
}

Future _safeInitAsync(Function() initializeField) async {
  try {
    await initializeField();
  } catch (_) {}
}

extension FlutterSecureStorageExtensions on FlutterSecureStorage {
  static final _lock = Lock();

  Future<void> writeSync({required String key, String? value}) async =>
      await _lock.synchronized(() async {
        await write(key: key, value: value);
      });

  void remove(String key) => delete(key: key);

  Future<String?> getString(String key) async => await read(key: key);
  Future<void> setString(String key, String value) async =>
      await writeSync(key: key, value: value);

  Future<bool?> getBool(String key) async => (await read(key: key)) == 'true';
  Future<void> setBool(String key, bool value) async =>
      await writeSync(key: key, value: value.toString());

  Future<int?> getInt(String key) async =>
      int.tryParse(await read(key: key) ?? '');
  Future<void> setInt(String key, int value) async =>
      await writeSync(key: key, value: value.toString());

  Future<double?> getDouble(String key) async =>
      double.tryParse(await read(key: key) ?? '');
  Future<void> setDouble(String key, double value) async =>
      await writeSync(key: key, value: value.toString());

  Future<List<String>?> getStringList(String key) async =>
      await read(key: key).then((result) {
        if (result == null || result.isEmpty) {
          return null;
        }
        return CsvToListConverter()
            .convert(result)
            .first
            .map((e) => e.toString())
            .toList();
      });
  Future<void> setStringList(String key, List<String> value) async =>
      await writeSync(key: key, value: ListToCsvConverter().convert([value]));
}
