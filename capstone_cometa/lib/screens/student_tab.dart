import 'package:flutter/material.dart';
import '../data/attendance_store.dart';
import '../models/student.dart';
import '../widgets/attendance_list_view.dart';
import 'scan_screen.dart';

class StudentTab extends StatefulWidget {
  // Kept so home_screen.dart works without changes. The camera now only opens
  // on the scan screen, so this value is no longer used.
  final bool isActive;

  const StudentTab({super.key, required this.isActive});

  @override
  State<StudentTab> createState() => _StudentTabState();
}

class _StudentTabState extends State<StudentTab> {
  final AttendanceStore _store = AttendanceStore();
  Student? _student;
  bool _checkedIn = false;

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  Future<void> _openScanner() async {
    final student = _student;
    if (student == null) return;

    final result = await Navigator.push<MarkResult>(
      context,
      MaterialPageRoute(
        builder: (_) => ScanScreen(store: _store, student: student),
      ),
    );
    if (!mounted) return;

    if (result == MarkResult.success || result == MarkResult.alreadyMarked) {
      setState(() => _checkedIn = true);
    }
  }

  void _nextStudent() {
    setState(() {
      _checkedIn = false;
      _student = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: _checkedIn ? _buildCheckedIn() : _buildPicker(),
    );
  }

  Widget _buildPicker() {
    return Column(
      children: [
        const SizedBox(height: 12),
        Text('Student', style: Theme.of(context).textTheme.titleLarge),
        Padding(
          padding: const EdgeInsets.all(16),
          child: DropdownButton<Student>(
            hint: const Text('Select your name'),
            value: _student,
            isExpanded: true,
            items: _store.roster
                .map((s) => DropdownMenuItem(value: s, child: Text(s.name)))
                .toList(),
            onChanged: (s) => setState(() => _student = s),
          ),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                _student == null
                    ? 'Select your name first.'
                    : "Tap Scan QR, then point your camera at your teacher's screen.",
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Scan QR'),
                  onPressed: _student == null ? null : _openScanner,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCheckedIn() {
    return Column(
      children: [
        const SizedBox(height: 12),
        Text(
          'Checked in: ${_student!.name}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        const Text("Today's attendance is below."),
        Expanded(
          child: AttendanceListView(
            store: _store,
            readOnly: true,
            highlight: _student,
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _nextStudent,
              child: const Text('Next student'),
            ),
          ),
        ),
      ],
    );
  }
}