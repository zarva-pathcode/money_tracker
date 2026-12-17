import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:money_tracker/features/scan/screens/custom_camera_screen.dart';
import 'package:money_tracker/features/transaction/screens/add_expense_screen.dart';
import 'package:money_tracker/models/receipt_ocr_result.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/services/ocr_service.dart';
import 'package:money_tracker/services/receipt_image_processor.dart';
import 'package:money_tracker/services/receipt_ocr_service.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/app_logger.dart';
import 'package:provider/provider.dart';

import '../widgets/scan_initial_view.dart';
import '../widgets/scan_processing_view.dart';
import '../widgets/scan_result_view.dart';

class ScanReceiptScreen extends StatefulWidget {
  /// Langsung buka kamera custom jika tidak ada gambar awal.
  final bool autoStartScan;

  /// Path gambar hasil Preview & Crop untuk langsung diproses paralel.
  final String? initialImagePath;

  /// Menandai apakah [initialImagePath] adalah file sementara yang aman dihapus.
  final bool isTemporaryImage;

  /// Seam opsional untuk Quick-Pass MLKit pada unit/widget test.
  final Future<ReceiptOcrPreview?> Function(String imagePath)? previewExtractor;

  /// Seam opsional untuk navigasi "Scan Ulang" pada test.
  final WidgetBuilder? cameraScreenBuilder;

  /// Seam opsional untuk navigasi "Gunakan & Lanjut" / "Isi Manual" pada test.
  final Widget Function(double? amount, ReceiptOcrResult? result)?
  addExpenseScreenBuilder;

  const ScanReceiptScreen({
    super.key,
    this.autoStartScan = false,
    this.initialImagePath,
    this.isTemporaryImage = false,
    this.previewExtractor,
    this.cameraScreenBuilder,
    this.addExpenseScreenBuilder,
  });

  @override
  State<ScanReceiptScreen> createState() => _ScanReceiptScreenState();
}

class _ScanReceiptScreenState extends State<ScanReceiptScreen> {
  File? _image;
  bool _isProcessing = false;
  ReceiptOcrResult? _result;
  double? _detectedTotal;
  String? _errorMessage;

  ReceiptOcrPreview? _preview;
  OcrProcessingUpdate? _progress;
  int? _compressedBytes;
  final ValueNotifier<Duration> _elapsedNotifier = ValueNotifier<Duration>(
    Duration.zero,
  );
  Timer? _elapsedTimer;
  int _activeRequestId = 0;
  bool _cleanedUpTemp = false;

  ReceiptOcrService? _ocrService;

