class SensorModel {
  const SensorModel({
    required this.temperature,
    required this.humidity,
    required this.ldr,
    required this.gas,
  });

  final double temperature;
  final double humidity;
  final int ldr;
  final int gas;

  bool get gasAlert => gas >= 200;
  bool get lightDetected => ldr > 0;

  factory SensorModel.fromJson(Map<String, dynamic> json) {
    return SensorModel(
      temperature: _asDouble(json['temperature']),
      humidity: _asDouble(json['humidity']),
      ldr: _asInt(json['ldr']),
      gas: _asInt(json['gas']),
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
}
