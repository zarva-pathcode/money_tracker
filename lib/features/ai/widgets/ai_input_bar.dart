import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/ai_prompt_guard.dart';

import 'ai_mode_segmented_switch.dart';
import 'ai_quota_ring_badge.dart';

/// Composer dock terpadu di bawah layar: input pertanyaan, pemilih mode,
/// indikator kuota circular, dan tombol kirim/hentikan.
class AiInputBar extends StatefulWidget {
  final TextEditingController controller;
  final bool isLoading;
  final AiChatMode mode;
  final ValueChanged<AiChatMode> onModeChanged;
  final bool isByok;
  final int? remainingQuota;
  final int? quotaLimit;
  final int? quotaReferenceMax;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String> onSubmit;
  final VoidCallback onStop;

  const AiInputBar({
    super.key,
    required this.controller,
    required this.isLoading,
    required this.mode,
    required this.onModeChanged,
    required this.isByok,
    this.remainingQuota,
    this.quotaLimit,
    this.quotaReferenceMax,
    this.onChanged,
    required this.onSubmit,
    required this.onStop,
  });

  @override
  State<AiInputBar> createState() => _AiInputBarState();
}

class _AiInputBarState extends State<AiInputBar> {
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (_isFocused == _focusNode.hasFocus) return;
    setState(() => _isFocused = _focusNode.hasFocus);
  }

  @override
  Widget build(BuildContext context) {
    final borderColor =
        _isFocused
            ? AppTheme.deepInk.withValues(alpha: 0.24)
            : Colors.white.withValues(alpha: 0.94);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.82),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: borderColor, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: AppTheme.deepInk.withValues(alpha: 0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  'Menyusun analisis...',
                  key: Key('ai_streaming_placeholder'),
                  style: TextStyle(
                    color: AppTheme.mutedText,
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              )
            else
              TextField(
                key: const Key('ai_input_field'),
                controller: widget.controller,
                focusNode: _focusNode,
                textInputAction: TextInputAction.send,
                onSubmitted: widget.onSubmit,
                onChanged: widget.onChanged,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(AiPromptGuard.maxLength),
                ],
                minLines: 1,
                maxLines: 4,
                style: const TextStyle(
                  color: AppTheme.deepInk,
                  fontSize: 14,
                  height: 20 / 14,
                  fontWeight: FontWeight.w400,
                ),
                cursorColor: AppTheme.electricCobalt,
                // Override eksplisit agar border & fill dari AppTheme tidak bocor.
                decoration: const InputDecoration(
                  hintText: 'Tanya pengeluaran atau cashflow...',
                  hintStyle: TextStyle(
                    color: AppTheme.slateText,
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                  filled: false,
                  fillColor: Colors.transparent,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 4),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                ),
              ),
            if (!widget.isLoading) _buildInputMeta(context),
            const SizedBox(height: 10),
            _buildActionRow(context),
          ],
        ),
      ),
    );
  }

  Widget _buildInputMeta(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: widget.controller,
      builder: (context, value, _) {
        if (value.text.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${value.text.length}/${AiPromptGuard.maxLength}',
              key: const Key('ai_input_counter'),
              style: const TextStyle(
                color: AppTheme.mutedText,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionRow(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final modeSwitch = AiModeSegmentedSwitch(
      mode: widget.mode,
      onModeChanged: widget.onModeChanged,
    );
    final quotaBadge = AiQuotaRingBadge(
      key: const Key('ai_mode_status'),
      isByok: widget.isByok,
      remainingQuota: widget.remainingQuota,
      quotaLimit: widget.quotaLimit,
      quotaReferenceMax: widget.quotaReferenceMax,
    );
    final actionButton =
        widget.isLoading
            ? _StopPill(onTap: widget.onStop)
            : ValueListenableBuilder<TextEditingValue>(
              valueListenable: widget.controller,
              builder: (context, value, _) {
                final enabled = value.text.isNotEmpty;
                return _SendButton(
                  enabled: enabled,
                  onTap: enabled ? () => widget.onSubmit(widget.controller.text) : null,
                );
              },
            );

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 285 || textScale > 1.35;
        if (!compact) {
          return Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: modeSwitch,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              quotaBadge,
              const SizedBox(width: 8),
              actionButton,
            ],
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: modeSwitch,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [quotaBadge, actionButton],
            ),
          ],
        );
      },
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
            width: 38,
            height: 38,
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
            padding: const EdgeInsets.fromLTRB(14, 8, 16, 8),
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
