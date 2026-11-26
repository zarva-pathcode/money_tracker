import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import '../widgets/scan_confidence_badge.dart';

/// Kartu hero total belanja: nominal besar (editable inline) +
/// badge confidence + kartu merchant yang jadi catatan otomatis.
///
/// Mode edit dikelola internal; hasil edit dilaporkan via [onAmountEdited].
class ScanTotalHero extends StatefulWidget {
  final double? detectedTotal;
  final String? merchant;
  final bool hasError;
  final bool hasText;
  final ValueChanged<double> onAmountEdited;

  const ScanTotalHero({
    super.key,
    required this.detectedTotal,
    required this.merchant,
    required this.hasError,
    required this.hasText,
    required this.onAmountEdited,
  });

  @override
  State<ScanTotalHero> createState() => _ScanTotalHeroState();
}

class _ScanTotalHeroState extends State<ScanTotalHero> {
  final _amountController = TextEditingController();
  bool _editingAmount = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _startEditing() {
    _amountController.text = widget.detectedTotal!.toInt().toString();
    setState(() => _editingAmount = true);
  }

  void _confirmEditing() {
    final val = double.tryParse(_amountController.text);
    if (val != null && val > 0) {
      widget.onAmountEdited(val);
      setState(() => _editingAmount = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final primary = Theme.of(context).primaryColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.07),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Total Belanja",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[500],
                  fontWeight: FontWeight.w600,
                ),
              ),
              ScanConfidenceBadge(
                hasError: widget.hasError,
                hasTotal: widget.detectedTotal != null,
                hasText: widget.hasText,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (_editingAmount) ...[
                Expanded(
                  child: TextField(
                    controller: _amountController,
                    autofocus: true,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      color: primary,
                    ),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      isDense: true,
                    ),
                  ),
                ),
                InkWell(
                  onTap: _confirmEditing,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.green[50],
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      color: Colors.green[700],
                      size: 20,
                    ),
                  ),
                ),
              ] else ...[
                Expanded(
                  child: Text(
                    widget.detectedTotal != null
                        ? currency.format(widget.detectedTotal)
                        : "Rp 0",
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      color: widget.detectedTotal != null
                          ? Colors.black87
                          : Colors.red[600],
                    ),
                  ),
                ),
                if (widget.detectedTotal != null)
                  InkWell(
                    onTap: _startEditing,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.edit_rounded,
                        color: Colors.grey[600],
                        size: 16,
                      ),
                    ),
                  ),
              ],
            ],
          ),
          // Nama toko terdeteksi (jadi catatan otomatis)
          if (widget.merchant != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  FaIcon(
                    FontAwesomeIcons.store,
                    size: 14,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Toko terdeteksi',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[500],
                          ),
                        ),
                        Text(
                          widget.merchant!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.black87,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green[50],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Jadi catatan',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.green[700],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    )
        .animate()
        .fadeIn(delay: 80.ms, duration: 350.ms, curve: Curves.easeOut)
        .slideY(
          begin: 0.1,
          end: 0,
          delay: 80.ms,
          duration: 350.ms,
          curve: Curves.easeOutQuad,
        );
  }
}
