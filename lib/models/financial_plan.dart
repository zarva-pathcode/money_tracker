import 'ai_chat.dart';
import '../utils/planner_text_sanitizer.dart';

/// Stabilitas penghasilan utama pengguna.
enum IncomeStability {
  fixed,
  freelance,
  student,
  business;

  String get label {
    return switch (this) {
      IncomeStability.fixed => 'Gaji Tetap',
      IncomeStability.freelance => 'Freelance / Proyek',
      IncomeStability.student => 'Mahasiswa / Pelajar',
      IncomeStability.business => 'Pengusaha / Dagang',
    };
  }

  bool get hasVariableIncome =>
      this == IncomeStability.freelance || this == IncomeStability.business;

  static IncomeStability fromWire(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'freelance' => IncomeStability.freelance,
      'student' => IncomeStability.student,
      'business' => IncomeStability.business,
      _ => IncomeStability.fixed,
    };
  }
}

/// Status tanggungan keluarga.
enum DependentStatus {
  single,
  supportingFamily,
  married;

  String get label {
    return switch (this) {
      DependentStatus.single => 'Lajang',
      DependentStatus.supportingFamily => 'Menanggung Keluarga',
      DependentStatus.married => 'Menikah',
    };
  }

  static DependentStatus fromWire(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'supportingfamily' ||
      'supporting_family' => DependentStatus.supportingFamily,
      'married' => DependentStatus.married,
      _ => DependentStatus.single,
    };
  }
}

/// Tujuan utama rencana keuangan (aman kebijakan Play Store: non-investasi).
enum PrimaryFinancialGoal {
  emergencyFund,
  debtFree,
  specificTarget,
  balanced;

  String get label {
    return switch (this) {
      PrimaryFinancialGoal.emergencyFund => 'Kumpulkan Dana Darurat',
      PrimaryFinancialGoal.debtFree => 'Lunasi Cicilan Lebih Cepat',
      PrimaryFinancialGoal.specificTarget => 'Target Tabungan Khusus',
      PrimaryFinancialGoal.balanced => 'Arus Kas Seimbang',
    };
  }

  static PrimaryFinancialGoal fromWire(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'debtfree' || 'debt_free' => PrimaryFinancialGoal.debtFree,
      'specifictarget' ||
      'specific_target' => PrimaryFinancialGoal.specificTarget,
      'balanced' => PrimaryFinancialGoal.balanced,
      _ => PrimaryFinancialGoal.emergencyFund,
    };
  }
}

/// Data inti langkah 1-3 yang diisi pengguna.
class FinancialPlanCoreInput {
  const FinancialPlanCoreInput({
    this.incomeStability = IncomeStability.fixed,
    this.monthlyIncome = 0,
    this.minimumMonthlyIncome = 0,
    this.sideIncome = 0,
    this.dependentStatus = DependentStatus.single,
    this.dependentCount = 0,
    this.housingCost = 0,
    this.familySupportCost = 0,
    this.otherFixedCost = 0,
    this.hasActiveDebt = false,
    this.monthlyDebtPayment = 0,
    this.debtRemainingMonths = 0,
    this.currentEmergencyFund = 0,
    this.primaryGoal = PrimaryFinancialGoal.emergencyFund,
    this.customGoalName = '',
    this.customGoalAmount = 0,
    this.customGoalMonths = 0,
    this.personalNotes = '',
  });

  final IncomeStability incomeStability;
  final int monthlyIncome;
  final int minimumMonthlyIncome;
  final int sideIncome;
  final DependentStatus dependentStatus;
  final int dependentCount;
  final int housingCost;
  final int familySupportCost;
  final int otherFixedCost;
  final bool hasActiveDebt;
  final int monthlyDebtPayment;
  final int debtRemainingMonths;
  final int currentEmergencyFund;
  final PrimaryFinancialGoal primaryGoal;
  final String customGoalName;
  final int customGoalAmount;
  final int customGoalMonths;
  final String personalNotes;

  /// True bila pengguna memilih target khusus dan mengisi nama + nominalnya.
  bool get hasCustomGoal =>
      primaryGoal == PrimaryFinancialGoal.specificTarget &&
      customGoalName.trim().isNotEmpty &&
      customGoalAmount > 0;

  FinancialPlanCoreInput copyWith({
    IncomeStability? incomeStability,
    int? monthlyIncome,
    int? minimumMonthlyIncome,
    int? sideIncome,
    DependentStatus? dependentStatus,
    int? dependentCount,
    int? housingCost,
    int? familySupportCost,
    int? otherFixedCost,
    bool? hasActiveDebt,
    int? monthlyDebtPayment,
    int? debtRemainingMonths,
    int? currentEmergencyFund,
    PrimaryFinancialGoal? primaryGoal,
    String? customGoalName,
    int? customGoalAmount,
    int? customGoalMonths,
    String? personalNotes,
  }) {
    return FinancialPlanCoreInput(
      incomeStability: incomeStability ?? this.incomeStability,
      monthlyIncome: monthlyIncome ?? this.monthlyIncome,
      minimumMonthlyIncome: minimumMonthlyIncome ?? this.minimumMonthlyIncome,
      sideIncome: sideIncome ?? this.sideIncome,
      dependentStatus: dependentStatus ?? this.dependentStatus,
      dependentCount: dependentCount ?? this.dependentCount,
      housingCost: housingCost ?? this.housingCost,
      familySupportCost: familySupportCost ?? this.familySupportCost,
      otherFixedCost: otherFixedCost ?? this.otherFixedCost,
      hasActiveDebt: hasActiveDebt ?? this.hasActiveDebt,
      monthlyDebtPayment: monthlyDebtPayment ?? this.monthlyDebtPayment,
      debtRemainingMonths: debtRemainingMonths ?? this.debtRemainingMonths,
      currentEmergencyFund: currentEmergencyFund ?? this.currentEmergencyFund,
      primaryGoal: primaryGoal ?? this.primaryGoal,
      customGoalName: customGoalName ?? this.customGoalName,
      customGoalAmount: customGoalAmount ?? this.customGoalAmount,
      customGoalMonths: customGoalMonths ?? this.customGoalMonths,
      personalNotes: personalNotes ?? this.personalNotes,
    );
  }

