import 'package:flutter/material.dart';
import '../data/attendance_store.dart';
import '../models/student.dart';

class AttendanceListScreen extends StatelessWidget {
  // readOnly: true for students (view only); false for the teacher (can edit)
  // viewer: the student who just checked in, shown at the top
  final bool readOnly;
  final Student? viewer;

  const AttendanceListScreen({super.key, this.readOnly = false, this.viewer});

  void _pickStatus(BuildContext context, AttendanceStore store, Student student) {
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
    final store = AttendanceStore.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Checker'),
        centerTitle: true,
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (store.sessionId == null) {
            return const Center(
              child: Text('No session yet. Start one on the home screen.'),
            );
          }

          final summary = StringBuffer()
            ..write('${store.records.length} of ${store.roster.length} present');
          if (viewer != null) {
            summary.write('\nYou are checked in as ${viewer!.name}');
          } else if (!readOnly) {
            summary.write('\nTap to toggle. Long-press a present student to set Late.');
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(summary.toString(), textAlign: TextAlign.center),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: store.roster.length,
                  itemBuilder: (context, i) {
                    final student = store.roster[i];
                    final record = store.recordFor(student);
                    final isLate = record?.status == 'late';
                    final isYou = viewer?.id == student.id;

                    final color = record == null
                        ? Colors.grey
                        : isLate
                            ? Colors.orange
                            : Colors.green;

                    final statusText = record == null
                        ? 'Absent'
                        : '${isLate ? 'Late' : 'Present'} at '
                            '${TimeOfDay.fromDateTime(record.time).format(context)}';

                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: readOnly ? null : () => store.toggleManual(student),
                      onLongPress: (readOnly || record == null)
                          ? null
                          : () => _pickStatus(context, store, student),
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
      ),
    );
  }
}