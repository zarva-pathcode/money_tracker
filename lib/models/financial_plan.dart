import 'ai_chat.dart';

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

  Map<String, dynamic> toApiJson() => toStorageMap();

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
class PlannerFollowUpQuestion {
  const PlannerFollowUpQuestion({
    required this.id,
    required this.question,
    this.options = const <String>[],
    this.allowFreeText = true,
    this.hint,
  });

  final String id;
  final String question;
  final List<String> options;
  final bool allowFreeText;
  final String? hint;

  Map<String, dynamic> toStorageMap() => <String, dynamic>{
    'id': id,
    'question': question,
    'options': options,
    'allowFreeText': allowFreeText,
    if (hint != null) 'hint': hint,
  };

  factory PlannerFollowUpQuestion.fromJson(Map<dynamic, dynamic> raw) {
    final json = Map<String, dynamic>.from(raw);
    final id = (json['id'] ?? '').toString().trim();
    final question = (json['question'] ?? '').toString().trim();
    if (id.isEmpty || question.isEmpty) {
      throw const FormatException('Pertanyaan pendalaman tidak valid.');
    }
    final rawOptions = json['options'];
    final options =
        rawOptions is List
            ? rawOptions
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList(growable: false)
            : const <String>[];
    final rawHelper = (json['helper'] ?? json['hint'])?.toString().trim();
    final isTextType = json['inputType']?.toString().trim() == 'text';
    final allowCustom =
        isTextType ||
        (json.containsKey('allowCustomText')
            ? json['allowCustomText'] != false
            : json['allowFreeText'] != false);
    return PlannerFollowUpQuestion(
      id: id,
      question: question,
      options: options,
      allowFreeText: allowCustom,
      hint: (rawHelper != null && rawHelper.isNotEmpty) ? rawHelper : null,
    );
  }
}

/// Jawaban pengguna pada sesi pendalaman dinamis.
class PlannerFollowUpAnswer {
  const PlannerFollowUpAnswer({
    required this.questionId,
    required this.question,
    this.selectedOption,
    this.freeText = '',
  });

  final String questionId;
  final String question;
  final String? selectedOption;
  final String freeText;

  Map<String, dynamic> toStorageMap() => <String, dynamic>{
    'questionId': questionId,
    'question': question,
    if (selectedOption != null) 'selectedOption': selectedOption,
    'freeText': freeText,
  };

  Map<String, dynamic> toApiJson() => toStorageMap();

  factory PlannerFollowUpAnswer.fromStorageMap(Map<dynamic, dynamic> raw) {
    final json = Map<String, dynamic>.from(raw);
    return PlannerFollowUpAnswer(
      questionId: (json['questionId'] ?? '').toString(),
      question: (json['question'] ?? '').toString(),
      selectedOption: json['selectedOption']?.toString(),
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
    );
  }

  /// Ringkasan ringan untuk disisipkan ke `financialContext` `/v1/chat`.
  Map<String, dynamic> toAiContextSummary() {
    final chosen = selectedOption;
    return <String, dynamic>{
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
    );
  }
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
                  .map(PlannerFollowUpQuestion.fromJson)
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
