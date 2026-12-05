import 'dart:io';

import 'package:flutter/material.dart';
import 'package:money_tracker/features/transaction/screens/add_expense_screen.dart';
import 'package:money_tracker/models/receipt_ocr_result.dart';
import 'package:money_tracker/services/ocr_service.dart';
import 'package:money_tracker/services/receipt_ocr_service.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/app_logger.dart';
import 'package:provider/provider.dart';

import '../widgets/scan_initial_view.dart';
import '../widgets/scan_processing_view.dart';
import '../widgets/scan_result_view.dart';

class ScanReceiptScreen extends StatefulWidget {
  /// Langsung buka kamera setelah layar tampil.
  final bool autoStartScan;

  const ScanReceiptScreen({super.key, this.autoStartScan = false});

  @override
  State<ScanReceiptScreen> createState() => _ScanReceiptScreenState();
}

class _ScanReceiptScreenState extends State<ScanReceiptScreen> {
  File? _image;
  bool _isProcessing = false;
  ReceiptOcrResult? _result;
  double? _detectedTotal;
  String? _errorMessage;

  ReceiptOcrService? _ocrService;

  @override
  void initState() {
    super.initState();
    AppLogger.debug(
      'OCR',
      'ScanReceiptScreen init autoStart=${widget.autoStartScan}',
    );
    // Kamera dibuka dari route yang sudah aktif. Ini menghindari push route
    // baru tepat setelah activity kamera kembali (layar hitam di sebagian
    // perangkat).
    if (widget.autoStartScan) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startScanSequence();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ocrService = context.read<ReceiptOcrService>();
    AppLogger.debug('OCR', 'ScanReceiptScreen provider=${_ocrService != null}');
  }

  @override
  void dispose() {
    _ocrService?.cancel();
    // Recognizer MLKit dipakai bersama; tutup agar resource platform bersih.
    OcrService.dispose();
    super.dispose();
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

  /// Proses hybrid: gateway dulu, fallback MLKit lokal bila perlu.
  Future<void> _processImage(String imagePath) async {
    AppLogger.debug('OCR', '_processImage start');
    final service = _ocrService;
    if (service == null) {
      AppLogger.error('OCR', 'ReceiptOcrService tidak tersedia');
      _showScanError('Layanan scan belum siap. Coba lagi.');
      return;
    }

    try {
      final file = File(imagePath);
      try {
        final length = await file.length();
        final extension =
            imagePath.contains('.')
                ? imagePath.split('.').last.toLowerCase()
                : 'none';
        AppLogger.debug('OCR', 'Scan image bytes=$length ext=$extension');
        if (length == 0) {
          if (mounted) {
            setState(() {
              _isProcessing = false;
              _errorMessage =
                  'Gambar hasil scan kosong. Coba ambil foto ulang.';
            });
          }
          return;
        }
      } catch (error) {
        AppLogger.warn('OCR', 'Gagal membaca metadata gambar', error);
      }

      setState(() {
        _image = file;
        _isProcessing = true;
        _errorMessage = null;
        _detectedTotal = null;
        _result = null;
      });

      final result = await service.extractReceipt(imagePath);
      if (!mounted) return;

      setState(() {
        _result = result;
        _detectedTotal = result.total;
        _isProcessing = false;
        if (result.total == null) {
          final raw = result.rawOcrText?.trim() ?? '';
          _errorMessage =
              raw.isEmpty
                  ? 'Tidak ada teks terbaca. Coba scan ulang dengan pencahayaan lebih baik.'
                  : 'Teks terbaca tapi total belum terdeteksi. Periksa detail lalu isi manual.';
        }
      });
    } on ReceiptOcrCancelled {
      // Layar sudah dibuang atau user menekan batal; tidak perlu fallback.
      return;
    } catch (error, stackTrace) {
      AppLogger.error('OCR', 'Scan Sequence gagal', error, stackTrace);
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _errorMessage = OcrService.mapError(error);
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
              preSelectedCategory: _result?.category,
              initialTransactionType: 'expense',
              preFilledAmount: amount,
              preFilledNote: _result?.merchant,
              preFilledDate: _result?.date,
            ),
      ),
    );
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
                        result: _result,
                        errorMessage: _errorMessage,
                        detectedTotal: _detectedTotal,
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
