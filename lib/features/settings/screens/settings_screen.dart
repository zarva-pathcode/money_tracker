import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'reminder_settings_screen.dart';
import 'subscription_screen.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/services/backup_restore_service.dart';
import 'package:money_tracker/services/pdf_export_service.dart';
import 'package:money_tracker/services/export_service.dart';
import 'package:money_tracker/services/import_service.dart';
import '../widgets/export_import_sheet.dart';
import '../widgets/pdf_range_dialog.dart';
import '../widgets/period_start_picker_sheet.dart';
import '../widgets/settings_dialogs.dart';
import '../widgets/settings_hero_card.dart';
import '../widgets/settings_section.dart';
import '../widgets/widget_settings_sheet.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  final String _privacyPolicyUrl =
      'https://doc-hosting.flycricket.io/money-tracker-privacy-policy/1d30a982-afeb-484e-b862-fafa71e1646b/privacy';

  Future<void> _launchPrivacyPolicy(BuildContext context) async {
    try {
      final Uri url = Uri.parse(_privacyPolicyUrl);
      final launched =
          await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat membuka halaman kebijakan privasi saat ini.'),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat membuka halaman kebijakan privasi saat ini.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = Provider.of<ExpenseProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);
    final planProvider = Provider.of<PlanProvider>(context);
    final budgetProvider = Provider.of<BudgetProvider>(context);
    final analysisProvider = Provider.of<AnalysisProvider>(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Pengaturan',
          style: TextStyle(
            color: Color(0xFF141824),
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
              .slideY(begin: 0.1, end: 0, duration: 400.ms, curve: Curves.easeOutQuad),

          const SizedBox(height: 24),

          // 1. Preferensi
          const SettingsSectionHeader(title: "Preferensi")
              .animate()
              .fadeIn(duration: 400.ms, curve: Curves.easeOut)
              .slideY(begin: 0.1, end: 0, duration: 400.ms, curve: Curves.easeOutQuad),
          SettingsSection(children: [
            SettingsTile(
              icon: FontAwesomeIcons.bell,
              iconColor: Colors.blue,
              title: 'Pengingat Harian',
              subtitle: 'Atur jadwal notifikasi harian',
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
            SettingsTile(
              icon: FontAwesomeIcons.calendarDay,
              iconColor: Colors.teal,
              title: 'Tanggal Mulai Periode',
              subtitle: settingsProvider.periodStartDay == 1
                  ? 'Default (tanggal 1)'
                  : 'Tanggal ${settingsProvider.periodStartDay} setiap bulan',
              onTap: () => showPeriodStartPickerSheet(context),
            ),
            const SettingsDivider(),
            SettingsToggleTile(
              icon: FontAwesomeIcons.bell,
              iconColor: Colors.orange,
              title: 'Peringatan Anggaran',
              subtitle: settingsProvider.budgetAlertsEnabled ? 'Aktif' : 'Nonaktif',
              value: settingsProvider.budgetAlertsEnabled,
              onChanged: (val) => settingsProvider.setBudgetAlertsEnabled(val),
            ),
            const SettingsDivider(),
            SettingsToggleTile(
              icon: settingsProvider.hideAmount ? FontAwesomeIcons.eyeSlash : FontAwesomeIcons.eye,
              iconColor: Colors.deepPurple,
              title: 'Sembunyikan Saldo',
              subtitle:
                  settingsProvider.hideAmount ? 'Saldo disembunyikan • privasi aktif' : 'Saldo terlihat',
              value: settingsProvider.hideAmount,
              onChanged: (val) => settingsProvider.setHideAmount(val),
            ),
            const SettingsDivider(),
            SettingsTile(
              icon: FontAwesomeIcons.repeat,
              iconColor: Colors.indigo,
              title: 'Kelola Langganan Rutin',
              subtitle: 'Atur deteksi & status langganan',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
                );
              },
            ),
          ]),

          const SizedBox(height: 24),

          // 2. Widget
          const SettingsSectionHeader(title: "Kustomisasi Widget")
              .animate(delay: 80.ms)
              .fadeIn(duration: 400.ms, curve: Curves.easeOut)
              .slideY(begin: 0.1, end: 0, duration: 400.ms, curve: Curves.easeOutQuad),
          SettingsSection(children: [
            SettingsTile(
              icon: FontAwesomeIcons.shapes,
              iconColor: Colors.indigo,
              title: 'Widget Home Screen',
              subtitle: 'Atur 3 kategori favorit di widget',
              onTap: () => showWidgetSettingsSheet(context),
            ),
          ]),

          const SizedBox(height: 24),

          // 3. Data
          const SettingsSectionHeader(title: "Manajemen Data")
              .animate(delay: 160.ms)
              .fadeIn(duration: 400.ms, curve: Curves.easeOut)
              .slideY(begin: 0.1, end: 0, duration: 400.ms, curve: Curves.easeOutQuad),
          SettingsSection(children: [
            SettingsTile(
              icon: FontAwesomeIcons.fileExport,
              iconColor: Colors.green,
              title: 'Ekspor Data',
              subtitle: 'Backup ke JSON / CSV / PDF',
              onTap: () => showExportOptionsSheet(
                context: context,
                onExportJson: () => _exportToJson(context, expenseProvider, planProvider, budgetProvider),
                onExportCsv: () => _exportToCsv(context, expenseProvider),
                onExportPdf: () => _exportToPdf(
                    context, expenseProvider, planProvider, analysisProvider, settingsProvider),
              ),
            ),
            const SettingsDivider(),
            SettingsTile(
              icon: FontAwesomeIcons.fileImport,
              iconColor: Colors.blue,
              title: 'Impor Data',
              subtitle: 'Restore dari file backup',
              onTap: () => showImportOptionsSheet(
                context: context,
                onImportJson: () => _importFromJson(context, expenseProvider, planProvider, budgetProvider),
                onImportCsv: () => _importFromCsv(context, expenseProvider),
              ),
            ),
          ]),

          const SizedBox(height: 24),

          const SettingsSectionHeader(title: "Tentang & Legalitas")
              .animate(delay: 240.ms)
              .fadeIn(duration: 400.ms, curve: Curves.easeOut)
              .slideY(begin: 0.1, end: 0, duration: 400.ms, curve: Curves.easeOutQuad),
          SettingsSection(children: [
            SettingsTile(
              icon: FontAwesomeIcons.shieldHalved,
              iconColor: Colors.blueGrey,
              title: 'Kebijakan Privasi',
              subtitle: 'Ketentuan penggunaan data',
              onTap: () => _launchPrivacyPolicy(context),
            ),
          ]),

          const SizedBox(height: 24),

          // Danger Zone — container merah lembut
          const SettingsSectionHeader(title: "Zona Berbahaya")
              .animate(delay: 320.ms)
              .fadeIn(duration: 400.ms, curve: Curves.easeOut)
              .slideY(begin: 0.1, end: 0, duration: 400.ms, curve: Curves.easeOutQuad),
          Container(
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.red.withValues(alpha: 0.15)),
            ),
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: SettingsTile(
              icon: FontAwesomeIcons.triangleExclamation,
              iconColor: Colors.red,
              title: 'Hapus Semua Data',
              subtitle: 'Tindakan ini permanen & tidak dapat dibatalkan',
              textColor: Colors.red,
              onTap: () => _clearAllData(
                context,
                expenseProvider,
                planProvider,
                budgetProvider,
              ),
            ),
          ),

          const SizedBox(height: 40),

          Center(
            child: Column(
              children: [
                const Text(
                  "Money Tracker v1.0.0",
                  style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  "Dibuat oleh Zarvaism",
                  style: TextStyle(color: Colors.grey[400], fontSize: 12),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.green.withValues(alpha: 0.15)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      const Text('Penyimpanan Lokal Aktif',
                          style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
          ).animate(delay: 400.ms).fadeIn(duration: 400.ms, curve: Curves.easeOut).slideY(begin: 0.1, end: 0, duration: 400.ms, curve: Curves.easeOutQuad),
          const SizedBox(height: 16),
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
        targetExpenses = expenseProvider.allExpenses.where((e) {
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
        if (imported.expenses.isNotEmpty) parts.add('${imported.expenses.length} transaksi');
        if (imported.plans.isNotEmpty) parts.add('${imported.plans.length} tabungan');
        if (imported.budgets.isNotEmpty) parts.add('${imported.budgets.length} anggaran');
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