  Map<String, dynamic> toStorageMap() => <String, dynamic>{
    'incomeStability': incomeStability.name,
    'monthlyIncome': monthlyIncome,
    'minimumMonthlyIncome': minimumMonthlyIncome,
    'sideIncome': sideIncome,
    'dependentStatus': dependentStatus.name,
    'dependentCount': dependentCount,
    'housingCost': housingCost,
    'familySupportCost': familySupportCost,
    'otherFixedCost': otherFixedCost,
    'hasActiveDebt': hasActiveDebt,
    'monthlyDebtPayment': monthlyDebtPayment,
    'debtRemainingMonths': debtRemainingMonths,
    'currentEmergencyFund': currentEmergencyFund,
    'primaryGoal': primaryGoal.name,
    'customGoalName': customGoalName,
    'customGoalAmount': customGoalAmount,
    'customGoalMonths': customGoalMonths,
    'personalNotes': personalNotes,
  };

  Map<String, dynamic> toApiJson() {
    final json = toStorageMap();
    json['customGoalName'] = PlannerTextSanitizer.customGoalName(
      customGoalName,
    );
    json['personalNotes'] = PlannerTextSanitizer.personalNotes(personalNotes);
    return json;
  }

  factory FinancialPlanCoreInput.fromStorageMap(Map<dynamic, dynamic> raw) {
    final json = Map<String, dynamic>.from(raw);
    return FinancialPlanCoreInput(
      incomeStability: IncomeStability.fromWire(
        json['incomeStability'] as String?,
      ),
      monthlyIncome: _nonNegInt(json['monthlyIncome']),
      minimumMonthlyIncome: _nonNegInt(json['minimumMonthlyIncome']),
      sideIncome: _nonNegInt(json['sideIncome']),
      dependentStatus: DependentStatus.fromWire(
        json['dependentStatus'] as String?,
      ),
      dependentCount: _nonNegInt(json['dependentCount']),
      housingCost: _nonNegInt(json['housingCost']),
      familySupportCost: _nonNegInt(json['familySupportCost']),
      otherFixedCost: _nonNegInt(json['otherFixedCost']),
      hasActiveDebt: json['hasActiveDebt'] == true,
      monthlyDebtPayment: _nonNegInt(json['monthlyDebtPayment']),
      debtRemainingMonths: _nonNegInt(json['debtRemainingMonths']),
      currentEmergencyFund: _nonNegInt(json['currentEmergencyFund']),
      primaryGoal: PrimaryFinancialGoal.fromWire(
        json['primaryGoal'] as String?,
      ),
      customGoalName: (json['customGoalName'] ?? '').toString(),
      customGoalAmount: _nonNegInt(json['customGoalAmount']),
      customGoalMonths: _nonNegInt(json['customGoalMonths']),
      personalNotes: (json['personalNotes'] ?? '').toString(),
    );
  }
}

/// Pertanyaan pendalaman dinamis dari AI.
///
/// `type` mengikuti kontrak Worker: `single_choice`, `multiple_choice`, atau
/// `text`. Konstruktor lama tanpa `type` tetap diinfer menjadi single choice
/// bila memiliki >= 2 opsi agar draft/test lama tetap kompatibel.
class PlannerFollowUpQuestion {
  const PlannerFollowUpQuestion({
    required this.id,
    required this.question,
    this.options = const <String>[],
    String? type,
    bool? allowFreeText,
    String? hint,
    bool? allowOther,
    String? helperText,
    this.maxSelect = 3,
  }) : _type = type,
       _allowFreeText = allowFreeText,
       _hint = hint,
       allowOther = allowOther ?? allowFreeText ?? true,
       helperText = helperText ?? hint;

  final String id;
  final String question;
  final List<String> options;
  final String? _type;
  final bool? _allowFreeText;
  final String? _hint;
  final bool allowOther;
  final String? helperText;
  final int maxSelect;

  String get type {
    final raw = (_type ?? '').trim().toLowerCase();
    if (raw.isEmpty) {
      return options.length >= 2 ? 'single_choice' : 'text';
    }
    if (raw == 'single_choice' || raw == 'multiple_choice') {
      return options.length >= 2 ? raw : 'text';
    }
    return 'text';
  }

  bool get allowFreeText => _allowFreeText ?? (type == 'text' || allowOther);
  String? get hint => helperText ?? _hint;
  bool get isChoice => type != 'text';
  bool get isMultipleChoice => type == 'multiple_choice';
  bool get isTextType => type == 'text';

