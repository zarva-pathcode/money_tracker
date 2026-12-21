import 'package:flutter/material.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Bottom sheet kaca frosted untuk menampilkan ringkasan Kebijakan Privasi
/// yang dapat dibuka dari layar Onboarding tanpa menghalangi alur masuk.
class OnboardingPrivacySheet extends StatelessWidget {
  const OnboardingPrivacySheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.sheetSurface,
      barrierColor: AppTheme.sheetBarrier,
      shape: AppTheme.sheetShape,
      clipBehavior: Clip.antiAlias,
      builder: (_) => const OnboardingPrivacySheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppGlassSheet(
      maxHeightFraction: 0.78,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppGlassSheet.headerRow(
            title: const Text(
              'Kebijakan Privasi',
              style: TextStyle(
                color: AppTheme.deepInk,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            trailing: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.slateText,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: const Text(
                'Tutup',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 12),
          AppGlassSheet.hairlineDivider(),
          const SizedBox(height: 14),
          const Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PolicyItem(
                    title: '1. Penyimpanan Lokal Utama',
                    content:
                        'Seluruh catatan transaksi, anggaran, dan target tabungan disimpan secara lokal di perangkatmu menggunakan database Hive.',
                  ),
                  _PolicyItem(
                    title: '2. Penggunaan Fitur AI & BYOK Opsional',
                    content:
                        'Fitur Asisten AI dan pemindaian struk AI hanya aktif saat kamu memakainya. API Key pribadi (BYOK) disimpan aman di Secure Storage perangkat.',
                  ),
                  _PolicyItem(
                    title: '3. Kontrol Penuh di Tanganmu',
                    content:
                        'Kamu bisa mengekspor data ke CSV/PDF atau menghapus seluruh data secara permanen kapan saja melalui menu Pengaturan.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.deepInk,
              foregroundColor: AppTheme.white,
              minimumSize: const Size.fromHeight(50),
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Saya Mengerti',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicyItem extends StatelessWidget {
  const _PolicyItem({required this.title, required this.content});

  final String title;
  final String content;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            content,
            style: const TextStyle(
              color: AppTheme.slateText,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
