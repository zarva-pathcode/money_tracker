import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/byok_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'reminder_settings_screen.dart';
import 'subscription_screen.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/services/ai_gateway_config.dart';
import 'package:money_tracker/services/backup_restore_service.dart';
import 'package:money_tracker/services/pdf_export_service.dart';
import 'package:money_tracker/services/export_service.dart';
import 'package:money_tracker/services/import_service.dart';
import 'package:money_tracker/themes/app_theme.dart';
import '../widgets/byok_settings_sheet.dart';
import '../widgets/export_import_sheet.dart';
import '../widgets/notification_permission_banner.dart';
import '../widgets/pdf_range_dialog.dart';
import '../widgets/period_start_picker_sheet.dart';
import '../widgets/settings_dialogs.dart';
import '../widgets/settings_hero_card.dart';
import '../widgets/settings_section.dart';
import '../widgets/widget_settings_sheet.dart';

class SettingsScreen extends StatelessWidget {
  final bool? gatewayConfiguredOverride;

  const SettingsScreen({super.key, this.gatewayConfiguredOverride});

  final String _privacyPolicyUrl =
      'https://doc-hosting.flycricket.io/money-tracker-privacy-policy/1d30a982-afeb-484e-b862-fafa71e1646b/privacy';

  Future<void> _launchPrivacyPolicy(BuildContext context) async {
    try {
      final Uri url = Uri.parse(_privacyPolicyUrl);
      final launched = await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Tidak dapat membuka halaman kebijakan privasi saat ini.',
            ),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Tidak dapat membuka halaman kebijakan privasi saat ini.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = Provider.of<ExpenseProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);
    final byokProvider = Provider.of<ByokProvider>(context);
    final planProvider = Provider.of<PlanProvider>(context);
    final budgetProvider = Provider.of<BudgetProvider>(context);
    final analysisProvider = Provider.of<AnalysisProvider>(context);
    final activeSubs =
        expenseProvider.subscriptions.where((s) => s.isActive).length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Pengaturan',
          style: TextStyle(
            color: AppTheme.deepInk,
            fontWeight: FontWeight.w800,
            fontSize: 22,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 116),
        children: [
          // -- App Identity Hero --
          const SettingsHeroCard()
              .animate()
              .fadeIn(duration: 400.ms, curve: Curves.easeOut)
              .slideY(
                begin: 0.1,
                end: 0,
                duration: 400.ms,
                curve: Curves.easeOutQuad,
              ),

          const SizedBox(height: 24),

          NotificationPermissionBanner(settingsProvider: settingsProvider),

          // 1. Preferensi
          const SettingsSectionHeader(title: 'Preferensi')
              .animate()
              .fadeIn(duration: 400.ms, curve: Curves.easeOut)
              .slideY(
                begin: 0.1,
                end: 0,
                duration: 400.ms,
                curve: Curves.easeOutQuad,
              ),
          SettingsSection(
            children: [
              SettingsTile(
                icon: FontAwesomeIcons.calendarDay,
                iconColor: AppTheme.electricCobalt,
                title: 'Periode Gajian',
                trailingText: 'Tgl ${settingsProvider.periodStartDay}',
                onTap: () => showPeriodStartPickerSheet(context),
              ),
              const SettingsDivider(),
              SettingsTile(
                icon: FontAwesomeIcons.bell,
                iconColor: AppTheme.deepInk,
                title: 'Pengingat Harian',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ReminderSettingsScreen(),
                    ),
                  );
                },
              ),
              const SettingsDivider(),
              SettingsToggleTile(
                icon: FontAwesomeIcons.triangleExclamation,
                iconColor: AppTheme.amberWarning,
                title: 'Peringatan Anggaran',
                subtitle:
                    settingsProvider.budgetAlertsEnabled ? 'Aktif' : 'Nonaktif',
                value: settingsProvider.budgetAlertsEnabled,
                onChanged:
                    (val) => settingsProvider.setBudgetAlertsEnabled(val),
              ),
              const SettingsDivider(),
              SettingsToggleTile(
                icon:
                    settingsProvider.hideAmount
                        ? FontAwesomeIcons.eyeSlash
                        : FontAwesomeIcons.eye,
                iconColor: AppTheme.deepInk,
                title: 'Sembunyikan Saldo',
                subtitle:
                    settingsProvider.hideAmount
                        ? 'Privasi aktif'
                        : 'Saldo terlihat',
                value: settingsProvider.hideAmount,
                onChanged: (val) => settingsProvider.setHideAmount(val),
              ),
              const SettingsDivider(),
              SettingsTile(
                icon: FontAwesomeIcons.repeat,
                iconColor: AppTheme.emeraldPositive,
                title: 'Langganan Rutin',
                trailingText: '$activeSubs aktif',
                trailingColor: AppTheme.emeraldPositive,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SubscriptionScreen(),
                    ),
                  );
                },
              ),
              const SettingsDivider(),
              SettingsTile(
                icon: FontAwesomeIcons.shapes,
                iconColor: AppTheme.deepInk,
                title: 'Widget Android',
                trailingText: 'Recent',
                onTap: () => showWidgetSettingsSheet(context),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // 1b. AI & Pemindai Struk (Kontrol Teknis)
          const SettingsSectionHeader(title: 'AI & Pemindai Struk')
              .animate(delay: 60.ms)
              .fadeIn(duration: 400.ms, curve: Curves.easeOut)
              .slideY(
                begin: 0.1,
                end: 0,
                duration: 400.ms,
                curve: Curves.easeOutQuad,
              ),
          SettingsSection(
            children: [
              SettingsToggleTile(
                key: const Key('settings_ocr_offline_toggle'),
                icon: FontAwesomeIcons.wifi,
                iconColor: AppTheme.deepInk,
                title: 'Scan Struk Offline Saja',
                subtitle:
                    settingsProvider.ocrOfflineOnly
                        ? 'Aktif · Hanya pakai pemindai lokal di perangkat'
                        : 'Nonaktif · Coba AI Vision dulu lalu fallback lokal',
                value: settingsProvider.ocrOfflineOnly,
                onChanged: (val) => settingsProvider.setOcrOfflineOnly(val),
              ),
              const SettingsDivider(),
              SettingsTile(
                key: const Key('settings_ai_quota_tile'),
                icon: FontAwesomeIcons.gaugeHigh,
                iconColor: AppTheme.electricCobalt,
                title: 'Status & Kuota AI',
                subtitle: _quotaSummarySubtitle(settingsProvider, byokProvider),
                trailingText: _quotaSummaryTrailing(
                  settingsProvider,
                  byokProvider,
                ),
                onTap:
                    () => _showQuotaDetailsDialog(
                      context,
                      settingsProvider,
                      byokProvider,
                    ),
              ),
              const SettingsDivider(),
              SettingsTile(
                key: const Key('settings_byok_tile'),
                icon: FontAwesomeIcons.key,
                iconColor: AppTheme.amberWarning,
                title: 'Kunci API Pribadi (BYOK)',
                subtitle:
                    byokProvider.isLoading
                        ? 'Memuat konfigurasi...'
                        : byokProvider.statusLabel,
                trailingText: byokProvider.isActive ? 'Aktif' : 'Default',
                trailingColor:
                    byokProvider.isActive
                        ? AppTheme.emeraldPositive
                        : AppTheme.slateText,
                onTap: () => _openByok(context),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // 2. Data & Laporan
          const SettingsSectionHeader(title: 'Data & Laporan')
              .animate(delay: 120.ms)
              .fadeIn(duration: 400.ms, curve: Curves.easeOut)
              .slideY(
                begin: 0.1,
                end: 0,
                duration: 400.ms,
                curve: Curves.easeOutQuad,
              ),
          SettingsSection(
            children: [
              SettingsTile(
                icon: FontAwesomeIcons.fileExport,
                iconColor: AppTheme.emeraldPositive,
                title: 'Ekspor Data (JSON·CSV)',
                onTap:
                    () => showExportOptionsSheet(
                      context: context,
                      onExportJson:
                          () => _exportToJson(
                            context,
                            expenseProvider,
                            planProvider,
                            budgetProvider,
                          ),
                      onExportCsv: () => _exportToCsv(context, expenseProvider),
                      onExportPdf:
                          () => _exportToPdf(
                            context,
                            expenseProvider,
                            planProvider,
                            analysisProvider,
                            settingsProvider,
                          ),
                    ),
              ),
              const SettingsDivider(),
              SettingsTile(
                icon: FontAwesomeIcons.fileImport,
                iconColor: AppTheme.electricCobalt,
                title: 'Impor Data (JSON·CSV)',
                onTap:
                    () => showImportOptionsSheet(
                      context: context,
                      onImportJson:
                          () => _importFromJson(
                            context,
                            expenseProvider,
                            planProvider,
                            budgetProvider,
                          ),
                      onImportCsv:
                          () => _importFromCsv(context, expenseProvider),
                    ),
              ),
              const SettingsDivider(),
              SettingsTile(
                icon: FontAwesomeIcons.filePdf,
                iconColor: AppTheme.deepInk,
                title: 'Laporan PDF',
                onTap:
                    () => _exportToPdf(
                      context,
                      expenseProvider,
                      planProvider,
                      analysisProvider,
                      settingsProvider,
                    ),
              ),
              const SettingsDivider(),
              SettingsTile(
                icon: FontAwesomeIcons.shieldHalved,
                iconColor: AppTheme.slateText,
                title: 'Kebijakan Privasi',
                onTap: () => _launchPrivacyPolicy(context),
              ),
              const SettingsDivider(),
              SettingsTile(
                icon: FontAwesomeIcons.trashCan,
                iconColor: AppTheme.redDanger,
                title: 'Hapus Semua Data',
                textColor: AppTheme.redDanger,
                onTap:
                    () => _clearAllData(
                      context,
                      expenseProvider,
                      planProvider,
                      budgetProvider,
                    ),
              ),
            ],
          ),

          const SizedBox(height: 40),

          Center(
                child: Column(
                  children: [
                    const Text(
                      "Money Tracker v1.0.0",
                      style: TextStyle(
                        color: AppTheme.mutedText,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "Dibuat oleh Zarvaism",
                      style: TextStyle(color: AppTheme.mutedText, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.emeraldTint,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppTheme.emeraldPositive.withValues(
                            alpha: 0.25,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppTheme.emeraldPositive,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'Penyimpanan Lokal Aktif',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.emeraldPositive,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
              .animate(delay: 400.ms)
              .fadeIn(duration: 400.ms, curve: Curves.easeOut)
              .slideY(
                begin: 0.1,
                end: 0,
                duration: 400.ms,
                curve: Curves.easeOutQuad,
              ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  bool get _isGatewayConfigured =>
      gatewayConfiguredOverride ?? AiGatewayConfig.isConfigured;

  Future<void> _openByok(BuildContext context) async {
    final changed = await showByokSettingsSheet(context);
    if (!context.mounted || changed != true) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text('Pengaturan kunci API pribadi diperbarui.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _quotaSummaryTrailing(SettingsProvider settings, ByokProvider byok) {
    if (byok.isActive) return 'Pribadi';
    if (!_isGatewayConfigured) return 'Mode Lokal';
    final chat = settings.lastKnownChatQuota;
    final ocr = settings.lastKnownOcrQuota;
    if (chat != null && ocr != null) return 'Chat $chat · Scan $ocr';
    if (chat != null) return 'Chat $chat';
    if (ocr != null) return 'Scan $ocr';
    return 'Aktif';
  }

  String _quotaSummarySubtitle(SettingsProvider settings, ByokProvider byok) {
    if (byok.isActive) {
      return 'API Key Pribadi aktif, batas kuota harian dilewati';
    }
    if (!_isGatewayConfigured) return 'Gateway AI belum dikonfigurasi';
    final chat = settings.lastKnownChatQuota;
    final ocr = settings.lastKnownOcrQuota;
    if (chat != null && ocr != null) {
      return 'Sisa kuota harian terakhir diketahui';
    }
    if (chat != null) return 'Kuota scan tampil setelah dipakai';
    if (ocr != null) return 'Kuota chat tampil setelah dipakai';
    return 'Kuota harian tampil setelah dipakai';
  }

  String _formatQuotaLabel(int? quota) {
    if (quota == null) return 'Belum dipakai hari ini';
    if (quota == 0) return 'Habis (reset besok)';
    return '$quota tersisa';
  }

  void _showQuotaDetailsDialog(
    BuildContext context,
    SettingsProvider settings,
    ByokProvider byok,
  ) {
    showDialog<void>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: const Text(
              'Status & Kuota AI',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: AppTheme.deepInk,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _QuotaInfoRow(
                  label: 'Gateway AI',
                  value:
                      _isGatewayConfigured
                          ? 'Terhubung'
                          : 'Belum dikonfigurasi',
                ),
                const SizedBox(height: 10),
                _QuotaInfoRow(
                  label: 'Kunci API Pribadi',
                  value: byok.isActive ? byok.statusLabel : 'Default Aplikasi',
                ),
                const SizedBox(height: 10),
                _QuotaInfoRow(
                  label: 'Asisten Chat',
                  value:
                      byok.isActive
                          ? 'Dilewati (BYOK)'
                          : _formatQuotaLabel(settings.lastKnownChatQuota),
                ),
                const SizedBox(height: 10),
                _QuotaInfoRow(
                  label: 'Scan Struk AI',
                  value: _formatQuotaLabel(settings.lastKnownOcrQuota),
                ),
                const SizedBox(height: 10),
                _QuotaInfoRow(
                  label: 'Mode Scan Struk',
                  value:
                      settings.ocrOfflineOnly
                          ? 'Offline Saja'
                          : 'AI + Fallback Lokal',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Kuota chat dan scan dihitung terpisah per hari dari respons server terakhir.',
                  style: TextStyle(fontSize: 12, color: AppTheme.slateText),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Tutup'),
              ),
            ],
          ),
    );
  }

  void _exportToJson(
    BuildContext context,
    ExpenseProvider expenseProvider,
    PlanProvider planProvider,
    BudgetProvider budgetProvider,
  ) async {
    try {
      final result = await ExportService.exportToJson(
        expenseProvider.allExpenses,
        plans: planProvider.plans,
        budgets: budgetProvider.budgets,
      );
      if (!context.mounted) return;
      final fileName = result.split(RegExp(r'[/\\]')).last;
      showSuccessDialog(
        context,
        'Berhasil Ekspor',
        'Backup berhasil dibuat dan siap dibagikan.',
        fileName: fileName,
      );
    } catch (_) {
      if (!context.mounted) return;
      showErrorDialog(
        context,
        'Gagal Ekspor',
        'Gagal mengekspor data. Pastikan ruang penyimpanan perangkat mencukupi.',
      );
    }
  }

  void _exportToCsv(BuildContext context, ExpenseProvider provider) async {
    try {
      final result = await ExportService.exportToCsv(provider.allExpenses);
      if (!context.mounted) return;
      final fileName = result.split(RegExp(r'[/\\]')).last;
      showSuccessDialog(
        context,
        'Berhasil Ekspor',
        'Backup berhasil dibuat dan siap dibagikan.',
        fileName: fileName,
      );
    } catch (_) {
      if (!context.mounted) return;
      showErrorDialog(
        context,
        'Gagal Ekspor',
        'Gagal mengekspor data. Pastikan ruang penyimpanan perangkat mencukupi.',
      );
    }
  }

  void _exportToPdf(
    BuildContext context,
    ExpenseProvider expenseProvider,
    PlanProvider planProvider,
    AnalysisProvider analysisProvider,
    SettingsProvider settingsProvider,
  ) async {
    try {
      if (!context.mounted) return;

      final range = await showPdfRangeDialog(context);
      if (range == null) return;

      DateTime? start;
      DateTime? end;
      List<Expense> targetExpenses;

      if (range == PdfReportRange.all) {
        targetExpenses = expenseProvider.allExpenses;
      } else {
        if (!context.mounted) return;
        final picked = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
          initialDateRange: DateTimeRange(
            start: DateTime.now().subtract(const Duration(days: 30)),
            end: DateTime.now(),
          ),
          locale: const Locale('id', 'ID'),
        );
        if (picked == null) return;
        start = picked.start;
        end = picked.end;
        targetExpenses =
            expenseProvider.allExpenses.where((e) {
              return e.date.isAfter(start!.subtract(const Duration(days: 1))) &&
                  e.date.isBefore(end!.add(const Duration(days: 1)));
            }).toList();
      }

      if (!context.mounted) return;
      final filePath = await PdfExportService.shareOrSave(
        allExpenses: expenseProvider.allExpenses,
        filteredExpenses: targetExpenses,
        plans: planProvider.plans,
        periodStartDay: settingsProvider.periodStartDay,
        startDate: start,
        endDate: end,
      );
      if (context.mounted) {
        final fileName = filePath.split(RegExp(r'[/\\]')).last;
        final folder = filePath.substring(0, filePath.length - fileName.length);
        showSuccessDialog(
          context,
          'Berhasil Export PDF',
          'File tersimpan di:',
          fileName: fileName,
          folder: folder,
        );
      }
    } catch (_) {
      if (context.mounted) {
        showErrorDialog(
          context,
          'Gagal Export PDF',
          'Gagal membuat laporan PDF. Silakan coba lagi.',
        );
      }
    }
  }

  void _importFromJson(
    BuildContext context,
    ExpenseProvider expenseProvider,
    PlanProvider planProvider,
    BudgetProvider budgetProvider,
  ) async {
    final backupRestore = context.read<BackupRestoreService>();
    bool loadingOpen = false;
    try {
      final imported = await ImportService.importFromJson();
      if (imported == null) return; // Pengguna membatalkan picker

      if (imported.isEmpty) {
        if (context.mounted) {
          showErrorDialog(
            context,
            'Gagal Impor',
            'File tidak berisi data transaksi yang valid.',
          );
        }
        return;
      }

      if (context.mounted) {
        showLoadingDialog(context, "Mengimpor Data...");
        loadingOpen = true;
      }

      await backupRestore.restoreBackup(imported);
      expenseProvider.loadExpenses();
      planProvider.reload();
      budgetProvider.reload();

      if (loadingOpen && context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        loadingOpen = false;
      }

      if (context.mounted) {
        final parts = <String>[];
        if (imported.expenses.isNotEmpty) {
          parts.add('${imported.expenses.length} transaksi');
        }
        if (imported.plans.isNotEmpty) {
          parts.add('${imported.plans.length} tabungan');
        }
        if (imported.budgets.isNotEmpty) {
          parts.add('${imported.budgets.length} anggaran');
        }
        showSuccessDialog(
          context,
          'Berhasil Impor',
          '${parts.join(", ")} ditambahkan.',
        );
      }
    } on FormatException {
      if (loadingOpen && context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      if (context.mounted) {
        showErrorDialog(
          context,
          'Gagal Impor',
          'Format file tidak dikenali atau rusak. Pastikan memilih file backup yang sesuai.',
        );
      }
    } catch (_) {
      if (loadingOpen && context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      if (context.mounted) {
        showErrorDialog(
          context,
          'Gagal Impor',
          'Gagal mengimpor data. Tidak ada data yang berubah.',
        );
      }
    }
  }

  void _importFromCsv(BuildContext context, ExpenseProvider provider) async {
    final backupRestore = context.read<BackupRestoreService>();
    bool loadingOpen = false;
    try {
      final imported = await ImportService.importFromCsv();
      if (imported == null) return; // Pengguna membatalkan picker

      if (imported.isEmpty) {
        if (context.mounted) {
          showErrorDialog(
            context,
            'Gagal Impor',
            'File tidak berisi data transaksi yang valid.',
          );
        }
        return;
      }

      if (context.mounted) {
        showLoadingDialog(context, "Mengimpor Data CSV...");
        loadingOpen = true;
      }

      await backupRestore.restoreBackup(
        ImportResult(expenses: imported, plans: const [], budgets: const []),
      );
      provider.loadExpenses();

      if (loadingOpen && context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        loadingOpen = false;
      }

      if (context.mounted) {
        showSuccessDialog(
          context,
          'Berhasil Impor',
          '${imported.length} transaksi ditambahkan.',
        );
      }
    } on FormatException {
      if (loadingOpen && context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      if (context.mounted) {
        showErrorDialog(
          context,
          'Gagal Impor',
          'Format file CSV tidak dikenali atau rusak.',
        );
      }
    } catch (_) {
      if (loadingOpen && context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      if (context.mounted) {
        showErrorDialog(
          context,
          'Gagal Impor',
          'Gagal mengimpor data. Tidak ada data yang berubah.',
        );
      }
    }
  }

  void _clearAllData(
    BuildContext context,
    ExpenseProvider expenseProvider,
    PlanProvider planProvider,
    BudgetProvider budgetProvider,
  ) {
    final backupRestore = context.read<BackupRestoreService>();
    showClearAllDataDialog(
      context: context,
      onConfirm: () async {
        try {
          await backupRestore.clearAllData();
          expenseProvider.loadExpenses();
          planProvider.reload();
          budgetProvider.reload();
          if (context.mounted) {
            showSuccessDialog(
              context,
              'Berhasil',
              'Aplikasi telah di-reset bersih.',
            );
          }
        } catch (_) {
          if (context.mounted) {
            showErrorDialog(
              context,
              'Gagal Menghapus Data',
              'Terjadi kesalahan saat menghapus data. Data Anda tetap aman.',
            );
          }
        }
      },
    );
  }
}

class _QuotaInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _QuotaInfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppTheme.slateText,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.deepInk,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}