  Map<String, dynamic> toStorageMap() => <String, dynamic>{
    'id': id,
    'question': question,
    'type': type,
    'options': options,
    'allowOther': allowOther,
    if ((helperText ?? hint) != null) 'helperText': helperText ?? hint,
    'maxSelect': maxSelect,
  };

  factory PlannerFollowUpQuestion.fromJson(
    Map<dynamic, dynamic> raw, {
    bool inferLegacyChoice = false,
  }) {
    final json = Map<String, dynamic>.from(raw);
    final id = (json['id'] ?? '').toString().trim();
    final question = (json['question'] ?? '').toString().trim();
    if (id.isEmpty || question.isEmpty) {
      throw const FormatException('Pertanyaan pendalaman tidak valid.');
    }

    final rawOptions = json['options'];
    final parsedOptions =
        rawOptions is List
            ? rawOptions
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .take(5)
                .toList(growable: false)
            : const <String>[];

    final rawType = (json['type'] ?? json['inputType'])?.toString().trim();
    var type = _normalizeFollowUpType(rawType);
    if (rawType == null && inferLegacyChoice && parsedOptions.length >= 2) {
      type = 'single_choice';
    }
    var options = parsedOptions;
    if (type != 'text' && options.length < 2) {
      type = 'text';
      options = const <String>[];
    }

    final rawAllow =
        json['allowOther'] ?? json['allowCustomText'] ?? json['allowFreeText'];
    final bool allowOther =
        rawAllow is bool
            ? rawAllow
            : rawAllow?.toString().toLowerCase().trim() == 'true';
    final rawHelper =
        (json['helperText'] ?? json['helper'] ?? json['hint'])
            ?.toString()
            .trim();
    return PlannerFollowUpQuestion(
      id: id,
      question: question,
      options: options,
      type: type,
      allowOther: allowOther,
      helperText: (rawHelper != null && rawHelper.isNotEmpty) ? rawHelper : null,
      maxSelect:
          type == 'multiple_choice'
              ? _normalizeMaxSelect(json['maxSelect'])
              : 3,
    );
  }
}

String _normalizeFollowUpType(String? raw) {
  return switch (raw?.trim().toLowerCase()) {
    'single_choice' => 'single_choice',
    'multiple_choice' => 'multiple_choice',
    'text' => 'text',
    _ => 'text',
  };
}

int _normalizeMaxSelect(dynamic raw) {
  double? parsed;
  if (raw is num) {
    if (raw.isFinite) parsed = raw.toDouble();
  } else if (raw != null) {
    parsed = double.tryParse(raw.toString().trim());
  }
  if (parsed == null || !parsed.isFinite) return 3;
  return parsed.round().clamp(2, 5).toInt();
}

/// Jawaban pengguna pada sesi pendalaman dinamis.
class PlannerFollowUpAnswer {
  const PlannerFollowUpAnswer({
    required this.questionId,
    required this.question,
    this.selectedOption,
    this.selectedOptions = const <String>[],
    this.freeText = '',
  });

  final String questionId;
  final String question;
  final String? selectedOption;
  final List<String> selectedOptions;
  final String freeText;

  List<String> get effectiveSelectedOptions {
    if (selectedOptions.isNotEmpty) {
      return selectedOptions
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(growable: false);
    }
    final single = selectedOption?.trim() ?? '';
    return single.isEmpty ? const <String>[] : <String>[single];
  }

  String get sanitizedFreeText =>
      PlannerTextSanitizer.sanitize(freeText, maxLength: 200);

  String get combinedAnswer {
    final parts = <String>[
      ...effectiveSelectedOptions,
      if (sanitizedFreeText.isNotEmpty) sanitizedFreeText,
    ];
    return parts.join(' · ');
  }

  Map<String, dynamic> toStorageMap() => <String, dynamic>{
    'questionId': questionId,
    'question': question,
    if (selectedOption != null) 'selectedOption': selectedOption,
    if (selectedOptions.isNotEmpty) 'selectedOptions': selectedOptions,
    'freeText': freeText,
  };

  Map<String, dynamic> toApiJson() => <String, dynamic>{
    'id': questionId,
    'question': question,
    'answer': combinedAnswer,
    if (effectiveSelectedOptions.isNotEmpty)
      'selectedOptions': effectiveSelectedOptions,
  };

  factory PlannerFollowUpAnswer.fromStorageMap(Map<dynamic, dynamic> raw) {
    final json = Map<String, dynamic>.from(raw);
    final rawMulti = json['selectedOptions'];
    final multi =
        rawMulti is List
            ? rawMulti
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList(growable: false)
            : const <String>[];
    return PlannerFollowUpAnswer(
      questionId: (json['questionId'] ?? '').toString(),
      question: (json['question'] ?? '').toString(),
      selectedOption: json['selectedOption']?.toString(),
      selectedOptions: multi,
      freeText: (json['freeText'] ?? '').toString(),
    );
  }
}

/// Hasil diagnosis finansial deterministik di Dart.
class FinancialDiagnosis {
  const FinancialDiagnosis({
    required this.effectiveBaseIncome,
    required this.totalFixedObligations,
    required this.disposableIncome,
    required this.debtToIncomeRatio,
    required this.fixedExpenseRatio,
    required this.recommendedEmergencyFundMonths,
    required this.recommendedEmergencyFund,
    required this.emergencyFundGap,
    required this.healthScore,
    required this.isDeficit,
    this.warnings = const <String>[],
  });

