import 'package:flutter/material.dart';

/// Pilihan rentang data untuk laporan PDF.
enum PdfReportRange { all, custom }

/// Dialog pilihan rentang laporan: semua data atau rentang kustom.
Future<PdfReportRange?> showPdfRangeDialog(BuildContext context) {
  return showDialog<PdfReportRange>(
    context: context,
    builder: (_) => const PdfRangeDialog(),
  );
}

class PdfRangeDialog extends StatelessWidget {
  const PdfRangeDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Rentang Laporan',
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
      ),
      content: const Text('Pilih data yang ingin dimasukkan ke laporan PDF:'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, PdfReportRange.all),
          child: const Text('Semua Data'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, PdfReportRange.custom),
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).primaryColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
          child: const Text(
            'Pilih Rentang',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
