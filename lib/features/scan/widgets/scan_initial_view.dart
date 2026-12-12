import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Halaman awal scan (fallback): hero ilustrasi + kartu panduan + tombol scan.
class ScanInitialView extends StatelessWidget {
  final VoidCallback onStartScan;

  const ScanInitialView({super.key, required this.onStartScan});

  @override
  Widget build(BuildContext context) {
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
                  color: AppTheme.cobaltTint,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.electricCobalt.withValues(alpha: 0.14),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: const FaIcon(
                  FontAwesomeIcons.fileInvoice,
                  size: 64,
                  color: AppTheme.electricCobalt,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Scan & Ekstrak Struk Otomatis',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: AppTheme.deepInk,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Foto nota belanja, total & nama toko terisi sendiri',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppTheme.slateText),
              ),
            ],
          ),
        ).animate().fadeIn(duration: 350.ms, curve: Curves.easeOut),
        const SizedBox(height: 24),
        // Kartu panduan scan
        GlassCard(
              padding: const EdgeInsets.all(18),
              borderRadius: 22,
              child: const Column(
                children: [
                  _GuideRow(
                    icon: FontAwesomeIcons.lightbulb,
                    color: AppTheme.amberWarning,
                    title: 'Pencahayaan cukup',
                    subtitle: 'Pastikan cahaya terang dan tidak berbayang',
                  ),
                  SizedBox(height: 14),
                  _GuideRow(
                    icon: FontAwesomeIcons.expand,
                    color: AppTheme.electricCobalt,
                    title: 'Posisi struk rata',
                    subtitle: 'Ratakan nota agar tepinya terdeteksi sempurna',
                  ),
                  SizedBox(height: 14),
                  _GuideRow(
                    icon: FontAwesomeIcons.bolt,
                    color: AppTheme.emeraldPositive,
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
            icon: const Icon(Icons.camera_alt_rounded, color: AppTheme.white),
            label: const Text(
              'Mulai Scan Nota',
              style: TextStyle(
                color: AppTheme.white,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.electricCobalt,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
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
