import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// State idle: sapaan, penjelasan singkat, dan quick prompt yang bisa diklik.
class AiIdleView extends StatelessWidget {
  final ValueChanged<String> onPromptSelected;

  const AiIdleView({super.key, required this.onPromptSelected});

  static const List<String> prompts = [
    'Kenapa pengeluaran minggu ini naik?',
    'Berapa sisa jatah aman sampai gajian?',
    'Kategori mana yang paling bisa dihemat?',
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: const ValueKey('ai_idle_view'),
      padding: const EdgeInsets.fromLTRB(20, 34, 20, 24),
      child: Column(
        children: [
          const _GreetingEmblem(),
          const SizedBox(height: 18),
          const Text(
            'Ada yang ingin dicek hari ini?',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.deepInk,
              fontSize: 20,
              height: 25 / 20,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 296),
            child: const Text(
              'Tanya ringkasan pengeluaran, pos terbesar, atau sisa jatah '
              'aman sampai gajian.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.slateText,
                fontSize: 13,
                height: 19 / 13,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(height: 36),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Saran pertanyaan',
              style: TextStyle(
                color: AppTheme.mutedText,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.1,
              ),
            ),
          ),
          const SizedBox(height: 10),
          for (var index = 0; index < prompts.length; index++)
            Padding(
              padding: EdgeInsets.only(
                bottom: index == prompts.length - 1 ? 0 : 10,
              ),
              child: _PromptPill(
                key: Key('ai_prompt_$index'),
                text: prompts[index],
                onTap: () => onPromptSelected(prompts[index]),
              ),
            ),
        ],
      ),
    );
  }
}

class _GreetingEmblem extends StatelessWidget {
  const _GreetingEmblem();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.white, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppTheme.deepInk.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: const Center(
        child: HugeIcon(
          icon: HugeIcons.strokeRoundedAnalytics01,
          color: AppTheme.deepInk,
          size: 22,
          strokeWidth: 1.9,
        ),
      ),
    );
  }
}

class _PromptPill extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const _PromptPill({super.key, required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: text,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            constraints: const BoxConstraints(minHeight: 47),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.64),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.82)),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.deepInk.withValues(alpha: 0.031),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    text,
                    style: const TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowRight02,
                  color: AppTheme.slateText,
                  size: 16,
                  strokeWidth: 1.5,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