  final int effectiveBaseIncome;
  final int totalFixedObligations;
  final int disposableIncome;
  final double debtToIncomeRatio;
  final double fixedExpenseRatio;
  final int recommendedEmergencyFundMonths;
  final int recommendedEmergencyFund;
  final int emergencyFundGap;
  final int healthScore;
  final bool isDeficit;
  final List<String> warnings;

  Map<String, dynamic> toStorageMap() => <String, dynamic>{
    'effectiveBaseIncome': effectiveBaseIncome,
    'totalFixedObligations': totalFixedObligations,
    'disposableIncome': disposableIncome,
    'debtToIncomeRatio': debtToIncomeRatio,
    'fixedExpenseRatio': fixedExpenseRatio,
    'recommendedEmergencyFundMonths': recommendedEmergencyFundMonths,
    'recommendedEmergencyFund': recommendedEmergencyFund,
    'emergencyFundGap': emergencyFundGap,
    'healthScore': healthScore,
    'isDeficit': isDeficit,
    'warnings': warnings,
  };

  factory FinancialDiagnosis.fromStorageMap(Map<dynamic, dynamic> raw) {
    final json = Map<String, dynamic>.from(raw);
    final rawWarnings = json['warnings'];
    return FinancialDiagnosis(
      effectiveBaseIncome: _nonNegInt(json['effectiveBaseIncome']),
      totalFixedObligations: _nonNegInt(json['totalFixedObligations']),
      disposableIncome: _anyInt(json['disposableIncome']),
      debtToIncomeRatio: _finiteDouble(json['debtToIncomeRatio']),
      fixedExpenseRatio: _finiteDouble(json['fixedExpenseRatio']),
      recommendedEmergencyFundMonths: _nonNegInt(
        json['recommendedEmergencyFundMonths'],
      ),
      recommendedEmergencyFund: _nonNegInt(json['recommendedEmergencyFund']),
      emergencyFundGap: _nonNegInt(json['emergencyFundGap']),
      healthScore: _nonNegInt(json['healthScore']).clamp(0, 100),
      isDeficit: json['isDeficit'] == true,
      warnings:
          rawWarnings is List
              ? rawWarnings.map((e) => e.toString()).toList(growable: false)
              : const <String>[],
    );
  }
}

/// Rujukan kerangka perencanaan yang dijelaskan Worker (explainable plan).
class PlanFrameworkReference {
  const PlanFrameworkReference({
    required this.code,
    required this.name,
    required this.basis,
    required this.whyItFits,
  });

  final String code;
  final String name;
  final String basis;
  final String whyItFits;

  bool get isEmpty =>
      code.trim().isEmpty &&
      name.trim().isEmpty &&
      basis.trim().isEmpty &&
      whyItFits.trim().isEmpty;

  Map<String, dynamic> toStorageMap() => <String, dynamic>{
    'code': code,
    'name': name,
    'basis': basis,
    'whyItFits': whyItFits,
  };

  static PlanFrameworkReference? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final ref = PlanFrameworkReference(
      code: (json['code'] ?? '').toString().trim(),
      name: (json['name'] ?? '').toString().trim(),
      basis: (json['basis'] ?? '').toString().trim(),
      whyItFits: (json['whyItFits'] ?? '').toString().trim(),
    );
    return ref.isEmpty ? null : ref;
  }
}

/// Normalisasi nama kategori lokal/Worker untuk lookup rationale.
String normalizePlannerCategoryKey(String raw) {
  final cleaned = raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  const aliases = <String, String>{
    'makanan & minuman': 'makanan',
    'makanan/minuman': 'makanan',
    'makanan dan minuman': 'makanan',
    'minuman': 'makanan',
    'food': 'makanan',
    'transport': 'transportasi',
    'tagihan/kos': 'tagihan',
    'tagihan & utilitas': 'tagihan',
    'utilitas': 'tagihan',
    'kos': 'tagihan',
    'internet': 'tagihan',
    'belanja kebutuhan': 'belanja',
    'kebutuhan': 'belanja',
    'kebutuhan rumah': 'belanja',
    'groceries': 'belanja',
    'entertainment': 'hiburan',
    'health': 'kesehatan',
    'other': 'lainnya',
  };
  final aliased = aliases[cleaned];
  if (aliased != null) return aliased;
  return cleaned.replaceAll(RegExp(r'[^a-z0-9]'), '');
}

String? lookupPlannerCategoryRationale(
  Map<String, String>? rationales,
  String category,
) {
  if (rationales == null || rationales.isEmpty) return null;
  final target = normalizePlannerCategoryKey(category);
  for (final entry in rationales.entries) {
    if (normalizePlannerCategoryKey(entry.key) == target) {
      final value = entry.value.trim();
      return value.isEmpty ? null : value;
    }
  }
  return null;
}

Map<String, String> _parseRationaleMap(dynamic raw) {
  if (raw is! Map) return const <String, String>{};
  final result = <String, String>{};
  raw.forEach((key, value) {
    final k = key.toString().trim();
    final v = value.toString().trim();
    if (k.isNotEmpty && v.isNotEmpty) result[k] = v;
  });
  return Map<String, String>.unmodifiable(result);
}

