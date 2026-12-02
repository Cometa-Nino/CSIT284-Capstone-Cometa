import 'package:flutter/material.dart';
import '../data/attendance_store.dart';
import '../models/student.dart';
import '../theme/app_theme.dart';
import '../widgets/attendance_list_view.dart';
import 'scan_screen.dart';

class StudentTab extends StatefulWidget {
  // Kept so home_screen.dart works without changes. Not used anymore.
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
      bottom: false,
      child: _checkedIn ? _buildCheckedIn() : _buildPicker(),
    );
  }

  Widget _buildPicker() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: AppTheme.card(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Who are you?',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<Student>(
                  decoration:
                      const InputDecoration(hintText: 'Select your name'),
                  value: _student,
                  isExpanded: true,
                  items: _store.roster
                      .map((s) =>
                          DropdownMenuItem(value: s, child: Text(s.name)))
                      .toList(),
                  onChanged: (s) => setState(() => _student = s),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: EmptyState(
            icon: _student == null ? Icons.badge_outlined : Icons.qr_code_scanner,
            message: _student == null
                ? 'Select your name to continue.'
                : "Hi ${_student!.name}. Tap Scan QR and point your camera at your teacher's screen.",
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: const Icon(Icons.qr_code_scanner),
              label: Text(
                _student == null ? 'Scan QR' : 'Scan QR as ${_student!.name}',
                style: TextStyle(color: scheme.onPrimary),
              ),
              onPressed: _student == null ? null : _openScanner,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCheckedIn() {
    final theme = Theme.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: AppTheme.card(context, highlighted: true),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 26,
                  backgroundColor: Color(0xFFE8F5E9),
                  child: Icon(
                    Icons.check_rounded,
                    color: AppTheme.presentColor,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  "You're checked in",
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(_student!.name, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ),
        Expanded(
          child: AttendanceListView(
            store: _store,
            readOnly: true,
            highlight: _student,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _nextStudent,
              child: const Text('Next student'),
            ),
          ),
        ),
      ],
    );
  }
}