  @override
  void initState() {
    super.initState();
    AppLogger.debug(
      'OCR',
      'ScanReceiptScreen init autoStart=${widget.autoStartScan} '
          'hasInitial=${widget.initialImagePath != null}',
    );
    if (widget.initialImagePath != null) {
      _image = File(widget.initialImagePath!);
      _isProcessing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _processImage(widget.initialImagePath!);
      });
    } else if (widget.autoStartScan) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startScanSequence();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ocrService = context.read<ReceiptOcrService>();
  }

  @override
  void dispose() {
    _activeRequestId++;
    _stopElapsedTimer();
    _elapsedNotifier.dispose();
    _ocrService?.cancel();
    OcrService.dispose();
    _cleanupTempOnce();
    super.dispose();
  }

  void _cleanupTempOnce() {
    if (_cleanedUpTemp) return;
    _cleanedUpTemp = true;
    unawaited(
      ReceiptImageProcessor.safeDeleteIfTemporary(
        widget.initialImagePath,
        isTemporary: widget.isTemporaryImage,
      ),
    );
  }

  void _startElapsedTimer() {
    _stopElapsedTimer();
    final stopwatch = Stopwatch()..start();
    _elapsedNotifier.value = Duration.zero;
    _elapsedTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted) {
        _stopElapsedTimer();
        return;
      }
      _elapsedNotifier.value = stopwatch.elapsed;
    });
  }

  void _stopElapsedTimer() {
    _elapsedTimer?.cancel();
    _elapsedTimer = null;
  }

  Future<void> _startScanSequence() async {
    _activeRequestId++;
    _stopElapsedTimer();
    _ocrService?.cancel();
    _cleanupTempOnce();
    if (!mounted) return;
    await Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder:
            widget.cameraScreenBuilder ?? (_) => const CustomCameraScreen(),
      ),
    );
  }

  void _cancelActiveScan() {
    _activeRequestId++;
    _stopElapsedTimer();
    _ocrService?.cancel();
    _cleanupTempOnce();
    if (mounted) {
      Navigator.maybePop(context);
    }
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

  /// Proses paralel: Quick-Pass MLKit (`boundingBox` + pass-0) & `HybridOcrService`.
  Future<void> _processImage(String imagePath) async {
    final service = _ocrService;
    if (service == null) {
      AppLogger.error('OCR', 'ReceiptOcrService tidak tersedia');
      _showScanError('Layanan scan belum siap. Coba lagi.');
      return;
    }

    final requestId = ++_activeRequestId;
    final file = File(imagePath);

    try {
      if (file.existsSync() && file.lengthSync() == 0) {
        if (!mounted || requestId != _activeRequestId) return;
        setState(() {
          _image = file;
          _isProcessing = false;
          _errorMessage = 'Gambar hasil scan kosong. Coba ambil foto ulang.';
        });
        return;
      }
    } catch (error) {
      AppLogger.warn('OCR', 'Gagal membaca metadata gambar', error);
    }

    if (!mounted || requestId != _activeRequestId) return;
    setState(() {
      _image = file;
      _isProcessing = true;
      _errorMessage = null;
      _detectedTotal = null;
      _result = null;
      _preview = null;
      _compressedBytes = null;
      _progress = const OcrProcessingUpdate(
        stage: OcrProcessingStage.optimizing,
      );
    });
    _startElapsedTimer();

    // Jalur A: Quick-Pass MLKit paralel untuk boundingBox & reuse pass-0.
    final previewFuture = (widget.previewExtractor ??
        OcrService.extractPreviewWithBoxes)(imagePath);
    final precomputedTextFuture = previewFuture
        .then((p) {
          if (mounted && requestId == _activeRequestId && p != null) {
            setState(() {
              _preview = p;
              _progress = OcrProcessingUpdate(
                stage: OcrProcessingStage.detectingText,
                compressedBytes: _compressedBytes,
                detectedBlockCount: p.boxes.length,
                isOfflineMode: _progress?.isOfflineMode ?? false,
              );
            });
          }
          return p?.rawText;
        })
        .catchError((_) => null);

    try {
      final result = await service.extractReceipt(
        imagePath,
        onProgress: (update) {
          if (!mounted || requestId != _activeRequestId) return;
          setState(() {
            if (update.compressedBytes != null) {
              _compressedBytes = update.compressedBytes;
            }
            _progress = update;
          });
        },
        precomputedLocalText: precomputedTextFuture,
      );

      if (!mounted || requestId != _activeRequestId) return;
      _stopElapsedTimer();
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
      _stopElapsedTimer();
      return;
    } on ReceiptOcrException catch (error, stackTrace) {
      _stopElapsedTimer();
      if (error.code == ReceiptOcrException.notReceiptCode) {
        AppLogger.warn('OCR', 'Scan ditolak: bukan struk');
      } else {
        AppLogger.error('OCR', 'Scan Sequence gagal', error, stackTrace);
      }
      if (!mounted || requestId != _activeRequestId) return;
      setState(() {
        _isProcessing = false;
        _result = null;
        _detectedTotal = null;
        _errorMessage =
            error.code == ReceiptOcrException.notReceiptCode
                ? ReceiptOcrException.notReceiptMessage
                : OcrService.mapError(error);
      });
    } catch (error, stackTrace) {
      AppLogger.error('OCR', 'Scan Sequence gagal', error, stackTrace);
      _stopElapsedTimer();
      if (!mounted || requestId != _activeRequestId) return;
      setState(() {
        _isProcessing = false;
        _errorMessage = OcrService.mapError(error);
      });
    }
  }

  void _proceedWithAmount(double? amount) {
    _cleanupTempOnce();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder:
            (_) =>
                widget.addExpenseScreenBuilder?.call(amount, _result) ??
                AddExpenseScreen(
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
    final isOfflineOnly = context.select<SettingsProvider?, bool>(
      (s) => s?.ocrOfflineOnly ?? false,
    );

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBg,
      body: PastelMeshBackground(
        child: Column(
          children: [
            AppBar(
              title: Text(
                _isProcessing ? 'Menganalisis Struk' : 'Scan Struk Belanja',
                style: const TextStyle(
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
                child: FadeThroughSwitcher(
                  duration: AppMotion.fast,
                  alignment: Alignment.topCenter,
                  child: _buildBodyState(isOfflineOnly),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBodyState(bool isOfflineOnly) {
    if (_isProcessing) {
      return ScanProcessingView(
        key: const ValueKey('scan_processing_view'),
        image: _image,
        preview: _preview,
        progress: _progress,
        compressedBytes: _compressedBytes,
        elapsedListenable: _elapsedNotifier,
        isOfflineOnly: isOfflineOnly,
        onCancel: _cancelActiveScan,
      );
    }
    if (_image == null) {
      return ScanInitialView(
        key: const ValueKey('scan_initial_view'),
        onStartScan: _startScanSequence,
      );
    }
    return ScanResultView(
      key: const ValueKey('scan_result_view'),
      image: _image,
      result: _result,
      errorMessage: _errorMessage,
      detectedTotal: _detectedTotal,
      onAmountEdited: (value) => setState(() => _detectedTotal = value),
      onProceed: _proceedWithAmount,
      onRescan: _startScanSequence,
    );
  }
}