Set<String> _parseStringSet(dynamic raw) {
  if (raw is Set) {
    return Set<String>.unmodifiable(
      raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty),
    );
  }
  if (raw is List) {
    return Set<String>.unmodifiable(
      raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty),
    );
  }
  return const <String>{};
}

String _trimText(dynamic raw) => (raw ?? '').toString().trim();

/// Draf bobot strategi dari AI sebelum dikunci oleh mesin matematika Dart.
class AiPlannerOptionDraft {
  const AiPlannerOptionDraft({
    required this.id,
    required this.name,
    required this.tagline,
    this.isRecommended = false,
    required this.variableWeight,
    required this.lifestyleWeight,
    required this.savingWeight,
    this.categoryWeights = const <String, double>{},
    this.rationale = '',
    this.actionSteps = const <String>[],
    this.framework,
    this.tradeOff = '',
    this.categoryRationales = const <String, String>{},
    this.lockedCategories = const <String>{},
  });

  final String id;
  final String name;
  final String tagline;
  final bool isRecommended;
  final double variableWeight;
  final double lifestyleWeight;
  final double savingWeight;
  final Map<String, double> categoryWeights;
  final String rationale;
  final List<String> actionSteps;
  final PlanFrameworkReference? framework;
  final String tradeOff;
  final Map<String, String> categoryRationales;
  final Set<String> lockedCategories;

  String? rationaleForCategory(String category) =>
      lookupPlannerCategoryRationale(categoryRationales, category);

  factory AiPlannerOptionDraft.fromJson(Map<dynamic, dynamic> raw) {
    final json = Map<String, dynamic>.from(raw);
    final rawWeights = json['categoryWeights'];
    final weights = <String, double>{};
    if (rawWeights is Map) {
      rawWeights.forEach((key, value) {
        final parsed = _finiteDouble(value);
        if (parsed > 0) weights[key.toString()] = parsed;
      });
    }
    final rawSteps = json['actionSteps'];
    return AiPlannerOptionDraft(
      id: (json['id'] ?? 'opt_${json['title'] ?? json['name'] ?? '1'}').toString(),
      name: (json['title'] ?? json['name'] ?? 'Paket Rencana').toString(),
      tagline: (json['subtitle'] ?? json['tagline'] ?? '').toString(),
      isRecommended: json['isRecommended'] == true,
      variableWeight: _finiteDouble(json['variableWeight']),
      lifestyleWeight: _finiteDouble(json['lifestyleWeight']),
      savingWeight: _finiteDouble(json['savingWeight']),
      categoryWeights: weights,
      rationale: (json['rationale'] ?? '').toString(),
      actionSteps:
          rawSteps is List
              ? rawSteps
                  .map((e) => e.toString().trim())
                  .where((e) => e.isNotEmpty)
                  .toList(growable: false)
              : const <String>[],
      framework: PlanFrameworkReference.fromJson(json['framework']),
      tradeOff: _trimText(json['tradeOff']),
      categoryRationales: _parseRationaleMap(json['categoryRationales']),
      lockedCategories: _parseStringSet(json['lockedCategories']),
    );
  }
}

/// Satu opsi rencana keuangan dengan nominal Rupiah presisi hasil pengunci Dart.
class FinancialPlanOption {
  const FinancialPlanOption({
    required this.id,
    required this.name,
    required this.tagline,
    this.isRecommended = false,
    required this.fixedAmount,
    required this.variableAmount,
    required this.lifestyleAmount,
    required this.savingAmount,
    required this.dailyAllowance,
    required this.savingsRate,
    this.emergencyFundEtaMonths,
    this.customGoalEtaMonths,
    this.categoryBudgets = const <String, int>{},
    this.rationale = '',
    this.actionSteps = const <String>[],
    this.framework,
    this.tradeOff = '',
    this.categoryRationales = const <String, String>{},
    this.lockedCategories = const <String>{},
  });

  final String id;
  final String name;
  final String tagline;
  final bool isRecommended;
  final int fixedAmount;
  final int variableAmount;
  final int lifestyleAmount;
  final int savingAmount;
  final int dailyAllowance;
  final double savingsRate;
  final int? emergencyFundEtaMonths;
  final int? customGoalEtaMonths;
  final Map<String, int> categoryBudgets;
  final String rationale;
  final List<String> actionSteps;
  final PlanFrameworkReference? framework;
  final String tradeOff;
  final Map<String, String> categoryRationales;
  final Set<String> lockedCategories;

  String? rationaleForCategory(String category) =>
      lookupPlannerCategoryRationale(categoryRationales, category);

