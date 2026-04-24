class ControlStateModel {
  const ControlStateModel({
    this.led = false,
    this.fan = false,
    this.buzzer = false,
  });

  final bool led;
  final bool fan;
  final bool buzzer;

  factory ControlStateModel.fromJson(Map<String, dynamic> json) {
    return ControlStateModel(
      led: _asBool(json['led']),
      fan: _asBool(json['fan']),
      buzzer: _asBool(json['buzzer']),
    );
  }

  ControlStateModel copyWith({bool? led, bool? fan, bool? buzzer}) {
    return ControlStateModel(
      led: led ?? this.led,
      fan: fan ?? this.fan,
      buzzer: buzzer ?? this.buzzer,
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
}
