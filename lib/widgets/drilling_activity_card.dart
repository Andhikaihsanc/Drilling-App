import 'dart:io';
import 'package:flutter/material.dart';
import '../models/drilling_activity.dart';

class DrillingActivityCard extends StatelessWidget {
  final DrillingActivity activity;
  final VoidCallback? onTap;

  const DrillingActivityCard({
    super.key,
    required this.activity,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isComplete = activity.status == 'Complete';
    final hasImage = activity.imagePath != null &&
        activity.imagePath!.isNotEmpty &&
        File(activity.imagePath!).existsSync();

    final displayHoleId =
        activity.holeId.trim().isEmpty ? '(Tanpa Hole ID)' : activity.holeId;
    final displayDate =
        activity.date.trim().isEmpty ? '(Tanpa Tanggal)' : activity.date;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasImage) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        File(activity.imagePath!),
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Hole ID: $displayHoleId',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ),
                            _StatusBadge(
                              label: activity.status,
                              isComplete: isComplete,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today,
                              size: 14,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              displayDate,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: Colors.grey.shade700),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  _SensorChip(
                    title: 'Accelerometer',
                    x: activity.accelX,
                    y: activity.accelY,
                    z: activity.accelZ,
                  ),
                  _SensorChip(
                    title: 'Gyroscope',
                    x: activity.gyroX,
                    y: activity.gyroY,
                    z: activity.gyroZ,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final bool isComplete;

  const _StatusBadge({
    required this.label,
    required this.isComplete,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isComplete ? Colors.green.shade50 : Colors.orange.shade50;
    final fgColor = isComplete ? Colors.green.shade800 : Colors.orange.shade800;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fgColor.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fgColor,
        ),
      ),
    );
  }
}

class _SensorChip extends StatelessWidget {
  final String title;
  final double? x;
  final double? y;
  final double? z;

  const _SensorChip({
    required this.title,
    this.x,
    this.y,
    this.z,
  });

  String _fmt(double? val) => val != null ? val.toStringAsFixed(2) : '-';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$title: X=${_fmt(x)}, Y=${_fmt(y)}, Z=${_fmt(z)}',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w500,
            ),
      ),
    );
  }
}