  FinancialPlanOption copyWith({
    String? id,
    String? name,
    String? tagline,
    bool? isRecommended,
    int? fixedAmount,
    int? variableAmount,
    int? lifestyleAmount,
    int? savingAmount,
    int? dailyAllowance,
    double? savingsRate,
    int? emergencyFundEtaMonths,
    int? customGoalEtaMonths,
    Map<String, int>? categoryBudgets,
    String? rationale,
    List<String>? actionSteps,
    PlanFrameworkReference? framework,
    String? tradeOff,
    Map<String, String>? categoryRationales,
    Set<String>? lockedCategories,
  }) {
    return FinancialPlanOption(
      id: id ?? this.id,
      name: name ?? this.name,
      tagline: tagline ?? this.tagline,
      isRecommended: isRecommended ?? this.isRecommended,
      fixedAmount: fixedAmount ?? this.fixedAmount,
      variableAmount: variableAmount ?? this.variableAmount,
      lifestyleAmount: lifestyleAmount ?? this.lifestyleAmount,
      savingAmount: savingAmount ?? this.savingAmount,
      dailyAllowance: dailyAllowance ?? this.dailyAllowance,
      savingsRate: savingsRate ?? this.savingsRate,
      emergencyFundEtaMonths:
          emergencyFundEtaMonths ?? this.emergencyFundEtaMonths,
      customGoalEtaMonths: customGoalEtaMonths ?? this.customGoalEtaMonths,
      categoryBudgets: categoryBudgets ?? this.categoryBudgets,
      rationale: rationale ?? this.rationale,
      actionSteps: actionSteps ?? this.actionSteps,
      framework: framework ?? this.framework,
      tradeOff: tradeOff ?? this.tradeOff,
      categoryRationales: categoryRationales ?? this.categoryRationales,
      lockedCategories: lockedCategories ?? this.lockedCategories,
    );
  }

  Map<String, dynamic> toStorageMap() => <String, dynamic>{
    'id': id,
    'name': name,
    'tagline': tagline,
    'isRecommended': isRecommended,
    'fixedAmount': fixedAmount,
    'variableAmount': variableAmount,
    'lifestyleAmount': lifestyleAmount,
    'savingAmount': savingAmount,
    'dailyAllowance': dailyAllowance,
    'savingsRate': savingsRate,
    if (emergencyFundEtaMonths != null)
      'emergencyFundEtaMonths': emergencyFundEtaMonths,
    if (customGoalEtaMonths != null) 'customGoalEtaMonths': customGoalEtaMonths,
    'categoryBudgets': categoryBudgets,
    'rationale': rationale,
    'actionSteps': actionSteps,
    if (framework != null) 'framework': framework!.toStorageMap(),
    if (tradeOff.trim().isNotEmpty) 'tradeOff': tradeOff,
    if (categoryRationales.isNotEmpty)
      'categoryRationales': categoryRationales,
    if (lockedCategories.isNotEmpty)
      'lockedCategories': lockedCategories.toList(growable: false),
  };

  factory FinancialPlanOption.fromStorageMap(Map<dynamic, dynamic> raw) {
    final json = Map<String, dynamic>.from(raw);
    final rawCats = json['categoryBudgets'];
    final cats = <String, int>{};
    if (rawCats is Map) {
      rawCats.forEach((key, value) {
        cats[key.toString()] = _nonNegInt(value);
      });
    }
    final rawSteps = json['actionSteps'];
    return FinancialPlanOption(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      tagline: (json['tagline'] ?? '').toString(),
      isRecommended: json['isRecommended'] == true,
      fixedAmount: _nonNegInt(json['fixedAmount']),
      variableAmount: _nonNegInt(json['variableAmount']),
      lifestyleAmount: _nonNegInt(json['lifestyleAmount']),
      savingAmount: _nonNegInt(json['savingAmount']),
      dailyAllowance: _nonNegInt(json['dailyAllowance']),
      savingsRate: _finiteDouble(json['savingsRate']),
      emergencyFundEtaMonths:
          json['emergencyFundEtaMonths'] is num
              ? (json['emergencyFundEtaMonths'] as num).toInt()
              : null,
      customGoalEtaMonths:
          json['customGoalEtaMonths'] is num
              ? (json['customGoalEtaMonths'] as num).toInt()
              : null,
      categoryBudgets: cats,
      rationale: (json['rationale'] ?? '').toString(),
      actionSteps:
          rawSteps is List
              ? rawSteps.map((e) => e.toString()).toList(growable: false)
              : const <String>[],
      framework: PlanFrameworkReference.fromJson(json['framework']),
      tradeOff: _trimText(json['tradeOff']),
      categoryRationales: _parseRationaleMap(json['categoryRationales']),
      lockedCategories: _parseStringSet(json['lockedCategories']),
    );
  }
}

/// Profil rencana keuangan aktif yang tersimpan offline di Hive.
class FinancialPlanProfile {
  const FinancialPlanProfile({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.input,
    required this.diagnosis,
    required this.options,
    required this.selectedOptionId,
    required this.isAiPersonalized,
    this.meta,
    this.followUpAnswers = const <PlannerFollowUpAnswer>[],
    this.lockedCategories = const <String>{},
  });

  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final FinancialPlanCoreInput input;
  final FinancialDiagnosis diagnosis;
  final List<FinancialPlanOption> options;
  final String selectedOptionId;
  final bool isAiPersonalized;
  final AiResponseMeta? meta;
  final List<PlannerFollowUpAnswer> followUpAnswers;
  final Set<String> lockedCategories;

  FinancialPlanOption? get selectedOption {
    if (options.isEmpty) return null;
    for (final opt in options) {
      if (opt.id == selectedOptionId) return opt;
    }
    return options.first;
  }

