import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../services/ble_service.dart';
import '../widgets/logo_header.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  bool _permissionsGranted = false;
  String? _permError;
  bool _btWasOn = false;
  late BleService _ble; // cached — safe to use in dispose()

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Store a reference before the widget may be deactivated
    _ble = context.read<BleService>();
  }

  @override
  void initState() {
    super.initState();
    _requestPermissions();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _btWasOn = _ble.isBluetoothOn;
      _ble.addListener(_onBleChanged);
    });
  }

  /// Automatically starts a scan when Bluetooth turns on while the screen is open.
  void _onBleChanged() {
    if (!mounted) return;
    final btNowOn = _ble.isBluetoothOn;
    if (!_btWasOn && btNowOn && _permissionsGranted && !_ble.isScanning) {
      _ble.startScan();
    }
    _btWasOn = btNowOn;
  }

  Future<void> _requestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();

    final allGranted = statuses.values.every(
        (s) => s == PermissionStatus.granted || s == PermissionStatus.limited);

    if (mounted) {
      setState(() {
        _permissionsGranted = allGranted;
        if (!allGranted) {
          _permError =
              'Bluetooth and Location permissions are required to scan for devices.';
        }
      });
    }
  }

  @override
  void dispose() {
    _ble.removeListener(_onBleChanged);
    if (_ble.isScanning) _ble.stopScan();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ble = context.watch<BleService>();

    return Scaffold(
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 12, 12),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new),
                onPressed: () => Navigator.of(context).pop(),
                visualDensity: VisualDensity.compact,
              ),
              Icon(Icons.bluetooth_searching,
                  color: Theme.of(context).colorScheme.primary, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Scan for Sensors',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              _buildScanButton(ble),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          const LogoHeader(),
          if (!ble.isBluetoothOn) _buildBluetoothOffBanner(ble),
          if (_permError != null && ble.isBluetoothOn) _buildPermError(),
          Expanded(child: _buildDeviceList(ble)),
        ],
      ),
    );
  }

  Widget _buildScanButton(BleService ble) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: ble.isScanning
          ? TextButton.icon(
              key: const ValueKey('stop'),
              icon: const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              label: const Text('Stop'),
              onPressed: ble.stopScan,
            )
          : FilledButton.icon(
              key: const ValueKey('scan'),
              icon: const Icon(Icons.search, size: 18),
              label: const Text('Scan'),
              onPressed: (_permissionsGranted && ble.isBluetoothOn)
                  ? ble.startScan
                  : null,
            ),
    );
  }

  Widget _buildBluetoothOffBanner(BleService ble) {
    final cs = Theme.of(context).colorScheme;
    final isAndroid = defaultTargetPlatform == TargetPlatform.android;
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        border: Border.all(color: cs.primary.withValues(alpha: 0.4), width: 1.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.bluetooth_disabled,
                color: cs.onPrimaryContainer, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bluetooth is Off',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: cs.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isAndroid
                      ? 'Please enable Bluetooth to scan for sensors.'
                      : 'Please enable Bluetooth in Settings to scan for sensors.',
                  style: TextStyle(fontSize: 12, color: cs.onPrimaryContainer.withValues(alpha: 0.8)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          isAndroid
              ? FilledButton(
                  onPressed: ble.enableBluetooth,
                  child: const Text('Turn On'),
                )
              : TextButton(
                  onPressed: openAppSettings,
                  child: const Text('Settings'),
                ),
        ],
      ),
    );
  }

  Widget _buildPermError() {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.errorContainer,
        border: Border.all(color: cs.error.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: cs.onErrorContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _permError!,
              style: TextStyle(color: cs.onErrorContainer, fontSize: 13),
            ),
          ),
          TextButton(
            onPressed: openAppSettings,
            child: const Text('Settings'),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceList(BleService ble) {
    // BT is off → show a full-area indicator (banner already shown above)
    if (!ble.isBluetoothOn) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bluetooth_disabled,
                size: 80, color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)),
            const SizedBox(height: 16),
            Text(
              'Bluetooth Required',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Enable Bluetooth to start scanning\nfor DEMSAY temperature sensors.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.5,
                  ),
            ),
          ],
        ),
      );
    }

    if (ble.scanError != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline,
                size: 56,
                color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text(ble.scanError!,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Theme.of(context).colorScheme.error)),
          ],
        ),
      );
    }

    if (!ble.isScanning && ble.discoveredDevices.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bluetooth_searching,
                size: 72,
                color: Theme.of(context).colorScheme.outlineVariant),
            const SizedBox(height: 16),
            Text(
              'No sensors found yet',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Press Scan to discover DEMSAY_TEMPSENS devices',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final savedIds = ble.savedSensors.map((s) => s.id).toSet();

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: ble.discoveredDevices.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final device = ble.discoveredDevices[i];
        final alreadyAdded = savedIds.contains(device.remoteId.str);
        return _DiscoveredDeviceTile(
          device: device,
          alreadyAdded: alreadyAdded,
          onAdd: () {
            _ble.addSensor(device);
            Navigator.of(context).pop();
          },
        );
      },
    );
  }
}

class _DiscoveredDeviceTile extends StatelessWidget {
  final BluetoothDevice device;
  final bool alreadyAdded;
  final VoidCallback onAdd;

  const _DiscoveredDeviceTile({
    required this.device,
    required this.alreadyAdded,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: cs.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.thermostat, color: cs.onPrimaryContainer, size: 26),
        ),
        title: Text(
          device.platformName,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        subtitle: Text(
          device.remoteId.str,
          style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
        ),
        trailing: alreadyAdded
            ? Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: cs.primary.withValues(alpha: 0.4)),
                ),
                child: Text('Added',
                    style: TextStyle(
                        color: cs.onPrimaryContainer,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              )
            : FilledButton.icon(
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add'),
                onPressed: onAdd,
              ),
      ),
    );
  }
}
