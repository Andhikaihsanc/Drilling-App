import 'package:flutter/material.dart';

import '../app_theme.dart';
import 'sensor_values.dart';

class SensorReadingBox extends StatelessWidget {
  final String title, buttonLabel;
  final IconData icon;
  final double? x, y, z;
  final bool isLoading;
  final VoidCallback onCapture;
  final int sampleCount;
  final double? stdDev;
  const SensorReadingBox({
    super.key,
    required this.title,
    required this.buttonLabel,
    required this.icon,
    required this.x,
    required this.y,
    required this.z,
    required this.isLoading,
    required this.onCapture,
    this.sampleCount = 0,
    this.stdDev,
  });

  String get _stabilityLabel {
    if (stdDev == null) return '';
    final threshold = title == 'Accelerometer' ? 0.15 : 0.05;
    return stdDev! <= threshold ? 'Stable' : 'Slight movement';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final captured = x != null && y != null && z != null;
    final stable = _stabilityLabel == 'Stable';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 20, color: colorScheme.primary),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                FilledButton.tonalIcon(
                  onPressed: isLoading ? null : onCapture,
                  icon: isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          captured ? Icons.refresh : Icons.sensors,
                          size: 18,
                        ),
                  label: Text(
                    isLoading
                        ? 'Reading…'
                        : captured
                        ? 'Recapture'
                        : buttonLabel,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SensorValues(
              x: x,
              y: y,
              z: z,
              unit: title == 'Accelerometer' ? 'm/s²' : 'rad/s',
            ),
            const SizedBox(height: 10),
            Text(
              isLoading
                  ? 'Sampling sensor…'
                  : captured
                  ? sampleCount > 0
                        ? 'Averaged from $sampleCount samples · $_stabilityLabel'
                        : 'Saved reading'
                  : 'Not captured yet',
              style: TextStyle(
                fontSize: 12,
                color: captured && !isLoading
                    ? (stable ? AppTheme.success : AppTheme.warning)
                    : colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
