import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/ble_service.dart';
import '../widgets/logo_header.dart';
import '../widgets/temperature_display.dart';
import 'scan_screen.dart';
import 'sensor_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ble = context.watch<BleService>();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: Column(
        children: [
          const LogoHeader(),
          Expanded(
            child: ble.savedSensors.isEmpty
                ? _buildEmptyState(context)
                : _buildSensorList(context, ble),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ScanScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text(
          'Add Sensor',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        elevation: 4,
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.07),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.thermostat, size: 54, color: cs.primary),
            ),
            const SizedBox(height: 24),
            Text(
              'No Sensors Added',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
            ),
            const SizedBox(height: 10),
            Text(
              'Tap "Add Sensor" to scan for nearby\nDEMSAY temperature sensors.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                    height: 1.5,
                  ),
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              icon: const Icon(Icons.bluetooth_searching),
              label: const Text(
                'Scan for Sensors',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ScanScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSensorList(BuildContext context, BleService ble) {
    return ListView(
      padding: const EdgeInsets.only(top: 12, bottom: 100),
      children: [
        _buildStatsRow(context, ble),
        const SizedBox(height: 4),
        // Sensor tiles
        ...ble.savedSensors.map((device) => SensorTileCard(
              name: device.name,
              serial: device.serialNumber.isNotEmpty
                  ? device.serialNumber
                  : device.shortSerial,
              temperature: device.temperature,
              isConnected: device.isConnected,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      SensorDetailScreen(deviceId: device.id),
                ),
              ),
              onDelete: () => _confirmDelete(context, ble, device.id, device.name),
            )),
      ],
    );
  }

  Widget _buildStatsRow(BuildContext context, BleService ble) {
    final cs = Theme.of(context).colorScheme;
    final connected = ble.savedSensors.where((s) => s.isConnected).length;
    final total = ble.savedSensors.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        children: [
          _statChip(context, Icons.sensors, '$total Total', cs.secondary),
          const SizedBox(width: 10),
          _statChip(context, Icons.bluetooth_connected, '$connected Connected',
              cs.primary),
          const SizedBox(width: 10),
          _statChip(context, Icons.bluetooth_disabled,
              '${total - connected} Offline', cs.outline),
        ],
      ),
    );
  }

  Widget _statChip(
      BuildContext context, IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  void _confirmDelete(
      BuildContext context, BleService ble, String id, String name) {
    final cs = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove Sensor',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: Text('Remove "$name" from your sensor list?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ble.removeSensor(id);
              Navigator.of(context).pop();
            },
            child: Text(
              'Remove',
              style: TextStyle(
                  color: cs.error, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
