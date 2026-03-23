class SensorDevice {
  final String id; // BLE device ID (remoteId)
  final String name; // e.g. DEMSAY_TEMPSENS-A1B2C3
  String serialNumber; // last 6 chars of name
  double? temperature;
  double offsetDegrees;
  bool isConnected;
  String? firmware;
  String? hardware;
  String? manufacturer;
  String? model;

  SensorDevice({
    required this.id,
    required this.name,
    this.serialNumber = '',
    this.temperature,
    this.offsetDegrees = 0.0,
    this.isConnected = false,
    this.firmware,
    this.hardware,
    this.manufacturer,
    this.model,
  });

  factory SensorDevice.fromPrefsString(String s) {
    final parts = s.split('||');
    return SensorDevice(
      id: parts[0],
      name: parts.length > 1 ? parts[1] : parts[0],
      serialNumber: parts.length > 2 ? parts[2] : '',
    );
  }

  String toPrefsString() => '$id||$name||$serialNumber';

  String get displayName {
    if (name.contains('-')) {
      return name;
    }
    return name;
  }

  String get shortSerial {
    final idx = name.lastIndexOf('-');
    if (idx != -1) return name.substring(idx + 1);
    return serialNumber;
  }
}
