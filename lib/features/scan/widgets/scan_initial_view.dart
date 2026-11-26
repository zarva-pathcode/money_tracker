import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Halaman awal scan (fallback): hero ilustrasi + kartu panduan + tombol scan.
class ScanInitialView extends StatelessWidget {
  final VoidCallback onStartScan;

  const ScanInitialView({super.key, required this.onStartScan});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        // Hero ilustrasi
        Center(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: primary.withValues(alpha: 0.15),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: FaIcon(
                  FontAwesomeIcons.fileInvoice,
                  size: 64,
                  color: primary,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                "Scan & Ekstrak Struk Otomatis",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Foto nota belanja, total & nama toko terisi sendiri",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey[500]),
              ),
            ],
          ),
        ).animate().fadeIn(duration: 350.ms, curve: Curves.easeOut),
        const SizedBox(height: 24),
        // Kartu panduan scan
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade100),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              _GuideRow(
                icon: FontAwesomeIcons.lightbulb,
                color: Colors.amber.shade700,
                title: 'Pencahayaan cukup',
                subtitle: 'Pastikan cahaya terang dan tidak berbayang',
              ),
              const SizedBox(height: 14),
              _GuideRow(
                icon: FontAwesomeIcons.expand,
                color: Colors.blue.shade700,
                title: 'Posisi struk rata',
                subtitle: 'Ratakan nota agar tepinya terdeteksi sempurna',
              ),
              const SizedBox(height: 14),
              _GuideRow(
                icon: FontAwesomeIcons.bolt,
                color: Colors.green.shade700,
                title: 'Otomatis terisi',
                subtitle: 'Total belanja & nama toko diekstrak oleh AI',
              ),
            ],
          ),
        )
            .animate()
            .fadeIn(delay: 100.ms, duration: 350.ms, curve: Curves.easeOut)
            .slideY(
              begin: 0.1,
              end: 0,
              delay: 100.ms,
              duration: 350.ms,
              curve: Curves.easeOutQuad,
            ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: onStartScan,
            icon: const Icon(Icons.camera_alt_rounded, color: Colors.white),
            label: const Text(
              "Mulai Scan Nota",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

/// Baris panduan: ikon tint + judul + subtitle.
class _GuideRow extends StatelessWidget {
  final FaIconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const _GuideRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(child: FaIcon(icon, color: color, size: 18)),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
