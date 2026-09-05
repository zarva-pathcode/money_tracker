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

  Future<void> _launchPrivacyPolicy() async {
    final Uri url = Uri.parse(_privacyPolicyUrl);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $_privacyPolicyUrl');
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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Pengaturan',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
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
              onTap: () => _launchPrivacyPolicy(),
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
              onTap: () => _clearAllData(context, expenseProvider),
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
      showSuccessDialog(
        context,
        'Berhasil Ekspor',
        'File tersimpan di:\n$result',
      );
    } catch (e) {
      if (!context.mounted) return;
      showErrorDialog(context, 'Gagal Ekspor', e.toString());
    }
  }

  void _exportToCsv(BuildContext context, ExpenseProvider provider) async {
    try {
      final result = await ExportService.exportToCsv(provider.allExpenses);
      showSuccessDialog(
        context,
        'Berhasil Ekspor',
        'File tersimpan di:\n$result',
      );
    } catch (e) {
      showErrorDialog(context, 'Gagal Ekspor', e.toString());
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
    } catch (e) {
      if (context.mounted) {
        showErrorDialog(context, 'Gagal Export PDF', e.toString());
      }
    }
  }

  void _importFromJson(
    BuildContext context,
    ExpenseProvider expenseProvider,
    PlanProvider planProvider,
    BudgetProvider budgetProvider,
  ) async {
    try {
      final imported = await ImportService.importFromJson();
      if (imported.isEmpty) {
        if (context.mounted) {
          showErrorDialog(context, 'Gagal Impor', 'Tidak ada data valid.');
        }
        return;
      }

      if (context.mounted) {
        showLoadingDialog(context, "Mengimpor Data...");
      }

      await expenseProvider.addAllExpenses(imported.expenses);
      if (imported.plans.isNotEmpty) {
        await planProvider.addAllPlans(imported.plans);
      }
      if (imported.budgets.isNotEmpty) {
        await budgetProvider.addAllBudgets(imported.budgets);
      }

      if (context.mounted) {
        Navigator.pop(context);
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
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).popUntil((route) {
          return route.settings.name != null || route.isFirst;
        });
        showErrorDialog(context, 'Gagal Impor', e.toString());
      }
    }
  }

  void _importFromCsv(BuildContext context, ExpenseProvider provider) async {
    try {
      final imported = await ImportService.importFromCsv();
      if (imported.isEmpty) {
        if (context.mounted) {
          showErrorDialog(context, 'Gagal Impor', 'Tidak ada data valid.');
        }
        return;
      }

      if (context.mounted) {
        showLoadingDialog(context, "Mengimpor Data Csv...");
      }

      await provider.addAllExpenses(imported);

      if (context.mounted) {
        Navigator.pop(context);
        showSuccessDialog(
          context,
          'Berhasil Impor',
          '${imported.length} transaksi ditambahkan.',
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
        showErrorDialog(context, 'Gagal Impor', e.toString());
      }
    }
  }

  void _clearAllData(BuildContext context, ExpenseProvider provider) {
    showClearAllDataDialog(
      context: context,
      onConfirm: () async {
        await provider.clearAllExpenses();
        if (context.mounted) {
          showSuccessDialog(
            context,
            'Berhasil',
            'Aplikasi telah di-reset bersih.',
          );
        }
      },
    );
  }
}
