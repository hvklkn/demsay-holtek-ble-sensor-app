import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/sensor_device.dart';
import '../services/ble_service.dart';
import '../widgets/logo_header.dart';
import '../widgets/temperature_display.dart';

class SensorDetailScreen extends StatefulWidget {
  final String deviceId;

  const SensorDetailScreen({super.key, required this.deviceId});

  @override
  State<SensorDetailScreen> createState() => _SensorDetailScreenState();
}

class _SensorDetailScreenState extends State<SensorDetailScreen> {
  bool _isConnecting = false;
  String? _connectError;
  bool _disposed = false;

  final _offsetController = TextEditingController();
  bool _offsetBusy = false;

  @override
  void dispose() {
    _disposed = true;
    _offsetController.dispose();
    super.dispose();
  }

  void _safeSetState(VoidCallback fn) {
    if (!_disposed && mounted) setState(fn);
  }

  Future<void> _toggleConnection(BleService ble, SensorDevice device) async {
    _safeSetState(() {
      _isConnecting = true;
      _connectError = null;
    });
    try {
      if (device.isConnected) {
        await ble.disconnectDevice(device.id);
      } else {
        await ble.connectToDevice(device.id);
      }
    } catch (e) {
      _safeSetState(() => _connectError = e.toString());
    } finally {
      _safeSetState(() => _isConnecting = false);
    }
  }