  FinancialPlanProfile copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    FinancialPlanCoreInput? input,
    FinancialDiagnosis? diagnosis,
    List<FinancialPlanOption>? options,
    String? selectedOptionId,
    bool? isAiPersonalized,
    AiResponseMeta? meta,
    List<PlannerFollowUpAnswer>? followUpAnswers,
    Set<String>? lockedCategories,
  }) {
    return FinancialPlanProfile(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      input: input ?? this.input,
      diagnosis: diagnosis ?? this.diagnosis,
      options: options ?? this.options,
      selectedOptionId: selectedOptionId ?? this.selectedOptionId,
      isAiPersonalized: isAiPersonalized ?? this.isAiPersonalized,
      meta: meta ?? this.meta,
      followUpAnswers: followUpAnswers ?? this.followUpAnswers,
      lockedCategories: lockedCategories ?? this.lockedCategories,
    );
  }

  /// Ringkasan ringan untuk disisipkan ke `financialContext` `/v1/chat`.
  Map<String, dynamic> toAiContextSummary() {
    final chosen = selectedOption;
    final summary = <String, dynamic>{
      'primaryGoal': input.primaryGoal.name,
      'incomeStability': input.incomeStability.name,
      'effectiveBaseIncome': diagnosis.effectiveBaseIncome,
      'healthScore': diagnosis.healthScore,
      'isDeficit': diagnosis.isDeficit,
      'emergencyFundGap': diagnosis.emergencyFundGap,
      'isAiPersonalized': isAiPersonalized,
      if (chosen != null) ...<String, dynamic>{
        'selectedOption': chosen.name,
        'dailyAllowance': chosen.dailyAllowance,
        'savingAmount': chosen.savingAmount,
        'savingsRate': chosen.savingsRate,
      },
    };
    if (chosen == null) return summary;

    final wireId = _plannerWireOptionId(chosen);
    final defaults = switch (wireId) {
      'protective' => (0.30, 0.20, 0.50),
      'accelerated' => (0.60, 0.10, 0.30),
      _ => (0.45, 0.15, 0.40),
    };
    final allocatable =
        chosen.variableAmount + chosen.lifestyleAmount + chosen.savingAmount;
    final hasAllocatable = allocatable > 0;
    final variableWeight =
        hasAllocatable
            ? _cleanPlannerWeight(chosen.variableAmount / allocatable)
            : defaults.$1;
    final lifestyleWeight =
        hasAllocatable
            ? _cleanPlannerWeight(chosen.lifestyleAmount / allocatable)
            : defaults.$2;
    final savingWeight =
        hasAllocatable
            ? _cleanPlannerWeight(chosen.savingAmount / allocatable)
            : defaults.$3;

    final rawCategories = <String, int>{};
    for (final entry in chosen.categoryBudgets.entries) {
      final key = entry.key.trim();
      if (key.isEmpty || key == 'Tabungan') continue;
      final value = entry.value < 0 ? 0 : entry.value;
      if (value > 0) rawCategories[key] = value;
    }
    if (rawCategories.isEmpty) {
      for (final category in const <String>[
        'Makanan',
        'Transportasi',
        'Belanja',
        'Hiburan',
        'Tagihan',
        'Kesehatan',
        'Lainnya',
      ]) {
        rawCategories[category] = 1;
      }
    }
    final categoryTotal = rawCategories.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );
    final categoryWeights = <String, double>{};
    for (final entry in rawCategories.entries) {
      categoryWeights[entry.key] =
          categoryTotal > 0
              ? _cleanPlannerWeight(entry.value / categoryTotal)
              : _cleanPlannerWeight(1 / rawCategories.length);
    }

    final locked = <String>[];
    final combinedLocked = <String>{
      ...chosen.lockedCategories,
      ...lockedCategories,
    };
    for (final raw in combinedLocked) {
      final target = normalizePlannerCategoryKey(raw);
      String? canonical;
      for (final key in categoryWeights.keys) {
        if (normalizePlannerCategoryKey(key) == target) {
          canonical = key;
          break;
        }
      }
      if (canonical != null && !locked.contains(canonical)) {
        locked.add(canonical);
      }
    }

    summary.addAll(<String, dynamic>{
      'id': wireId,
      'title':
          chosen.name.trim().isEmpty ? 'Rencana Monera' : chosen.name.trim(),
      'monthlyIncome': diagnosis.effectiveBaseIncome,
      'categoryWeights': categoryWeights,
      'variableWeight': variableWeight,
      'lifestyleWeight': lifestyleWeight,
      'savingWeight': savingWeight,
      'lockedCategories': locked,
    });
    return summary;
  }

  Map<String, dynamic> toStorageMap() => <String, dynamic>{
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'input': input.toStorageMap(),
    'diagnosis': diagnosis.toStorageMap(),
    'options': options.map((e) => e.toStorageMap()).toList(),
    'selectedOptionId': selectedOptionId,
    'isAiPersonalized': isAiPersonalized,
    if (meta != null) 'meta': meta!.toJson(),
    'followUpAnswers': followUpAnswers.map((e) => e.toStorageMap()).toList(),
    if (lockedCategories.isNotEmpty)
      'lockedCategories': lockedCategories.toList(growable: false),
  };

  factory FinancialPlanProfile.fromStorageMap(Map<dynamic, dynamic> raw) {
    final json = Map<String, dynamic>.from(raw);
    final id = (json['id'] ?? '').toString().trim();
    final createdAt = DateTime.tryParse((json['createdAt'] ?? '').toString());
    final updatedAt = DateTime.tryParse((json['updatedAt'] ?? '').toString());
    if (id.isEmpty ||
        createdAt == null ||
        updatedAt == null ||
        json['input'] is! Map ||
        json['diagnosis'] is! Map ||
        json['options'] is! List) {
      throw const FormatException('Profil rencana keuangan tidak valid.');
    }

    final rawOptions = json['options'] as List;
    final options = rawOptions
        .whereType<Map>()
        .map(FinancialPlanOption.fromStorageMap)
        .toList(growable: false);

    final rawAnswers = json['followUpAnswers'];
    final answers =
        rawAnswers is List
            ? rawAnswers
                .whereType<Map>()
                .map(PlannerFollowUpAnswer.fromStorageMap)
                .toList(growable: false)
            : const <PlannerFollowUpAnswer>[];

    final rawMeta = json['meta'];
    return FinancialPlanProfile(
      id: id,
      createdAt: createdAt,
      updatedAt: updatedAt,
      input: FinancialPlanCoreInput.fromStorageMap(json['input'] as Map),
      diagnosis: FinancialDiagnosis.fromStorageMap(json['diagnosis'] as Map),
      options: options,
      selectedOptionId: (json['selectedOptionId'] ?? '').toString(),
      isAiPersonalized: json['isAiPersonalized'] == true,
      meta:
          rawMeta is Map
              ? AiResponseMeta.fromJson(Map<String, dynamic>.from(rawMeta))
              : null,
      followUpAnswers: answers,
      lockedCategories: _parseStringSet(json['lockedCategories']),
    );
  }
}

