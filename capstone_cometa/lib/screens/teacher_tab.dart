import 'package:flutter/material.dart';
import '../data/attendance_store.dart';
import '../theme/app_theme.dart';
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
  String? _openId;
  bool _generating = false;

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  bool get _isToday {
    final now = DateTime.now();
    return _selected.year == now.year &&
        _selected.month == now.month &&
        _selected.day == now.day;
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
    if (_generating) return;
    setState(() => _generating = true);

    final id = dateId(_selected);
    try {
      await _store.openSession(id);
      if (mounted) setState(() => _openId = id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                "Couldn't open the session. Check your internet connection and try again."),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: _store,
        builder: (context, _) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: AppTheme.card(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isToday ? 'Today' : 'Selected day',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                dateId(_selected),
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: 'Pick a date',
                          icon: const Icon(Icons.calendar_month),
                          onPressed: _pickDate,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      icon: _generating
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.qr_code_2),
                      label: const Text('Generate QR code'),
                      onPressed: _generating ? null : _generate,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Students can check in only on the day shown above.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_openId != null) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SessionQrCard(sessionId: _openId!),
              ),
              const SizedBox(height: 8),
            ],
            Expanded(
              child: _openId == null
                  ? const EmptyState(
                      icon: Icons.qr_code_2,
                      message:
                          'Generate a QR code to start taking attendance.',
                    )
                  : AttendanceListView(store: _store),
            ),
          ],
        ),
      ),
    );
  }
}