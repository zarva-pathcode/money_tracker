import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:provider/provider.dart';

import '../../../models/byok_config.dart';
import '../../../providers/byok_provider.dart';
import '../../../services/byok_key_detector.dart';
import '../../../shared/widgets/app_glass_sheet.dart';
import '../../../themes/app_theme.dart';

/// Membuka konfigurasi BYOK. Mengembalikan `true` bila data disimpan/dihapus.
Future<bool?> showByokSettingsSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppTheme.sheetSurface,
    barrierColor: AppTheme.sheetBarrier,
    shape: AppTheme.sheetShape,
    clipBehavior: Clip.antiAlias,
    builder: (sheetContext) => const _ByokSettingsSheet(),
  );
}

class _ByokSettingsSheet extends StatefulWidget {
  const _ByokSettingsSheet();

  @override
  State<_ByokSettingsSheet> createState() => _ByokSettingsSheetState();
}

class _ByokSettingsSheetState extends State<_ByokSettingsSheet> {
  static const List<ByokProviderType> _manualProviders = [
    ByokProviderType.gemini,
    ByokProviderType.openrouter,
    ByokProviderType.openai,
    ByokProviderType.deepseek,
    ByokProviderType.groq,
  ];

  final TextEditingController _keyController = TextEditingController();
  final TextEditingController _modelController = TextEditingController();
  ByokProviderType _provider = ByokProviderType.none;
  ByokDetectionResult _detection = const ByokDetectionResult(
    provider: null,
    isAmbiguous: true,
  );
  bool _manualOverride = false;
  bool _showManualSelector = false;
  bool _showKey = false;
  String _lastKeyText = '';
  String? _localError;

  @override
  void initState() {
    super.initState();
    final config = context.read<ByokProvider>().config;
    _provider = config.provider;
    _keyController.text = config.apiKey;
    _modelController.text = config.customModel;
    _lastKeyText = config.apiKey.trim();

    if (_lastKeyText.isNotEmpty) {
      _detection = ByokKeyDetector.detect(_lastKeyText);
      if (config.provider != ByokProviderType.none &&
          config.provider != _detection.provider) {
        _manualOverride = true;
      } else if (_detection.isAmbiguous) {
        _showManualSelector = true;
      }
    }
  }

