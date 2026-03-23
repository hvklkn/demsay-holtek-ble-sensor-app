import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/sensor_device.dart';

// Service UUIDs (short form — Guid normalises them internally)
const String kEnvServiceUuid    = '181a';
const String kDevInfoServiceUuid = '180a';

// Environmental Sensing characteristics
const String kTempCharUuid       = '2a6e';
const String kStatusCharUuid     = 'ffe2';
const String kRawSerialCharUuid  = 'ffe3';
const String kRawBytesCharUuid   = 'ffe4';
const String kTempOffsetCharUuid = 'ffe5';

// Device Information characteristics
const String kManufacturerCharUuid = '2a29';
const String kModelCharUuid        = '2a24';
const String kSerialNumCharUuid    = '2a25';
const String kFirmwareCharUuid     = '2a26';
const String kHardwareCharUuid     = '2a27';

const String kDeviceNamePrefix = 'DEMSAY_TEMPSENS-';
const String kPrefsKey = 'saved_sensors';

/// True if [uuid] matches the given [shortOrLong] UUID string.
/// Compares via [Guid] so both short (e.g. "181a") and long forms work.
bool _uuidMatches(Guid uuid, String shortOrLong) {
  try {
    return uuid == Guid(shortOrLong);
  } catch (_) {
    return uuid.toString().toLowerCase() == shortOrLong.toLowerCase();
  }
}

class BleService extends ChangeNotifier {
  final List<SensorDevice> _savedSensors = [];
  final List<BluetoothDevice> _discoveredDevices = [];
  final Map<String, BluetoothDevice> _connectedBleDevices = {};
  final Map<String, StreamSubscription<List<int>>> _notificationSubs = {};
  final Map<String, StreamSubscription<BluetoothConnectionState>> _connStateSubs = {};

  bool _isScanning = false;
  String? _scanError;
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<BluetoothAdapterState>? _adapterStateSub;
  BluetoothAdapterState _adapterState = BluetoothAdapterState.unknown;

  List<SensorDevice> get savedSensors => List.unmodifiable(_savedSensors);
  List<BluetoothDevice> get discoveredDevices => List.unmodifiable(_discoveredDevices);
  bool get isScanning => _isScanning;
  String? get scanError => _scanError;
  BluetoothAdapterState get adapterState => _adapterState;
  bool get isBluetoothOn => _adapterState == BluetoothAdapterState.on;

  BleService() {
    _loadSavedSensors();
    _adapterState = FlutterBluePlus.adapterStateNow;
    _adapterStateSub = FlutterBluePlus.adapterState.listen((state) {
      _adapterState = state;
      if (state == BluetoothAdapterState.on && _scanError != null) {
        _scanError = null;
      }
      notifyListeners();
    });
  }

  /// On Android, requests the OS to enable Bluetooth.
  /// On iOS, Bluetooth cannot be turned on programmatically.
  Future<void> enableBluetooth() async {
    try {
      await FlutterBluePlus.turnOn();
    } catch (_) {}
  }

  // ── Persistence ───────────────────────────────────────────────────────────

