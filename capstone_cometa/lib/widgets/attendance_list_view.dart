import 'package:flutter/material.dart';
import '../data/attendance_store.dart';
import '../models/student.dart';
import '../theme/app_theme.dart';

class AttendanceListView extends StatelessWidget {
  final AttendanceStore store;
  final bool readOnly;
  final Student? highlight;

  const AttendanceListView({
    super.key,
    required this.store,
    this.readOnly = false,
    this.highlight,
  });

  void _pickStatus(BuildContext context, Student student) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  student.name,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Set attendance status',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                for (final s in attendanceStatuses)
                  ListTile(
                    leading: CircleAvatar(
                      radius: 6,
                      backgroundColor: AppTheme.statusColor(s),
                    ),
                    title: Text(AppTheme.statusLabel(s)),
                    onTap: () {
                      store.updateStatus(student, s);
                      Navigator.pop(ctx);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final total = store.roster.length;
        final present =
            store.records.where((r) => r.status == 'present').length;
        final late = store.records.where((r) => r.status == 'late').length;
        final absent = total - present - late;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  _StatTile(
                    label: 'Present',
                    value: present,
                    color: AppTheme.presentColor,
                  ),
                  const SizedBox(width: 8),
                  _StatTile(
                    label: 'Late',
                    value: late,
                    color: AppTheme.lateColor,
                  ),
                  const SizedBox(width: 8),
                  _StatTile(
                    label: 'Absent',
                    value: absent,
                    color: AppTheme.absentColor,
                  ),
                ],
              ),
            ),
            if (!readOnly)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Tap to toggle · Long-press to set Late',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                itemCount: store.roster.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) =>
                    _row(context, store.roster[i]),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _row(BuildContext context, Student student) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final record = store.recordFor(student);
    final isYou = highlight?.id == student.id;
    final color = AppTheme.statusColor(record?.status);

    final statusText = record == null
        ? 'Not checked in'
        : '${AppTheme.statusLabel(record.status)} · '
            '${TimeOfDay.fromDateTime(record.time).format(context)}';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: readOnly ? null : () => store.toggleManual(student),
        onLongPress: (readOnly || record == null)
            ? null
            : () => _pickStatus(context, student),
        child: Ink(
          decoration: AppTheme.card(context, highlighted: isYou),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: color.withOpacity(0.12),
                child: Text(
                  _initials(student.name),
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isYou ? '${student.name} (you)' : student.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusChip(
                label: record == null
                    ? 'Absent'
                    : AppTheme.statusLabel(record.status),
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: AppTheme.card(context),
        child: Column(
          children: [
            Text(
              '$value',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(label, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const EmptyState({super.key, required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: scheme.outline),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}