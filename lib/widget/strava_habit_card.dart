import 'package:flutter/material.dart';

class StravaHabitCard extends StatelessWidget {
  final String title;
  final String category;
  final int targetMinutes;
  final int streakDays;
  final bool isCompletedToday;
  final String? lastNote;
  final VoidCallback onCheckIn;
  final VoidCallback? onEdit;

  const StravaHabitCard({
    super.key,
    required this.title,
    required this.category,
    required this.targetMinutes,
    required this.streakDays,
    required this.isCompletedToday,
    this.lastNote,
    required this.onCheckIn,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    const stravaOrange = Color(0xFFFC4C02);
    final theme = Theme.of(context);

    return Card(
      elevation: 1.5,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: stravaOrange.withValues(alpha: 0.14),
                  child: Icon(
                    isCompletedToday ? Icons.bolt : Icons.directions_run,
                    color: stravaOrange,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        category,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onEdit != null)
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: onEdit,
                    tooltip: 'Edit Kebiasaan',
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _MetricChip(
                  label: 'Target',
                  value: '$targetMinutes mnt',
                ),
                const SizedBox(width: 16),
                _MetricChip(
                  label: 'Streak',
                  value: '$streakDays hr',
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: onCheckIn,
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        isCompletedToday ? Colors.green : stravaOrange,
                    foregroundColor: Colors.white,
                  ),
                  icon: Icon(
                    isCompletedToday ? Icons.check_circle : Icons.add_task,
                    size: 18,
                  ),
                  label: Text(isCompletedToday ? 'Selesai' : 'Check-in'),
                ),
              ],
            ),
            if (lastNote != null && lastNote!.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.5,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '"$lastNote"',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;
  final String value;

  const _MetricChip({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}