String _plannerWireOptionId(FinancialPlanOption option) {
  final id = option.id.trim().toLowerCase();
  if (id == 'protective' || id == 'balanced' || id == 'accelerated') {
    return id;
  }
  final name = option.name.trim().toLowerCase();
  if (id.contains('protect') ||
      id.contains('proteksi') ||
      name.contains('proteksi') ||
      name.contains('konservatif')) {
    return 'protective';
  }
  if (id.contains('acceler') ||
      id.contains('agres') ||
      name.contains('akselerasi') ||
      name.contains('agresif')) {
    return 'accelerated';
  }
  if (id.contains('saving') ||
      id.contains('tabung') ||
      name.contains('tabungan')) {
    return 'protective';
  }
  if (id.contains('flex') ||
      id.contains('fleksibel') ||
      name.contains('fleksibel')) {
    return 'accelerated';
  }
  if (id.contains('balanc') ||
      id.contains('seimbang') ||
      name.contains('seimbang')) {
    return 'balanced';
  }
  final total =
      option.variableAmount + option.lifestyleAmount + option.savingAmount;
  if (total > 0) {
    final savingRatio = option.savingAmount / total;
    if (savingRatio >= 0.4) return 'protective';
    if (savingRatio <= 0.25) return 'accelerated';
  }
  return 'balanced';
}

double _cleanPlannerWeight(double raw) {
  if (!raw.isFinite) return 0;
  final clamped = raw < 0 ? 0.0 : (raw > 1 ? 1.0 : raw);
  return double.parse(clamped.toStringAsFixed(12));
}

/// Draf progres wizard agar tidak hilang jika user keluar di tengah jalan.
class FinancialPlanDraft {
  const FinancialPlanDraft({
    required this.currentStep,
    required this.input,
    this.questions = const <PlannerFollowUpQuestion>[],
    this.answers = const <PlannerFollowUpAnswer>[],
    required this.updatedAt,
  });

  final int currentStep;
  final FinancialPlanCoreInput input;
  final List<PlannerFollowUpQuestion> questions;
  final List<PlannerFollowUpAnswer> answers;
  final DateTime updatedAt;

  Map<String, dynamic> toStorageMap() => <String, dynamic>{
    'currentStep': currentStep,
    'input': input.toStorageMap(),
    'questions': questions.map((e) => e.toStorageMap()).toList(),
    'answers': answers.map((e) => e.toStorageMap()).toList(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory FinancialPlanDraft.fromStorageMap(Map<dynamic, dynamic> raw) {
    final json = Map<String, dynamic>.from(raw);
    final updatedAt = DateTime.tryParse((json['updatedAt'] ?? '').toString());
    if (updatedAt == null || json['input'] is! Map) {
      throw const FormatException('Draf planner tidak valid.');
    }
    final rawQuestions = json['questions'];
    final rawAnswers = json['answers'];
    return FinancialPlanDraft(
      currentStep: _nonNegInt(json['currentStep']).clamp(0, 3),
      input: FinancialPlanCoreInput.fromStorageMap(json['input'] as Map),
      questions:
          rawQuestions is List
              ? rawQuestions
                  .whereType<Map>()
                  .map(
                    (e) => PlannerFollowUpQuestion.fromJson(
                      e,
                      inferLegacyChoice: true,
                    ),
                  )
                  .toList(growable: false)
              : const <PlannerFollowUpQuestion>[],
      answers:
          rawAnswers is List
              ? rawAnswers
                  .whereType<Map>()
                  .map(PlannerFollowUpAnswer.fromStorageMap)
                  .toList(growable: false)
              : const <PlannerFollowUpAnswer>[],
      updatedAt: updatedAt,
    );
  }
}

int _nonNegInt(dynamic value) {
  if (value is num && value.isFinite) {
    final rounded = value.round();
    return rounded < 0 ? 0 : rounded;
  }
  return 0;
}

int _anyInt(dynamic value) {
  if (value is num && value.isFinite) return value.round();
  return 0;
}

double _finiteDouble(dynamic value) {
  if (value is num && value.isFinite) return value.toDouble();
  return 0.0;
}
