import 'package:flutter/material.dart';

class SensorReadingBox extends StatelessWidget {
  final String title;
  final String buttonLabel;
  final IconData icon;
  final double? x;
  final double? y;
  final double? z;
  final bool isLoading;
  final VoidCallback onCapture;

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
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: isLoading ? null : onCapture,
                icon: isLoading
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sensors, size: 18),
                label: Text(buttonLabel),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _AxisTile(axis: 'X', value: x)),
              const SizedBox(width: 8),
              Expanded(child: _AxisTile(axis: 'Y', value: y)),
              const SizedBox(width: 8),
              Expanded(child: _AxisTile(axis: 'Z', value: z)),
            ],
          ),
        ],
      ),
    );
  }
}

class _AxisTile extends StatelessWidget {
  final String axis;
  final double? value;

  const _AxisTile({
    required this.axis,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Text(
            axis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value != null ? value!.toStringAsFixed(4) : '-',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}