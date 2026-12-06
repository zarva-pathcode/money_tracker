import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Tampilan fallback ramah saat izin kamera ditolak atau kamera gagal dibuka.
class CameraFallbackView extends StatelessWidget {
  final VoidCallback onPickGallery;
  final VoidCallback onOpenSettings;
  final VoidCallback onManualEntry;
  final String? reasonMessage;

  const CameraFallbackView({
    super.key,
    required this.onPickGallery,
    required this.onOpenSettings,
    required this.onManualEntry,
    this.reasonMessage,
  });

  @override
  Widget build(BuildContext context) {
    return PastelMeshBackground(
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Row(
                children: [
                  _CircleBackButton(onTap: () => Navigator.maybePop(context)),
                  const Expanded(
                    child: Text(
                      'Scan Struk',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.deepInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: GlassCard(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
                    borderRadius: 24,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppTheme.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppTheme.deepInk.withValues(alpha: 0.08),
                            ),
                          ),
                          child: const Center(
                            child: HugeIcon(
                              icon: HugeIcons.strokeRoundedScan,
                              color: AppTheme.deepInk,
                              size: 26,
                              strokeWidth: 1.8,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Kamera belum bisa diakses',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.deepInk,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          reasonMessage ??
                              'Aktifkan izin kamera di Pengaturan, atau langsung pilih foto struk dari galeri perangkatmu.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13.5,
                            height: 1.5,
                            color: AppTheme.slateText,
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            key: const Key('camera_fallback_gallery_btn'),
                            onPressed: onPickGallery,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.deepInk,
                              foregroundColor: AppTheme.white,
                              elevation: 0,
                              shape: const StadiumBorder(),
                            ),
                            child: const Text(
                              'Pilih dari Galeri',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: OutlinedButton(
                            key: const Key('camera_fallback_settings_btn'),
                            onPressed: onOpenSettings,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.55,
                              ),
                              foregroundColor: AppTheme.deepInk,
                              side: BorderSide(
                                color: AppTheme.deepInk.withValues(alpha: 0.14),
                              ),
                              shape: const StadiumBorder(),
                            ),
                            child: const Text(
                              'Buka Pengaturan',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextButton(
                          key: const Key('camera_fallback_manual_btn'),
                          onPressed: onManualEntry,
                          child: const Text(
                            'Catat manual saja',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.slateText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleBackButton extends StatelessWidget {
  final VoidCallback onTap;

  const _CircleBackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.72),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.94)),
          ),
          child: const Center(
            child: HugeIcon(
              icon: HugeIcons.strokeRoundedArrowLeft02,
              color: AppTheme.deepInk,
              size: 18,
              strokeWidth: 1.8,
            ),
          ),
        ),
      ),
    );
  }
}
