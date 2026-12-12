import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/utils/formatters.dart';

/// Bottom sheet Filter & Urutkan bergaya Floating Frosted Glass (Sheet 13).
class FilterBottomSheet extends StatefulWidget {
  const FilterBottomSheet({super.key});

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  SortFilter? _tempSort;
  final TextEditingController _minController = TextEditingController();
  final TextEditingController _maxController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final provider = Provider.of<ExpenseProvider>(context, listen: false);
    _tempSort = provider.selectedSortFilter;
    if (provider.minAmount != null) {
      _minController.text = provider.minAmount!.toStringAsFixed(0);
    }
    if (provider.maxAmount != null) {
      _maxController.text = provider.maxAmount!.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppGlassSheet(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppGlassSheet.headerRow(
              title: const Text(
                'Filter & Urutkan',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.deepInk,
                ),
              ),
              trailing: InkWell(
                onTap: _resetFilter,
                borderRadius: BorderRadius.circular(12),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Text(
                    'Reset',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.electricCobalt,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Urutkan',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.slateText,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildSortChip('Terbaru', SortFilter.newest),
                _buildSortChip('Terlama', SortFilter.oldest),
                _buildSortChip('Terbesar', SortFilter.largest),
                _buildSortChip('Terkecil', SortFilter.smallest),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Rentang Nominal',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.slateText,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildAmountField(
                    controller: _minController,
                    label: 'Minimal',
                    hint: '0',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildAmountField(
                    controller: _maxController,
                    label: 'Maksimal',
                    hint: 'Tanpa batas',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _buildRangeShortcut('< 50rb', 0, 50000),
                const SizedBox(width: 8),
                _buildRangeShortcut('50rb - 200rb', 50000, 200000),
                const SizedBox(width: 8),
                _buildRangeShortcut('> 200rb', 200000, null),
              ],
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _applyFilter,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.electricCobalt,
                  foregroundColor: AppTheme.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text(
                  'Terapkan Filter',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _resetFilter() {
    setState(() {
      _tempSort = SortFilter.newest;
      _minController.clear();
      _maxController.clear();
    });
  }

  void _applyFilter() {
    final provider = Provider.of<ExpenseProvider>(context, listen: false);
    if (_tempSort != null) provider.setSortFilter(_tempSort!);
    final min = double.tryParse(_minController.text.replaceAll('.', ''));
    final max = double.tryParse(_maxController.text.replaceAll('.', ''));
    provider.setPriceRange(min, max);
    Navigator.pop(context);
  }

  Widget _buildSortChip(String label, SortFilter value) {
    final isSelected = _tempSort == value;
    return InkWell(
      onTap: () => setState(() => _tempSort = value),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color:
              isSelected
                  ? AppTheme.deepInk
                  : Colors.white.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? AppTheme.white : AppTheme.deepInk,
          ),
        ),
      ),
    );
  }

  Widget _buildAmountField({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.deepInk.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: AppTheme.slateText,
            ),
          ),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.deepInk,
              fontFeatures: AppTheme.tabularFigures,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
              contentPadding: const EdgeInsets.only(top: 3),
              prefixText: 'Rp ',
              prefixStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.slateText,
              ),
              hintText: hint,
              hintStyle: const TextStyle(
                fontSize: 13,
                color: AppTheme.mutedText,
              ),
            ),
            onChanged: (value) {
              final formatted = Formatters.formatNumberInput(value);
              if (formatted != value) {
                controller.value = TextEditingValue(
                  text: formatted,
                  selection: TextSelection.collapsed(offset: formatted.length),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRangeShortcut(String label, double min, double? max) {
    final minStr =
        min > 0 ? Formatters.formatNumberInput(min.toInt().toString()) : '';
    final maxStr =
        max != null ? Formatters.formatNumberInput(max.toInt().toString()) : '';
    final isActive =
        _minController.text == minStr && _maxController.text == maxStr;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _minController.text = minStr;
            _maxController.text = maxStr;
          });
        },
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
          decoration: BoxDecoration(
            color:
                isActive
                    ? AppTheme.electricCobalt.withValues(alpha: 0.12)
                    : Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(15),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                color: isActive ? AppTheme.electricCobalt : AppTheme.slateText,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
