class ControlStateModel {
  const ControlStateModel({
    this.led = false,
    this.fan = false,
    this.buzzer = false,
    this.mode = 'MANUAL',
  });

  final bool led;
  final bool fan;
  final bool buzzer;
  final String mode;
  bool get isAuto => mode.toUpperCase() == 'AUTO';

  factory ControlStateModel.fromJson(Map<String, dynamic> json) {
    return ControlStateModel(
      led: _asBool(json['led']),
      fan: _asBool(json['fan']),
      buzzer: _asBool(json['buzzer']),
      mode: _asMode(json['mode']),
    );
  }

  ControlStateModel copyWith({
    bool? led,
    bool? fan,
    bool? buzzer,
    String? mode,
  }) {
    return ControlStateModel(
      led: led ?? this.led,
      fan: fan ?? this.fan,
      buzzer: buzzer ?? this.buzzer,
      mode: mode ?? this.mode,
    );
  }

  static bool _asBool(dynamic value) {
    if (value is bool) {
      return value;
    }

    if (value is num) {
      return value != 0;
    }

    final normalized = '$value'.trim().toLowerCase();
    return normalized == '1' || normalized == 'true' || normalized == 'on';
  }

  static String _asMode(dynamic value) {
    final normalized = '$value'.trim().toUpperCase();
    if (normalized == 'AUTO') {
      return 'AUTO';
    }

    return 'MANUAL';
  }
}
