import 'dart:convert';

class SensorHistory {
  const SensorHistory({
    required this.temp,
    required this.gas,
    required this.time,
    required this.mode,
  });

  final double temp;
  final int gas;
  final DateTime time;
  final String mode;

  Map<String, dynamic> toJson() => {
    'temp': temp,
    'gas': gas,
    'time': time.toIso8601String(),
    'mode': mode,
  };

  factory SensorHistory.fromJson(Map<String, dynamic> json) {
    return SensorHistory(
      temp: _asDouble(json['temp']),
      gas: _asInt(json['gas']),
      time: DateTime.parse('${json['time']}'),
      mode: _asMode(json['mode']),
    );
  }

  String toRawJson() => jsonEncode(toJson());

  factory SensorHistory.fromRawJson(String source) {
    return SensorHistory.fromJson(
      Map<String, dynamic>.from(jsonDecode(source) as Map),
    );
  }

  static double _asDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse('$value') ?? 0;
  }

  static int _asInt(dynamic value) {
    if (value is num) {
      return value.toInt();
    }

    return int.tryParse('$value') ?? 0;
  }

  static String _asMode(dynamic value) {
    final normalized = '$value'.trim().toUpperCase();
    return normalized == 'AUTO' ? 'AUTO' : 'MANUAL';
  }
}