  Future<void> _loadSavedSensors() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(kPrefsKey) ?? [];
    _savedSensors.clear();
    for (final s in list) {
      _savedSensors.add(SensorDevice.fromPrefsString(s));
    }
    notifyListeners();
  }

  Future<void> _persistSensors() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      kPrefsKey,
      _savedSensors.map((d) => d.toPrefsString()).toList(),
    );
  }

  // ── Scanning ──────────────────────────────────────────────────────────────

  Future<void> startScan() async {
    _scanError = null;
    _discoveredDevices.clear();

    try {
      if (_adapterState != BluetoothAdapterState.on) {
        notifyListeners();
        return;
      }

      await FlutterBluePlus.startScan(
        withServices: [Guid(kEnvServiceUuid)],
        timeout: const Duration(seconds: 15),
      );

      _isScanning = true;
      notifyListeners();

      _scanSub = FlutterBluePlus.scanResults.listen((results) {
        bool changed = false;
        for (final r in results) {
          final name = r.device.platformName;
          if (name.startsWith(kDeviceNamePrefix)) {
            final alreadyFound = _discoveredDevices
                .any((d) => d.remoteId == r.device.remoteId);
            if (!alreadyFound) {
              _discoveredDevices.add(r.device);
              changed = true;
            }
          }
        }
        if (changed) notifyListeners();
      });

      FlutterBluePlus.isScanning.listen((scanning) {
        if (_isScanning != scanning) {
          _isScanning = scanning;
          notifyListeners();
        }
      });
    } catch (e) {
      _scanError = e.toString();
      _isScanning = false;
      notifyListeners();
    }
  }

  Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
    _scanSub?.cancel();
    _scanSub = null;
    _isScanning = false;
    notifyListeners();
  }

  // ── Add / Remove sensors ──────────────────────────────────────────────────

  void addSensor(BluetoothDevice bleDevice) {
    final alreadySaved = _savedSensors.any((s) => s.id == bleDevice.remoteId.str);
    if (!alreadySaved) {
      final device = SensorDevice(
        id: bleDevice.remoteId.str,
        name: bleDevice.platformName,
        serialNumber: _serialFromName(bleDevice.platformName),
      );
      _savedSensors.add(device);
      _persistSensors();
      notifyListeners();
    }
  }

  void removeSensor(String deviceId) {
    disconnectDevice(deviceId);
    _savedSensors.removeWhere((s) => s.id == deviceId);
    _persistSensors();
    notifyListeners();
  }

  String _serialFromName(String name) {
    final idx = name.lastIndexOf('-');
    return idx != -1 ? name.substring(idx + 1) : '';
  }

  // ── Connect / Disconnect ──────────────────────────────────────────────────

  Future<void> connectToDevice(String deviceId) async {
    final saved = _savedSensors.firstWhere((s) => s.id == deviceId,
        orElse: () => throw Exception('Device not in saved list'));
    saved.isConnected = false;
    notifyListeners();

    final bleDevice = BluetoothDevice(remoteId: DeviceIdentifier(deviceId));

    try {
      await bleDevice.connect(timeout: const Duration(seconds: 10));

      _connectedBleDevices[deviceId] = bleDevice;

      // Monitor connection state
      _connStateSubs[deviceId] = bleDevice.connectionState.listen((state) {
        final s = _savedSensors.firstWhere((d) => d.id == deviceId,
            orElse: () => SensorDevice(id: '', name: ''));
        if (s.id.isEmpty) return;
        final wasConnected = s.isConnected;
        s.isConnected = state == BluetoothConnectionState.connected;
        if (wasConnected && !s.isConnected) {
          _notificationSubs[deviceId]?.cancel();
          _notificationSubs.remove(deviceId);
        }
        notifyListeners();
      });

      await _discoverAndSubscribe(bleDevice, saved);
    } catch (e) {
      saved.isConnected = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> disconnectDevice(String deviceId) async {
    _notificationSubs[deviceId]?.cancel();
    _notificationSubs.remove(deviceId);
    _connStateSubs[deviceId]?.cancel();
    _connStateSubs.remove(deviceId);

    final bleDevice = _connectedBleDevices[deviceId];
    if (bleDevice != null) {
      try {
        await bleDevice.disconnect();
      } catch (_) {}
      _connectedBleDevices.remove(deviceId);
    }

    final saved = _savedSensors.firstWhere((s) => s.id == deviceId,
        orElse: () => SensorDevice(id: '', name: ''));
    if (saved.id.isNotEmpty) {
      saved.isConnected = false;
      notifyListeners();
    }
  }

  // ── GATT Discovery & Subscribe ────────────────────────────────────────────

  Future<void> _discoverAndSubscribe(
      BluetoothDevice device, SensorDevice saved) async {
    // Android needs a small settle time after connection before GATT is stable
    if (Platform.isAndroid) {
      await Future.delayed(const Duration(milliseconds: 500));
    }

    List<BluetoothService> services;
    try {
      services = await device.discoverServices();
    } catch (e) {
      saved.isConnected = false;
      notifyListeners();
      throw Exception('Service discovery failed: $e');
    }

    saved.isConnected = true;
    notifyListeners();

    for (final svc in services) {
      if (_uuidMatches(svc.serviceUuid, kDevInfoServiceUuid)) {
        await _readDeviceInfo(svc, saved);
        notifyListeners();
      }

      if (_uuidMatches(svc.serviceUuid, kEnvServiceUuid)) {
        for (final char in svc.characteristics) {
          // Temperature (READ + NOTIFY)
          if (_uuidMatches(char.characteristicUuid, kTempCharUuid)) {
            if (char.properties.read) {
              try {
                final val = await char.read();
                saved.temperature = _decodeTemperature(val);
                notifyListeners();
              } catch (e) {
                debugPrint('Temp read error: $e');
              }
            }
            if (char.properties.notify) {
              try {
                await char.setNotifyValue(true);
                _notificationSubs[device.remoteId.str] =
                    char.onValueReceived.listen((val) {
                  saved.temperature = _decodeTemperature(val);
                  notifyListeners();
                });
              } catch (e) {
                debugPrint('Notify setup error: $e');
              }
            }
          }

          // Temperature Offset (READ + WRITE)
          if (_uuidMatches(char.characteristicUuid, kTempOffsetCharUuid)) {
            if (char.properties.read) {
              try {
                final val = await char.read();
                if (val.length >= 2) {
                  final bd = ByteData.sublistView(Uint8List.fromList(val));
                  saved.offsetDegrees = bd.getInt16(0, Endian.little) / 100.0;
                  notifyListeners();
                }
              } catch (e) {
                debugPrint('Offset read error: $e');
              }
            }
          }
        }
      }
    }

    notifyListeners();
  }

  Future<void> _readDeviceInfo(BluetoothService svc, SensorDevice saved) async {
    for (final char in svc.characteristics) {
      if (!char.properties.read) continue;
      try {
        final val = await char.read();
        final str = String.fromCharCodes(val).trim();
        if (_uuidMatches(char.characteristicUuid, kManufacturerCharUuid)) {
          saved.manufacturer = str;
        } else if (_uuidMatches(char.characteristicUuid, kModelCharUuid)) {
          saved.model = str;
        } else if (_uuidMatches(char.characteristicUuid, kSerialNumCharUuid)) {
          saved.serialNumber = str;
        } else if (_uuidMatches(char.characteristicUuid, kFirmwareCharUuid)) {
          saved.firmware = str;
        } else if (_uuidMatches(char.characteristicUuid, kHardwareCharUuid)) {
          saved.hardware = str;
        }
      } catch (e) {
        debugPrint('DevInfo read error (${char.characteristicUuid}): $e');
      }
    }
  }

  double _decodeTemperature(List<int> bytes) {
    if (bytes.length < 2) return 0.0;
    final bd = ByteData.sublistView(Uint8List.fromList(bytes));
    final raw = bd.getInt16(0, Endian.little);
    return raw / 100.0;
  }

  // ── Write Temperature Offset ──────────────────────────────────────────────

  Future<void> writeTemperatureOffset(String deviceId, double offsetDeg) async {
    final bleDevice = _connectedBleDevices[deviceId];
    if (bleDevice == null) throw Exception('Device not connected');

    final raw = (offsetDeg * 100).round();
    final bytes = Uint8List(2);
    ByteData.sublistView(bytes).setInt16(0, raw, Endian.little);

    final services = await bleDevice.discoverServices();
    for (final svc in services) {
      if (_uuidMatches(svc.serviceUuid, kEnvServiceUuid)) {
        for (final char in svc.characteristics) {
          if (_uuidMatches(char.characteristicUuid, kTempOffsetCharUuid)) {
            await char.write(bytes, withoutResponse: false);
            final saved = _savedSensors.firstWhere((s) => s.id == deviceId,
                orElse: () => SensorDevice(id: '', name: ''));
            if (saved.id.isNotEmpty) {
              saved.offsetDegrees = offsetDeg;
              notifyListeners();
            }
            return;
          }
        }
      }
    }
    throw Exception('Temp offset characteristic not found');
  }

  // ── Status check ─────────────────────────────────────────────────────────
  Future<String?> readStatus(String deviceId) async {
    final bleDevice = _connectedBleDevices[deviceId];
    if (bleDevice == null) return null;
    final services = await bleDevice.discoverServices();
    for (final svc in services) {
      if (_uuidMatches(svc.serviceUuid, kEnvServiceUuid)) {
        for (final char in svc.characteristics) {
          if (_uuidMatches(char.characteristicUuid, kStatusCharUuid)) {
            final val = await char.read();
            if (val.isNotEmpty) {
              return val[0] == 0x00 ? 'OK' : 'Sensor Error';
            }
          }
        }
      }
    }
    return null;
  }

  bool isDeviceConnected(String deviceId) {
    return _connectedBleDevices.containsKey(deviceId) &&
        (_savedSensors
                .firstWhere((s) => s.id == deviceId,
                    orElse: () => SensorDevice(id: '', name: ''))
                .isConnected);
  }

  @override
  void dispose() {
    for (final sub in _notificationSubs.values) {
      sub.cancel();
    }
    for (final sub in _connStateSubs.values) {
      sub.cancel();
    }
    _scanSub?.cancel();
    _adapterStateSub?.cancel();
    super.dispose();
  }
}
