import 'package:flutter/material.dart';
import 'package:money_tracker/themes/app_theme.dart';

import 'ai_thread_parts.dart';

/// State loading: bubble pertanyaan + kartu analisis dengan skeleton.
class AiLoadingView extends StatelessWidget {
  final String prompt;

  const AiLoadingView({super.key, required this.prompt});

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const ValueKey('ai_loading_view'),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      children: [
        AiUserBubble(text: prompt),
        const SizedBox(height: 16),
        AiCardSurface(
          fillColor: Colors.white.withValues(alpha: 0.68),
          borderColor: Colors.white.withValues(alpha: 0.85),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  _PulseDot(),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Menganalisis transaksi periode ini...',
                      style: TextStyle(
                        color: AppTheme.slateText,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Pengeluaran minggu ke-3 tercatat lebih tinggi dibanding '
                'rata-rata mingguanmu, terutama dari pos Makanan dan '
                'Transportasi...',
                style: TextStyle(
                  color: AppTheme.deepInk,
                  fontSize: 14,
                  height: 21 / 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 12),
              const _SkeletonLine(fraction: 1.0, opacity: 0.08),
              const SizedBox(height: 8),
              const _SkeletonLine(fraction: 0.8, opacity: 0.06),
              const SizedBox(height: 8),
              const _SkeletonLine(fraction: 0.54, opacity: 0.045),
              const SizedBox(height: 8),
              Container(
                height: 62,
                decoration: BoxDecoration(
                  color: AppTheme.deepInk.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PulseDot extends StatelessWidget {
  const _PulseDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: AppTheme.deepInk,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _SkeletonLine extends StatelessWidget {
  final double fraction;
  final double opacity;

  const _SkeletonLine({required this.fraction, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: fraction,
      child: Container(
        height: 10,
        decoration: BoxDecoration(
          color: AppTheme.deepInk.withValues(alpha: opacity),
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}
