import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import 'widgets.dart';

class OdometerHistoryScreen extends StatelessWidget {
  final Vehicle vehicle;
  final DateFormat _dateFormat = DateFormat('d/M/yy');
  final DateFormat _timeFormat = DateFormat('HH:mm');

  OdometerHistoryScreen({super.key, required this.vehicle});

  String _getLogTypeLabel(String type, String? detail) {
    switch (type) {
      case 'initialization':
        return 'Initialization';
      case 'auto_add':
        return 'Auto Mileage Addition';
      case 'cancel_auto_add':
        return 'Auto Mileage Cancelled';
      case 'maintenance_completed':
        return detail != null ? '$detail Completed' : 'Maintenance Completed';
      case 'user_adjustment':
      default:
        return 'Manual Adjustment';
    }
  }

  IconData _getLogTypeIcon(String type) {
    switch (type) {
      case 'initialization':
        return Icons.star_border_outlined;
      case 'auto_add':
        return Icons.autorenew_outlined;
      case 'cancel_auto_add':
        return Icons.undo_outlined;
      case 'maintenance_completed':
        return Icons.build_circle_outlined;
      case 'user_adjustment':
      default:
        return Icons.edit_note_outlined;
    }
  }

  Color _getLogTypeColor(BuildContext context, String type) {
    switch (type) {
      case 'initialization':
        return Colors.blue;
      case 'auto_add':
        return Colors.green;
      case 'cancel_auto_add':
        return Theme.of(context).colorScheme.error;
      case 'maintenance_completed':
        return Colors.orange;
      case 'user_adjustment':
      default:
        return Theme.of(context).colorScheme.primary;
    }
  }

  void _showLogDetail(
    BuildContext context,
    OdometerLog log,
    double? previousMileage,
  ) {
    final double prev = previousMileage ?? 0.0;
    final double current = log.mileage;
    final double diff = log.changeAmount;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: Row(
            children: [
              Icon(
                _getLogTypeIcon(log.type),
                color: _getLogTypeColor(context, log.type),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _getLogTypeLabel(log.type, log.detail),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Log Details',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              if (log.type != 'initialization' &&
                  log.type != 'maintenance_completed') ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Previous Odometer:'),
                    Text('${prev.toStringAsFixed(0)} km/mi'),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Odometer Change:'),
                    Text(
                      '${diff >= 0 ? "+" : ""}${diff.toStringAsFixed(0)} km/mi',
                      style: TextStyle(
                        color: diff >= 0
                            ? Colors.green
                            : Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Divider(),
                const SizedBox(height: 8),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Odometer Reading:'),
                  Text(
                    '${current.toStringAsFixed(0)} km/mi',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Date:'),
                  Text(_dateFormat.format(log.date)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Time:'),
                  Text(_timeFormat.format(log.date)),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final reversedLogs = vehicle.odometerLogs.reversed.toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${vehicle.name} - History',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: reversedLogs.isEmpty
          ? const EmptyState(
              title: 'No history logged',
              message: 'Odometer changes will appear here.',
              icon: Icons.history_toggle_off,
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: reversedLogs.length,
              itemBuilder: (context, index) {
                final log = reversedLogs[index];

                final origIndex = vehicle.odometerLogs.length - 1 - index;
                final double? prevMileage = origIndex > 0
                    ? vehicle.odometerLogs[origIndex - 1].mileage
                    : null;

                final String typeLabel = _getLogTypeLabel(log.type, log.detail);
                final IconData icon = _getLogTypeIcon(log.type);
                final Color color = _getLogTypeColor(context, log.type);

                String changeText = '';
                Color? changeColor;
                if (log.type == 'initialization') {
                  changeText = log.mileage.toStringAsFixed(0);
                  changeColor = Colors.blue;
                } else if (log.type == 'maintenance_completed') {
                  changeText = 'Done';
                  changeColor = Colors.orange;
                } else {
                  final diff = log.changeAmount;
                  changeText =
                      '${diff >= 0 ? "+" : ""}${diff.toStringAsFixed(0)}';
                  changeColor = diff >= 0
                      ? Colors.green
                      : Theme.of(context).colorScheme.error;
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: CleanCard(
                    onTap: () => _showLogDetail(context, log, prevMileage),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Icon(icon, color: color),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                typeLabel,
                                style: Theme.of(
                                  context,
                                ).textTheme.titleMedium?.copyWith(fontSize: 15),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_dateFormat.format(log.date)} at ${_timeFormat.format(log.date)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              changeText,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: changeColor,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${log.mileage.toStringAsFixed(0)} km/mi',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
