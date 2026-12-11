import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/drilling_activity.dart';
import 'full_screen_image_viewer.dart';
import '../app_theme.dart';
import 'sensor_values.dart';

Future<void> showDrillingActivityPreview(
  BuildContext context, {
  required DrillingActivity activity,
  VoidCallback? onEdit,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      return _DrillingActivityPreview(
        activity: activity,
        onEdit: onEdit == null
            ? null
            : () {
                Navigator.pop(sheetContext);
                onEdit();
              },
      );
    },
  );
}

String _formatTimestamp(String iso) {
  final parsed = DateTime.tryParse(iso);
  if (parsed == null) return iso;
  return DateFormat('dd MMM yyyy, HH:mm').format(parsed.toLocal());
}

class _DrillingActivityPreview extends StatelessWidget {
  final DrillingActivity activity;
  final VoidCallback? onEdit;

  const _DrillingActivityPreview({required this.activity, this.onEdit});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isComplete = activity.status == 'Complete';
    final displayHoleId = activity.holeId.trim().isEmpty
        ? '(No Hole ID)'
        : activity.holeId;
    final displayDate = activity.date.trim().isEmpty
        ? '(No Date)'
        : activity.date;
    final hasImage =
        activity.imagePath != null &&
        activity.imagePath!.isNotEmpty &&
        File(activity.imagePath!).existsSync();

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Activity details',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (onEdit != null)
                    IconButton.filledTonal(
                      tooltip: 'Edit data',
                      onPressed: onEdit,
                      visualDensity: VisualDensity.compact,
                      iconSize: 20,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (hasImage) ...[
                GestureDetector(
                  onTap: () =>
                      showFullScreenImage(context, activity.imagePath!),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Image.file(
                          File(activity.imagePath!),
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                        Container(
                          margin: const EdgeInsets.all(6),
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(
                            Icons.fullscreen,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colorScheme.outline),
                ),
                child: Column(
                  children: [
                    _InfoRow(
                      icon: Icons.tag,
                      label: 'Hole ID',
                      value: displayHoleId,
                    ),
                    const SizedBox(height: 6),
                    _InfoRow(
                      icon: Icons.calendar_today,
                      label: 'Date',
                      value: displayDate,
                    ),
                    const SizedBox(height: 6),
                    _InfoRow(
                      icon: Icons.check_circle_outline,
                      label: 'Status',
                      value: activity.status,
                      valueColor: isComplete
                          ? AppTheme.success
                          : AppTheme.warning,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Divider(height: 1),
                    ),
                    _InfoRow(
                      icon: Icons.schedule,
                      label: 'Created',
                      value: _formatTimestamp(activity.createdAt),
                    ),
                    if (activity.submittedAt != null) ...[
                      const SizedBox(height: 6),
                      _InfoRow(
                        icon: Icons.cloud_upload_outlined,
                        label: 'Submitted',
                        value: _formatTimestamp(activity.submittedAt!),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if ((activity.notes ?? '').trim().isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colorScheme.outline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.notes_outlined,
                            size: 16,
                            color: colorScheme.primary,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Notes',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        activity.notes!.trim(),
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colorScheme.outline),
                ),
                child: Column(
                  children: [
                    _SensorDetail(
                      title: 'Accelerometer',
                      icon: Icons.speed_outlined,
                      x: activity.accelX,
                      y: activity.accelY,
                      z: activity.accelZ,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Divider(height: 1),
                    ),
                    _SensorDetail(
                      title: 'Gyroscope',
                      icon: Icons.screen_rotation_outlined,
                      x: activity.gyroX,
                      y: activity.gyroY,
                      z: activity.gyroZ,
                    ),
                  ],
                ),
              ),
              if (onEdit != null) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: onEdit,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  icon: const Icon(Icons.edit, size: 18),
                  label: const Text(
                    'Edit Data',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 15, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        SizedBox(
          width: 68,
          child: Text(
            label,
            style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: valueColor ?? colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

class _SensorDetail extends StatelessWidget {
  final String title;
  final IconData icon;
  final double? x;
  final double? y;
  final double? z;

  const _SensorDetail({
    required this.title,
    required this.icon,
    this.x,
    this.y,
    this.z,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: colorScheme.primary),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SensorValues(
          x: x,
          y: y,
          z: z,
          unit: title == 'Accelerometer' ? 'm/s²' : 'rad/s',
          precision: 2,
        ),
      ],
    );
  }
}
