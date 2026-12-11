import 'dart:io';

import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/drilling_activity.dart';

String _syncStateLabel(String state) {
  switch (state) {
    case 'pending_sync':
      return 'Pending sync';
    case 'synced':
      return 'Synced';
    case 'failed':
      return 'Sync failed';
    default:
      return state;
  }
}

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
    final colorScheme = Theme.of(context).colorScheme;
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
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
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
                              Text(
                                'HOLE ID',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: colorScheme.onSurfaceVariant,
                                  letterSpacing: .5,
                                ),
                              ),
                              Text(
                                holeId,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: colorScheme.onSurface,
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
                      const SizedBox(height: 2),
                      Text(
                        date,
                        style: TextStyle(
                          fontSize: 11,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (!draft && activity.syncState != 'not_applicable')
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              _syncStateLabel(activity.syncState),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: activity.syncState == 'failed'
                                    ? colorScheme.error
                                    : activity.syncState == 'synced'
                                    ? AppTheme.success
                                    : colorScheme.primary,
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 5),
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
              const SizedBox(height: 4),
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
                                color: colorScheme.error,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Delete draft',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colorScheme.error,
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
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.chevron_right,
                            size: 18,
                            color: colorScheme.primary,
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

  Widget _value(BuildContext context, double? value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        value?.toStringAsFixed(2) ?? '—',
        style: TextStyle(
          fontSize: 12,
          color: Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );

  Widget _label(
    BuildContext context,
    String name,
    String unit,
    String fullName,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return Semantics(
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
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              Text(
                unit,
                style: TextStyle(
                  fontSize: 9,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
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
            Text(
              'Sensor',
              style: TextStyle(
                fontSize: 10,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            for (final axis in ['X', 'Y', 'Z'])
              Center(
                child: Text(
                  axis,
                  style: TextStyle(
                    fontSize: 10,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
        TableRow(
          children: [
            _label(context, 'Accel.', 'm/s²', 'Accelerometer'),
            _value(context, activity.accelX),
            _value(context, activity.accelY),
            _value(context, activity.accelZ),
          ],
        ),
        TableRow(
          children: [
            _label(context, 'Gyro.', 'rad/s', 'Gyroscope'),
            _value(context, activity.gyroX),
            _value(context, activity.gyroY),
            _value(context, activity.gyroZ),
          ],
        ),
      ],
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.secondaryContainer,
    child: Center(
      child: Icon(
        Icons.image_outlined,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}
