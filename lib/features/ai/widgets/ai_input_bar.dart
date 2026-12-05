import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Input melayang di bawah: kirim pertanyaan atau hentikan proses.
class AiInputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isLoading;
  final ValueChanged<String> onSubmit;
  final VoidCallback onStop;

  const AiInputBar({
    super.key,
    required this.controller,
    required this.isLoading,
    required this.onSubmit,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.fromLTRB(18, 7, 7, 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.9),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.deepInk.withValues(alpha: 0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child:
                  isLoading
                      ? const Text(
                        'Menyusun analisis...',
                        key: Key('ai_streaming_placeholder'),
                        style: TextStyle(
                          color: AppTheme.mutedText,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                        ),
                      )
                      : TextField(
                        key: const Key('ai_input_field'),
                        controller: controller,
                        textInputAction: TextInputAction.send,
                        onSubmitted: onSubmit,
                        maxLines: 1,
                        style: const TextStyle(
                          color: AppTheme.deepInk,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                        ),
                        cursorColor: AppTheme.electricCobalt,
                        decoration: const InputDecoration.collapsed(
                          hintText: 'Tanya pengeluaran atau cashflow...',
                          hintStyle: TextStyle(
                            color: AppTheme.slateText,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
            ),
            const SizedBox(width: 8),
            if (isLoading)
              _StopPill(onTap: onStop)
            else
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, _) {
                  final enabled = value.text.trim().isNotEmpty;
                  return _SendButton(
                    enabled: enabled,
                    onTap: enabled ? () => onSubmit(controller.text) : null,
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback? onTap;

  const _SendButton({required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Kirim pertanyaan',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('ai_send_button'),
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color:
                  enabled
                      ? AppTheme.deepInk
                      : AppTheme.deepInk.withValues(alpha: 0.35),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: HugeIcon(
                icon: HugeIcons.strokeRoundedArrowUp02,
                color: AppTheme.white,
                size: 18,
                strokeWidth: 1.8,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StopPill extends StatelessWidget {
  final VoidCallback onTap;

  const _StopPill({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Hentikan permintaan',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('ai_stop_button'),
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Container(
            height: 36,
            padding: const EdgeInsets.fromLTRB(14, 10, 16, 10),
            decoration: BoxDecoration(
              color: AppTheme.deepInk,
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StopSquare(),
                SizedBox(width: 7),
                Text(
                  'Stop',
                  style: TextStyle(
                    color: AppTheme.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StopSquare extends StatelessWidget {
  const _StopSquare();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
