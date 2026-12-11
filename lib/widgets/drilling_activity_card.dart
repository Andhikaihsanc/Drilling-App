import 'dart:io';

import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/drilling_activity.dart';

class DrillingActivityCard extends StatelessWidget {
  final DrillingActivity activity;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const DrillingActivityCard({
    super.key,
    required this.activity,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final draft = activity.syncStatus == 'draft';
    final complete = activity.status == 'Complete';
    final statusColor = complete ? AppTheme.success : AppTheme.warning;
    final path = activity.imagePath;
    final hasImage = path != null && path.isNotEmpty && File(path).existsSync();
    final holeId = activity.holeId.trim().isEmpty
        ? 'Untitled activity'
        : activity.holeId;
    final date = activity.date.trim().isEmpty
        ? 'No date selected'
        : activity.date;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final photoWidth = (constraints.maxWidth * .31)
                      .clamp(56.0, 112.0)
                      .toDouble();
                  final info = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LayoutBuilder(
                        builder: (context, space) {
                          final identity = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'HOLE ID',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppTheme.muted,
                                  letterSpacing: .5,
                                ),
                              ),
                              Text(
                                holeId,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.ink,
                                ),
                              ),
                            ],
                          );
                          final status = Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: .10),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              activity.status.isEmpty
                                  ? 'Not Complete'
                                  : activity.status,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: statusColor,
                              ),
                            ),
                          );
                          if (space.maxWidth < 155 ||
                              MediaQuery.textScalerOf(context).scale(12) > 16) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                identity,
                                const SizedBox(height: 4),
                                status,
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: identity),
                              const SizedBox(width: 6),
                              status,
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 3),
                      Text(
                        date,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.muted,
                        ),
                      ),
                      const SizedBox(height: 7),
                      const Divider(height: 1),
                      const SizedBox(height: 5),
                      _SensorTable(activity: activity),
                    ],
                  );
                  final photo = ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: hasImage
                        ? Image.file(
                            File(path),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const _Placeholder(),
                          )
                        : const _Placeholder(),
                  );
                  if (constraints.maxWidth < 230 ||
                      MediaQuery.textScalerOf(context).scale(12) > 19) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: 120, child: photo),
                        const SizedBox(height: 8),
                        info,
                      ],
                    );
                  }
                  // The non-positioned information determines the height.
                  // The photo fills that height without intrinsic measurement.
                  return Stack(
                    children: [
                      Padding(
                        padding: EdgeInsets.only(left: photoWidth + 10),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 100),
                          child: info,
                        ),
                      ),
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: photoWidth,
                        child: photo,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 6),
              const Divider(height: 1),
              Wrap(
                alignment: draft && onDelete != null
                    ? WrapAlignment.spaceBetween
                    : WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 4,
                children: [
                  if (draft && onDelete != null)
                    InkWell(
                      onTap: onDelete,
                      borderRadius: BorderRadius.circular(6),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.delete_outline,
                                size: 18,
                                color: Theme.of(context).colorScheme.error,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Delete draft',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(context).colorScheme.error,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(6),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              draft ? 'Continue editing' : 'View details',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.chevron_right,
                            size: 18,
                            color: AppTheme.primary,
                          ),
                        ],
                      ),
                    ),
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

class _SensorTable extends StatelessWidget {
  final DrillingActivity activity;
  const _SensorTable({required this.activity});

  Widget _value(double? value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        value?.toStringAsFixed(2) ?? '—',
        style: const TextStyle(
          fontSize: 12,
          color: AppTheme.ink,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );

  Widget _label(String name, String unit, String fullName) => Semantics(
    label: '$fullName, $unit',
    excludeSemantics: true,
    child: Tooltip(
      message: '$fullName ($unit)',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.ink,
              ),
            ),
            Text(
              unit,
              style: const TextStyle(fontSize: 9, color: AppTheme.muted),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(1.45),
        1: FlexColumnWidth(),
        2: FlexColumnWidth(),
        3: FlexColumnWidth(),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          children: [
            const Text(
              'Sensor',
              style: TextStyle(fontSize: 10, color: AppTheme.muted),
            ),
            for (final axis in ['X', 'Y', 'Z'])
              Center(
                child: Text(
                  axis,
                  style: const TextStyle(fontSize: 10, color: AppTheme.muted),
                ),
              ),
          ],
        ),
        TableRow(
          children: [
            _label('Accel.', 'm/s²', 'Accelerometer'),
            _value(activity.accelX),
            _value(activity.accelY),
            _value(activity.accelZ),
          ],
        ),
        TableRow(
          children: [
            _label('Gyro.', 'rad/s', 'Gyroscope'),
            _value(activity.gyroX),
            _value(activity.gyroY),
            _value(activity.gyroZ),
          ],
        ),
      ],
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();
  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppTheme.tint,
    child: Center(child: Icon(Icons.image_outlined, color: AppTheme.muted)),
  );
}
