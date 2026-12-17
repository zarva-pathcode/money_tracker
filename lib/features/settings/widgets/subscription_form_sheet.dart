import 'package:flutter/material.dart';
import 'package:money_tracker/models/subscription.dart';
import 'package:money_tracker/services/subscription_service.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/utils/formatters.dart';
import 'package:money_tracker/utils/money_amount_validator.dart';

class SubscriptionFormSheet extends StatefulWidget {
  final Subscription? initial;
  final Future<void> Function(Subscription) onSubmit;

  const SubscriptionFormSheet({
    super.key,
    this.initial,
    required this.onSubmit,
  });

  @override
  State<SubscriptionFormSheet> createState() => _SubscriptionFormSheetState();
}

class _SubscriptionFormSheetState extends State<SubscriptionFormSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late String _category;
  late SubscriptionFrequency _frequency;
  late DateTime _nextDueDate;
  late bool _reminderEnabled;
  bool _dateTouched = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    final now = DateTime.now();
    _titleController = TextEditingController(text: initial?.title ?? '');
    _amountController = TextEditingController(
      text:
          initial == null
              ? ''
              : Formatters.formatNumberInput(initial.amount.round().toString()),
    );
    _category = initial?.category ?? 'Hiburan';
    _frequency = initial?.frequency ?? SubscriptionFrequency.monthly;
    _nextDueDate =
        initial?.nextDueDate ??
        SubscriptionService.addMonth(now, anchorDay: now.day);
    _reminderEnabled = initial?.reminderEnabled ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextDueDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _nextDueDate = picked;
        _dateTouched = true;
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final title = _titleController.text.trim();
    final amount = Formatters.parseFormattedNumber(_amountController.text);
    if (title.isEmpty) {
      setState(() => _error = 'Nama langganan wajib diisi');
      return;
    }
    final amountError = MoneyAmountValidator.validatePositive(
      amount,
      emptyMessage: 'Nominal harus lebih dari 0',
    );
    if (amountError != null) {
      setState(() => _error = amountError);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final initial = widget.initial;
    final preserveAnchor = initial != null && !_dateTouched;
    final subscription = Subscription(
      key: initial?.key ?? SubscriptionService.normalizeKey(title),
      title: title,
      category: _category,
      amount: amount,
      frequency: _frequency,
      nextDueDate: _nextDueDate,
      anchorDay: preserveAnchor ? initial.anchorDay : _nextDueDate.day,
      anchorMonth: preserveAnchor ? initial.anchorMonth : _nextDueDate.month,
      reminderEnabled: _reminderEnabled,
      isActive: initial?.isActive ?? true,
      isConfirmed: true,
      isIgnored: false,
      source: initial?.source ?? SubscriptionSource.manual,
      lastPaidAt: initial?.lastPaidAt,
    );

    try {
      await widget.onSubmit(subscription);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal menyimpan langganan. Coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initial != null;
    return AppGlassSheet(
      maxHeightFraction: 0.94,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isEdit ? 'Edit Langganan' : 'Tambah Langganan',
              style: const TextStyle(
                color: AppTheme.deepInk,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Catat tagihan rutin agar tidak terlewat.',
              style: TextStyle(color: AppTheme.slateText, fontSize: 12.5),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('subscription_form_title'),
              controller: _titleController,
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 14, color: AppTheme.deepInk),
              decoration: const InputDecoration(
                labelText: 'Nama langganan',
                hintText: 'Contoh: Netflix',
                filled: true,
                fillColor: AppTheme.white,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('subscription_form_amount'),
              controller: _amountController,
              keyboardType: TextInputType.number,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.deepInk,
                fontFeatures: AppTheme.tabularFigures,
              ),
              decoration: const InputDecoration(
                labelText: 'Nominal',
                prefixText: 'Rp ',
                filled: true,
                fillColor: AppTheme.white,
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Kategori',
                filled: true,
                fillColor: AppTheme.white,
              ),
              items:
                  Constants.manualExpenseCategories
                      .map(
                        (category) => DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        ),
                      )
                      .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _category = value);
              },
            ),
            const SizedBox(height: 16),
            const Text(
              'Frekuensi',
              style: TextStyle(
                color: AppTheme.deepInk,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  key: const Key('subscription_form_frequency_monthly'),
                  label: const Text('Bulanan'),
                  selected: _frequency == SubscriptionFrequency.monthly,
                  onSelected:
                      (_) => setState(
                        () => _frequency = SubscriptionFrequency.monthly,
                      ),
                ),
                ChoiceChip(
                  key: const Key('subscription_form_frequency_yearly'),
                  label: const Text('Tahunan'),
                  selected: _frequency == SubscriptionFrequency.yearly,
                  onSelected:
                      (_) => setState(
                        () => _frequency = SubscriptionFrequency.yearly,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            InkWell(
              key: const Key('subscription_form_date'),
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(16),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Tagihan berikutnya',
                  filled: true,
                  fillColor: AppTheme.white,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 16,
                      color: AppTheme.slateText,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        Formatters.formatDate(_nextDueDate),
                        style: const TextStyle(
                          color: AppTheme.deepInk,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              key: const Key('subscription_form_reminder'),
              contentPadding: EdgeInsets.zero,
              value: _reminderEnabled,
              onChanged: (value) => setState(() => _reminderEnabled = value),
              title: const Text(
                'Ingatkan saya (H-3 & H-0)',
                style: TextStyle(
                  color: AppTheme.deepInk,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: const Text(
                'Notifikasi pukul 09.00 waktu perangkat.',
                style: TextStyle(color: AppTheme.slateText, fontSize: 11),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(
                  color: AppTheme.redDanger,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                key: const Key('subscription_form_save'),
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.deepInk,
                  foregroundColor: AppTheme.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: Text(
                  _saving ? 'Menyimpan...' : 'Simpan',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}
