import 'dart:io';
import 'package:flutter/material.dart';
import '../models/drilling_activity.dart';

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

void _openFullScreenImage(BuildContext context, String imagePath) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (routeContext) => Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => Navigator.pop(routeContext),
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 5,
                    child: Center(
                      child: Image.file(File(imagePath)),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.pop(routeContext),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _DrillingActivityPreview extends StatelessWidget {
  final DrillingActivity activity;
  final VoidCallback? onEdit;

  const _DrillingActivityPreview({
    required this.activity,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final isComplete = activity.status == 'Complete';
    final displayHoleId =
        activity.holeId.trim().isEmpty ? '(Tanpa Hole ID)' : activity.holeId;
    final displayDate =
        activity.date.trim().isEmpty ? '(Tanpa Tanggal)' : activity.date;
    final hasImage = activity.imagePath != null &&
        activity.imagePath!.isNotEmpty &&
        File(activity.imagePath!).existsSync();

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Preview Aktivitas',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (onEdit != null)
                    IconButton.filledTonal(
                      tooltip: 'Edit data',
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (hasImage) ...[
                GestureDetector(
                  onTap: () => _openFullScreenImage(
                    context,
                    activity.imagePath!,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Image.file(
                          File(activity.imagePath!),
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                        Container(
                          margin: const EdgeInsets.all(8),
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.fullscreen,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  children: [
                    _InfoRow(
                      icon: Icons.tag,
                      label: 'Hole ID',
                      value: displayHoleId,
                    ),
                    const SizedBox(height: 10),
                    _InfoRow(
                      icon: Icons.calendar_today,
                      label: 'Tanggal',
                      value: displayDate,
                    ),
                    const SizedBox(height: 10),
                    _InfoRow(
                      icon: Icons.check_circle_outline,
                      label: 'Status',
                      value: activity.status,
                      valueColor:
                          isComplete ? Colors.green.shade800 : Colors.orange.shade800,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _SensorDetail(
                title: 'Accelerometer',
                icon: Icons.speed_outlined,
                x: activity.accelX,
                y: activity.accelY,
                z: activity.accelZ,
              ),
              const SizedBox(height: 12),
              _SensorDetail(
                title: 'Gyroscope',
                icon: Icons.screen_rotation_outlined,
                x: activity.gyroX,
                y: activity.gyroY,
                z: activity.gyroZ,
              ),
              if (onEdit != null) ...[
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: onEdit,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.edit),
                  label: const Text(
                    'Edit Data',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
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
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade600),
        const SizedBox(width: 10),
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: valueColor,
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

  String _fmt(double? val) => val != null ? val.toStringAsFixed(2) : '-';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: Colors.blueGrey.shade700),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _AxisValue(label: 'X', value: _fmt(x)),
              _AxisValue(label: 'Y', value: _fmt(y)),
              _AxisValue(label: 'Z', value: _fmt(z)),
            ],
          ),
        ],
      ),
    );
  }
}

class _AxisValue extends StatelessWidget {
  final String label;
  final String value;

  const _AxisValue({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
