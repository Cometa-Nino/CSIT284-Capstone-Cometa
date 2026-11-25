import 'package:flutter/material.dart';
import '../data/attendance_store.dart';
import '../widgets/attendance_list_view.dart';
import '../widgets/session_qr_card.dart';

class TeacherTab extends StatefulWidget {
  const TeacherTab({super.key});

  @override
  State<TeacherTab> createState() => _TeacherTabState();
}

class _TeacherTabState extends State<TeacherTab> {
  final AttendanceStore _store = AttendanceStore();
  DateTime _selected = DateTime.now();
  String? _openId; // the session currently showing its QR and list

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selected,
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selected = picked);
  }

  Future<void> _generate() async {
    final id = dateId(_selected);
    try {
      await _store.openSession(id);
      if (mounted) setState(() => _openId = id);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open session: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: _store,
        builder: (context, _) => Column(
          children: [
            const SizedBox(height: 12),
            Text('Teacher', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today),
              label: Text(dateId(_selected)),
              onPressed: _pickDate,
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _generate,
              child: const Text('Generate QR for this day'),
            ),
            const SizedBox(height: 4),
            const Text(
              'Students can only check in on the day the QR is for.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 8),
            if (_openId != null) SessionQrCard(sessionId: _openId!),
            Expanded(
              child: _openId == null
                  ? const Center(
                      child: Text('Pick a day and generate its QR code.'),
                    )
                  : AttendanceListView(store: _store),
            ),
          ],
        ),
      ),
    );
  }
}