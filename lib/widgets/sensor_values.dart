import 'package:flutter/material.dart';

import '../app_theme.dart';

class SensorValues extends StatelessWidget {
  final double? x, y, z;
  final String unit;
  final int precision;
  const SensorValues({
    super.key,
    this.x,
    this.y,
    this.z,
    required this.unit,
    this.precision = 4,
  });
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (axis, value) in [('X', x), ('Y', y), ('Z', z)]) ...[
        if (axis != 'X') const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Text(
                  axis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value?.toStringAsFixed(precision) ?? '—',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                  ),
                ),
                Text(
                  unit,
                  style: const TextStyle(fontSize: 10, color: AppTheme.muted),
                ),
              ],
            ),
          ),
        ),
      ],
    ],
  );
}
