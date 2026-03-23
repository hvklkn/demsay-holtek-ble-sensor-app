import 'dart:math' as math;
import 'package:flutter/material.dart';

class TemperatureDisplay extends StatelessWidget {
  final double? temperature;
  final bool isConnected;
  final double size;

  const TemperatureDisplay({
    super.key,
    required this.temperature,
    required this.isConnected,
    this.size = 220,
  });

  Color _tempColor(double t) {
    if (t < 0) return const Color(0xFF42A5F5);
    if (t < 18) return const Color(0xFF29B6F6);
    if (t < 25) return const Color(0xFF26C6DA);
    if (t < 35) return const Color(0xFF66BB6A);
    if (t < 40) return const Color(0xFFFFCA28);
    return const Color(0xFFEF5350);
  }

  @override
  Widget build(BuildContext context) {
    final t = temperature;
    final cs = Theme.of(context).colorScheme;
    final color = (t != null && isConnected) ? _tempColor(t) : cs.onSurfaceVariant;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ThermometerGaugePainter(
          temperature: t,
          color: color,
          isConnected: isConnected,
          trackColor: cs.surfaceContainerHighest,
          tickColor: cs.outlineVariant,
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(height: size * 0.08),
              if (!isConnected)
                Icon(Icons.bluetooth_disabled,
                    size: size * 0.22, color: cs.onSurfaceVariant)
              else if (t == null)
                SizedBox(
                  width: size * 0.18,
                  height: size * 0.18,
                  child: CircularProgressIndicator(
                    color: cs.primary,
                    strokeWidth: 3,
                  ),
                )
              else ...[
                Text(
                  t.toStringAsFixed(2),
                  style: TextStyle(
                    fontSize: size * 0.22,
                    fontWeight: FontWeight.w800,
                    color: color,
                    height: 1.0,
                  ),
                ),
                Text(
                  '°C',
                  style: TextStyle(
                    fontSize: size * 0.12,
                    fontWeight: FontWeight.w600,
                    color: color.withValues(alpha: 0.8),
                    height: 1.0,
                  ),
                ),
              ],
              SizedBox(height: size * 0.04),
              _statusBadge(context, isConnected, color),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(BuildContext context, bool connected, Color color) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: connected
            ? color.withValues(alpha: 0.15)
            : cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: connected
              ? color.withValues(alpha: 0.4)
              : cs.outlineVariant,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            connected ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
            size: 13,
            color: connected ? color : cs.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Text(
            connected ? 'LIVE' : 'DISCONNECTED',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: connected ? color : cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThermometerGaugePainter extends CustomPainter {
  final double? temperature;
  final Color color;
  final bool isConnected;
  final Color trackColor;
  final Color tickColor;

  _ThermometerGaugePainter({
    required this.temperature,
    required this.color,
    required this.isConnected,
    required this.trackColor,
    required this.tickColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.44;

    // Background arc track
    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = 14
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const startAngle = math.pi * 0.75;
    const sweepAngle = math.pi * 1.5;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      trackPaint,
    );

    if (isConnected && temperature != null) {
      final t = temperature!.clamp(-20.0, 80.0);
      final fraction = (t + 20) / 100.0;

      final progressPaint = Paint()
        ..color = color
        ..strokeWidth = 14
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          center: Alignment.center,
          startAngle: startAngle,
          endAngle: startAngle + sweepAngle * fraction,
          colors: [color.withValues(alpha: 0.5), color],
        ).createShader(Rect.fromCircle(center: center, radius: radius));

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle * fraction,
        false,
        progressPaint,
      );

      // Tip dot
      final tipAngle = startAngle + sweepAngle * fraction;
      final tipOffset = Offset(
        center.dx + radius * math.cos(tipAngle),
        center.dy + radius * math.sin(tipAngle),
      );
      canvas.drawCircle(tipOffset, 8, Paint()..color = color);
    }

    // Scale ticks
    final tickPaint = Paint()
      ..color = tickColor
      ..strokeWidth = 1.5;

    for (int i = 0; i <= 10; i++) {
      final angle = startAngle + sweepAngle * (i / 10);
      final inner = radius - 18;
      final outer = radius - 10;
      canvas.drawLine(
        Offset(center.dx + inner * math.cos(angle),
            center.dy + inner * math.sin(angle)),
        Offset(center.dx + outer * math.cos(angle),
            center.dy + outer * math.sin(angle)),
        tickPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ThermometerGaugePainter old) =>
      old.temperature != temperature ||
      old.isConnected != isConnected ||
      old.color != color ||
      old.trackColor != trackColor ||
      old.tickColor != tickColor;
}

// ── Compact temperature tile card for list ────────────────────────────────────

class SensorTileCard extends StatelessWidget {
  final String name;
  final String serial;
  final double? temperature;
  final bool isConnected;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const SensorTileCard({
    super.key,
    required this.name,
    required this.serial,
    required this.temperature,
    required this.isConnected,
    required this.onTap,
    this.onDelete,
  });

  Color _tempColor(double t) {
    if (t < 18) return const Color(0xFF29B6F6);
    if (t < 25) return const Color(0xFF26C6DA);
    if (t < 35) return const Color(0xFF66BB6A);
    if (t < 40) return const Color(0xFFFFCA28);
    return const Color(0xFFEF5350);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = temperature;
    final color =
        (t != null && isConnected) ? _tempColor(t) : cs.onSurfaceVariant;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Temp circle
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.12),
                  border: Border.all(
                      color: color.withValues(alpha: 0.5), width: 2),
                ),
                child: Center(
                  child: isConnected && t != null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              t.toStringAsFixed(1),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: color,
                              ),
                            ),
                            Text(
                              '°C',
                              style: TextStyle(
                                fontSize: 10,
                                color: color.withValues(alpha: 0.8),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                      : Icon(
                          isConnected
                              ? Icons.hourglass_empty
                              : Icons.bluetooth_disabled,
                          color: cs.onSurfaceVariant,
                          size: 24,
                        ),
                ),
              ),

              const SizedBox(width: 16),

              // Name & serial
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                          ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.tag, size: 12, color: cs.onSurfaceVariant),
                        const SizedBox(width: 2),
                        Text(
                          serial.isNotEmpty ? serial : '---',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    _connBadge(context, isConnected),
                  ],
                ),
              ),

              // Actions
              Column(
                children: [
                  Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
                  if (onDelete != null) ...[
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: onDelete,
                      child: Icon(Icons.delete_outline,
                          size: 20, color: cs.error),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _connBadge(BuildContext context, bool connected) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: connected ? cs.primaryContainer : cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: connected
              ? cs.primary.withValues(alpha: 0.4)
              : cs.outlineVariant,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            connected
                ? Icons.bluetooth_connected
                : Icons.bluetooth_disabled,
            size: 10,
            color: connected ? cs.onPrimaryContainer : cs.onSurfaceVariant,
          ),
          const SizedBox(width: 3),
          Text(
            connected ? 'Connected' : 'Not Connected',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: connected ? cs.onPrimaryContainer : cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
