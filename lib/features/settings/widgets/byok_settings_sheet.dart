import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:provider/provider.dart';

import '../../../models/byok_config.dart';
import '../../../providers/byok_provider.dart';
import '../../../themes/app_theme.dart';

/// Membuka konfigurasi BYOK. Mengembalikan `true` bila data disimpan/dihapus.
Future<bool?> showByokSettingsSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => const _ByokSettingsSheet(),
  );
}

class _ByokSettingsSheet extends StatefulWidget {
  const _ByokSettingsSheet();

  @override
  State<_ByokSettingsSheet> createState() => _ByokSettingsSheetState();
}

class _ByokSettingsSheetState extends State<_ByokSettingsSheet> {
  final TextEditingController _keyController = TextEditingController();
  final TextEditingController _modelController = TextEditingController();
  ByokProviderType _provider = ByokProviderType.none;
  bool _showKey = false;
  String? _localError;

  @override
  void initState() {
    super.initState();
    final config = context.read<ByokProvider>().config;
    _provider = config.provider;
    _keyController.text = config.apiKey;
    _modelController.text = config.customModel;
  }

  @override
  void dispose() {
    _keyController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  ByokConfig _draft() {
    return ByokConfig(
      provider: _provider,
      apiKey: _keyController.text.trim(),
      customModel: _modelController.text.trim(),
    );
  }

  bool _validate() {
    if (_provider == ByokProviderType.none) {
      setState(() => _localError = null);
      return true;
    }
    if (_keyController.text.trim().isEmpty) {
      setState(() => _localError = 'Isi API key pribadi terlebih dahulu.');
      return false;
    }
    setState(() => _localError = null);
    return true;
  }

  Future<void> _verify() async {
    if (!_validate()) return;
    if (_provider == ByokProviderType.none) {
      setState(() => _localError = 'Pilih provider Gemini atau OpenRouter.');
      return;
    }
    await context.read<ByokProvider>().verify(_draft());
  }

  Future<void> _save() async {
    if (!_validate()) return;
    final provider = context.read<ByokProvider>();
    final saved = await provider.save(_draft());
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop(true);
    } else {
      setState(
        () =>
            _localError =
                provider.errorMessage ?? 'Kunci gagal disimpan. Coba lagi.',
      );
    }
  }

  Future<void> _clear() async {
    final provider = context.read<ByokProvider>();
    final cleared = await provider.clear();
    if (!mounted) return;
    if (cleared) {
      Navigator.of(context).pop(true);
    } else {
      setState(
        () =>
            _localError =
                provider.errorMessage ?? 'Kunci gagal dihapus. Coba lagi.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final byok = context.watch<ByokProvider>();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFFF9FAFC),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: Colors.white, width: 1.2)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.deepInk.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Kunci API Pribadi',
                  style: TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pakai kuota provider pribadimu untuk chat dan scan struk.',
                  style: TextStyle(
                    color: AppTheme.slateText,
                    fontSize: 12.5,
                    height: 18 / 12.5,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Provider',
                  style: TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final type in ByokProviderType.values)
                      _ProviderPill(
                        key: Key('byok_provider_${type.name}'),
                        label: _providerLabel(type),
                        selected: _provider == type,
                        onTap:
                            () => setState(() {
                              _provider = type;
                              _localError = null;
                            }),
                      ),
                  ],
                ),
                if (_provider != ByokProviderType.none) ...[
                  const SizedBox(height: 18),
                  TextField(
                    key: const Key('byok_api_key_field'),
                    controller: _keyController,
                    obscureText: !_showKey,
                    autocorrect: false,
                    enableSuggestions: false,
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      labelText: 'API Key',
                      hintText: 'Tempel kunci dari provider',
                      filled: true,
                      fillColor: AppTheme.white,
                      suffixIcon: IconButton(
                        key: const Key('byok_toggle_key_visibility'),
                        onPressed: () => setState(() => _showKey = !_showKey),
                        tooltip:
                            _showKey ? 'Sembunyikan kunci' : 'Tampilkan kunci',
                        icon: HugeIcon(
                          icon:
                              _showKey
                                  ? HugeIcons.strokeRoundedViewOff
                                  : HugeIcons.strokeRoundedView,
                          color: AppTheme.slateText,
                          size: 18,
                        ),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: AppTheme.deepInk.withValues(alpha: 0.12),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: AppTheme.deepInk.withValues(alpha: 0.12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('byok_model_field'),
                    controller: _modelController,
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      labelText: 'Model Kustom (opsional)',
                      hintText: 'Kosongkan untuk model default',
                      helperText:
                          'Boleh dikosongkan. Isi hanya jika tahu nama model provider.',
                      helperMaxLines: 2,
                      filled: true,
                      fillColor: AppTheme.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: AppTheme.deepInk.withValues(alpha: 0.12),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: AppTheme.deepInk.withValues(alpha: 0.12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      key: const Key('byok_verify_button'),
                      onPressed: byok.isVerifying ? null : _verify,
                      icon:
                          byok.isVerifying
                              ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                              : HugeIcon(
                                icon: HugeIcons.strokeRoundedLink01,
                                size: 16,
                                color: AppTheme.deepInk,
                              ),
                      label: const Text('Tes Koneksi'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.deepInk,
                        side: BorderSide(
                          color: AppTheme.deepInk.withValues(alpha: 0.16),
                        ),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  if (byok.verifyResult != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      byok.verifyResult!.message,
                      key: const Key('byok_verify_feedback'),
                      style: TextStyle(
                        color:
                            byok.verifyResult!.valid
                                ? AppTheme.emeraldPositive
                                : AppTheme.redDanger,
                        fontSize: 12.5,
                        height: 18 / 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
                if (_localError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _localError!,
                    key: const Key('byok_local_error'),
                    style: const TextStyle(
                      color: AppTheme.redDanger,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  key: const Key('byok_save_button'),
                  onPressed: byok.isSaving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.deepInk,
                    foregroundColor: AppTheme.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: const StadiumBorder(),
                  ),
                  child:
                      byok.isSaving
                          ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.white,
                            ),
                          )
                          : const Text(
                            'Simpan',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                ),
                if (byok.isActive || _provider != ByokProviderType.none) ...[
                  const SizedBox(height: 6),
                  TextButton(
                    key: const Key('byok_clear_button'),
                    onPressed: byok.isSaving ? null : _clear,
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.redDanger,
                    ),
                    child: const Text('Hapus Kunci'),
                  ),
                ],
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.white.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.deepInk.withValues(alpha: 0.06),
                    ),
                  ),
                  child: Text(
                    'Kunci disimpan terenkripsi di perangkatmu dan tidak pernah '
                    'disimpan di server kami. Mengaktifkan kunci pribadi '
                    'menghapus batas kuota harian.',
                    style: TextStyle(
                      color: AppTheme.slateText.withValues(alpha: 0.95),
                      fontSize: 12,
                      height: 18 / 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _providerLabel(ByokProviderType type) {
    return switch (type) {
      ByokProviderType.none => 'Default Aplikasi',
      ByokProviderType.gemini => 'Gemini Pribadi',
      ByokProviderType.openrouter => 'OpenRouter Pribadi',
    };
  }
}

class _ProviderPill extends StatelessWidget {
  const _ProviderPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color:
                  selected
                      ? AppTheme.deepInk
                      : AppTheme.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color:
                    selected
                        ? AppTheme.deepInk
                        : AppTheme.deepInk.withValues(alpha: 0.12),
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? AppTheme.white : AppTheme.deepInk,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
