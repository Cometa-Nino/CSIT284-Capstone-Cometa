import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../data/attendance_store.dart';
import '../models/student.dart';

class ScanScreen extends StatefulWidget {
  final AttendanceStore store;
  final Student student;

  const ScanScreen({super.key, required this.store, required this.student});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_busy || capture.barcodes.isEmpty) return;
    final value = capture.barcodes.first.rawValue;
    if (value == null) return;

    _busy = true;
    final result = await widget.store.markPresent(value, widget.student);
    if (!mounted) return;

    // Success: close the scanner and return the result to the Student tab
    if (result == MarkResult.success || result == MarkResult.alreadyMarked) {
      Navigator.pop(context, result);
      return;
    }

    final message = switch (result) {
      MarkResult.invalidCode => 'Invalid QR code',
      MarkResult.expired => 'This QR code is for a different day',
      MarkResult.noSession => "Today's session hasn't started yet",
      _ => 'Something went wrong. Try again.',
    };
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));

    // Wait before accepting another scan so one code isn't read repeatedly
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Scan teacher's QR")),
      body: MobileScanner(
        controller: _controller,
        onDetect: _onDetect,
      ),
    );
  }
}