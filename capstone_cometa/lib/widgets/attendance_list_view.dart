import 'package:flutter/material.dart';
import '../data/attendance_store.dart';
import '../models/student.dart';

class AttendanceListView extends StatelessWidget {
  final AttendanceStore store;
  final bool readOnly;     // true for students: view only
  final Student? highlight; // the student who checked in, shown with a border

  const AttendanceListView({
    super.key,
    required this.store,
    this.readOnly = false,
    this.highlight,
  });

  void _pickStatus(BuildContext context, Student student) {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Set status for ${student.name}'),
        children: [
          for (final s in attendanceStatuses)
            SimpleDialogOption(
              onPressed: () {
                store.updateStatus(student, s);
                Navigator.pop(ctx);
              },
              child: Text(s[0].toUpperCase() + s.substring(1)),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final count = '${store.records.length} of ${store.roster.length} present';
        final summary = readOnly
            ? count
            : '$count\nTap to toggle. Long-press a present student to set Late.';

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(summary, textAlign: TextAlign.center),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: store.roster.length,
                itemBuilder: (context, i) {
                  final student = store.roster[i];
                  final record = store.recordFor(student);
                  final isLate = record?.status == 'late';
                  final isYou = highlight?.id == student.id;

                  final color = record == null
                      ? Colors.grey
                      : (isLate ? Colors.orange : Colors.green);
                  final statusText = record == null
                      ? 'Absent'
                      : '${isLate ? 'Late' : 'Present'} at '
                          '${TimeOfDay.fromDateTime(record.time).format(context)}';

                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: readOnly ? null : () => store.toggleManual(student),
                    onLongPress: (readOnly || record == null)
                        ? null
                        : () => _pickStatus(context, student),
                    child: Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      shape: isYou
                          ? RoundedRectangleBorder(
                              side: const BorderSide(color: Colors.indigo, width: 2),
                              borderRadius: BorderRadius.circular(12),
                            )
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Icon(
                              record == null ? Icons.cancel : Icons.check_circle,
                              color: color,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isYou ? '${student.name} (you)' : student.name,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(statusText, textAlign: TextAlign.center),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}