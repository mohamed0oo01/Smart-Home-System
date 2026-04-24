import 'package:shared_preferences/shared_preferences.dart';

import '../models/sensor_history.dart';
import '../models/sensor_model.dart';

class HistoryStorageService {
  static const String _historyKey = 'history';
  static const int maxItems = 120;

  static Future<void> saveSensorData(SensorModel data) async {
    final item = SensorHistory(
      temp: data.temperature,
      gas: data.gas,
      time: DateTime.now(),
      mode: data.mode,
    );

    await saveHistoryItem(item);
  }

  static Future<void> saveHistoryItem(SensorHistory data) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_historyKey) ?? <String>[];

    list.add(data.toRawJson());

    while (list.length > maxItems) {
      list.removeAt(0);
    }

    await prefs.setStringList(_historyKey, list);
  }

  static Future<List<SensorHistory>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_historyKey) ?? <String>[];

    return list
        .map((item) => SensorHistory.fromRawJson(item))
        .toList(growable: false);
  }

  static Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }
}
