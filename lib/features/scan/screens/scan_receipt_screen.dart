import 'dart:io';
import 'package:flutter/material.dart';
import 'package:money_tracker/features/transaction/screens/add_expense_screen.dart';
import 'package:money_tracker/services/ocr_service.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/receipt_parser.dart';
import '../widgets/scan_initial_view.dart';
import '../widgets/scan_processing_view.dart';
import '../widgets/scan_result_view.dart';

class ScanReceiptScreen extends StatefulWidget {
  /// Path gambar hasil scan langsung (alur cepat dari modal).
  /// Jika null, tampilkan halaman awal dengan tombol scan manual.
  final String? initialImagePath;

  const ScanReceiptScreen({super.key, this.initialImagePath});

  @override
  State<ScanReceiptScreen> createState() => _ScanReceiptScreenState();
}

class _ScanReceiptScreenState extends State<ScanReceiptScreen> {
  File? _image;
  bool _isProcessing = false;
  String _rawOcrText = "";
  double? _detectedTotal;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Alur cepat: gambar sudah ada ? set state proses sejak frame pertama
    // (tanpa kedip tampilan awal), lalu jalankan AI setelah layout siap.
    if (widget.initialImagePath != null) {
      _image = File(widget.initialImagePath!);
      _isProcessing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _processImage(widget.initialImagePath!);
      });
    }
  }

  /// Alur manual (fallback): buka kamera dulu, lalu proses hasilnya.
  Future<void> _startScanSequence() async {
    final result = await OcrService.scanDocument();
    if (!mounted) return;

    if (result.status == ScanReceiptStatus.success &&
        result.imagePath != null) {
      await _processImage(result.imagePath!);
      return;
    }
    if (result.status == ScanReceiptStatus.cancelled) return;

    _showScanError(
      result.message ??
          'Gagal memindai struk. Coba lagi dengan pencahayaan yang cukup.',
    );
  }

  void _showScanError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: const TextStyle(color: AppTheme.white)),
          backgroundColor: AppTheme.deepInk,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  /// Proses AI: ekstraksi teks + parsing total dari path gambar.
  Future<void> _processImage(String imagePath) async {
    try {
      setState(() {
        _image = File(imagePath);
        _isProcessing = true;
        _errorMessage = null;
        _detectedTotal = null;
        _rawOcrText = "";
      });

      // Ekstraksi Teks (multi-pass otomatis)
      final rawText = await OcrService.extractText(imagePath);

      // Parsing total
      final total = ReceiptParser.parseFromRawText(rawText);

      if (!mounted) return;
      setState(() {
        _rawOcrText = rawText;
        _detectedTotal = total;
        _isProcessing = false;
        if (rawText.isEmpty) {
          _errorMessage =
              "Tidak ada teks terbaca. Coba scan ulang dengan pencahayaan lebih baik.";
        } else if (total == null) {
          _errorMessage =
              "Teks terbaca tapi tidak dapat mendeteksi total. Lihat teks OCR di bawah dan edit manual.";
        }
      });
    } catch (e) {
      debugPrint("Scan Sequence Error type: ${e.runtimeType}");
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _errorMessage = OcrService.mapError(e);
        });
      }
    }
  }

  void _proceedWithAmount(double? amount) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder:
            (context) => AddExpenseScreen(
              preSelectedCategory: null,
              initialTransactionType: 'expense',
              preFilledAmount: amount,
              preFilledNote: _firstOcrLine(),
            ),
      ),
    );
  }

  /// Baris teks bermakna pertama dari OCR (biasanya nama merchant)
  /// untuk mengisi catatan transaksi otomatis.
  String? _firstOcrLine() {
    for (final line in _rawOcrText.split('\n')) {
      final text = line.trim();
      if (text.length >= 3) {
        return text.length > 40 ? text.substring(0, 40) : text;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBg,
      body: PastelMeshBackground(
        child: Column(
          children: [
            AppBar(
              title: const Text(
                'Scan Struk Belanja',
                style: TextStyle(
                  color: AppTheme.deepInk,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              backgroundColor: Colors.transparent,
              elevation: 0,
              iconTheme: const IconThemeData(color: AppTheme.deepInk),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    if (_isProcessing) ...[
                      const ScanProcessingView(),
                    ] else if (_image == null) ...[
                      ScanInitialView(onStartScan: _startScanSequence),
                    ] else ...[
                      ScanResultView(
                        image: _image,
                        errorMessage: _errorMessage,
                        detectedTotal: _detectedTotal,
                        merchant: _firstOcrLine(),
                        rawOcrText: _rawOcrText,
                        onAmountEdited:
                            (value) => setState(() => _detectedTotal = value),
                        onProceed: _proceedWithAmount,
                        onRescan: _startScanSequence,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