  Future<void> _writeOffset(BleService ble, SensorDevice device) async {
    final text = _offsetController.text.trim();
    final val = double.tryParse(text);
    if (val == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid number (e.g. 0.5 or -0.5)')),
      );
      return;
    }
    setState(() => _offsetBusy = true);
    try {
      await ble.writeTemperatureOffset(device.id, val);
      if (!_disposed && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Offset set to ${val >= 0 ? '+' : ''}${val.toStringAsFixed(2)} °C'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        _offsetController.clear();
      }
    } catch (e) {
      if (!_disposed && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Write failed: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      _safeSetState(() => _offsetBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ble = context.watch<BleService>();
    final device = ble.savedSensors.firstWhere(
      (s) => s.id == widget.deviceId,
      orElse: () => SensorDevice(id: '', name: 'Unknown'),
    );

    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Device name + status row
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new),
                    onPressed: () => Navigator.of(context).pop(),
                    visualDensity: VisualDensity.compact,
                  ),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.thermostat,
                        color: cs.onPrimaryContainer, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          device.name,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: cs.onSurface,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'S/N: ${device.serialNumber.isNotEmpty ? device.serialNumber : device.shortSerial}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: device.isConnected
                          ? cs.primaryContainer
                          : cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: device.isConnected
                            ? cs.primary.withValues(alpha: 0.4)
                            : cs.outlineVariant,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          device.isConnected
                              ? Icons.bluetooth_connected
                              : Icons.bluetooth_disabled,
                          size: 11,
                          color: device.isConnected
                              ? cs.onPrimaryContainer
                              : cs.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          device.isConnected ? 'Connected' : 'Offline',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: device.isConnected
                                ? cs.onPrimaryContainer
                                : cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (_connectError != null) ...[
                _buildErrorBanner(_connectError!),
                const SizedBox(height: 8),
              ],
              _buildConnectButton(ble, device),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          const LogoHeader(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const SizedBox(height: 16),

                // Big temperature gauge
                Center(
                  child: TemperatureDisplay(
                    temperature: device.temperature,
                    isConnected: device.isConnected,
                    size: 240,
                  ),
                ),

                const SizedBox(height: 24),

                // Info cards
                _buildInfoCard(device),

                const SizedBox(height: 16),

                // Offset card
                if (device.isConnected) _buildOffsetCard(ble, device),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectButton(BleService ble, SensorDevice device) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: _isConnecting
          ? const Center(child: CircularProgressIndicator())
          : FilledButton.icon(
              icon: Icon(device.isConnected
                  ? Icons.bluetooth_connected
                  : Icons.bluetooth),
              label: Text(
                device.isConnected ? 'Disconnect' : 'Connect',
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700),
              ),
              onPressed: () => _toggleConnection(ble, device),
              style: FilledButton.styleFrom(
                backgroundColor: device.isConnected
                    ? Theme.of(context).colorScheme.error
                    : null,
                foregroundColor: device.isConnected
                    ? Theme.of(context).colorScheme.onError
                    : null,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
    );
  }

  Widget _buildErrorBanner(String error) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cs.errorContainer,
        border: Border.all(color: cs.error.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: cs.onErrorContainer, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(error,
                style: TextStyle(color: cs.onErrorContainer, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(SensorDevice device) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Device Information'),
            const SizedBox(height: 10),
            _infoRow(Icons.business,
                'Manufacturer', device.manufacturer ?? '—'),
            _infoRow(Icons.memory, 'Model', device.model ?? '—'),
            _infoRow(Icons.tag, 'Serial Number',
                device.serialNumber.isNotEmpty ? device.serialNumber : device.shortSerial),
            _infoRow(Icons.system_update_alt, 'Firmware',
                device.firmware ?? '—'),
            _infoRow(Icons.hardware,
                'Hardware', device.hardware ?? '—'),
            _infoRow(Icons.thermostat, 'Temp Offset',
                '${device.offsetDegrees >= 0 ? '+' : ''}${device.offsetDegrees.toStringAsFixed(2)} °C'),
          ],
        ),
      ),
    );
  }

  Widget _buildOffsetCard(BleService ble, SensorDevice device) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Temperature Offset'),
            const SizedBox(height: 4),
            Text(
              'Current offset: ${device.offsetDegrees >= 0 ? '+' : ''}${device.offsetDegrees.toStringAsFixed(2)} °C',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _offsetController,
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true, signed: true),
                    decoration: InputDecoration(
                      hintText: 'e.g. +0.5 or -0.5',
                      suffixText: '°C',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _offsetBusy
                    ? const SizedBox(
                        width: 40,
                        height: 40,
                        child: CircularProgressIndicator(strokeWidth: 2.5))
                    : FilledButton(
                        onPressed: () => _writeOffset(ble, device),
                        child: const Text('Set'),
                      ),
              ],
            ),
            const SizedBox(height: 8),
            // Quick buttons
            Wrap(
              spacing: 8,
              children: [
                _quickOffsetChip(ble, device, -1.0),
                _quickOffsetChip(ble, device, -0.5),
                _quickOffsetChip(ble, device, 0.0, label: 'Reset'),
                _quickOffsetChip(ble, device, 0.5),
                _quickOffsetChip(ble, device, 1.0),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickOffsetChip(
      BleService ble, SensorDevice device, double val,
      {String? label}) {
    final cs = Theme.of(context).colorScheme;
    final l = label ??
        '${val >= 0 ? '+' : ''}${val.toStringAsFixed(1)}°';
    return ActionChip(
      label: Text(l,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      onPressed: _offsetBusy
          ? null
          : () async {
              _safeSetState(() => _offsetBusy = true);
              try {
                await ble.writeTemperatureOffset(device.id, val);
                if (!_disposed && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Offset set to $l'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              } catch (e) {
                if (!_disposed && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed: $e'),
                      backgroundColor: cs.error,
                    ),
                  );
                }
              } finally {
                _safeSetState(() => _offsetBusy = false);
              }
            },
      backgroundColor: val == 0
          ? cs.surfaceContainerHighest
          : (val > 0
              ? cs.tertiaryContainer.withValues(alpha: 0.5)
              : cs.primaryContainer.withValues(alpha: 0.5)),
      side: BorderSide(
        color: val == 0
            ? cs.outlineVariant
            : (val > 0 ? cs.tertiary.withValues(alpha: 0.5) : cs.primary.withValues(alpha: 0.4)),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: cs.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(title,
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: cs.primary)),
      ],
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 16, color: cs.onSurfaceVariant),
          const SizedBox(width: 8),
          SizedBox(
            width: 110,
            child: Text(label,
                style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w500)),
          ),
          Expanded(
            child: Text(value,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
