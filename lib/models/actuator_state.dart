enum ControlMode { auto, manual }

class ActuatorState {
  final bool pump;
  final bool growLight;
  final bool fan;

  const ActuatorState({
    required this.pump,
    required this.growLight,
    required this.fan,
  });

  factory ActuatorState.initial() => const ActuatorState(
        pump: false,
        growLight: false,
        fan: false,
      );

  factory ActuatorState.fromJson(Map<String, dynamic> json) => ActuatorState(
        pump: json['pump'] == true,
        growLight: json['growLight'] == true || json['light'] == true,
        fan: json['fan'] == true,
      );

  Map<String, dynamic> toJson() => {
        'pump': pump,
        'light': growLight,
        'fan': fan,
      };

  ActuatorState copyWith({
    bool? pump,
    bool? growLight,
    bool? fan,
  }) {
    return ActuatorState(
      pump: pump ?? this.pump,
      growLight: growLight ?? this.growLight,
      fan: fan ?? this.fan,
    );
  }
}
