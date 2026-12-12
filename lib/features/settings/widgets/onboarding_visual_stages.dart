import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/shared/widgets/staggered_entrance.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Visual stage Slide 1: Frosted Optical Studio + kartu deteksi bersih.
///
/// Seluruh elemen bersifat responsif tanpa tinggi tetap pada kontainer teks
/// agar tetap aman di layar 320px dan `TextScaler.linear(2.0)`.
class OnboardingOpticalStage extends StatelessWidget {
  const OnboardingOpticalStage({super.key});

  static const Color _studioSurface = Color(0xFF1B202E);
  static const Color _receiptPaper = Color(0xFFF9FAFC);
  static const Color _receiptDivider = Color(0xFFE2E6F0);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Kartu belakang: viewfinder monokrom Frosted Optical Studio
        StaggeredEntrance(
          index: 0,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
            widthFactor: 0.84,
            child: Container(
              decoration: BoxDecoration(
                color: _studioSurface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.deepInk.withValues(alpha: 0.14),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(9999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Text(
                      'Frosted Optical Studio',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  CustomPaint(
                    painter: const _CornerBracketPainter(),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: _receiptPaper,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'KOPI KENANGAN',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppTheme.deepInk,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              '13 Des 2026 · 09:41',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppTheme.slateText,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w500,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                            SizedBox(height: 6),
                            Divider(height: 1, color: _receiptDivider),
                            SizedBox(height: 6),
                            _ReceiptItemRow(
                              label: 'Kopi Mantan',
                              amount: '24.000',
                            ),
                            SizedBox(height: 4),
                            _ReceiptItemRow(
                              label: 'Roti Coklat',
                              amount: '18.000',
                            ),
                            SizedBox(height: 4),
                            _ReceiptItemRow(
                              label: 'PPN 11%',
                              amount: '6.500',
                              muted: true,
                            ),
                            SizedBox(height: 6),
                            Divider(height: 1, color: _receiptDivider),
                            SizedBox(height: 6),
                            _ReceiptItemRow(
                              label: 'TOTAL',
                              amount: 'Rp 48.500',
                              bold: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ),
          ),
        ),
        // Kartu depan: hasil deteksi kaca melayang bertumpuk halus
        StaggeredEntrance(
          index: 1,
          child: Transform.translate(
            offset: const Offset(0, -18),
            child: Align(
            alignment: Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.86,
              child: GlassCard(
                borderRadius: 22,
                color: Colors.white.withValues(alpha: 0.88),
                borderColor: Colors.white.withValues(alpha: 0.96),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: AppTheme.emeraldPositive.withValues(
                              alpha: 0.12,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: HugeIcon(
                              icon: HugeIcons.strokeRoundedTick02,
                              color: AppTheme.emeraldPositive,
                              size: 13,
                              strokeWidth: 2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Total terdeteksi',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppTheme.slateText,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.deepInk.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(9999),
                            ),
                            child: const Text(
                              'Offline · Lokal',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppTheme.slateText,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        const Text(
                          'Rp 48.500',
                          style: TextStyle(
                            color: AppTheme.emeraldPositive,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.scaffoldBg,
                            borderRadius: BorderRadius.circular(9999),
                            border: Border.all(
                              color: AppTheme.deepInk.withValues(alpha: 0.08),
                            ),
                          ),
                          child: const Text(
                            'Makanan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppTheme.deepInk,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Divider(
                      height: 1,
                      color: AppTheme.deepInk.withValues(alpha: 0.07),
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 13,
                          color: AppTheme.mutedText,
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Tersimpan langsung di perangkat',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppTheme.mutedText,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Visual stage Slide 2: Kartu insight kaca AI monokrom + pemilih mode + privasi.
class OnboardingAiInsightStage extends StatelessWidget {
  const OnboardingAiInsightStage({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StaggeredEntrance(
          index: 0,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            // Pill mode Cepat | Thinking (monokrom, tanpa CTA gelap ganda)
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.68),
                borderRadius: BorderRadius.circular(9999),
                border: Border.all(color: Colors.white.withValues(alpha: 0.92)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.white,
                        borderRadius: BorderRadius.circular(9999),
                        border: Border.all(
                          color: AppTheme.deepInk.withValues(alpha: 0.08),
                        ),
                      ),
                      child: const Text(
                        'Cepat',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.deepInk,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const Flexible(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      child: Text(
                        'Thinking',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.slateText,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Badge Privasi Terjaga
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(9999),
                border: Border.all(color: Colors.white.withValues(alpha: 0.94)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 14,
                    color: AppTheme.deepInk,
                  ),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Privasi Terjaga',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppTheme.deepInk,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        ),
        const SizedBox(height: 12),
        StaggeredEntrance(
          index: 1,
          child: GlassCard(
            borderRadius: 24,
          color: Colors.white.withValues(alpha: 0.8),
          borderColor: Colors.white.withValues(alpha: 0.95),
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: AppTheme.deepInk.withValues(alpha: 0.06),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedFlash,
                        color: AppTheme.deepInk,
                        size: 13,
                        strokeWidth: 1.7,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Asisten Keuangan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppTheme.deepInk,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Flexible(
                    child: Text(
                      'Periode Aktif',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppTheme.mutedText,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Arus kasmu stabil. Menahan 1–2 transaksi di luar rencana menjaga target tabungan tetap aman.',
                style: TextStyle(
                  color: AppTheme.slateText,
                  fontSize: 12.5,
                  height: 1.48,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.deepInk.withValues(alpha: 0.07),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _InsightMetricRow(
                      label: 'Sisa jatah harian',
                      value: 'Rp 118.000',
                      highlight: true,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Divider(
                        height: 1,
                        color: AppTheme.deepInk.withValues(alpha: 0.07),
                      ),
                    ),
                    const _InsightMetricRow(
                      label: 'Pengeluaran minggu ini',
                      value: 'Rp 425.000',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const Row(
                children: [
                  HugeIcon(
                    icon: HugeIcons.strokeRoundedKey01,
                    color: AppTheme.slateText,
                    size: 13,
                    strokeWidth: 1.6,
                  ),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Mendukung API Key pribadi (BYOK)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppTheme.slateText,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          ),
        ),
        const SizedBox(height: 10),
        StaggeredEntrance(
          index: 2,
          child: Align(
            alignment: Alignment.centerRight,
            child: FractionallySizedBox(
            widthFactor: 0.88,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 9, 10, 9),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(9999),
                border: Border.all(color: Colors.white),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.deepInk.withValues(alpha: 0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const HugeIcon(
                    icon: HugeIcons.strokeRoundedBubbleChat,
                    color: AppTheme.slateText,
                    size: 14,
                    strokeWidth: 1.6,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Cek sisa jatah aman sampai gajian',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppTheme.deepInk,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: AppTheme.deepInk.withValues(alpha: 0.06),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedArrowUp02,
                        color: AppTheme.deepInk,
                        size: 13,
                        strokeWidth: 1.8,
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
    );
  }
}

/// Visual stage Slide 3: 3 kartu pratinjau strategi Smart Financial Planner bertingkat.
class OnboardingPlannerTiersStage extends StatelessWidget {
  const OnboardingPlannerTiersStage({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const StaggeredEntrance(
          index: 0,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: _SecondaryTierCard(
              title: 'Proteksi',
              subtitle: 'Dana darurat 10 bln',
              dailyAmount: 'Rp 92.000/hari',
              savingsRate: 'Tabungan 28%',
            ),
          ),
        ),
        const SizedBox(height: 10),
        // Kartu unggulan Seimbang
        StaggeredEntrance(
          index: 1,
          child: GlassCard(
            borderRadius: 22,
          color: Colors.white.withValues(alpha: 0.95),
          borderColor: AppTheme.deepInk.withValues(alpha: 0.14),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Seimbang',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppTheme.deepInk,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.deepInk,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: const Text(
                        'Paling Cocok',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    'Jatah harian aman',
                    style: TextStyle(
                      color: AppTheme.slateText,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    'Rp 115.000/hari',
                    style: TextStyle(
                      color: AppTheme.emeraldPositive,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Divider(
                  height: 1,
                  color: AppTheme.deepInk.withValues(alpha: 0.07),
                ),
              ),
              const Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 4,
                children: [
                  _MiniStatPair(label: 'Dana darurat', value: '12 bln'),
                  _MiniStatPair(label: 'Tabungan', value: '22%'),
                ],
              ),
            ],
          ),
          ),
        ),
        const SizedBox(height: 10),
        const StaggeredEntrance(
          index: 2,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: _SecondaryTierCard(
              title: 'Akselerasi',
              subtitle: 'Dana darurat 7 bln',
              dailyAmount: 'Rp 84.000/hari',
              savingsRate: 'Tabungan 35%',
            ),
          ),
        ),
      ],
    );
  }
}

class _SecondaryTierCard extends StatelessWidget {
  const _SecondaryTierCard({
    required this.title,
    required this.subtitle,
    required this.dailyAmount,
    required this.savingsRate,
  });

  final String title;
  final String subtitle;
  final String dailyAmount;
  final String savingsRate;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderRadius: 18,
      color: Colors.white.withValues(alpha: 0.68),
      borderColor: Colors.white.withValues(alpha: 0.9),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.slateText,
                    fontSize: 11.5,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  dailyAmount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  savingsRate,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.mutedText,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStatPair extends StatelessWidget {
  const _MiniStatPair({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppTheme.slateText, fontSize: 11.5),
          ),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReceiptItemRow extends StatelessWidget {
  const _ReceiptItemRow({
    required this.label,
    required this.amount,
    this.muted = false,
    this.bold = false,
  });

  final String label;
  final String amount;
  final bool muted;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final color = muted ? AppTheme.slateText : AppTheme.deepInk;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: bold ? 10.5 : 10,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            amount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: color,
              fontSize: bold ? 11 : 10,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

class _InsightMetricRow extends StatelessWidget {
  const _InsightMetricRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.slateText,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: highlight ? AppTheme.emeraldPositive : AppTheme.deepInk,
              fontSize: highlight ? 15 : 14,
              fontWeight: highlight ? FontWeight.w700 : FontWeight.w600,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

/// Menggambar 4 siku putih monokrom khas viewfinder Frosted Optical Studio.
class _CornerBracketPainter extends CustomPainter {
  const _CornerBracketPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2.2
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;

    const arm = 16.0;
    const r = 4.0;
    final w = size.width;
    final h = size.height;

    // Kiri atas
    canvas.drawPath(
      Path()
        ..moveTo(0, arm)
        ..lineTo(0, r)
        ..quadraticBezierTo(0, 0, r, 0)
        ..lineTo(arm, 0),
      paint,
    );
    // Kanan atas
    canvas.drawPath(
      Path()
        ..moveTo(w - arm, 0)
        ..lineTo(w - r, 0)
        ..quadraticBezierTo(w, 0, w, r)
        ..lineTo(w, arm),
      paint,
    );
    // Kiri bawah
    canvas.drawPath(
      Path()
        ..moveTo(0, h - arm)
        ..lineTo(0, h - r)
        ..quadraticBezierTo(0, h, r, h)
        ..lineTo(arm, h),
      paint,
    );
    // Kanan bawah
    canvas.drawPath(
      Path()
        ..moveTo(w - arm, h)
        ..lineTo(w - r, h)
        ..quadraticBezierTo(w, h, w, h - r)
        ..lineTo(w, h - arm),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