  @override
  void dispose() {
    _keyController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  bool _isTotalKeyReplacement(String previous, String current) {
    if (previous.isEmpty || current.isEmpty) return false;
    if (current.startsWith(previous) || previous.startsWith(current)) {
      return false;
    }
    final minLen =
        previous.length < current.length ? previous.length : current.length;
    var commonPrefix = 0;
    while (commonPrefix < minLen &&
        previous[commonPrefix] == current[commonPrefix]) {
      commonPrefix++;
    }
    return commonPrefix < 4;
  }

  void _onKeyChanged(String raw) {
    final trimmed = raw.trim();
    setState(() {
      _localError = null;
      if (trimmed.isEmpty) {
        _manualOverride = false;
        _provider = ByokProviderType.none;
        _showManualSelector = false;
        _detection = const ByokDetectionResult(
          provider: null,
          isAmbiguous: true,
        );
        _lastKeyText = '';
        return;
      }

      if (_manualOverride && _isTotalKeyReplacement(_lastKeyText, trimmed)) {
        _manualOverride = false;
      }

      final result = ByokKeyDetector.detect(trimmed);
      _detection = result;
      if (!_manualOverride) {
        _provider = result.provider ?? ByokProviderType.none;
        _showManualSelector = result.isAmbiguous;
      }
      _lastKeyText = trimmed;
    });
  }

  void _selectManualProvider(ByokProviderType type) {
    setState(() {
      _provider = type;
      _manualOverride = true;
      _localError = null;
    });
  }

  ByokConfig _draft() {
    return ByokConfig(
      provider: _provider,
      apiKey: _keyController.text.trim(),
      customModel: _modelController.text.trim(),
    );
  }

  bool _validate() {
    if (_keyController.text.trim().isEmpty) {
      setState(() => _localError = 'Isi API key pribadi terlebih dahulu.');
      return false;
    }
    if (_provider == ByokProviderType.none) {
      setState(() {
        _showManualSelector = true;
        _localError = 'Pilih provider secara manual terlebih dahulu.';
      });
      return false;
    }
    setState(() => _localError = null);
    return true;
  }

  Future<void> _verify() async {
    if (!_validate()) return;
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

  String _detectionStatusText() {
    if (_lastKeyText.isEmpty) {
      return _manualOverride && _provider != ByokProviderType.none
          ? 'Provider: ${_provider.displayName}'
          : 'Tempel API key untuk deteksi otomatis';
    }
    if (_manualOverride && _provider != ByokProviderType.none) {
      return 'Provider: ${_provider.displayName}';
    }
    if (!_detection.isAmbiguous && _provider != ByokProviderType.none) {
      return 'Terdeteksi: ${_provider.displayName}';
    }
    if (_detection.provider != null) {
      return 'Diduga ${_detection.provider!.displayName} · Pilih provider secara manual';
    }
    return 'Pilih provider secara manual';
  }

  @override
  Widget build(BuildContext context) {
    final byok = context.watch<ByokProvider>();
    final hasKey = _keyController.text.trim().isNotEmpty;
    final showClearAction =
        byok.isActive || _provider != ByokProviderType.none || hasKey;
    final isCertain =
        hasKey &&
        !_detection.isAmbiguous &&
        !_manualOverride &&
        _provider != ByokProviderType.none;

    return AppGlassSheet(
      maxHeightFraction: 0.92,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
            const SizedBox(height: 16),
            TextField(
              key: const Key('byok_api_key_field'),
              controller: _keyController,
              onChanged: _onKeyChanged,
              obscureText: !_showKey,
              autocorrect: false,
              enableSuggestions: false,
              style: const TextStyle(fontSize: 14, color: AppTheme.deepInk),
              decoration: InputDecoration(
                labelText: 'API Key',
                hintText: 'Tempel kunci dari provider',
                filled: true,
                fillColor: AppTheme.white,
                suffixIcon: IconButton(
                  key: const Key('byok_toggle_key_visibility'),
                  onPressed: () => setState(() => _showKey = !_showKey),
                  tooltip: _showKey ? 'Sembunyikan kunci' : 'Tampilkan kunci',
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
            const SizedBox(height: 10),
            Container(
              key: const Key('byok_detection_pill'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color:
                    isCertain
                        ? AppTheme.emeraldTint.withValues(alpha: 0.55)
                        : AppTheme.white.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color:
                      isCertain
                          ? AppTheme.emeraldPositive.withValues(alpha: 0.25)
                          : AppTheme.deepInk.withValues(alpha: 0.08),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  HugeIcon(
                    icon:
                        isCertain
                            ? HugeIcons.strokeRoundedTick02
                            : HugeIcons.strokeRoundedKey01,
                    size: 16,
                    color:
                        isCertain
                            ? AppTheme.emeraldPositive
                            : AppTheme.slateText,
                    strokeWidth: 1.8,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _detectionStatusText(),
                      style: TextStyle(
                        color:
                            isCertain
                                ? AppTheme.deepInk
                                : AppTheme.slateText,
                        fontSize: 12.5,
                        height: 17 / 12.5,
                        fontWeight:
                            isCertain ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  TextButton(
                    key: const Key('byok_change_provider_button'),
                    onPressed:
                        () => setState(
                          () => _showManualSelector = !_showManualSelector,
                        ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.deepInk,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      hasKey || _manualOverride
                          ? (_showManualSelector ? 'Tutup' : 'Ubah')
                          : (_showManualSelector ? 'Tutup' : 'Pilih manual'),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_showManualSelector) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final type in _manualProviders)
                    _ProviderPill(
                      key: Key('byok_provider_${type.name}'),
                      label: type.displayName,
                      selected: _provider == type,
                      onTap: () => _selectManualProvider(type),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              key: const Key('byok_model_field'),
              controller: _modelController,
              style: const TextStyle(fontSize: 14, color: AppTheme.deepInk),
              decoration: InputDecoration(
                labelText: 'Model Kustom (opsional)',
                hintText: _provider.modelHint,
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
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : const HugeIcon(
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
            const SizedBox(height: 18),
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
            if (showClearAction) ...[
              const SizedBox(height: 6),
              TextButton(
                key: const Key('byok_clear_button'),
                onPressed: byok.isSaving ? null : _clear,
                style: TextButton.styleFrom(foregroundColor: AppTheme.redDanger),
                child: const Text('Hapus Kunci'),
              ),
            ],
            const SizedBox(height: 12),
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
    );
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
