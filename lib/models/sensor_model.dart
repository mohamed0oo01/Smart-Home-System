class SensorModel {
  const SensorModel({
    required this.temperature,
    required this.humidity,
    required this.ldr,
    required this.gas,
    required this.mode,
  });

  final double temperature;
  final double humidity;
  final int ldr;
  final int gas;
  final String mode;

  bool get gasAlert => gas >= 200;
  bool get isAuto => mode.toUpperCase() == 'AUTO';
  bool get isNight => ldr <= 0;
  bool get lightDetected => !isNight;
  String get lightLabel => isNight ? 'Night' : 'Day';
  String get lightSubtitle =>
      isNight ? 'Dark environment' : 'Sunny environment';

  factory SensorModel.fromJson(Map<String, dynamic> json) {
    return SensorModel(
      temperature: _asDouble(json['temperature']),
      humidity: _asDouble(json['humidity']),
      ldr: _asInt(json['ldr']),
      gas: _asInt(json['gas']),
      mode: _asMode(json['mode']),
    );
  }

  SensorModel copyWith({
    double? temperature,
    double? humidity,
    int? ldr,
    int? gas,
    String? mode,
  }) {
    return SensorModel(
      temperature: temperature ?? this.temperature,
      humidity: humidity ?? this.humidity,
      ldr: ldr ?? this.ldr,
      gas: gas ?? this.gas,
      mode: mode ?? this.mode,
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
    if (normalized == 'AUTO') {
      return 'AUTO';
    }

    return 'MANUAL';
  }
}
