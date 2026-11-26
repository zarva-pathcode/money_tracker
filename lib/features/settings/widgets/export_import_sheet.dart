import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Bottom sheet pilihan format ekspor: JSON / CSV / PDF.
///
/// Sheet menutup dirinya sendiri sebelum memanggil callback ekspor.
Future<void> showExportOptionsSheet({
  required BuildContext context,
  required VoidCallback onExportJson,
  required VoidCallback onExportCsv,
  required VoidCallback onExportPdf,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(ctx).size.height * 0.85,
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const Text("Ekspor Data", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 6),
              Text("Pilih format yang paling sesuai untuk kebutuhanmu",
                  style: TextStyle(color: Colors.grey[500], fontSize: 13)),
              const SizedBox(height: 20),
              FormatCard(
                icon: FontAwesomeIcons.code,
                iconColor: Colors.orange,
                title: "JSON",
                subtitle: "Cadangan Lengkap — format standar Money Tracker",
                badge: "Backup & Restore",
                onTap: () {
                  Navigator.pop(ctx);
                  onExportJson();
                },
              ),
              const SizedBox(height: 12),
              FormatCard(
                icon: FontAwesomeIcons.fileExcel,
                iconColor: Colors.green,
                title: "CSV",
                subtitle: "Spreadsheet Excel — tabel rapi siap analisis",
                badge: "Excel / Sheets",
                onTap: () {
                  Navigator.pop(ctx);
                  onExportCsv();
                },
              ),
              const SizedBox(height: 12),
              FormatCard(
                icon: FontAwesomeIcons.filePdf,
                iconColor: Colors.red,
                title: "PDF",
                subtitle: "Dokumen Laporan — siap cetak & bagikan",
                badge: "Laporan",
                onTap: () {
                  Navigator.pop(ctx);
                  onExportPdf();
                },
              ),
              const SizedBox(height: 20),
              const FormatInfoCard(),
              SizedBox(height: MediaQuery.of(ctx).padding.bottom + 8),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Bottom sheet pilihan sumber impor: file JSON / file CSV.
Future<void> showImportOptionsSheet({
  required BuildContext context,
  required VoidCallback onImportJson,
  required VoidCallback onImportCsv,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(ctx).size.height * 0.85,
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const Text("Impor Data", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 6),
              Text("Pulihkan data dari file cadanganmu",
                  style: TextStyle(color: Colors.grey[500], fontSize: 13)),
              const SizedBox(height: 20),
              FormatCard(
                icon: FontAwesomeIcons.fileCode,
                iconColor: Theme.of(context).primaryColor,
                title: "Dari File JSON",
                subtitle: "Restore backup standar aplikasi",
                badge: "JSON",
                onTap: () {
                  Navigator.pop(ctx);
                  onImportJson();
                },
              ),
              const SizedBox(height: 12),
              FormatCard(
                icon: FontAwesomeIcons.fileCsv,
                iconColor: Colors.teal,
                title: "Dari File CSV",
                subtitle: "Impor data dari Excel / Sheets",
                badge: "CSV",
                onTap: () {
                  Navigator.pop(ctx);
                  onImportCsv();
                },
              ),
              const SizedBox(height: 20),
              const FormatInfoCard(),
              SizedBox(height: MediaQuery.of(ctx).padding.bottom + 8),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Kartu pilihan format: ikon tint + judul + badge + subtitle + chevron.
class FormatCard extends StatelessWidget {
  final FaIconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  const FormatCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(child: FaIcon(icon, color: iconColor, size: 18)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(title,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: iconColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(badge,
                              style: TextStyle(
                                  fontSize: 10, fontWeight: FontWeight.bold, color: iconColor)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                  ],
                ),
              ),
              FaIcon(FontAwesomeIcons.chevronRight, size: 12, color: Colors.grey[300]),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu info penjelasan kapan memakai JSON vs CSV.
class FormatInfoCard extends StatelessWidget {
  const FormatInfoCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).primaryColor.withValues(alpha: 0.12)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FaIcon(
            FontAwesomeIcons.circleInfo,
            size: 18,
            color: Theme.of(context).primaryColor,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  "JSON: Cocok untuk backup & restore di aplikasi ini.",
                  style: TextStyle(fontSize: 12, height: 1.5),
                ),
                Text(
                  "CSV: Cocok untuk dibuka di Excel atau Google Sheets.",
                  style: TextStyle(fontSize: 12, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
