# Progress — Money Tracker

> File ini berisi status terakhir dari seluruh pekerjaan proyek.
> **WAJIB dibaca** di awal setiap sesi AI dan **WAJIB diupdate** di akhir setiap sesi.

## Current State

- **Branch:** dev
- **Last Updated:** 2026-12-18
- **Update Terbaru (2026-12-18):** Refactor UX Layar Hasil Financial Planner — kartu detail inline (`plan_result_detail_card.dart`) dengan metrik kunci, framework, trade-off, langkah aksi, gembok & `Atur Porsi` inline via `PlanRebalancer`, panel `Diskusi & Sanggah AI` inline (validasi klien, 422, retry, 3 putaran, `Urungkan Revisi`), penghapusan tombol `Bedah AI`/panel modal dari layar hasil, footer satu tombol `Terapkan Rencana Ini`, serta bottom sheet tetap opaque. `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **773/773 lulus (0 failed)**.
- **Build Status:** ✅ Fase 3 Agentic AI Assistant (kontrak `action` `/v1/chat` `monera-finance-core v1.2.0`, kartu `ask_user` interaktif, proposal `propose_plan`/`propose_revision` dengan persetujuan manusia, `AgenticPlanExecutor` atomik + rollback pengaman saldo) + bugfix bottom sheet opaque Fase 1–3. `dart analyze` 0 error/0 warning (11 info pre-existing). `flutter test --reporter=compact` **768/768 lulus (0 failed)**. Riwayat: Bottom Sheet Opaque 768; Agentic AI Phase 3 764; Planner Phase 2 746; Planner Phase 1 732; Demo Backup JSON 714; Final Pre-Demo Pack 709; Fix Camera Preview 703; Hardening Guardrail 700; Optimasi Voice 682; Bugfix Voice 669; Kalibrasi Motion 647; Motion Wave 3 641; Motion Wave 2 633; Motion Wave 1 626; Redesain Onboarding 614; First-Launch Planner 609; Data Demo & PDF 595; Langganan Rutin …
  595; Planner UI/UX Polish 547; Hybrid Planner 543; AI Thinking UX 533; UI Status & Kuota AI 530; BYOK Auto-Detect & AI History 529; AI Composer Dock & Kuota 513; Preset BYOK 502; BYOK & Mode AI 494; AI Placement & Custom OCR Camera 462; Fix tanggal OCR 434; Fix layar hitam 433; Fix scan 432; OCR Hybrid 429; Logging 411; Fase AI Gateway 408; Fase AI mock 393; Batch 7 368; Batch 6 359; Batch 5 341; Batch 4 313; Batch 3 292; Batch 2 279; Batch 1 249.
- **App Status:** Functional — Rebrand tampilan aplikasi menjadi **Monera** (label Android/iOS, `MaterialApp.title`, onboarding, Pengaturan, ekspor PDF/CSV, pesan notifikasi, web title); retry AI/planner tersedia, target khusus planner otomatis tersinkron ke Target Impian, rencana dapat disanggah/didiskusikan dengan AI, dan Asisten AI kini mampu bertanya via chip, menawarkan proposal rencana/revisi interaktif dengan pratinjau Rupiah deterministik, serta mengeksekusi/membatalkan perubahan secara atomik setelah persetujuan pengguna; seluruh bottom sheet kini memakai permukaan solid opaque `#F6F7FA` dengan sudut atas 24px, border `#E2E8F0`, handle, barrier gelap, dan padding aman keyboard; APK release dengan env produksi siap install.

## In Progress

- (none)

## Blocked

- (none)

## Recently Completed (2026-12-18) — Refactor UX Layar Hasil Financial Planner (Inline Detail, Edit & Sanggah AI)

- **Perubahan:**
  - Menambahkan `lib/features/planner/widgets/plan_result_detail_card.dart`: kartu detail strategi terpilih dengan header + badge rujukan framework, blok basis/whyItFits, grid metrik responsif (Jatah Hari Ini + sisa hari periode, Tabungan/Bulan + persentase, Kewajiban Tetap, Estimasi Target Impian/proyeksi tabungan; delta saat revisi), trade-off, langkah aksi bernomor, rincian pos + rationale, ikon gembok inline per pos, mode `Atur Porsi`/`Selesai` dengan slider + tombol ± real-time via `PlanRebalancer`, pesan lock inline, dan `Reset ke Saran AI`.
  - Menambahkan panel `Diskusi & Sanggah AI` inline di bawah kartu yang sama: chip pos terkunci, 4 ide cepat, counter `x/500`, `PlannerRevisionFeedbackGuard`, tombol kirim anti double-tap, 422 OFF_TOPIC inline tanpa retry, error transien + `Coba Lagi` yang mempertahankan teks, hasil 200 memperbarui opsi di tempat + delta + badge `Terjaga`, banner ringkasan revisi + `Urungkan Revisi`, serta batas 3 putaran.
  - `lib/features/planner/screens/financial_plan_result_screen.dart`: menghapus tombol `Bedah AI`/`Bedah Rencana dengan AI` (surplus), `Ubah Porsi Manual`, dan `Diskusi / Sanggah AI` berbasis modal; menyinkronkan opsi terpilih/edit/revisi/undo ke `_profile.options`; footer surplus menjadi satu tombol primer penuh `Terapkan Rencana Ini` berlatar solid; jalur defisit tetap memakai `Bedah Solusi dengan AI`.
  - Bottom sheet opaque dipertahankan untuk `plan_allocation_editor_sheet.dart`, `planner_revision_sheet.dart` (Living Plan), `AppGlassSheet`, `AppTheme`, dan seluruh `showModalBottomSheet`.
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **773/773 lulus (0 failed)**. Test baru: `test/widgets/planner_inline_result_refactor_test.dart` (5 test). Test diperbarui: `financial_planner_flow_test.dart`, `initial_planner_flow_navigation_test.dart`, `planner_explainable_rebalancer_living_test.dart`, `planner_revision_sheet_test.dart`.
- **Chaos Note — Refactor Inline Planner:**
  1. Skenario: penguncian pos lalu geser pos lain di layar sempit; atau semua pos lain terkunci.
     Titik gagal: `lib/features/planner/widgets/plan_result_detail_card.dart` (`_toggleLock`, `_onCategoryRequested`, `_applyRebalance`).
     Perilaku lama: edit porsi lewat bottom sheet terpisah dan hasil tidak terlihat langsung di metrik kartu.
     Perbaikan: `PlanRebalancer` dipakai real-time; pos terkunci tidak berubah; pesan `PlanRebalancer.lockMessage` tampil inline; metrik dan rincian pos diperbarui tanpa modal.
     Bukti: `planner_inline_result_refactor_test.dart` (`kunci inline dan Atur Porsi...`) lulus.
  2. Skenario: revisi AI sukses lalu `Urungkan Revisi`, atau error 422/transien/timeout setelah user mengetik sanggahan.
     Titik gagal: `lib/features/planner/widgets/plan_result_detail_card.dart` (`_submitRevision`, `_undoLastRevision`) dan `financial_plan_result_screen.dart` (`_handleOptionChanged`).
     Perilaku lama: revisi hanya diterapkan via `Pakai Revisi Ini`; teks berisiko hilang saat error; undo tidak tersedia.
     Perbaikan: snapshot opsi + saran disimpan per `_RevisionEntry`; opsi aktif diperbarui di tempat dan dipetakan aman ke parent; history dibangun dari entri; 422 mempertahankan teks tanpa retry; error transien mempertahankan teks + `Coba Lagi`; undo memulihkan opsi dan putaran.
     Bukti: `planner_inline_result_refactor_test.dart` (`validasi klien...`, `200 OK...`, `tiga putaran...`) dan `planner_revision_sheet_test.dart` integrasi inline lulus.

## Recently Completed (2026-12-17) — Bugfix Bottom Sheet Opaque (Fase 1–3)

- **Akar masalah:** `lib/themes/app_theme.dart` menyetel `bottomSheetTheme.backgroundColor` dan `modalBackgroundColor` ke `Colors.transparent`; `AppGlassSheet` memakai gradient kaca `0xBA/0xA8/0x9E` (~62–73% alpha) + `BackdropFilter`; puluhan pemanggil `showModalBottomSheet` meng-override `backgroundColor: Colors.transparent`; serta `showPlanAllocationEditorSheet` dan `showPlannerRevisionSheet` memanggil `AppGlassSheet.show` tanpa membungkus konten dengan `AppGlassSheet` (sehingga tidak punya surface, handle, border, padding sendiri).
- **Perbaikan:**
  - Menambah konstanta `AppTheme.sheetSurface` (`#F6F7FA` opaque), `sheetBorder` (`#E2E8F0`), `sheetBarrier` (`#73141824` ~45%), dan `sheetShape` (radius atas 24) serta menerapkannya pada `bottomSheetTheme` + `clipBehavior: Clip.antiAlias`.
  - `AppGlassSheet` kini memakai `Material` solid `#F6F7FA` (`Key('app_glass_sheet_surface')`), sudut atas 24, border atas `#E2E8F0`, drag handle 40×4, padding bawah `padding.bottom + viewInsets.bottom`, tanpa gradient/`BackdropFilter`; `AppGlassSheet.show` memakai `useSafeArea: true`, background solid, shape, clip, dan barrier gelap 45%.
  - Seluruh pemanggil `showModalBottomSheet` (AI, Beranda, Rencana/Anggaran, Planner, Laporan, Pengaturan, Langganan, Filter, Overspend, Transaksi, Pengingat) diseragamkan memakai `isScrollControlled`, `useSafeArea: true`, `backgroundColor: AppTheme.sheetSurface`, `barrierColor: AppTheme.sheetBarrier`, `shape: AppTheme.sheetShape`, `clipBehavior: Clip.antiAlias`. Sheet custom (`budget_tab`, `reminder_settings_screen`, `plan_screen` opsi rencana, `expense_tile`) memakai surface solid + radius atas 24.
  - `showPlanAllocationEditorSheet` dan `showPlannerRevisionSheet` kini membungkus `PlanAllocationEditorSheet`/`PlannerRevisionSheet` dengan `AppGlassSheet`.
- **Verifikasi:** `test/widgets/bottom_sheet_surface_test.dart` (3 test: AppGlassSheet surface opaque + barrier + handle, PlanAllocationEditorSheet 320px/2.0 + keyboard, PlannerQuotaWarningSheet 320px/2.0) dan test opacity di `planner_revision_sheet_test.dart` lulus. `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **768/768 lulus (0 failed)**.
- **Chaos Note — Bottom Sheet Opaque:**
  1. Skenario: keyboard terbuka (`viewInsets.bottom`) pada sheet editor porsi di layar 320px + TextScaler 2.0.
     Titik gagal: `lib/shared/widgets/app_glass_sheet.dart` (padding bawah) dan `plan_allocation_editor_sheet.dart`.
     Perilaku lama: area bawah sheet transparan/tak terlindungi inset keyboard sehingga konten belakang tembus.
     Perbaikan: surface `Material` solid dengan padding bawah `padding.bottom + viewInsets.bottom`; semua showModalBottomSheet memakai `useSafeArea`.
     Bukti: `bottom_sheet_surface_test.dart` (`showPlanAllocationEditorSheet opaque dan bebas overflow di 320px + TextScaler 2.0 dengan keyboard`) lulus.
  2. Skenario: sheet yang memakai lagi `AppGlassSheet.show` (living plan/editor/sanggah) dan sheet custom tanpa AppGlassSheet dirender saat tema dimulai.
     Titik gagal: `lib/themes/app_theme.dart`, `plan_allocation_editor_sheet.dart`, `planner_revision_sheet.dart`, `plan_screen.dart`, `budget_tab.dart`, `reminder_settings_screen.dart`, `expense_tile.dart`.
     Perilaku lama: `backgroundColor` theme transparan dan builder tidak dibungkus `AppGlassSheet` → konten layar belakang tembus.
     Perbaikan: tema solid opaque + pembungkusan `AppGlassSheet` + override `backgroundColor` seluruh pemanggil ke `sheetSurface`; barrier gelap 45%.
     Bukti: `bottom_sheet_surface_test.dart` (surface `a == 1.0`, barrier alpha ≥ 0.4) dan `planner_revision_sheet_test.dart` (surface opaque 320px/2.0) lulus.

## Recently Completed (2026-12-17) — Fase 3 Agentic AI Assistant (Monera Finance Core v1.2.0)

- **Kontrak action (`features/ai/models/chat_action.dart`):** `ChatAction` sealed (`ChatAnswerOnlyAction`, `ChatAskUserAction`, `ChatProposePlanAction`, `ChatProposeRevisionAction`) + `ChatInferredProfile`, `ChatCustomGoal`, `ChatRecurringSuggestion`, `ChatActionStatus` (`pending`/`applied`/`rolled_back`/`superseded`). `ask_user` memakai ulang parser `PlannerFollowUpQuestion` Fase 1 (fallback field lama + degradasi `options < 2` ke `text`), `planOption`/`revisedOption` memakai ulang `AiPlannerOptionDraft.fromJson`, `revisionExplanation` memakai `PlannerRevisionExplanation`. Parser fail-safe: action hilang/rusak/tipe tak dikenal jatuh ke `answer_only` tanpa exception.
- **Model riwayat (`models/ai_chat.dart`, `models/agentic_execution_receipt.dart`):** `AiChatMessage` menambah `action`, `actionStatus` (default `pending` untuk proposal), `answeredQuestions`, dan `executionReceipt`; serialisasi Hive backward-compatible untuk pesan lama tanpa action. `AgenticExecutionReceipt` menyimpan ringkasan eksekusi dan snapshot `previousActivePlan`, `previousBudgets`, `previousGoalState`, `createdGoalId`, `createdRecurringIds`, `duplicateRecurringTitles`, dan `rollbackNotes` yang aman diserialisasi JSON.
- **`AiChatProvider`:** `ask(..., answeredAskUserIndex)` menandai kartu `ask_user` terjawab; `updateProposalOption` memperbarui opsi hasil editor manual; `recordActionOutcome` menyimpan status + receipt ke riwayat Hive; proposal baru otomatis men-supersede proposal lama yang masih `pending`; `openSession` memulihkan action/status/receipt.
- **Konteks AI (`models/financial_plan.dart`):** `FinancialPlanProfile.toAiContextSummary()` kini mengirim blok `activePlan` lengkap (`id` wire `protective`/`balanced`/`accelerated`, `title`, `monthlyIncome`, `categoryWeights` ternormalisasi, `variableWeight`, `lifestyleWeight`, `savingWeight`, `lockedCategories` yang dipetakan ke kategori tersedia) ke `financialContext` `/v1/chat`.
- **`services/agentic_plan_executor.dart`:** `AgenticPlanExecutor` + `AgenticProposalHydration`:
  - `hydrateProposal` menghitung nominal deterministik 100% di Dart. Untuk `propose_plan`, `inferredProfile` (pemicu input) dipetakan ke `FinancialPlanCoreInput` dengan kewajiban tetap sekali saja (tidak double-count), lalu `FinancialPlannerEngine.hydrateAiPlan` mengunci tugas bobot → Rupiah (total fixed + kategori + tabungan = pemasukan; tanpa selisih pembulatan). Untuk `propose_revision`, memakai ulang `PlannerRevisionDiffEngine.hydrateRevision` + `compare` terhadap `activePlan`, menjaga `lockedCategories`, dan menghormati `respectedLockedCategories`.
  - `executeProposal` menyimpan snapshot sebelum mutasi lalu menerapkan serentak: `activePlan` (framework/tradeOff/rationales/locks/actionSteps), `BudgetProvider` (update/add/delete pos 0), target tabungan (`currentAmount: 0` untuk baru; update nominal/deadline tanpa mengubah `currentAmount` untuk lama; pencocokan case-insensitive & trimmed), dan tagihan rutin terpilih (anti-duplikat, billingDay aman 1..31, `createdRecurringIds`). Transaksi historis dan saldo kas tidak pernah disentuh. Kegagalan di tengah jalur memicu pemulihan otomatis dari receipt.
  - `rollbackExecution` mengembalikan `activePlan` (atau menghapus bila sebelumnya belum ada) dan anggaran persis seperti semula; target update dikembalikan nominal/deadline tanpa menyentuh `currentAmount`; target baru dihapus hanya jika `currentAmount == 0`, sedangkan jika sudah ada setoran target dipertahankan + catatan rollback; hanya item tagihan rutin di `createdRecurringIds` yang dihapus.
- **UI (`features/ai/widgets/ai_agentic_cards.dart`, `ai_assistant_screen.dart`, `ai_result_view.dart`, `ai_loading_view.dart`, `ai_error_view.dart`, `ai_thread_parts.dart`):**
  - `AiAskUserCard`: chip `single_choice`/`multiple_choice` dengan batas `maxSelect`, chip `Lainnya...` + input tersanitasi, `helperText`, validasi jawaban, tombol **Kirim Jawaban** anti double-tap, dan tampilan read-only setelah terjawab; jawaban digabung menjadi pesan natural lalu dikirim lewat `AiChatProvider`.
  - `AiProposalCard`: status badge (`Menunggu Persetujuan`, `Sudah Diterapkan`, `Dibatalkan`, `Digantikan Revisi Baru` dengan kartu redup non-interaktif), ringkasan, framework expandable (`basis`/`whyItFits`), `tradeOff`, `assumptions`, metrik dart (Jatah Hari Ini, Alokasi Tabungan, Estimasi Target), `revisionExplanation` + diff Sebelum vs Sesudah + badge `Terjaga`, rincian pos + rationale, preview Target Impian, checkbox opt-in tagihan rutin, tombol **Setujui & Jalankan**, **Ubah Manual** (reuse `plan_allocation_editor_sheet.dart` via `draftFromEditedOption`), hint sanggah, receipt + **Batalkan Perubahan** dengan dialog konfirmasi. Semua aman di `320px` + `TextScaler.linear(2.0)` dan patuh reduce motion.
- **DI (`main.dart`):** `Provider<AgenticPlanExecutor>` didaftarkan dengan `FinancialPlanProvider`, `BudgetProvider`, `PlanProvider`, dan `SubscriptionProvider`.
- **Verifikasi:** test baru 18: `test/services/gateway_ai_chat_agentic_test.dart` (8), `test/services/agentic_plan_executor_test.dart` (6), `test/widgets/ai_agentic_chat_test.dart` (4). Widget test mencakup `ask_user`, `propose_plan` (uncheck recurring, Ubah Manual, Setujui & Jalankan, Batalkan Perubahan), `propose_revision` (diff + lock `Terjaga`), supersede proposal lama, semuanya di `320px` + `TextScaler.linear(2.0)` dengan `disableAnimations: true`. `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **764/764 lulus (0 failed)**. Tidak ada commit otomatis.
- **Chaos Note — Fase 3 Agentic AI Assistant**:
  1. Skenario: respons live `propose_plan` dengan `monthlyIncome: 5000000`, `fixedObligations: 1600000`, dan `categoryWeights['Tagihan']: 0.32` (total 1.0) berisiko memotong kewajiban tetap dua kali atau menyisakan selisih pembulatan.
     Titik gagal: `lib/services/agentic_plan_executor.dart` (`_inputFromInferredProfile`, `_hydratePlan`) dan `lib/services/financial_planner_engine.dart`.
     Perilaku lama: konversi bobot manual bisa menambahkan `fixedObligations` ke kategori lalu memotongnya lagi, atau total kategori tidak sama dengan dana yang dapat dialokasikan.
     Perbaikan: kewajiban tetap dipetakan sekali ke `FinancialPlanCoreInput` (kos/cicilan/other), diagnosis dihitung oleh engine, kategori didistribusikan hanya dari spendingBudget hasil bobot utama; total `fixedAmount + kategori + savingAmount` selalu sama dengan pemasukan.
     Bukti: `gateway_ai_chat_agentic_test.dart` (live payload total 5.000.000; Tagihan 0.32 tetap total 5.000.000 dan fixed 1.600.000 hanya sekali) lulus.
  2. Skenario: proposal baru datang saat proposal lama masih `pending`, atau data riwayat Hive lama tidak memiliki field `action`/`actionStatus`/`executionReceipt`.
     Titik gagal: `lib/providers/ai_chat_provider.dart` (`_appendExchange`) dan `lib/models/ai_chat.dart` (`fromStorageMap`).
     Perilaku lama: proposal lama tetap bisa dieksekusi (versi usang), atau pesan lama gagal dibaca karena field baru wajib.
     Perbaikan: proposal pending lama ditandai `superseded` + non-interaktif; parser action/status/receipt fail-safe; pesan lama tanpa action tetap terbaca normal.
     Bukti: `gateway_ai_chat_agentic_test.dart` (supersede + serialisasi pesan lama/baru) dan `ai_agentic_chat_test.dart` (`Digantikan Revisi Baru`, hanya satu tombol eksekusi) lulus.
  3. Skenario: rollback setelah target baru sudah menerima setoran (`currentAmount > 0`), sementara anggaran & activePlan harus kembali persis; atau eksekusi gagal di tengah jalur.
     Titik gagal: `lib/services/agentic_plan_executor.dart` (`executeProposal`, `rollbackExecution`, `_restoreBudgets`).
     Perilaku lama: target baru bisa terhapus walau bersaldo (merusak ledger tabungan), atau anggaran/activePlan tertinggal setengah berubah.
     Perbaikan: snapshot sebelum mutasi + pemulihan otomatis saat gagal; rollback menghapus target baru hanya bila `currentAmount == 0`, mempertahankan target bersaldo dengan catatan; target lama dikembalikan nominal/deadline tanpa mengubah `currentAmount`; hanya recurring di `createdRecurringIds` yang dihapus; transaksi & saldo kas tidak disentuh.
     Bukti: `agentic_plan_executor_test.dart` (rollback normal, rollback pengaman saldo target 250.000 dipertahankan + catatan, rollback revisi target lama) dan `ai_agentic_chat_test.dart` (Setujui & Jalankan → Batalkan Perubahan mengembalikan state) lulus.

## Recently Completed (2026-12-17) — Fase 2 Upgrade Financial Planner (Sanggah & Diskusi AI — Monera Finance Core v1.1.0)

- **Model & kontrak (`features/planner/models/planner_revision.dart`):** `PlannerRevisionTurn` (`feedback`, `summary`), `PlannerRevisionExplanation` (`acknowledgedFeedback`, `changesMade`, `tradeOffImpact`, `constraintNote`), dan `PlannerRevisionResult` (`revisedOption`, `revisionExplanation`, `respectedLockedCategories`, `remainingQuota`, `meta`). `revisedOption` diparse ulang lewat `AiPlannerOptionDraft.fromJson` sehingga `id`/title/subtitle/isRecommended/rationale/framework/tradeOff/categoryRationales/weights/categoryWeights/actionSteps terbaca lengkap.
- **Gateway (`gateway_planner_service.dart`):** `PlannerRevisionService.revisePlan` memanggil `POST /v1/planner/revise` dengan header standar + BYOK; body `mode` (preferensi aktif `AiChatProvider`), `coreInput` (input + diagnosis), `currentOption` (bobot utama, `categoryWeights`, `lockedCategories`, framework/tradeOff/rationales/actionSteps), `userFeedback` tersanitasi 3–500 karakter, dan `revisionHistory` maks 3 entri terakhir. `200 OK` memparse meta/kuota (BYOK `remainingQuota: null` tidak memotong kuota); `422 OFF_TOPIC_FEEDBACK` → `PlannerOffTopicFeedbackException` (`retryable: false`, pesan server, tanpa ubah kuota); `429`/`502`/`503`/`504`/timeout/offline → `PlannerRevisionException` retryable.
- **Guardrail klien (`utils/planner_revision_feedback_guard.dart`):** Menolak input kosong/spasi, `< 3` karakter, `> 500` karakter, serta teks acak/berulang sebelum request; memakai `PlannerTextSanitizer`. Sheet menampilkan penghitung `x/500` dan pesan helper ramah.
- **Mesin diff deterministik (`services/plan_revision_diff.dart`):** `PlannerRevisionDiffEngine` menormalkan bobot float seperti `0.09999999999999998` (12 desimal) lalu menghitung nominal Rupiah bulat dengan total tepat sama `allocatableIncome`. `hydrateRevision` menjaga pos terkunci persis (case-insensitive) dan menyisakan pembulatan deterministik; `compare` menghasilkan delta per kategori (`beforeAmount`, `afterAmount`, `deltaAmount`, `isLocked`), delta Jatah Hari Ini, tabungan bulanan, dan estimasi bulan Target Impian tanpa pembagian nol/NaN.
- **UI & integrasi:** `PlannerRevisionSheet` menyediakan chip lock pos, 4 ide cepat, input multi-baris + counter/turn `Putaran x/3`, submit anti double-tap, banner 422 inline tanpa tombol retry, error transien + **Coba Lagi** yang mempertahankan teks, kartu penjelasan AI + framework + perbandingan Sebelum vs Sesudah + badge `Terjaga`, tombol **Pakai Revisi Ini**, **Sanggah Lagi** (maks 3 putaran, `revisionHistory` memakai `{feedback, summary}`), dan **Batalkan Revisi**. Tombol `Diskusi / Sanggah AI` tersedia di detail strategi layar hasil wizard (`financial_plan_result_screen.dart`) dan kartu Rencana Aktif/Living Plan (`living_plan_adjustment.dart`). Pakai revisi di wizard memperbarui opsi draf sebelum `Terapkan Rencana Ini`; di Living Plan memperbarui `activePlan`, `BudgetProvider` (update/add/delete pos 0), dan Jatah Hari Ini tanpa menyentuh transaksi historis, saldo kas, maupun `currentAmount` tabungan.
- **Verifikasi:** `test/services/gateway_planner_revise_test.dart` (5), `test/services/plan_revision_diff_test.dart` (4), `test/widgets/planner_revision_sheet_test.dart` (5) lulus; `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **746/746 lulus (0 failed)**. Seluruh widget test baru diuji pada `320px` + `TextScaler.linear(2.0)` dengan `disableAnimations: true` dan `pumpAndSettle()`. Tidak ada commit otomatis.
- **Chaos Note — Fase 2 Upgrade Financial Planner**:
  1. Skenario: Worker membalas `422 OFF_TOPIC_FEEDBACK` saat pengguna menulis sanggahan di luar topik keuangan atau jailbreak.
     Titik gagal: `lib/services/gateway_planner_service.dart` (`revisePlan`, mapping `_GatewayFailure`) dan `planner_revision_sheet.dart` (`_submit`).
     Perilaku lama: error 422 diperlakukan sebagai kegagalan jaringan generik; kuota bisa ikut berubah dan tombol retry jaringan muncul.
     Perbaikan: `PlannerOffTopicFeedbackException` (`retryable: false`) membawa pesan server langsung; `_postJson` tidak memanggil `_onQuotaSnapshot` untuk kode ini; sheet menampilkan banner inline tanpa tombol retry dan mempertahankan teks input.
     Bukti: `gateway_planner_revise_test.dart` (`422 OFF_TOPIC_FEEDBACK ... tanpa mengubah kuota`, `quotaCalls == 0`) dan `planner_revision_sheet_test.dart` (`validasi klien ... lalu 422 OFF_TOPIC tampil inline tanpa tombol retry`) lulus.
  2. Skenario: bobot float server `0.09999999999999998` + pos `Tagihan` terkunci + perubahan porsi tabungan.
     Titik gagal: `lib/services/plan_revision_diff.dart` (`cleanWeight`, `hydrateRevision`, `compare`).
     Perilaku lama: pembulatan float berpotensi menghasilkan selisih Rp 1–100, pos terkunci berubah, atau target bulan tidak konsisten.
     Perbaikan: bobot dibersihkan ke 12 desimal dan dinormalisasi, total alokasi dikunci tepat sama `allocatableIncome`, pos terkunci memakai nominal sebelum persis, distribusi sisa memakai metode sisa terbesar deterministik, target memakai `ceil(target/saving)` dengan guard nol.
     Bukti: `plan_revision_diff_test.dart` (4 test: float bersih & total 8.000.000, lock Tagihan `isLocked: true`, delta Jatah Hari Ini 186.667 → 146.667 & target 5 → 4 bulan, tanpa target null/pembagian nol) lulus.
  3. Skenario: error transien `503`/timeout saat mengirim sanggahan, pengguna menekan **Coba Lagi**, lalu melakukan hingga 3 putaran dan `Pakai Revisi Ini` di Living Plan.
     Titik gagal: `planner_revision_sheet.dart` (`_submit`, `_reviseAgain`, `_applyRevision`), `living_plan_adjustment.dart` (`openLivingPlanRevision`), `financial_plan_provider.dart` (`revisePlan`).
     Perilaku lama: retry berisiko menghapus teks; putaran tak terbatas; revisi tidak tersinkron ke budget/Jatah Hari Ini atau menyentuh saldo.
     Perbaikan: error transien menampilkan **Coba Lagi** yang mengirim ulang teks sama; `_history` menyimpan `{feedback, summary}` dan tombol **Sanggah Lagi** nonaktif pada putaran 3; `BudgetProvider` disinkronkan (termasuk hapus pos 0) dan `applyPlan` mempertahankan `currentAmount`/transaksi/kas.
     Bukti: `planner_revision_sheet_test.dart` (error transien retry tanpa hapus teks, 200 OK + penjelasan/perbandingan, 3 putaran, Pakai Revisi di wizard, Living Plan `activePlan` + `BudgetProvider` + Jatah Hari Ini berubah sementara transaksi/saldo kas/`currentAmount` 1.500.000 tetap) lulus.

## Recently Completed (2026-12-17) — Fase 1 Upgrade Financial Planner (Monera Finance Core v1.0.0)

- **Kontrak & model:** `PlannerFollowUpQuestion` membaca `type`/`inputType`, `options` maks 5, `allowOther`/`allowCustomText`/`allowFreeText`, `helperText`/`helper`/`hint`, `maxSelect` clamp 2..5 khusus multiple choice, degradasi ke `text` bila field/opsi tidak valid; `PlannerFollowUpAnswer` mendukung `selectedOptions` + `answer` gabungan tersanitasi `PlannerTextSanitizer`. `AiPlannerOptionDraft`/`FinancialPlanOption`/`FinancialPlanProfile` menerima `PlanFrameworkReference`, `tradeOff`, `categoryRationales`, `lockedCategories`; helper lookup rationale case-insensitive/trimmed + alias kategori lokal; semua field baru opsional sehingga profil/draft lama tanpa field tetap terbuka.
- **Follow-up UI:** `PlannerFollowUpView` kini merender `single_choice`, `multiple_choice` (badge `x / maxSelect`, feedback `Maksimal N pilihan`, toggle aman), `allowOther` + chip `Lainnya...` + TextField tersanitasi, `helperText` tipis, validasi jawaban wajib, dan mempertahankan jawaban saat retry `generatePlan` (loop `Coba Lagi` wizard).
- **Explainable UI:** kartu rujukan `framework` (badge nama, basis, whyItFits), kotak `tradeOff`, dan rationale per kategori tampil di detail strategi/hasil & Rencana Aktif; data lama dengan field null/kosong tidak menampilkan blok kosong; badge framework ringkas di kartu opsi.
- **Lock & Rebalance:** service murni `PlanRebalancer` (`lib/services/plan_rebalancer.dart`) menghitung ulang alokasi kategori + Tabungan secara deterministik (total selalu sama dengan `allocatableIncome`, tanpa negatif/NaN/Infinity, pembulatan Rupiah ke pos fleksibel terakhir, lock nominal/bobot, distribusi proporsional, pesan `Buka kunci minimal satu pos lain untuk mengubah nominal ini`, ETA target & Jatah Hari Ini). Editor `PlanAllocationEditorSheet` menyediakan lock/unlock, slider, input nominal presisi, preview live, comparison Sebelum vs Sesudah, dan Reset ke Saran AI; `Ubah Porsi Manual` tersedia di layar hasil sebelum Terapkan Rencana.
- **Living Plan:** kartu `Ringkasan Rencana Aktif` + tombol `Sesuaikan Rencana` di halaman Rencana; editor bisa mengubah pemasukan bulanan dan porsi kategori; simpan memperbarui `activePlan` (termasuk `lockedCategories`), menyinkronkan `BudgetProvider` (termasuk menghapus anggaran yang diporsi 0) sehingga kartu Jatah Hari Ini Beranda ikut berubah, tanpa menyentuh transaksi historis, saldo kas, atau `currentAmount` tabungan.
- **Verifikasi:** `test/services/plan_rebalancer_test.dart` (7), `test/services/planner_phase1_contract_test.dart` (7), `test/widgets/planner_follow_up_multi_type_test.dart` (1), `test/widgets/planner_explainable_rebalancer_living_test.dart` (3) lulus; `dart analyze` 0 error/0 warning (11 info pre-existing); full suite **732/732 lulus**. UI diuji di `320px` + `TextScaler.linear(2.0)` dengan `disableAnimations: true` dan `pumpAndSettle()`. Tidak ada commit otomatis.
- **Chaos Note — Fase 1 Upgrade Financial Planner**:
  1. Skenario: semua pos lain dikunci atau berada di batas minimum 0 saat pengguna menggeser satu pos.
     Titik gagal: `lib/services/plan_rebalancer.dart` (`rebalance`, `_fitToTotal`, `_distributeProportional`).
     Perilaku lama: perubahan tidak dibatasi/didistribusikan konsisten; berisiko total != allocatableIncome atau negatif.
     Perbaikan: pos terkunci kebal perubahan, klamp deterministik, distribusi proporsional + sisa pembulatan ke pos fleksibel terakhir, status `isLimited` + pesan lock saat tidak ada penyerap.
     Bukti: `plan_rebalancer_test.dart` (lock nominal/bobot + total 100%, semua pos terkunci, batas minimum nol, pembulatan 1.000.003, rebalanceTotal) lulus; widget editor `320px + TextScaler 2.0` lulus.
  2. Skenario: data Hive/JSON lama tanpa `framework`, `tradeOff`, `categoryRationales`, `lockedCategories`, atau draft tanpa `type`.
     Titik gagal: `lib/models/financial_plan.dart` (`fromStorageMap`/`fromJson`) dan `PlanFrameworkReference.fromJson`.
     Perilaku lama: field baru tidak dikenal; risiko crash/null saat membuka rencana lama.
     Perbaikan: semua field opsional dengan default kosong/null, parser toleran, fallback field lama, `inferLegacyChoice` untuk draft lama, UI menyembunyikan blok explainable yang kosong.
     Bukti: `planner_phase1_contract_test.dart` (profil lama, draft lama, fallback parser) + `financial_plan_storage_service_test.dart` lulus; widget data lama di `320px + TextScaler 2.0` lulus.
  3. Skenario: retry `Coba Lagi` setelah `generatePlan` gagal dengan jawaban multiple choice + `Lainnya` + teks; serta double-tap submit editor/retry.
     Titik gagal: `financial_planner_wizard_screen.dart` (`_submitFollowUp`), `planner_follow_up_view.dart`, `gateway_planner_service.dart`.
     Perilaku lama: follow-up hanya single option dan payload tidak membawa `selectedOptions`; risiko jawaban hilang saat retry.
     Perbaikan: loop retry memakai `_answers` yang sama, payload mengirim `selectedOptions` + `answer` tersanitasi, state view dipertahankan/didUpdateWidget aman.
     Bukti: `gateway_planner_service_test.dart` + `planner_phase1_contract_test.dart` + `financial_planner_flow_test.dart` (retry follow-up/generate) + `planner_follow_up_multi_type_test.dart` lulus.
  4. Skenario: menyimpan Living Plan setelah ubah pemasukan/porsi (`openLivingPlanAdjustment` / `FinancialPlanProvider.applyPlan`).
     Titik gagal: `living_plan_adjustment.dart`, `financial_plan_provider.dart`, callback `onApplyCategoryBudgets` di `main.dart`.
     Perilaku lama: hanya `activePlan` tersimpan tanpa sinkronisasi anggaran/porsi 0; risiko Jatah Hari Ini tidak berubah atau double-tap.
     Perbaikan: applyPlan atomik menyimpan profil + lock, sinkronisasi BudgetProvider (update/add/delete pos 0), callback savings goal preserve `currentAmount`; transaksi/kas tidak disentuh.
     Bukti: `planner_explainable_rebalancer_living_test.dart` (Living Plan) + `financial_planner_flow_test.dart` lulus.

## Recently Completed (2026-12-17) — Data Dummy Demo JSON Monera

- **File:** `docs/demo/monera_demo_backup.json` (envelope v2 `version: 2`, `appName: MoneyTracker`) berisi 22 transaksi (3 income Rp6.800.000, 18 pengeluaran harian Rp2.800.000, 1 setoran tabungan Rp1.500.000), 1 target `Dana Darurat` (target Rp6.000.000, terkumpul Rp1.500.000, deadline 30 Juni 2027), dan 2 anggaran (`Makanan` Rp1.200.000, `Transportasi` Rp600.000). Tidak ada target `Beli Laptop`.
- **Konsistensi ledger:** saldo kas `Rp2.500.000`, saldo tabungan `Rp1.500.000`, Total Kekayaan `Rp4.000.000`; `currentAmount` target sama dengan mutasi expense `Tabungan` ber-`planId`. Penyesuaian pemasukan ke Rp6.800.000 diperlukan agar ledger tabungan 1,5 juta, pengeluaran harian 2,8 juta, dan target saldo kas 2,5 juta konsisten.
- **Batasan skema impor:** impor JSON v2 hanya memuat `expenses`, `plans`, `budgets`; `subscriptions`, `activePlan`, dan pengaturan periode tidak diimpor (tidak dimasukkan ke JSON).
- **Verifikasi:** `test/demo_backup_import_test.dart` 5/5 lulus memakai `ImportService.parseJsonContent` + `BackupRestoreService.restoreBackup`; `dart analyze` 0 error/0 warning (11 info pre-existing); full suite **714/714 lulus**. Kode produksi tidak diubah.

## Recently Completed (2026-12-17) — Final Pre-Demo Pack

- **Tugas 1 — Retry AI & Financial Planner:**
  - `PlannerQuotaWarningAction` ditambah `retry`; sheet error kini memiliki tombol primer **Coba Lagi** (`planner_warn_retry`) dengan guard anti double-tap (`_isHandling`) dan tetap mempertahankan opsi BYOK, **Simpan Draf & Lanjut Nanti**, serta **Tetap Lanjut Mode Standar**.
  - Wizard `FinancialPlannerWizardScreen` menjalankan loop retry untuk `/v1/planner/follow-up` dan `/v1/planner/generate` dengan payload input/jawaban yang sama (tidak menghapus form) serta provider `isLoading` mengunci aksi selama request berjalan.
  - Asisten AI menampilkan riwayat percakapan sebelumnya di `AiErrorView`, menampilkan **Coba Lagi** untuk semua error jaringan/server/timeout (termasuk kode server non-retryable), dan `AiChatProvider.retry()` diberi guard `isLoading` agar double-tap tidak mengirim request ganda.
- **Tugas 2 — Planner → Target Impian:**
  - `FinancialPlanCoreInput.hasCustomGoal` (getter) dan `PlanProvider.syncFinancialPlannerGoal()` ditambahkan; callback `onApplySavingsGoal` diwiring di `main.dart`, dengan fallback `PlanProvider` di `FinancialPlanResultScreen` untuk test/konteks lain.
  - Target baru dibuat dengan nama trimmed, `targetAmount` sesuai input, `currentAmount: 0` (tanpa expense ledger), deadline dari `customGoalMonths` (dijepit aman), serta dicocokkan case-insensitive; target yang sudah ada hanya diperbarui target/deadline tanpa duplikat dan tanpa mengubah saldo terkumpul. PlanProvider langsung notify UI Target Impian dan Hive tersimpan.
- **Tugas 3 — Rebrand Monera:**
  - `AndroidManifest.xml` label `Monera`, `ios/Runner/Info.plist` `CFBundleDisplayName` `Monera`, `MaterialApp.title` `Monera`; teks UI onboarding, Pengaturan, pesan izin notifikasi, subjek ekspor CSV/JSON, header/footer PDF, serta title/manifest web diselaraskan. `applicationId`/`namespace` `com.moneytracker.app`, deep link `expenseTracker://`, Hive box, dan kontrak Worker tidak diubah.
- **Tugas 4 — Verifikasi, Env & APK:**
  - `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **709/709 lulus**.
  - Env build: hanya `env/dev.json` yang valid (tidak ada `prod.json`); `AI_GATEWAY_BASE_URL=https://money-tracker-ai-proxy.zarva.workers.dev`; `AI_GATEWAY_APP_TOKEN=terisi` (nilai tidak dicatat). Key ini sesuai `AiGatewayConfig` (`String.fromEnvironment`).
  - `flutter build apk --release --dart-define-from-file=env/dev.json` berhasil: `build/app/outputs/flutter-apk/app-release.apk`, **108.236.395 bytes (104M)**, SHA-256 `6aba024b755491ac1b09a250f586f9ec87cc837e9fbdcbbf56abbeaca138d087`; `aapt` mengonfirmasi label `Monera` dan package `com.moneytracker.app`.
- **Chaos Note — Final Pre-Demo Pack**:
  1. Skenario: pengguna menekan **Coba Lagi** dua kali cepat saat error planner/AI, atau retry saat request sebelumnya masih loading.
     Titik gagal: `planner_quota_warning_sheet.dart` (`_choose`), `ai_chat_provider.dart` (`retry`).
     Perilaku lama: tidak ada retry planner; retry AI tanpa guard `isLoading` berisiko mengirim request ganda dan memotong kuota dua kali.
     Perbaikan: `_isHandling` mengunci sheet + tombol menampilkan progress; `retry()` mengabaikan panggilan saat loading; loading state wizard/chat menggantikan aksi.
     Bukti: `error follow-up ... 320px + TextScaler 2.0`, `error generate ...`, `error setelah riwayat percakapan ... 320px + TextScaler 2.0` (double tap) lulus.
  2. Skenario: menerapkan rencana dengan target khusus berulang kali dengan nama beda huruf/spasi, serta menerapkan rencana tanpa target khusus.
     Titik gagal: `financial_plan_provider.dart` (`applyPlan`), `plan_provider.dart` (`syncFinancialPlannerGoal`), `financial_plan_result_screen.dart` (`_applyPlan`).
     Perilaku lama: hanya anggaran dan `activePlan` yang diperbarui; target khusus tidak muncul di Target Impian.
     Perbaikan: sinkronisasi idempotent case-insensitive/trim, target baru `currentAmount: 0` (tanpa ledger kas), update target eksisting mempertahankan `currentAmount`, deadline dijepit akhir bulan; PlanProvider notify UI.
     Bukti: `Terapkan Rencana dengan target khusus membuat Target Impian, tanpa duplikat, dan kas tetap` + `syncFinancialPlannerGoal menjepit deadline akhir bulan dan mempertahankan saldo` lulus; `aapt`/build APK release lulus.
  3. Skenario: build release memakai env yang salah atau token kosong sehingga fitur AI/OCR tidak terhubung ke Worker produksi.
     Titik gagal: `env/dev.json`, `lib/services/ai_gateway_config.dart`.
     Perilaku lama: tidak ada audit otomatis env build di sesi ini.
     Perbaikan: audit nama file, URL, dan status token tanpa mencetak nilai; build memakai `env/dev.json` yang URL-nya cocok dengan Worker produksi live.
     Bukti: audit JSON (status `AI_GATEWAY_APP_TOKEN=terisi`) dan `flutter build apk --release --dart-define-from-file=env/dev.json` berhasil (`app-release.apk`).

## Recently Completed (2026-12-17) — Pitch Deck Kompetisi `Monera_Pitch_Deck.pptx` (Final 12 Slide)

- **Struktur Final 12 Slide (`Monera_Pitch_Deck.pptx`):** Dibangun dengan `python-pptx` (16:9 widescreen, `DESIGN.md`, native `<p:bg>` gradient/solid fill anti-bug z-order, font `Plus Jakarta Sans` eksplisit di 213/213 text run, 0 istilah `"Model Bisnis"` / `"Tier Pro"` / `"Revenue"` / `"Money Tracker"` / `"Hybrid"` / `"6 Provider"`).
- **Pemecahan 4 Fitur Utama (1 Slide per Fitur + Mockup FigCraft Besar Bergantian):**
  - Slide 1 Cover (`01 · Beranda (Home)`), Slide 2 Masalah Nyata, Slide 3 Solusi 3 Tahap (3 pratinjau mini FigCraft), Slide 4 Fitur 1/4 Financial Planner & Jatah Hari Ini (`04 · Rencana — Anggaran` di kanan), Slide 5 Fitur 2/4 Catat Transaksi Lewat Suara (`08 · Voice Recording Overlay` di kiri), Slide 6 Fitur 3/4 Scan Struk Otomatis AI & Offline (`06 · OCR — Optical Processing` di kanan), Slide 7 Fitur 4/4 Asisten Keuangan AI Kontekstual (`03 · Result State` di kiri), Slide 8 Target Pengguna, Slide 9 Arsitektur & Keamanan (`766 automated tests: 703 Flutter + 63 Worker`), Slide 10 Keunggulan Kompetitif, Slide 11 Live Demo gelap fokus tipografi tengah, dan Slide 12 Roadmap & Penutup (`Fase 2 · Q2`: Cloud Backup terenkripsi lintas perangkat & Laporan Keuangan Tahunan PDF).
- **Verifikasi Visual & Speaker Notes:** Seluruh 12 slide dilengkapi Speaker Notes pas 9 menit (`0:00–9:00`, slide fitur 20–25 dtk), penomoran `02 / 12` s.d. `12 / 12`, dikonversi ke PDF (`deckcraft-cli convert`) + dirender menjadi 12 PNG (`2000×1125` via PyMuPDF), dan seluruh 12/12 slide lolos inspeksi visual & audit otomatis (0 isu).

## Recently Completed (2026-12-17) — Fix Lifecycle Kamera Scan Struk

- **Akar masalah:** `_capturePhoto()` memanggil `_navigateToPreview()` yang menjalankan `_releaseAdapter()` sebelum `Navigator.pushReplacement()`. Di perangkat nyata, `takePicture()` memberi tahu listener `CameraPreview` (`ValueListenableBuilder`) untuk rebuild; controller sudah di-dispose sebelum rebuild selesai sehingga `buildPreview()` melempar `CameraException('Disposed CameraController', ...)` di `custom_camera_screen.dart:86`. Pola serupa terjadi saat lifecycle `inactive/paused` karena adapter dilepas tanpa `setState` untuk melepas widget preview.
- **Perbaikan (`custom_camera_screen.dart`):**
  - `_navigateToPreview()` tidak lagi melepas adapter sebelum navigasi; tombol shutter tetap terkunci `_isCapturing` dan `dispose()` layar membersihkan adapter setelah halaman keluar.
  - `_releaseAdapter()` melepas referensi `_adapter = null`, menandai `_isReleasingCamera`, dan memanggil `setState` terlebih dahulu sehingga `CameraPreview` berhenti dirender sebelum `dispose()`; UI menampilkan kontainer gelap `AppTheme.deepInk` (`#141824`).
  - `_PluginCameraSessionAdapter` memiliki flag `_isDisposed`; `isInitialized`, `takePicture`, `buildPreview`, `setFlashMode`, `setFocusPoint`, dan `dispose` aman terhadap controller yang sudah dilepas; `initialize()` menangani dispose saat masih in-flight.
  - Guard `mounted`/`_disposed` ditambahkan setelah `await takePicture()` dan sebelum navigasi; `_initCamera()` menolak hasil init basi dengan cek identitas adapter.
- **Test baru (`test/features/scan/custom_camera_screen_test.dart`):**
  - capture → navigasi tidak memicu `buildPreview()` pada controller terdispose dan preview lama hilang;
  - lifecycle `inactive` dengan rebuild preview tertunda melepas kamera tanpa exception dan tanpa preview hidup;
  - `dispose` layar dengan rebuild tertunda membersihkan kamera;
  - test lama lifecycle `paused`/`resumed`/shutter single-flight tetap lulus.
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **703/703 lulus**.
- **Chaos Note — Fix Lifecycle Kamera Scan Struk**:
  1. Skenario: `_releaseAdapter()` dipanggil sebelum `Navigator.pushReplacement`, sementara `takePicture()` baru memicu rebuild `CameraPreview`; controller di-dispose saat widget preview masih di tree.
     Titik gagal: `lib/features/scan/screens/custom_camera_screen.dart` (`_navigateToPreview`, `_releaseAdapter`, `_PluginCameraSessionAdapter.buildPreview`).
     Perilaku lama: `CameraException('Disposed CameraController', 'buildPreview() was called on a disposed CameraController.')`.
     Perbaikan: navigasi dulu, jangan release manual; dispose layar yang membersihkan adapter setelah route keluar; guard `mounted` dan `_isDisposed`.
     Bukti: `lifecycle inactive dengan rebuild preview tertunda melepas kamera tanpa buildPreview terdispose` gagal merah sebelum perbaikan (melempar `StateError: buildPreview() on disposed CameraController` + preview lama masih hidup) dan lulus sesudah perbaikan; `capture lalu navigasi tidak memicu buildPreview pada controller terdispose` lulus sebagai regression test alur shutter → navigasi.
  2. Skenario: lifecycle `inactive/paused` saat preview punya rebuild tertunda.
     Titik gagal: `didChangeAppLifecycleState` → `_releaseAdapter`.
     Perilaku lama: `_adapter = null` tanpa `setState`; `ValueListenableBuilder` preview tetap rebuild dan memanggil `buildPreview()` pada controller terdispose.
     Perbaikan: `setState` untuk menandai `_isReleasingCamera` dan menghentikan render preview sebelum `dispose()`; kontainer gelap `#141824` menggantikan preview; adapter punya guard `_isDisposed`.
     Bukti: `lifecycle inactive dengan rebuild preview tertunda melepas kamera tanpa buildPreview terdispose` + `dispose layar saat rebuild preview tertunda membersihkan kamera tanpa buildPreview terdispose` lulus.

## Recently Completed (2026-12-17) — Hardening Input Guardrail (Persiapan Demo H-1)

- **OCR (`receipt_ocr_service.dart`, `gateway_ocr_service.dart`, `hybrid_ocr_service.dart`, `local_ocr_service.dart`, `receipt_parser.dart`, `scan_receipt_screen.dart`):** `NOT_A_RECEIPT` kini membawa `allowFallback: false` dan tidak pernah memicu fallback MLKit lokal; `HybridOcrService` me-rethrow kegagalan final. `LocalOcrService` memvalidasi `ReceiptParser.isLikelyReceiptText` (total > 0 + sinyal struk: kata kunci receipt, prefix `rp`/`idr`/`rupiah`, atau format harga terstruktur) sehingga teks seperti buku/tahun `2026`, jam `14:30`, nomor pendek `12`, dan teks kosong ditolak ramah sebagai bukan struk. `ScanReceiptScreen` menampilkan pesan bukan struk tanpa tombol lanjut; `OcrService.mapError` ikut memetakan.
- **Voice/STT (`transaction_parser_service.dart`, `main_screen.dart`):** Guard konteks transaksi (`beli`, `bayar`, `makan`, `kopi`, `parkir`, `gaji`, `transfer`, `topup`, `nabung`, dsb.) serta sinyal uang eksplisit (`suffix` nominal, `rp`/`idr`/`rupiah`, slang) ditambahkan. Angka polos/berformat tanpa konteks (`nomor 2000`, `halo 25.000`, `nomor 25.000`) ditolak; nominal di luar batas aman juga ditolak. Penolakan menampilkan panduan ramah: *"Ucapan tidak dikenali sebagai transaksi. Coba ucapkan seperti: 'beli makan siang 25 ribu' atau 'gaji 5 juta'."*
- **Asisten AI (`ai_prompt_guard.dart`, `ai_chat_provider.dart`, `ai_assistant_screen.dart`, `ai_input_bar.dart`):** Validasi client-side sebelum `AiService.send`: tolak kosong/spasi, terlalu pendek/simbol, teks acak/berulang, dan > 1.000 karakter; penolakan tidak memanggil Worker, tidak membuat sesi, dan tidak memotong kuota. Counter `x/1000` tampil di input; pesan bantuan ditampilkan sebagai SnackBar ramah (aman di 320px + TextScaler 2.0).
- **Nominal & Planner (`money_amount_validator.dart`, `planner_text_sanitizer.dart`, form transaksi/tabungan/anggaran/dana/withdraw/langganan/scan/planner):** Semua nominal divalidasi `> 0`, finite, dan ≤ `Rp 999.999.999.999`; prefill/edit non-finite/NaN/Infinity tidak lagi crash; `PlanAmountValidator` ikut menolak target/saldo di atas batas. `FinancialPlanCoreInput.toApiJson` dan wizard mengsanitasi `customGoalName` (maks 80) serta `personalNotes` (maks 500): whitespace berlebih dirapikan dan panjang dibatasi sebelum dikirim ke Worker.
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **700/700 lulus**. Test baru: `ocr_guardrail_test.dart`, `money_amount_validator_test.dart`, perluasan `gateway_ocr_service_test`, `hybrid_ocr_service_test`, `scan_navigation_stack_test`, `scan_result_view_test`, `transaction_parser_service_test`, `voice_recording_flow_test`, `ai_chat_provider_test`, `ai_assistant_screen_test`, `financial_planner_flow_test`, `gateway_planner_service_test`, `transaction_screen_test`, `batch7_hardening_test`.
- **Chaos Note — Hardening Input Guardrail**:
  1. Skenario: Gateway OCR membalas `NOT_A_RECEIPT` untuk gambar bukan struk.
     Titik gagal: `lib/services/hybrid_ocr_service.dart` (catch `ReceiptOcrException`), `lib/services/gateway_ocr_service.dart` (`_parseError`).
     Perilaku lama: semua `ReceiptOcrException` dianggap fallback, sehingga MLKit lokal dipanggil dan berisiko membuat nominal palsu.
     Perbaikan: `allowFallback: false` + cek kode `NOT_A_RECEIPT`; Hybrid me-rethrow; scan screen menampilkan pesan bukan struk tanpa aksi lanjut.
     Bukti: `ocr_guardrail_test.dart` (NOT_A_RECEIPT tidak fallback), `gateway_ocr_service_test.dart` (pesan ramah), `scan_navigation_stack_test.dart` (UI pesan + tidak ada tombol lanjut) lulus.
  2. Skenario: MLKit lokal membaca teks non-struk `Bab 2 halaman 14 tahun 2026`, `14:30`, `12`, atau teks kosong.
     Titik gagal: `lib/services/local_ocr_service.dart`, `lib/utils/receipt_parser.dart` (`isLikelyReceiptText`).
     Perilaku lama: tahun `2026` bisa diparse sebagai total; teks tanpa total tetap menghasilkan result.
     Perbaikan: wajib total > 0 dan minimal satu sinyal struk; selain itu lempar `NOT_A_RECEIPT`.
     Bukti: `ocr_guardrail_test.dart` (semua sampel ditolak, teks `INDOMARET ... TOTAL 25.000` tetap berhasil), `ocr_quick_pass_test.dart` lulus.
  3. Skenario: Ucapan ngawur/angka tanpa konteks: `"halo tes satu dua tiga"`, `"besok hujan gak ya"`, `"ketemuan jam 8 malam"`, `"cek sound"`, `"nomor 2000"`, `"nomor 25.000"`.
     Titik gagal: `lib/services/transaction_parser_service.dart` (`parse`), `lib/features/shell/screens/main_screen.dart`.
     Perilaku lama: angka ≥ 1.000 atau angka berformat dapat diterima walau tanpa konteks transaksi; pesan penolakan kurang memberi contoh.
     Perbaikan: cek konteks transaksi + sinyal uang eksplisit + batas maksimal; snackbar menampilkan contoh format yang diminta.
     Bukti: `transaction_parser_service_test.dart` (semua sampel kosong; `beli makan siang 25 ribu`, `gaji 5 juta`, `parkir 2000`, `kopi 18rb` lulus), `voice_recording_flow_test.dart` (pesan panduan di 320px + TextScaler 2.0) lulus.
  4. Skenario: Prompt AI `"???"`, `"   "`, `"asdfghjkl"`, `"aaaaaaa"`, atau > 1.000 karakter dikirim ke Gateway.
     Titik gagal: `lib/utils/ai_prompt_guard.dart`, `lib/providers/ai_chat_provider.dart`, `lib/features/ai/screens/ai_assistant_screen.dart`.
     Perilaku lama: request terkirim dan kuota dapat terpakai; input sangat panjang berisiko 413.
     Perbaikan: validasi sebelum request (tanpa `_onQuotaUpdated`/sesi), counter `x/1000`, SnackBar bantuan; `ask()` tetap menjadi lapis kedua untuk pemanggil langsung.
     Bukti: `ai_chat_provider_test.dart` (tidak ada request/kuota), `ai_assistant_screen_test.dart` (tidak ada request + pesan aman di 320px + TextScaler 2.0) lulus.
  5. Skenario: Nominal `1.000.000.000.000`, NaN/Infinity, atau teks planner sangat panjang/ber-spasi dikirim ke Worker.
     Titik gagal: `money_amount_validator.dart`, `financial_planner_wizard_screen.dart`, `financial_plan.dart`, form transaksi/tabungan/anggaran/fund/withdraw/langganan/scan.
     Perilaku lama: nominal besar lolos validasi UI dan teks mentah dikirim ke Worker.
     Perbaikan: validasi batas terpusat, guard prefill non-finite, `PlanAmountValidator`, sanitasi `customGoalName`/`personalNotes` (collapse whitespace + batas 80/500).
     Bukti: `money_amount_validator_test.dart`, `batch7_hardening_test.dart`, `financial_planner_flow_test.dart` (error inline di 320px + TextScaler 2.0), `gateway_planner_service_test.dart` (body JSON bersih), `transaction_screen_test.dart` (nominal besar ditolak) lulus.

## Recently Completed (2026-12-16) — Optimasi Voice/STT (Persiapan Lomba)

- **Fast-finish & partial (`speech_service.dart`, `main_screen.dart`):** `listen()` memakai `partialResults: true`, `ListenMode.confirmation`, dan `pauseFor: 2s` untuk mode non-tahan/deep-link (`holdToTalk` false); mode tahan tombol memakai `pauseFor: null`. Hasil parsial disimpan sebagai `latestPartialTranscript` per session token. `stopListening()` langsung mengembalikan `finalResult` jika sudah ada; jika belum, menunggu maksimal 500ms lalu jatuh ke partial terakhir dan menginvalidasi sesi agar callback telat diabaikan. Timer grace selalu dibersihkan di cancel/dispose; `stopInvoker` tidak lagi memblokir tanpa batas.
- **Prewarm aman:** `prewarmIfPermitted()` hanya memanggil inisialisasi bila izin mikrofon sudah granted; MainScreen memanggilnya setelah frame pertama tanpa memunculkan popup izin. Inisialisasi single-flight mencegah cold-init ganda saat tombol `+` ditekan.
- **Live UI (`voice_recording_overlay.dart`, `main_screen.dart`):** Partial transcript tampil live maksimal 2 baris + ellipsis; indikator level suara 3 bar memakai `onSoundLevelChange` yang dinormalisasi 0..1, di-throttle 50ms, dan statis saat `disableAnimations == true`.
- **Noise filter (`transaction_parser_service.dart`):** Filler percakapan di tepi kalimat (`eh`, `anu`, `coba`, `tolong`, `catat`, `ya`, `dong`, `mas`, `kak`, dll.) dibersihkan per kata utuh; frasa `makan siang`/`makan malam`/`makan pagi` dilindungi dari stopwords. Contoh `"eh tolong catat beli makan siang 25 ribu ya"` → `Makan siang`, Rp25.000, kategori `Makanan`; nama merchant dan satuan tidak terpotong.
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **682/682 lulus**.
- **Chaos Note — Optimasi Voice/STT**:
  1. Skenario: `stopInvoker` lambat/tidak selesai dan `finalResult` tidak kunjung datang setelah tombol dilepas.
     Titik gagal: `lib/services/speech_service.dart` (`stopListening`).
     Perilaku lama: menunggu `stopInvoker()` tanpa batas dan tidak punya fallback partial; transaksi bisa terasa menggantung.
     Perbaikan: grace window 500ms, fallback `latestPartialTranscript`, invalidasi session token, timer dibersihkan di cancel/dispose, dan `_safeCancel` setelah timeout.
     Bukti: `stop memakai partial lebih cepat saat stopInvoker lambat`, `tanpa finalResult, stop mengembalikan partial di batas grace`, `grace timer dibersihkan saat dispose tanpa pending timer` (lulus).
  2. Skenario: `finalResult` datang sangat cepat atau justru telat setelah grace window.
     Titik gagal: `speech_service.dart` (`_completePendingFinish`, callback `onResult`).
     Perilaku lama: tidak ada pembedaan final vs partial; callback telat bisa menimpa teks setelah sesi berakhir.
     Perbaikan: callback membawa flag `isFinal`; final cepat menyelesaikan waiter dan membatalkan timer; sesi diinvalidasi saat timeout sehingga callback telat diabaikan.
     Bukti: `finalResult cepat langsung dikembalikan tanpa menunggu grace`, `stop mengembalikan transkrip dan mengabaikan hasil telat` (lulus).
  3. Skenario: Audio ramai di 320px + `TextScaler.linear(2.0)` saat reduce motion aktif.
     Titik gagal: `voice_recording_overlay.dart`, `transaction_parser_service.dart`.
     Perilaku lama: transcript live tidak dibatasi baris, indikator suara belum ada, filler mengganggu judul transaksi.
     Perbaikan: max 2 baris + ellipsis, indikator statis saat reduce motion, filter filler di tepi kalimat dengan perlindungan frasa bermakna.
     Bukti: `VoiceRecordingOverlay partial live maks 2 baris di 320px + scale 2.0`, `overlay rekaman aman di 320px + TextScaler 2.0`, `partial live dan indikator suara tampil lalu final menyimpan`, `filler percakapan awal/akhir dibersihkan...` (lulus).

## Recently Completed (2026-12-16) — Bugfix Voice/STT (Persiapan Demo)

- **Fallback locale STT (`lib/services/speech_service.dart`):** `startListening` tidak lagi memaksa `localeId: 'id_ID'`; service membaca daftar locale perangkat, memakai `id_ID`/`id-ID` bila tersedia, dan jatuh ke bahasa sistem (`localeId: null`) bila tidak tersedia. Kegagalan membaca daftar locale tidak menghentikan rekaman.
- **Siklus hidup & cancel (`speech_service.dart`, `main_screen.dart`):** Ditambahkan session token, `stopListening()` yang mengembalikan transkrip dan mengabaikan hasil/error telat, `cancelListening()` yang memanggil `cancel()` native dan membersihkan callback, serta `dispose()` yang membatalkan sesi tanpa pending timer. `MainScreen` memakai DI `speechService` dan menangani race long-press: melepas jari saat inisialisasi belum selesai akan membatalkan permintaan mulai, bukan memulai rekaman terlambat.
- **Pesan error ramah:** `SpeechService.friendlyErrorMessage` memetakan error bahasa, izin mikrofon, suara tidak terdeteksi, jaringan/timeout, sibuk, audio, dan gagal mulai ke pesan Bahasa Indonesia. `MainScreen` menampilkan snackbar dan tidak lagi membatalkan rekaman diam-diam.
- **Overlay responsif:** Baris status “Mendengarkan…” dan zona cancel memakai `Flexible` + ellipsis sehingga aman di `320px` + `TextScaler.linear(2.0)`; `pumpAndSettle()` lulus saat `disableAnimations: true`.
- **Parser:** Nominal negatif (`-5000`) ditolak sehingga input tidak valid tidak tersimpan; test voice pengeluaran, pemasukan, `rp`/`ribu`/`juta`, dan kategori terbaru ditambahkan.
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **669/669 lulus**. Test baru: `speech_service_test.dart`, `transaction_parser_service_test.dart`, `voice_recording_flow_test.dart`.
- **Chaos Note — Bugfix Voice/STT**:
  1. Skenario: Pengguna melepas jari sebelum inisialisasi/permission STT selesai, lalu inisialisasi sukses dengan cepat.
     Titik gagal: `lib/features/shell/screens/main_screen.dart` (`_startRecording`, `_handleRecordEnd` race).
     Perilaku lama: `_stopAndSave`/cancel mengabaikan karena `_isRecording` masih `false`; setelah init selesai recorder tetap dimulai tanpa jari menahan.
     Perbaikan: token `_startToken` + `_isStarting`; release/cancel saat starting menaikkan token dan memanggil `cancelListening()` sehingga `listen` tidak dimulai.
     Bukti: `lepas jari saat inisialisasi belum selesai tidak mulai rekam` (lulus).
  2. Skenario: Perangkat mengirim `error_no_match`/`error_language_not_supported`, lalu pengguna mencoba lagi; sesi lama juga mengirim hasil/error telat.
     Titik gagal: `lib/services/speech_service.dart` (`_handlePluginError`, `stopListening`, `cancelListening`) dan `main_screen.dart` (`_handleSpeechError`).
     Perilaku lama: Error dibuang tanpa pesan; locale `id_ID` dipaksa; callback telat masih menulis `_liveText`.
     Perbaikan: fallback locale ke bahasa sistem, session token mengabaikan callback telat, `cancelListening()` memanggil cancel native, dan error dipetakan ke pesan ramah.
     Bukti: `memakai id_ID saat tersedia`, `fallback ke bahasa sistem bila id_ID tidak tersedia`, `error plugin diteruskan ke callback dan menandai berhenti`, `error STT menampilkan pesan ramah, bukan crash`, `geser ke atas membatalkan rekaman tanpa menyimpan transaksi` (lulus).
  3. Skenario: Overlay rekaman tampil di layar `320px` dengan `TextScaler.linear(2.0)` saat `disableAnimations: true`.
     Titik gagal: `lib/features/shell/widgets/voice_recording_overlay.dart` (Row status & zona cancel).
     Perilaku lama: Teks 2× skala memicu RenderFlex overflow dan `pumpAndSettle()` berisiko menggantung saat pulse repeat.
     Perbaikan: `Flexible` + maxLines/ellipsis pada kedua baris; pulse hanya repeat bila reduce motion tidak aktif dan di-stop/reset di stop/cancel/dispose.
     Bukti: `overlay rekaman aman di 320px + TextScaler 2.0`, `Voice valid ... pumpAndSettle`, `VoiceRecordingOverlay tidak menggantung pumpAndSettle saat disableAnimations` (lulus).

## Recently Completed (2026-12-13) — Kalibrasi Visibilitas Motion, TactilePress Spring/Debounce, & Stagger Daftar Transaksi / Tab Aktif

- **Kalibrasi Token & Shared Motion (`app_motion.dart`, `staggered_entrance.dart`, `tactile_press.dart`, `rolling_number_text.dart`, `fade_indexed_stack.dart`):**
  - `StaggeredEntrance`: beralih dari `SlideTransition` fraksi `0.04` ke translasi piksel konsisten `Transform.translate` (`Offset(0, 18)` → `Offset.zero`), durasi item `340ms` (`AppMotion.moderate`), kurva `AppMotion.emphasizedDecelerate`, `staggerStep = 55ms` (capped `maxStaggerIndex = 6`), serta parameter `bool active` yang menahan & memicu ulang stagger saat tab benar-benar tampil.
  - `TactilePress`: sensasi tekan-rilis nyata (`cardScale = 0.96`, `buttonScale = 0.93`, tekan `90ms`, rilis membal mikro ~`1.025` lalu settle ke `1.0` dalam `220ms`), debounce default `300ms` anti double-tap, dan `delayCallbackForFeel` (`50ms`, selalu `0ms` saat `disableAnimations == true`, batal aman di `dispose()`).
  - `FadeIndexedStack`: ditingkatkan dari fade datar `180ms` menjadi **Fade Through** (`240ms`, fade + scale `0.97` → `1.0`, patuh `disableAnimations`).
  - `RollingNumberText`: durasi default `420ms` (`AppMotion.slow`) + `animateOnMount: true` di `HomeHeroCard` dan `TodayBudgetCard`.
- **Daftar Transaksi, Numpad, & Tab Aktif (`transaction_list_view.dart`, `home_screen.dart`, `home_hero_card.dart`, `today_budget_card.dart`, `numeric_keyboard.dart`, `category_picker.dart`, `category_chip.dart`, `main_screen.dart`, `plan_screen.dart`, `budget_tab.dart`, `monthly_report_screen.dart`):**
  - Membungkus header grup tanggal dan tiap `TransactionCard` dengan `StaggeredEntrance` (capped `maxStaggerIndex = 6`) ber-key `filterSignature` agar ter-trigger ulang saat filter berubah, plus `TactilePress(enableHaptic: true)` pada kartu transaksi, quick actions Beranda, dan chip kategori.
  - Menyetel `debounceDuration: Duration.zero` & `delayCallbackForFeel: false` pada `NumericKeyboard` agar ketik digit berulang cepat (`50000`) tidak pernah terlewat.
  - Menyambungkan `isActive` dari `MainScreen` (`_currentIndex`) ke `HomeScreen`, `MonthlyReportScreen`, `PlanScreen`, dan `BudgetTab` agar animasi stagger tidak habis di background saat `IndexedStack` melakukan pre-mount.
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **647/647 lulus** (+6 test kalibrasi baru di `test/widgets/app_motion_wave1_test.dart`).
- **Chaos Note — Kalibrasi Motion System**:
  1. Skenario: Tap ganda cepat (< 300ms) pada tombol aksi `TactilePress` default vs tap beruntun cepat (< 20ms) `5-0-0-0-0` pada `NumericKeyboard`.
     Titik gagal: `lib/shared/widgets/tactile_press.dart`, `lib/features/transaction/widgets/numeric_keyboard.dart`.
     Perilaku lama: Tidak ada debounce pada tombol aksi (rawan navigasi/aksi ganda) dan jika debounce dipasang seragam akan memakan digit berulang di numpad.
     Perbaikan: Debounce default `300ms` berbasis timer yang batal aman saat `dispose()`, dengan pengecualian eksplisit `debounceDuration: Duration.zero` dan `delayCallbackForFeel: false` pada `NumericKeyboard`.
     Bukti: `klik ganda cepat (<300ms) hanya mengeksekusi onTap 1 kali`, `NumericKeyboard debounce 0ms: tap beruntun tidak ada yang terlewat` (lulus).
  2. Skenario: `TactilePress(delayCallbackForFeel: true)` di-`dispose()` mendadak 10ms setelah tap sebelum jeda 50ms selesai.
     Titik gagal: `lib/shared/widgets/tactile_press.dart` (`_handleTap`, `dispose`).
     Perilaku lama: Jeda `Timer` tanpa pembatalan di `dispose()` akan memicu *pending timer* atau memanggil callback pada widget yang sudah unmounted.
     Perbaikan: Membatalkan `_callbackTimer` & `_debounceTimer` di `dispose()` serta mengecek `if (!mounted) return;`, dan mematikan jeda ke `0ms` saat `disableAnimations == true`.
     Bukti: `dispose di tengah delayCallbackForFeel tidak memicu pending timer`, `delayCallbackForFeel menunda ~50ms dan 0ms saat disableAnimations` (lulus).

## Recently Completed (2026-12-13) — Wave 3: Polish Asisten AI, Optimasi CPU & Blur OCR Kamera, serta Animasi Grafik Statistik

- **Asisten Keuangan AI (`ai_assistant_screen.dart`, `ai_result_view.dart`, `ai_loading_view.dart`):** Mengganti `AnimatedSwitcher` 4-state layar AI dengan `FadeThroughSwitcher(duration: 220ms)`, mengoptimalkan `_AnimatedReplyText` dengan cache `widget.text.runes.toList()` di `initState()`/`didUpdateWidget()` serta tampil instan saat `disableAnimations == true`, menambahkan `StaggeredEntrance` (finite, zero timer) pada `AiInsightCardView` dan pill aksi susulan, serta menambahkan guard `AppMotion.shouldReduceMotion(context)` di `didChangeDependencies()` pada `AiLoadingView` agar sheen `.repeat()` dan `Timer.periodic(1s)` berhenti ke tampilan statis bersih saat `disableAnimations == true`.
- **Optimasi Performa & Polish OCR Kamera (`scan_receipt_screen.dart`, `scan_processing_view.dart`, `custom_camera_screen.dart`, `optical_receipt_overlay.dart`, `receipt_preview_crop_screen.dart`):**
  - Mengisolasi stopwatch OCR `Timer.periodic(100ms)` ke `ValueNotifier<Duration>` + `ValueListenableBuilder` pada teks durasi saja (menghilangkan 10×/detik full-screen `setState` pada `Image.file` & overlay), mengganti perpindahan state scan dengan `FadeThroughSwitcher`, serta menghaluskan progress bar OCR dengan `TweenAnimationBuilder<double>`.
  - Melepas `BackdropFilter(sigma 20)` di atas live `CameraPreview` pada `CustomCameraScreen` dan menggantinya dengan permukaan gelap translucent (`#141824` alpha 0.86 + border tipis 1px) serta membungkus tombol shutter dengan `TactilePress(pressedScale: TactilePress.buttonScale, enableHaptic: true)`.
  - Menambahkan guard `shouldReduceMotion` pada `OpticalReceiptOverlay` sweep `.repeat()`, dan mengganti `RotatedBox` instan di `ReceiptPreviewCropScreen` dengan `AnimatedRotation` (`AppMotion.normal`, `AppMotion.smoothOut`) searah jarum jam tanpa mundur pada putaran 360°.
- **Grafik & Laporan Statistik (`monthly_report_screen.dart`, `monthly_report_detail_screen.dart`, `expense_chart.dart`, `yearly_charts.dart`, `monthly_donut_card.dart`, `category_breakdown.dart`, `category_detail_bottom_sheet.dart`, `wealth_summary_card.dart`, `monthly_cashflow_list.dart`):**
  - Menstandarkan seluruh 4 grafik Syncfusion (`SfCircularChart` ×1, `SfCartesianChart` ×3) ke `AppMotion.resolveChartAnimationMs(context)` (`450ms` normal / `0ms` reduce motion).
  - Menambahkan `FadeThroughSwitcher` pada toggle `IncomeCategoryBreakdown` ↔ `ExpenseCategoryBreakdown`, toggle/filter donut, spline bulanan, tab tahunan, dan header picker.
  - Menghaluskan 5 `LinearProgressIndicator` kategori/anggaran memakai `TweenAnimationBuilder<double>` (`AppMotion.slow`, `AppMotion.smoothOut`), menghapus seluruh `flutter_animate` stagger yang tersisa di modul report menjadi `StaggeredEntrance`, serta memperbaiki overflow layout laporan di `320×568` + `TextScaler.linear(2.0)`.
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **641/641 lulus** (+8 test baru di `test/widgets/app_motion_wave3_test.dart`).
- **Chaos Note — Wave 3 Motion & Optimasi AI/OCR/Report**:
  1. Skenario: `AiLoadingView` dan `OpticalReceiptOverlay` dirender dengan `disableAnimations: true` lalu diuji dengan `pumpAndSettle()`.
     Titik gagal: `lib/features/ai/widgets/ai_loading_view.dart`, `lib/features/scan/widgets/optical_receipt_overlay.dart`.
     Perilaku lama: `.repeat()` di `initState()` dan `Timer.periodic(1s)` berjalan tanpa batas sehingga `pumpAndSettle()` timeout atau menyisakan timer aktif.
     Perbaikan: Guard `AppMotion.shouldReduceMotion(context)` di `didChangeDependencies()` menghentikan controller & timer ke tampilan statis bersih saat `disableAnimations == true`, dan `dispose()` membersihkan seluruh resource.
     Bukti: `AiLoadingView lulus pumpAndSettle saat disableAnimations: true tanpa pending timer`, `OpticalReceiptOverlay lulus pumpAndSettle saat disableAnimations: true` (lulus).
  2. Skenario: `ScanReceiptScreen` di-`dispose()` mendadak saat proses OCR masih menggantung (`_HangingOcrService`) dan stopwatch `Timer.periodic(100ms)` sedang aktif.
     Titik gagal: `lib/features/scan/screens/scan_receipt_screen.dart` (`_startElapsedTimer`, `dispose`).
     Perilaku lama: Stopwatch memicu full-screen `setState()` 10 kali per detik; bila pembersihan terlewat berisiko pending timer dan error `setState after dispose`.
     Perbaikan: Isolasi stopwatch ke `ValueNotifier<Duration>` (`_elapsedNotifier`) dengan `_stopElapsedTimer()` + `_elapsedNotifier.dispose()` + `_ocrService?.cancel()` di `dispose()`.
     Bukti: `ScanReceiptScreen stopwatch tidak menyisakan pending timer saat dispose di tengah proses scan` (lulus).
  3. Skenario: `MonthlyReportScreen` (tab Bulanan + toggle Pemasukan/Pengeluaran + tab Tahunan) dirender pada layar sempit `320×568` + `TextScaler.linear(2.0)`.
     Titik gagal: `monthly_report_screen.dart`, `monthly_donut_card.dart`, `wealth_summary_card.dart`, `monthly_cashflow_list.dart`.
     Perilaku lama: Merah sebelum perbaikan — `RenderFlex overflowed` pada header `SliverAppBar`, baris judul donut/rincian kategori, nominal total kekayaan, dan pill surplus/defisit arus kas tahunan.
     Perbaikan: Menambahkan `Flexible`/`Expanded`/`FittedBox(fit: BoxFit.scaleDown)` dan `TextOverflow.ellipsis` pada seluruh baris header/pill terkait.
     Bukti: `MonthlyReportScreen toggle Pemasukan/Pengeluaran dan tab Bulanan/Tahunan aman di 320x568 + TextScaler 2.0` (lulus).

## Recently Completed (2026-12-13) — Wave 2: Motion Alur Onboarding, Financial Planner Wizard, Transaksi, & Rencana

- **Onboarding (`onboarding_screen.dart`, `onboarding_visual_stages.dart`):** Menambahkan `StaggeredEntrance` sekali jalan (capped, zero `.repeat()`) pada *micro-cards* ketiga visual stage setiap kali slide aktif, membungkus perubahan dock Slide 2 → 3 dengan `AnimatedSize` (`AppMotion.fast`, `AppMotion.standard`) + `FadeThroughSwitcher`, serta mengubah navigasi `"Mulai Susun Rencana"` ke `FinancialPlannerWizardScreen` memakai `SharedAxisPageRoute(axis: Axis.horizontal)` sambil mempertahankan `pushReplacement` anti black screen.
- **Financial Planner Wizard & Hasil (`financial_planner_wizard_screen.dart`, `planner_ui_parts.dart`, `financial_plan_result_screen.dart`):** Mengganti `AnimatedSwitcher` datar antar-langkah menjadi transisi Shared-Axis Horizontal peka arah (`240ms`, `emphasizedDecelerate` maju ke kiri / mundur ke kanan, fallback instan saat `shouldReduceMotion`), membungkus keempat cabang form kondisional dengan `_ConditionalExpandSection` (`AnimatedSize` + `AnimatedOpacity`), menambahkan guard `shouldReduceMotion` pada `PlannerAiLoadingCard` agar `.repeat()` berhenti ke tampilan statis saat `disableAnimations == true`, menyinkronkan skor kesehatan `FinancialPlanResultScreen` memakai `RollingNumberText(animateOnMount: true, alignment: Alignment.center)`, dan membungkus kartu diagnosis + opsi strategi dengan `StaggeredEntrance`.
- **Form Transaksi (`numeric_keyboard.dart`, `add_expense_screen.dart`, `edit_expense_screen.dart`, `transaction_options_card.dart`):** Membungkus tombol angka, shortcut `.000`, dan hapus di `NumericKeyboard` dengan `TactilePress(pressedScale: TactilePress.buttonScale, enableHaptic: true)`, menghaluskan kemunculan/hilangnya keyboard numerik (0 ↔ 224) serta kartu/dropdown opsi transaksi dengan `AnimatedSize` (`AppMotion.fast`, `AppMotion.standard`).
- **Tab Rencana & Anggaran (`plan_screen.dart`, `budget_tab.dart`):** Menghapus seluruh pemakaian `flutter_animate(delay: index * 45ms)` yang *unbounded*, menggantinya dengan `StaggeredEntrance` (capped index 6, zero timer), serta menggunakan `RollingNumberText` pada total dana tersimpan, nominal target, total terpakai/batas, dan progres per kategori anggaran.
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **633/633 lulus** (+7 test baru di `test/widgets/app_motion_wave2_test.dart`).
- **Chaos Note — Wave 2 Motion System**:
  1. Skenario: `PlannerAiLoadingCard` dirender dengan `MediaQueryData(disableAnimations: true)` lalu diuji dengan `pumpAndSettle()`.
     Titik gagal: `lib/features/planner/widgets/planner_ui_parts.dart` (`_PlannerAiLoadingCardState`).
     Perilaku lama: `_controller.repeat()` di `initState()` berjalan terus-menerus sehingga menggantung `pumpAndSettle()` sampai timeout.
     Perbaikan: Memindahkan aktivasi `_controller` ke `didChangeDependencies()` dengan guard `AppMotion.shouldReduceMotion(context)` yang menghentikan animasi ke tampilan statis bersih saat `disableAnimations == true`.
     Bukti: `PlannerAiLoadingCard lulus pumpAndSettle() saat disableAnimations: true` (lulus).
  2. Skenario: `PlanScreen` (tab Goals) dan `BudgetTab` dengan 25 item (melebihi `maxStaggerIndex`) di-`dispose()` mendadak 30–40ms setelah mount sebelum animasi selesai.
     Titik gagal: `lib/features/plan/screens/plan_screen.dart`, `lib/features/plan/widgets/budget_tab.dart`.
     Perilaku lama: `flutter_animate(delay: (index * 45).ms)` menciptakan delay tak terbatas (25×45ms = 1125ms+) berbasis timer yang berisiko *pending timer* saat dispose dini.
     Perbaikan: Mengganti dengan `StaggeredEntrance` berbasis 1 `AnimationController` + `Interval` capped `maxStaggerIndex = 6` (0 timer).
     Bukti: `Chaos: PlanScreen & BudgetTab dengan 25 item di-dispose dini tanpa pending timer` (lulus).
  3. Skenario: Layar sempit `320×568` + `TextScaler.linear(2.0)` pada transisi dock Onboarding Slide 2 → 3 dan pembukaan seluruh 4 cabang kondisional Wizard Financial Planner.
     Titik gagal: `lib/features/settings/screens/onboarding_screen.dart`, `lib/features/planner/screens/financial_planner_wizard_screen.dart`.
     Perilaku lama: Perubahan tinggi mendadak tanpa `AnimatedSize` dan risiko overflow saat semua cabang kondisional terbuka pada skala teks 2.0x.
     Perbaikan: Transisi dock via `AnimatedSize` + `FadeThroughSwitcher`, keempat cabang Wizard via `_ConditionalExpandSection` di dalam `ListView` scrollable.
     Bukti: `transisi dock Slide 2 -> 3 mulus tanpa overflow di 320x568 + TextScaler 2.0`, `seluruh 4 cabang kondisional Wizard aman di 320x568 + TextScaler 2.0 tanpa overflow` (lulus).

## Recently Completed (2026-12-13) — Wave 1: Fondasi AppMotion, Micro-Interactions Global, & Perbaikan Blur

- **Modul Terpusat (`lib/themes/app_motion.dart`, `app_theme.dart`):** Menambahkan token durasi (`instant`, `micro`, `fast`, `sheet`, `normal`, `moderate`, `slow`, `staggerStep`, `maxStaggerIndex = 6`), kurva tenang (`emphasizedDecelerate`, `emphasizedAccelerate`, `standard`, `smoothOut`, `snappySpring`), helper `shouldReduceMotion`/`resolveDuration`/`resolveChartAnimationMs`, `SharedAxisPageRoute`, `FadeThroughPageRoute`, `FadeThroughSwitcher`, serta `AppMotion.pageTransitionsTheme` (mempertahankan `CupertinoPageTransitionsBuilder` untuk iOS/macOS).
- **Widget Reusable (`lib/shared/widgets/`):** Membuat `TactilePress` (`tactile_press.dart`, `AnimatedScale` + drag-cancel aman + haptic opsional + `disableAnimations`), merefaktor `AnimatedTap` (`animated_tap.dart`) menjadi wrapper tipis ke `TactilePress`, membuat `RollingNumberText` (`rolling_number_text.dart`, `tabular-nums`, `FittedBox`, `isMasked` via `FadeThroughSwitcher`), serta `StaggeredEntrance` (`staggered_entrance.dart`, 1 controller + `Interval`, capped index, zero timer).
- **Shell, Beranda, DataViz, & Isolasi Blur:** Memperbarui `FadeIndexedStack` (`AppMotion.fast` + `standard` + `disableAnimations`), `MainBottomNav` (hilangkan `easeOutBack` → `smoothOut` + `RepaintBoundary`), `VoiceRecordingOverlay` & `MainScreen` (`RepaintBoundary` pada pulse dot/spinner + stop `repeat()` saat `disableAnimations`), `AppGlassSheet` (`animationStyle`/`show` + `RepaintBoundary`), `HomeHeroCard` & `TodayBudgetCard` (`RollingNumberText` + `TactilePress` + `StaggeredEntrance`), serta animasi finite + `RepaintBoundary` di `BudgetArcGauge`, `RadialGoalRing`, `PacingProgressBar`, dan `SegmentedSplitBar`.
- **Verifikasi:** `dart analyze` 0 error/0 warning (15 file); `flutter test --reporter=compact` **626/626 lulus** (+12 test baru di `test/widgets/app_motion_wave1_test.dart`).
- **Chaos Note — Wave 1 AppMotion & Perbaikan Blur**:
  1. Skenario: `RollingNumberText` menerima nilai `double.nan` dan nominal ekstrem `Rp 999.999.999.999` pada layar sempit `320×568` + `TextScaler.linear(2.0)`.
     Titik gagal: `lib/shared/widgets/rolling_number_text.dart` (`_sanitize`, `FittedBox`).
     Perilaku lama: Tidak ada sanitasi atau `RollingNumberText`; teks besar rawan overflow di layar sempit.
     Perbaikan: Sanitasi `NaN`/`Infinity` → `0.0`, `AppTheme.tabularFigures`, `maxLines: 1`, dan `FittedBox(fit: BoxFit.scaleDown)`.
     Bukti: `chaos: NaN/Infinity dan nominal besar aman di 320x568 + TextScaler 2.0` (lulus).
  2. Skenario: `StaggeredEntrance` dengan `index: 999` di-`dispose()` di tengah animasi (50ms), serta `VoiceRecordingOverlay` diuji dengan `pumpAndSettle()` saat `disableAnimations: true`.
     Titik gagal: `lib/shared/widgets/staggered_entrance.dart`, `lib/features/shell/widgets/voice_recording_overlay.dart`, `lib/features/shell/screens/main_screen.dart`.
     Perilaku lama: Stagger berbasis `Future.delayed` rawan *pending timer*, dan `pulseController.repeat()` menggantung `pumpAndSettle()`.
     Perbaikan: `StaggeredEntrance` berbasis 1 `AnimationController` + `Interval` capped `maxStaggerIndex = 6` (0 timer); `VoiceRecordingOverlay` & `MainScreen` menghentikan loop saat `disableAnimations == true`.
     Bukti: `chaos: index ekstrem ter-cap dan dispose di tengah animasi nol pending timer`, `VoiceRecordingOverlay tidak menggantung pumpAndSettle saat disableAnimations` (lulus).

## Recently Completed (2026-12-13) — Redesain Onboarding (First-Launch) & Transisi Wizard Planner

- **Desain FigCraft:** Halaman baru `00 · Onboarding & First-Launch` pada `Money Tracker.figcraft` berisi 4 frame `390×844` (Slide 1–3 Onboarding + Frame 04 Transisi Wizard Step 1 mode onboarding) + ekspor PNG `money-tracker-00-onboarding-states.png`.
- **Implementasi Flutter (`onboarding_screen.dart`, `onboarding_visual_stages.dart`, `onboarding_privacy_sheet.dart`):**
  - Mengganti onboarding lama berbasis emoji dengan 3 slide *UI-as-Illustration* di atas `PastelMeshBackground` & `GlassCard` (`OnboardingOpticalStage`, `OnboardingAiInsightStage`, `OnboardingPlannerTiersStage`), tipografi `Plus Jakarta Sans` + `AppTheme.tabularFigures`, tanpa emoji/ilustrasi kartun.
  - Slide 3 memisahkan secara tegas Primary CTA `#141824` `"Mulai Susun Rencana"` (masuk ke `FinancialPlannerWizardScreen(isOnboardingFlow: true)`), aksi sekunder bersih `"Lewati dulu, langsung ke Beranda"` (menandai onboarding & initial planner selesai via `PlannerOnboardingNavigator.completeAndGoHome`), catatan mikro `12px`, serta tautan `OnboardingPrivacySheet` (`AppGlassSheet`).
  - `PlannerTopBar` (`planner_ui_parts.dart`) & `FinancialPlannerWizardScreen` menyembunyikan tombol kembali kiri-atas khusus Langkah 1 mode onboarding (`showBackButton: !(widget.isOnboardingFlow && _step == 0)`), sambil mempertahankan proteksi `PopScope` & tombol `Lewati`.
- **Verifikasi:** `dart analyze` 0 error/0 warning pada seluruh file baru/ubah; `flutter test --reporter=compact` **614/614 lulus** (`onboarding_screen_test.dart` + `initial_planner_flow_navigation_test.dart`).
- **Chaos Note — Redesain Onboarding (First-Launch)**:
  1. Skenario: Penulisan Hive gagal (`FakeHiveService.failAfterWrites = 0`) saat pengguna menekan `"Lewati dulu, langsung ke Beranda"` di Slide 3.
     Titik gagal: `lib/features/settings/screens/onboarding_screen.dart` (`_markOnboardingSeenSafely`, `_skipDirectlyToHome`) & `PlannerOnboardingNavigator`.
     Perilaku lama: `setOnboardingSeen()` yang melempar error dapat menghentikan navigasi dan menjebak pengguna di layar onboarding.
     Perbaikan: Guard `_isSubmitting` anti double-tap + `try/catch` yang mencatat `AppLogger.warn` lalu tetap menyelesaikan navigasi ke root `MainScreen`.
     Bukti: `chaos: gagal menulis Hive saat keluar onboarding tidak menjebak pengguna` (lulus).
  2. Skenario: Seluruh 3 slide onboarding dirender pada layar sempit `320×568` dengan `TextScaler.linear(2.0)`.
     Titik gagal: `lib/features/settings/widgets/onboarding_visual_stages.dart` (`_ReceiptItemRow`, `OnboardingAiInsightStage`, `_SecondaryTierCard`) & `lib/features/settings/screens/onboarding_screen.dart` (`_OnboardingTopBar`, `_OnboardingBottomDock`).
     Perilaku lama: Merah sebelum perbaikan — `RenderFlex overflowed` 64–150px pada baris struk, pill mode AI, header `Langkah akhir`, dan dock bawah Slide 3.
     Perbaikan: Membungkus elemen teks/pill kanan dengan `Flexible` + `TextOverflow.ellipsis` dan membatasi `_OnboardingBottomDock` dalam `ConstrainedBox` + `SingleChildScrollView`.
     Bukti: `chaos: seluruh 3 slide onboarding aman bebas overflow di 320x568 + TextScaler 2.0` (merah sebelum, hijau sesudah).

## Recently Completed (2026-12-13) — Integrasi Financial Planner ke Alur First-Launch

- **Flag & Proteksi Migrasi:** `SettingsProvider` menyimpan `initial_planner_flow_completed` (default `false`) dengan `hasCompletedInitialPlannerFlow`/`markInitialPlannerFlowCompleted()`. `InitialPlannerFlowResolver` hanya menampilkan wizard bila belum ada transaksi, target, anggaran, maupun `activePlan`; pengguna lama otomatis ditandai selesai dan langsung ke `MainScreen`, termasuk saat penulisan flag gagal.
- **Integrasi Startup:** `bootstrapApp` menghitung `showInitialPlanner` sebelum `runApp`; `MyApp` menampilkan wizard sebagai home untuk pengguna baru yang sudah melewati onboarding, sedangkan `OnboardingScreen.showPlannerAfterOnboarding` menyambungkan wizard tepat setelah langkah akhir onboarding.
- **Kontrak Navigasi Anti Black Screen:** `PlannerOnboardingNavigator` memusatkan penandaan selesai + `pushAndRemoveUntil(MainScreen)`. Jalur `Lewati`, `Terapkan Rencana Ini`, `Simpan Draf & Lanjut Nanti`, dan `Bedah Rencana dengan AI` memakai kontrak ini; jalur AI menghasilkan stack `[MainScreen, AiAssistantScreen]`. Wizard memakai `PopScope` + dialog konfirmasi pada Step 1.
- **Restore Draf:** `FinancialPlanProvider.ready` memungkinkan wizard menunggu pemuatan Hive; mode onboarding langsung mengisi draf `wizard_draft` pada langkah terakhir tanpa banner resume. `Simpan Draf & Lanjut Nanti` tetap keluar aman walau penulisan draf gagal, agar pengguna tidak terjebak.
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **609/609 lulus**.
- **Chaos Note — Integrasi Planner First-Launch**:
  1. Skenario: pengguna menekan Back fisik di Step 1 saat wizard menjadi root stack.
     Titik gagal: `lib/features/planner/screens/financial_planner_wizard_screen.dart` (`PopScope`, `_handleBack`).
     Perilaku lama: `Navigator.pop()` mengosongkan stack dan meninggalkan layar hitam.
     Perbaikan: `PopScope(canPop: false)` + dialog `Lewati penyusunan rencana?`; konfirmasi keluar lewat `pushAndRemoveUntil(MainScreen)`.
     Bukti: `Back fisik di Step 1 menampilkan dialog, bukan layar kosong`, `Lewati di AppBar mendarat di root MainScreen` (lulus).
  2. Skenario: pengguna lama update aplikasi dengan transaksi atau `activePlan`, tetapi flag first-launch masih `false`; penulisan flag migrasi juga bisa gagal.
     Titik gagal: `lib/services/initial_planner_flow_resolver.dart` (`shouldShowPlannerOnboarding`).
     Perilaku lama: pengguna lama dipaksa mengisi wizard dan kehilangan konteks data yang sudah ada.
     Perbaikan: deteksi data eksisting lalu tandai selesai; kegagalan tulis flag tetap memilih skip ke `MainScreen`.
     Bukti: `pengguna lama dengan transaksi otomatis dilewati`, `pengguna lama dengan active plan otomatis dilewati`, `gagal menandai migrasi tetap tidak menjebak pengguna lama` (lulus).
  3. Skenario: aplikasi ditutup paksa setelah sebagian wizard, sehingga `wizard_draft` tersisa.
     Titik gagal: `lib/providers/financial_plan_provider.dart` (`ready`) dan `_restoreProviderState` di wizard.
     Perilaku lama: draf tidak terbaca atau muncul banner resume yang membingungkan di alur pertama.
     Perbaikan: onboarding menunggu provider siap lalu mengisi draf pada langkah terakhir tanpa banner.
     Bukti: `draf tersimpan otomatis dilanjutkan tanpa banner resume` (lulus).

## Recently Completed (2026-12-07) — Langganan Rutin Berbasis Konfirmasi & Pengingat

- **Model & Tanggal (`subscription.dart`, `subscription_service.dart`):** `Subscription` + `SubscriptionFrequency` + `SubscriptionSource` + `SubscriptionCandidate`; clamp akhir bulan, tahun kabisat, `advanceAfterPayment` yang selalu maju satu siklus, dan pembacaan map lama.
- **Deteksi Kandidat:** minimal 3 bulan berbeda, interval 25–35 hari, toleransi 3 hari, nominal ±35% median, kandidat yang sudah dikonfirmasi/diabaikan tidak muncul lagi.
- **Provider & Pengingat (`subscription_provider.dart`, `subscription_reminder_service.dart`):** CRUD dengan rollback, migrasi data auto-detected lama menjadi belum terkonfirmasi, sinkron H-3/H-0 pukul 09.00, namespace ID `3000..3999`, rollback ID jika penulisan Hive gagal.
- **UI & Integrasi:** layar daftar + hero komitmen + tinjau kandidat, form tambah/edit, dialog tandai dibayar, toggle “Langganan Rutin” di `AddExpenseScreen` menulis/menggabungkan model baru (anchor/frekuensi/pause/reminder lama dipertahankan), badge `Pause`/`Terlambat`, dan jumlah aktif di Pengaturan memakai `SubscriptionProvider`.
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **595/595 lulus**.
- **Chaos Note — Langganan Rutin**:
  1. Skenario: Hive gagal saat menambah langganan.
     Titik gagal: `SubscriptionProvider.add`.
     Perilaku lama: daftar memori bisa berisi data yang tidak tersimpan.
     Perbaikan: snapshot daftar + rollback saat `saveSubscription` melempar.
     Bukti: `gagal simpan mengembalikan daftar ke kondisi sebelumnya` (merah sebelum implementasi, hijau sesudah).
  2. Skenario: transaksi harian bertanggal 5, 6, 7 di bulan yang sama.
     Titik gagal: `SubscriptionService.detectCandidates`.
     Perilaku lama: bisa dianggap langganan karena selisih hari ≤ 2.
     Perbaikan: wajib 3 bulan kalender berbeda + interval bulanan.
     Bukti: `tiga transaksi dalam bulan yang sama bukan kandidat` (hijau).
  3. Skenario: user membatalkan pencatatan pengeluaran saat menandai dibayar.
     Titik gagal: `SubscriptionScreen._markPaid`.
     Perilaku lama: tanggal berikutnya bisa berubah meski pencatatan dibatalkan.
     Perbaikan: `markPaid` hanya dipanggil setelah `AddExpenseScreen` mengembalikan `true`.
     Bukti: `batal menandai dibayar tidak mengubah tanggal` (hijau).
  4. Skenario: jadwal notifikasi gagal disusun.
     Titik gagal: `SubscriptionReminderService.sync`.
     Perilaku lama: ID setengah jadi bisa tersimpan.
     Perbaikan: hanya ID sukses yang disimpan; kegagalan sync tidak menggagalkan penyimpanan langganan.
     Bukti: `gagal menjadwalkan tidak menyimpan ID dan tidak melempar` (hijau).

## Recently Completed (2026-12-06) — Penyelarasan UI/UX Smart Financial Planner (60-30-10)

- **Top Bar & Komponen Wizard (`planner_ui_parts.dart`, `financial_planner_wizard_screen.dart`):** Menambahkan `PlannerTopBar` kaca frosted (selaras `AiTopBar`), menyelaraskan `PlannerStepBar`, `PlannerSelectPill`, dan `PlannerAmountField` ke aksen `AppTheme.electricCobalt` (`#2563FF`), serta menambahkan tombol sekunder `Kembali` di sticky bottom dock Langkah 2–3.
- **Entry Card, Quota Sheet, & Follow-Up (`planner_entry_card.dart`, `planner_quota_warning_sheet.dart`, `planner_follow_up_view.dart`):** Menyelaraskan `PlannerEntryCard` dengan `ReportAiEntryCard` (badge skor semantik & tombol pill Cobalt/DeepInk), menambahkan kartu perbandingan Mode Standar vs Mode AI/BYOK di `PlannerQuotaWarningSheet`, serta badge nomor/counter Cobalt di `PlannerFollowUpView`.
- **Halaman Hasil (`financial_plan_result_screen.dart`):** Mengubah `_DiagnosisHeroCard` menjadi 1 **Charcoal Anchor Hero Card (`#141824`)** dan memindahkan CTA aksi (`Terapkan Rencana Ini`, `Bedah Rencana dengan AI` / `Bedah Solusi dengan AI`) ke sticky glass bottom dock.
- **Verifikasi:** `dart analyze lib/features/planner test/widgets/financial_planner_flow_test.dart` **0 issue**; `flutter test --reporter=compact` **547/547 lulus**.

## Recently Completed (2026-12-06) — Fase 5 (Task 8B): Hybrid Smart Financial Planner

- **Model & Mesin Pengunci Matematika Dart (`financial_plan.dart`, `financial_planner_engine.dart`):** Diagnosis arus kas deterministik (basis aman `minimumMonthlyIncome` untuk freelance/business, DTI, target dana darurat 4–9×, skor 0..100, status defisit), normalisasi bobot AI agar total selalu `1.0`, konversi Rupiah presisi 100% tanpa selisih Rp 1, serta `generateStandardPlan()` offline.
- **Gateway, Hive Storage, & Provider:** `GatewayPlannerService` (`/v1/planner/follow-up` & `/v1/planner/generate` + header BYOK + kuota 200/429 + `cancel()`), `FinancialPlanStorageService` (`financial_plan_storage` tahan entri korup), dan `FinancialPlanProvider` (DI di `main.dart`, sinkronisasi kategori ke `BudgetProvider`, serta sisipan `activePlan` ke `buildAiFinancialContext`).
- **UI Alur Hybrid Planner (`features/planner/`):** Wizard 3 tahap bercabang + auto-save draf, peringatan eksplisit kuota habis/offline (`PlannerQuotaWarningSheet` dengan 3 aksi), `PlannerFollowUpView`, `FinancialPlanResultScreen` (badge jujur AI vs Mode Standar, diagnosis, surplus 3 opsi vs defisit, `Bedah Rencana dengan AI`), serta titik masuk di Tab Statistik & Pengaturan.
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **543/543 lulus**.
- **Chaos Note — Hybrid Smart Financial Planner**:
  1. Skenario: Bobot strategi AI tidak berjumlah `1.0` (total `1.3` atau `0.0`/negatif/`NaN`) pada pemasukan ganjil `Rp 3.333.333`, atau pemasukan `0`/defisit (risiko division-by-zero).
     Titik gagal: `lib/services/financial_planner_engine.dart` (`calculateDiagnosis`, `hydrateAiPlan`).
     Perilaku lama: Risiko selisih pembulatan Rupiah atau `NaN`/`Infinity`.
     Perbaikan: Normalisasi bobot aman + fallback seimbang, koreksi sisa pembulatan ke pos utama, dan guard pembagian nol pada rasio/ETA.
     Bukti: `test/services/financial_planner_engine_test.dart` (3/3 lulus).
  2. Skenario: Kuota AI habis (`429 RATE_LIMITED` / `lastKnownChatQuota == 0`) saat user lanjut dari Tahap 1, atau data Hive `active_plan`/`wizard_draft` korup, serta layar sempit `320×640` + `TextScaler.linear(2.0)`.
     Titik gagal: `lib/features/planner/widgets/planner_quota_warning_sheet.dart`, `lib/services/financial_plan_storage_service.dart`, `lib/features/planner/screens/financial_plan_result_screen.dart`.
     Perilaku lama: Risiko crash saat parsing Hive atau fallback diam-diam tanpa persetujuan user.
     Perbaikan: Peringatan eksplisit 3 pilihan (`BYOK`, `Simpan Draf`, `Mode Standar` berlabel jujur), `try/catch` storage mengembalikan `null`, dan layout responsif.
     Bukti: `test/services/financial_plan_storage_service_test.dart` & `test/widgets/financial_planner_flow_test.dart` (lulus).

## Recently Completed (2026-12-06) — Pengalaman "AI Sedang Berpikir" Interaktif (Tactile Sheen + Fast Reveal)

- **Kartu *Thinking* Interaktif (`AiLoadingView`):** Mengganti loading statis dan teks dummy lama dengan `StatefulWidget` ringan (`RepaintBoundary`, 1 `AnimationController` tanpa animasi `BackdropFilter`, 1 `Timer.periodic` 1 detik): garis kilau tipis `2px` di tepi atas kartu, titik berdenyut, stopwatch `tabular-nums`, accordion tahap analisis progresif sesuai mode (`Cepat` 3 tahap, `Thinking` 4 tahap), pratinjau skeleton shimmer halus, serta kontinuitas `previousMessages`.
- **Jejak Durasi & *Fast Reveal* (`AiResultView` & `AiChatProvider`):** Menambahkan pelacakan `lastThinkingDuration`, `isFreshReply`, dan `replySequence` di `AiChatProvider`. `AiResultView` menampilkan pill accordion `Berpikir selama X dtk` yang bisa diketuk, serta efek *fast reveal* 450ms + `HapticFeedback.lightImpact()` hanya untuk respons baru (sesi dari Riwayat tetap tampil instan).
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **533/533 lulus**.
- **Chaos Note — AI Thinking UX**:
  1. Skenario: Pengguna menekan tombol `Stop` atau keluar layar (`dispose`) saat stopwatch `Timer.periodic` dan `AnimationController` sedang berjalan.
     Titik gagal: `lib/features/ai/widgets/ai_loading_view.dart` (`dispose`).
     Perilaku lama: Tidak ada timer/controller.
     Perbaikan: Membatalkan `_timer?.cancel()` dan `_controller.dispose()` di `dispose()` serta mengecek `if (!mounted) return;` di callback timer.
     Bukti: `chaos: AiLoadingView & AiResultView bebas overflow di 320px + TextScaler 2.0 dan bersih tanpa pending timer saat Stop` (lulus).
  2. Skenario: Layar sempit `320×640` dengan `TextScaler.linear(2.0)` saat `AiLoadingView` menampilkan accordion tahap berpikir dan stopwatch.
     Titik gagal: `lib/features/ai/widgets/ai_loading_view.dart` & `lib/features/ai/widgets/ai_result_view.dart`.
     Perilaku lama: Risiko overflow horizontal pada header/pill durasi.
     Perbaikan: Menggunakan `Expanded`/`Flexible` pada teks header & pill durasi.
     Bukti: `chaos: AiLoadingView & AiResultView bebas overflow di 320px + TextScaler 2.0 dan bersih tanpa pending timer saat Stop` (lulus).

## Recently Completed (2026-12-06) — Pembaruan UI Status & Kuota AI di Pengaturan

- **Sheet Kaca Status & Kuota AI:** Mengganti `AlertDialog` lama di `SettingsScreen` dengan `AiQuotaStatusSheet` (`lib/features/settings/widgets/ai_quota_status_sheet.dart`) berbasis `AppGlassSheet`, menampilkan badge status (`BYOK Aktif` / `Gateway Terhubung` / `Mode Lokal`), 2 kartu metrik terpisah (`Asisten Chat` & `Scan Struk AI`) lengkap dengan grafik linear progress bar beranimasi (`AiQuotaVisualState.resolve`), kartu ringkasan teknis, serta tombol CTA `#141824` untuk mengelola BYOK.
- **Indikator Warna Trailing:** `SettingsScreen` kini memberi warna semantik pada trailing teks kuota (emerald BYOK, merah habis, amber menipis `<= 2`, biru normal, slate lokal).
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **530/530 lulus**.
- **Chaos Note — UI Status & Kuota AI**:
  1. Skenario: Kuota chat dan scan bernilai `0` (habis) atau `null` (belum dipakai), serta layar sempit `320×640` dengan `TextScaler.linear(2.0)`.
     Titik gagal: `lib/features/settings/widgets/ai_quota_status_sheet.dart`.
     Perilaku lama: `AlertDialog` statis tanpa visualisasi kuota.
     Perbaikan: `SingleChildScrollView` di bawah `AppGlassSheet`, `Flexible`/`Expanded` pada baris label-nilai, serta `AiQuotaVisualState.resolve` yang aman dari pembagian nol.
     Bukti: `AiQuotaStatusSheet kuota habis & BYOK aktif bebas overflow di 320px dan TextScaler 2.0` (lulus).
  2. Skenario: Pengguna mengetuk tombol kelola BYOK langsung dari dalam sheet Status & Kuota AI.
     Titik gagal: `lib/features/settings/widgets/ai_quota_status_sheet.dart` (`onOpenByok`).
     Perilaku lama: Tidak ada jalur langsung dari detail kuota ke pengaturan BYOK.
     Perbaikan: Menutup sheet kuota sebelum memanggil callback `onOpenByok()` agar tidak terjadi sheet bertumpuk.
     Bukti: `AiQuotaStatusSheet kuota habis & BYOK aktif bebas overflow di 320px dan TextScaler 2.0` (`byokOpened == 1`, lulus).

## Recently Completed (2026-12-06) — Auto-Detect Provider BYOK & Riwayat Chatroom Asisten AI (Hive Offline-First)

- **Auto-Detect Provider BYOK (On-Device):** Membuat `ByokKeyDetector` (`lib/services/byok_key_detector.dart`) untuk pencocokan pola prefix murni di perangkat tanpa probing jaringan (`AIza` Gemini, `sk-or-` OpenRouter, `gsk_` Groq, `sk-proj-`/`sk-svcacct-` OpenAI, 32-hex `sk-` DeepSeek ambigu, `sk-` lain OpenAI ambigu).
- **Penyederhanaan Sheet BYOK:** `lib/features/settings/widgets/byok_settings_sheet.dart` menempatkan input API Key sebagai fokus utama di atas, menampilkan pill status deteksi real-time (`Terdeteksi: ...` + tombol `Ubah`), otomatis membuka selector 5 provider saat ambigu/tidak dikenal, dan menjaga pilihan manual agar tidak tertimpa edit minor (hanya reset saat key dikosongkan atau diganti total).
- **Riwayat Chatroom AI (Hive Offline-First):** Menambahkan `AiChatSession` (`lib/models/ai_chat_session.dart` + serialisasi penuh `insightCard`/`suggestedActions`/`meta` di `AiChatMessage`) dan `AiChatHistoryService` (`lib/services/ai_chat_history_service.dart`, box `ai_chat_sessions`, maks 30 sesi terbaru, toleran entri korup).
- **Integrasi Provider & UI Asisten AI:** Memperbarui `AiChatProvider` (auto-save pesan user & balasan AI berserial, `startNewSession`, `openSession`, `deleteSession`, cancel request in-flight saat berpindah sesi) dan `lib/main.dart`. Menambahkan tombol ikon `Riwayat` & `Chat Baru` di `AiTopBar`, serta `AiChatHistorySheet` (kelompok `Hari ini` / `Minggu ini` / `Lebih lama`, penanda sesi aktif, hapus sesi, empty state ramah).
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **529/529 lulus**.
- **Chaos Note — Auto-Detect BYOK & Riwayat Chatroom AI**:
  1. Skenario: Box Hive `ai_chat_sessions` berisi entri rusak/korup (string acak, integer, map dengan timestamp/messages tidak valid) atau jumlah sesi melebihi batas 30.
     Titik gagal: `lib/services/ai_chat_history_service.dart` (`loadSessions`, `saveSession`).
     Perilaku lama: Risiko `FormatException`/`TypeError` membuat seluruh riwayat gagal dimuat atau penyimpanan membengkak tanpa batas.
     Perbaikan: Parsing per-entri dibungkus `try/catch` yang melewati entri korup dengan `AppLogger.warn`, dan `saveSession` otomatis memangkas sesi terlama di atas 30.
     Bukti: `chaos: entri Hive korup dilewati aman tanpa crash`, `otomatis memangkas sesi terlama saat melebihi 30 sesi` (lulus).
  2. Skenario: Pengguna berpindah sesi atau menghapus sesi aktif saat request AI masih berjalan (`in-flight`), atau penulisan ke Hive gagal saat chat berlangsung.
     Titik gagal: `lib/providers/ai_chat_provider.dart` (`openSession`, `deleteSession`, `startNewSession`, `_safeSave`).
     Perilaku lama: Respons telat dari request lama berisiko menimpa sesi yang baru dibuka, atau error I/O Hive membuat chat crash.
     Perbaikan: Request token `_requestId++` + `_aiService.cancel()` membuang respons telat, dan `_safeSave` menangkap error Hive tanpa mengganggu UI chat.
     Bukti: `chaos: pindah sesi atau chat baru saat request in-flight membatalkan respons telat`, `chaos: gagal menulis ke Hive tidak membuat chat crash` (lulus).
  3. Skenario: Layar sempit `320×640` dengan `TextScaler.linear(2.0)` pada sheet BYOK (5 provider terbuka) dan `AiTopBar` + `AiChatHistorySheet`.
     Titik gagal: `lib/features/ai/widgets/ai_chat_history_sheet.dart`, `lib/features/settings/widgets/byok_settings_sheet.dart`.
     Perilaku lama: `Column` dengan `Flexible(ListView(shrinkWrap: true))` di dalam `AppGlassSheet` memicu `RenderFlex overflowed by 356 pixels on the bottom`.
     Perbaikan: Menyelaraskan `AiChatHistorySheet` menggunakan `SingleChildScrollView(child: Column(...))` langsung di bawah `AppGlassSheet` dan `Wrap` pada badge/pill.
     Bukti: `AppBar Riwayat & AiChatHistorySheet aman bebas overflow di 320px dan TextScaler 2.0`, `key ambigu atau asing membuka selector 5 provider otomatis dan aman di 320px + TextScaler 2.0` (lulus).

## Recently Completed (2026-12-13) - Data Demo, Format, dan Ekspor PDF

- **Data demo:** `DemoDataSeeder` mengisi transaksi, target, dan anggaran enam bulan hanya di debug build melalui `--dart-define=SEED_DEMO_DATA=true`; reset sekali pakai `SEED_DEMO_DATA_RESET=true`, paksa ulang dengan `SEED_DEMO_DATA_FORCE=true`. Dokumentasi ada di README.
- **Ekspor PDF:** `pdf_export_service.dart` diperbarui mengikuti format laporan terbaru.
- **Kerapian UI:** format ulang widget/layar dan penyelarasan `transaction_options_card` serta helper Hive.
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **595/595 lulus**.

## Recently Completed (2026-12-06) — Composer Dock Terpadu AI, Grafik Kuota Circular+Linear, & Perbaikan Border Input

- **Tata Letak Composer Dock:** Menghapus `AiModeBar` di bawah header `AiTopBar` sehingga bagian atas layar kembali simetris dan lega. Pemilih mode `Cepat / Thinking` dipindahkan ke `AiModeSegmentedSwitch` di baris aksi bawah dalam kartu kaca `AiInputBar` (zona jempol).
- **Grafik Kuota Circular + Linear:** Menambahkan `AiQuotaRingBadge` (`CustomPainter` circular progress ring + animasi `TweenAnimationBuilder` + angka `tabular-nums`) di composer dock; saat diketuk membuka `AppGlassSheet` berisi grafik linear progress bar (`ai_quota_linear_bar`), status kuota/BYOK, dan catatan reset harian.
- **Kejujuran Rasio Kuota:** Menambahkan parsing opsional `quotaLimit`/`dailyLimit` di `AiChatSuccess`, `onQuotaSnapshot` di `GatewayAiService` & `AiChatProvider`, serta penyimpanan `ai_chat_quota_limit` & `ai_chat_quota_peak` harian di `SettingsProvider` (`AiGatewayConfig.defaultDailyChatQuota = 20` sebagai acuan visual sementara).
- **Perbaikan Border `TextField`:** Mengganti `InputDecoration.collapsed` di `AiInputBar` dengan `InputDecoration` eksplisit (`filled: false`, `fillColor: Colors.transparent`, `InputBorder.none` pada seluruh 6 properti border) dan dukungan 1–4 baris ketikan dengan `TextInputAction.send`.
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **513/513 lulus**.
- **Chaos Note — Composer Dock & Grafik Kuota AI**:
  1. Skenario: `TextField` di `AiInputBar` dirender di bawah `AppTheme.lightTheme` yang mengeset `filled: true` & `OutlineInputBorder(radius: 16)`.
     Titik gagal: `lib/features/ai/widgets/ai_input_bar.dart` (`InputDecoration.collapsed`).
     Perilaku lama: `enabledBorder`, `focusedBorder`, dan `filled` mewarisi tema global sehingga muncul border kotak abu-abu/biru di dalam pill composer.
     Perbaikan: Override eksplisit `filled: false`, `fillColor: Colors.transparent`, dan `InputBorder.none` di seluruh state border; test diarahkan memakai `AppTheme.lightTheme`.
     Bukti: `chaos: TextField di composer tidak mewarisi border kotak dari AppTheme.lightTheme` (lulus).
  2. Skenario: Data kuota ekstrem (`remainingQuota = null`, `0`, `45` dengan `quotaLimit = 20`, `quotaLimit <= 0`, `referenceMax = 0`, atau `daily_limit` string) dan pergantian hari kalender.
     Titik gagal: `lib/features/ai/widgets/ai_quota_ring_badge.dart` (`AiQuotaVisualState.resolve`), `lib/models/ai_chat.dart`, `lib/providers/settings_provider.dart`.
     Perilaku lama: Risiko pembagian nol / progress > 1.0 atau angka kuota total palsu.
     Perbaikan: Clamp aman `[0.0, 1.0]`, `_parsePositiveQuota` menolak `<= 0` & `NaN`/`Infinity`, serta reset limit/peak saat hari berganti.
     Bukti: `chaos: remaining > limit, limit <= 0, dan referenceMax 0 tetap finite [0, 1]`, `quotaLimit valid diparse ke snapshot sedangkan 0/negatif/string diabaikan`, `quotaLimit valid tersimpan, nilai tak valid diabaikan, dan peak harian adaptif` (lulus).
  3. Skenario: Layar sempit `320×640` dengan `TextScaler.linear(2.0)` pada seluruh state (termasuk saat tombol `Stop` tampil) dan saat membuka sheet grafik linear.
     Titik gagal: `lib/features/ai/widgets/ai_input_bar.dart` & `lib/features/ai/widgets/ai_quota_ring_badge.dart`.
     Perilaku lama: `Row` satu baris berpotensi `RenderFlex overflow` ketika lebar sempit atau skala teks 2.0x.
     Perbaikan: `LayoutBuilder` adaptif + `Expanded(SingleChildScrollView)` untuk switcher mode + `Wrap` di baris aksi compact + `SingleChildScrollView` di sheet.
     Bukti: `320px dan text scale 2.0 tidak overflow pada result`, `320px dan text scale 2.0 tidak overflow pada error`, `kuota circular ring & sheet linear bebas overflow pada 320px dan text scale 2.0` (lulus).

## Recently Completed (2026-12-06) — Preset BYOK OpenAI, DeepSeek, & Groq

- **Model:** `ByokProviderType` diperluas menjadi `none`, `gemini`, `openrouter`, `openai`, `deepseek`, `groq`. Label Bahasa Indonesia, hint model kustom per provider, dan `fromWireName()` aman untuk nilai asing (jatuh ke `none`). `AiResponseMeta.providerType` mengenali provider baru.
- **Storage:** mekanisme `flutter_secure_storage` + commit marker tidak berubah; hanya deserialisasi provider yang memakai `fromWireName()`.
- **OCR:** 422 kini menghasilkan `"OCR BYOK khusus Gemini, memakai scan lokal"` untuk semua provider BYOK non-Gemini (OpenRouter, OpenAI, DeepSeek, Groq).
- **UI:** sheet BYOK menampilkan 6 pilihan dalam `Wrap` responsif, hint model berubah sesuai provider, dan tombol Tes Koneksi/Simpan/Hapus tetap konsisten.
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **502/502 lulus**.
- **Chaos Note — Preset Provider BYOK**:
  1. Skenario: secure storage berisi provider asing (mis. `vendor-aneh`) atau data provider baru.
     Titik gagal: `lib/services/byok_storage_service.dart` (`_parseProvider`).
     Perilaku lama: switch hanya mengenal gemini/openrouter; nilai baru bisa dianggap none tanpa jalur eksplisit.
     Perbaikan: `ByokProviderType.fromWireName()` sebagai satu sumber parsing; nilai asing tetap `none`.
     Bukti: `save/load provider openai, deepseek, dan groq`, `provider tidak dikenal jatuh ke none` (lulus).
  2. Skenario: user memakai BYOK OpenAI/DeepSeek/Groq untuk OCR, worker membalas 422.
     Titik gagal: `lib/services/gateway_ocr_service.dart` (`_fallbackReason`).
     Perilaku lama: hanya OpenRouter yang mendapat alasan fallback khusus; provider baru bisa jatuh ke pesan generik.
     Perbaikan: semua provider aktif non-Gemini memakai alasan `"OCR BYOK khusus Gemini, memakai scan lokal"`; hybrid menjalankan MLKit lokal.
     Bukti: `422 semua provider non-Gemini memakai alasan fallback khusus`, `fallback ke lokal saat BYOK OpenAI ditolak 422` (lulus).
  3. Skenario: form BYOK dibuka di 320px + `TextScaler 2.0` dengan 6 provider.
     Titik gagal: `lib/features/settings/widgets/byok_settings_sheet.dart`.
     Perilaku lama: pill provider bertambah dan berisiko overflow.
     Perbaikan: tetap memakai `Wrap` di dalam sheet scroll; label dari enum.
     Bukti: `form BYOK aman di 320px dan TextScaler 2.0`, `berpindah provider memperbarui hint dan mempertahankan aksi` (lulus).

## Recently Completed (2026-12-06) — Multi-Model, Metadata Respons, & BYOK

- **Dependensi & keamanan:** `flutter_secure_storage ^10.3.4`; `flutter.minSdkVersion` (24) memenuhi min 23 plugin. `ByokConfig` + `ByokStorageService` (`SecureKeyValueStore`, commit marker provider) + `ByokProvider`; API key tidak pernah masuk Hive/log/debugPrint.
- **Kontrak & gateway:** `AiChatMode` (`fast`/`thinking`), `AiResponseMeta`, `meta` di `AiChatSuccess`/`ReceiptOcrResult`. `GatewayAiService` mengirim `mode`, timeout 30/50 detik, header BYOK, `verifyByok()` 15 detik, dan mapping `INVALID_USER_API_KEY`/`USER_KEY_RATE_LIMITED`.
- **OCR:** `GatewayOcrService` mengirim header BYOK + memparse `meta`; 422 OpenRouter menghasilkan `"OCR BYOK khusus Gemini, memakai scan lokal"` dan `HybridOcrService` fallback ke MLKit.
- **UI Asisten:** `AiModeBar` (pill Cepat/Thinking + status kuota/BYOK) dan caption `Mode Cepat/Thinking · Server Cadangan · API Key Pribadi`.
- **UI Pengaturan:** baris `Kunci API Pribadi (BYOK)` di bawah `Status & Kuota AI`; sheet provider, API key obscured, model kustom, Tes Koneksi, Simpan/Hapus, dan catatan privasi. Indikator kuota berubah menjadi `API Key Pribadi aktif` saat BYOK.
- **Verifikasi:** `dart analyze` 0 error/0 warning (11 info pre-existing); `flutter test --reporter=compact` **494/494 lulus**.
- **Chaos Note — BYOK & Mode AI**:
  1. Skenario: secure storage gagal dibaca, atau penulisan kunci gagal di tengah proses.
     Titik gagal: `lib/services/byok_storage_service.dart` (`load`, `save`).
     Perilaku lama: konfigurasi bisa dibaca sebagai aktif dengan kunci kosong, atau kombinasi provider lama + kunci baru.
     Perbaikan: `load` fallback ke `ByokConfig.none`; `save` menghapus provider (commit marker) sebelum menulis kunci, lalu menulis provider terakhir; `clear` menghapus provider lebih dulu.
     Bukti: `kegagalan baca storage tidak melempar crash`, `kegagalan tulis tidak mengubah konfigurasi aktif` (lulus).
  2. Skenario: BYOK OpenRouter dipakai untuk OCR dan worker membalas 422 `UPSTREAM_REJECTED`.
     Titik gagal: `lib/services/gateway_ocr_service.dart` (`_fallbackReason`) → `lib/services/hybrid_ocr_service.dart`.
     Perilaku lama: OCR gagal total atau fallback tanpa alasan yang jelas.
     Perbaikan: alasan `"OCR BYOK khusus Gemini, memakai scan lokal"`; hybrid menjalankan `LocalOcrService`.
     Bukti: `422 OpenRouter BYOK memakai alasan fallback khusus Gemini`, `fallback ke lokal saat BYOK OpenRouter ditolak 422` (lulus).
  3. Skenario: kunci pribadi ditolak provider (`401 INVALID_USER_API_KEY`) atau kena limit (`429 USER_KEY_RATE_LIMITED`).
     Titik gagal: `lib/services/gateway_ai_service.dart` (`_normalizeByokError`, `_parseError`) dan `lib/services/gateway_ocr_service.dart` (`_parseError`).
     Perilaku lama: limit kunci pribadi bisa tercatat sebagai kuota aplikasi habis, pesan mentah membingungkan.
     Perbaikan: pesan Indonesia yang mengarahkan ke Pengaturan; kuota aplikasi hanya dicatat untuk `RATE_LIMITED` aplikasi, bukan limit kunci pribadi.
     Bukti: test mapping `INVALID_USER_API_KEY` & `USER_KEY_RATE_LIMITED` (lulus).

## Recently Completed (2026-12-06) — Penempatan AI Asisten, Kuota Terpisah, & Custom Camera OCR

- **Topik 1 — Penempatan AI Asisten & Kontrol Teknis:**
  - Beranda (`HomeHeroCard`): Quick Action ke-4 diganti menjadi **`Tanya AI`** (`Catat | Scan | Tabung | Tanya AI`); `Langganan Rutin` tetap tersedia di bottom sheet FAB `+` & Pengaturan.
  - Statistik (`MonthlyReportScreen`): ditambah `ReportAiEntryCard` (glass card ramping monokrom + pill `#141824`) setelah `WealthSummaryCard` di tab Bulanan.
  - Pengaturan (`SettingsScreen` & `SettingsProvider`): tile chat `Asisten Keuangan` dicabut; ditambah seksi `AI & Pemindai Struk` dengan toggle **`Scan Struk Offline Saja`** (`ocrOfflineOnly` persisten di Hive) serta baris **`Status & Kuota AI`** yang melacak kuota harian `/v1/chat` (`lastKnownChatQuota`) dan `/v1/ocr` (`lastKnownOcrQuota`) secara terpisah dari HTTP 200 / HTTP 429 (reset otomatis ke `null` keesokan hari).
- **Topik 2 — Custom Camera OCR ("Frosted Optical Studio"):**
  - Tambah `camera: ^0.11.1` (`0.11.4` resolved) & `<uses-permission android:name="android.permission.CAMERA" />`.
  - Alur 4 tahap sesuai Kontrak Navigator Stack (maks kedalaman 2 di atas `MainScreen`): `CustomCameraScreen` (+ `CameraFallbackView` saat izin/kamera gagal + Galeri `image_picker`) → `ReceiptPreviewCropScreen` (pure-Flutter 4 sudut crop + putar 90° + `ReceiptImageProcessor` di `compute()` isolate) → `OpticalProcessingView` (eksekusi paralel MLKit Quick-Pass `boundingBox` + `HybridOcrService` stage events + reuse pass-0 lokal) → `ScanResultView` → `AddExpenseScreen`.
- **Verifikasi:** `dart analyze` **0 error, 0 warning** (9 info pre-existing); `flutter test --reporter=compact` **462/462 lulus**.
- **Chaos Note — Penempatan AI, Kuota Terpisah, & Custom Camera OCR:**
  1. Skenario: Izin kamera ditolak permanen atau `CameraController.initialize()` melempar `CameraException`, serta app di-minimize (`paused`) lalu dibuka ulang (`resumed`).
     Titik gagal: `lib/features/scan/screens/custom_camera_screen.dart` (`_initCamera`, `didChangeAppLifecycleState`).
     Perilaku lama: Melempar ke kamera sistem atau berisiko blank screen / freeze saat lifecycle berubah.
     Perbaikan: Menampilkan `CameraFallbackView` ramah (`Pilih dari Galeri`, `Buka Pengaturan`, `Catat manual saja`), melepas controller di `paused`/`inactive`, dan mengunci shutter dengan single-flight guard.
     Bukti: `test/features/scan/custom_camera_screen_test.dart` (4/4 test lulus).
  2. Skenario: Crop rect terbalik/kolaps (`< 15%`), gambar 0 byte/korup, atau user tap `Foto Ulang` pada foto dari galeri (`fromCamera: false`).
     Titik gagal: `lib/services/receipt_image_processor.dart` (`clampNormalizedRect`, `process`, `safeDeleteIfTemporary`).
     Perilaku lama: Berisiko `RangeError` saat crop atau menghapus foto asli galeri pengguna.
     Perbaikan: Clamping normalized rect minimal `0.15`, fallback aman ke gambar asli pada 0-byte/korup, dan `safeDeleteIfTemporary` hanya menghapus file sementara aplikasi (`isTemporary == true`).
     Bukti: `test/services/receipt_image_processor_test.dart` & `test/features/scan/receipt_preview_crop_screen_test.dart` (6/6 test lulus).
  3. Skenario: User membatalkan scan di tengah proses paralel (`Batalkan Scan`), atau mengaktifkan `ocrOfflineOnly = true`, atau menekan `Foto Ulang` / `Catat manual saja` / `Simpan` pada alur penuh.
     Titik gagal: `lib/features/scan/screens/scan_receipt_screen.dart` & `lib/services/hybrid_ocr_service.dart`.
     Perilaku lama: Berisiko `MainScreen` ter-pop (black screen) atau request gateway tetap jalan saat mode offline aktif.
     Perbaikan: Kontrak Navigator Stack `push` + `pushReplacement`, abort HTTP + request token `_activeRequestId`, hapus temp crop aman, dan `HybridOcrService` melewati `_gateway` sepenuhnya saat `isOfflineOnly == true`.
     Bukti: `test/features/scan/scan_navigation_stack_test.dart` & `test/services/hybrid_ocr_service_test.dart` (lulus).
  4. Skenario: `remainingQuota` bernilai string/negatif, HTTP `429`, berganti hari, atau Hive gagal tulis saat menyimpan kuota terpisah Chat & OCR.
     Titik gagal: `lib/models/ai_chat.dart`, `lib/services/gateway_ocr_service.dart`, `lib/providers/settings_provider.dart`.
     Perilaku lama: Kuota tidak terlacak atau berisiko saling menimpa / crash saat tulis setting gagal.
     Perbaikan: Parser aman non-negatif, dua key Hive terpisah (`ai_chat_remaining_quota` & `ai_ocr_remaining_quota`) dengan validasi same-day dan catch error Hive ramah.
     Bukti: `test/services/gateway_ai_service_test.dart`, `test/services/gateway_ocr_service_test.dart`, `test/providers/settings_provider_ai_controls_test.dart` (lulus).

## Recently Completed (2026-12-06) — Tanggal OCR & Filter Bulan

- **Perilaku disepakati**: OCR membaca tanggal struk dan mengisi `preFilledDate`; transaksi disimpan pada tanggal tersebut. Beranda **tidak** dipaksa pindah bulan setelah simpan (auto-switch di-rollback).
- **Perbaikan tetap**: tanggal OCR masa depan di-clamp ke hari ini; log `[TRANSACTION] saved id=... type=... date=... amount=... category=...` (tanpa judul/catatan) untuk membuktikan data masuk Hive.
- **Konsekuensi**: jika struk bertanggal bulan lain, transaksi tersimpan di bulan itu dan tidak muncul di bulan berjalan; pindah bulan manual untuk melihatnya.
- **Test baru (1)**: tanggal OCR Maret 2025 dipakai sebagai `Expense.date`, filter beranda tetap bulan berjalan.
- **Verifikasi**: `dart analyze` 0 error/0 warning (9 info pre-existing); `flutter test --reporter=compact` **434/434 lulus**.
- **Chaos Note — Tanggal OCR**:
  1. Skenario: struk lama (Maret 2025) disimpan saat beranda menampilkan Desember 2026.
     Titik gagal: `lib/features/transaction/screens/add_expense_screen.dart` (`_performSave`).
     Perilaku lama: transaksi tampak hilang karena filter bulan berjalan.
     Keputusan: data tetap disimpan di tanggal struk; beranda tidak dipaksa pindah bulan.
     Bukti: `Tanggal OCR dipakai untuk transaksi tanpa memindahkan filter bulan` (lulus).
  2. Skenario: OCR mengembalikan tanggal masa depan.
     Titik gagal: `AddExpenseScreen.initState` (`preFilledDate`).
     Perilaku lama: tanggal di luar batas date picker.
     Perbaikan: clamp ke `DateTime.now()`.
     Bukti: test tanggal OCR lampau + validasi date picker (lulus).

## Recently Completed (2026-12-06) — Fix Layar Hitam Setelah Simpan

- **Root cause**: `showAddTransactionSheet` sudah menutup sheet lewat `dismissThen` (`Navigator.pop(sheetContext)`), lalu callback `onScanReceipt` memanggil `_startScanFlow` yang melakukan `Navigator.pop(context)` **lagi**. Route beranda ikut ter-pop; stack menjadi `[ScanReceiptScreen]`. Setelah `pushReplacement` ke form dan `pop` saat simpan, navigator kosong → layar hitam.
- **Perbaikan**: `onScanReceipt` sekarang langsung `_startScanFromHome`, dan `_startScanFlow` dihapus. Hanya ada satu pop (sheet) sebelum push layar scan.
- **Workaround Impeller dicabut**: bukan akar masalah; tidak perlu mengorbankan renderer.
- **Test baru (1)**: `test/widgets/add_transaction_sheet_test.dart` — tap “Scan Struk” menutup sheet, callback dipanggil sekali, route host tetap ada.
- **Verifikasi**: `dart analyze` 0 error/0 warning (9 info pre-existing); `flutter test --reporter=compact` **433/433 lulus**.
- **Chaos Note — Double Pop**:
  1. Skenario: user membuka sheet “Catat Baru” lalu memilih “Scan Struk”.
     Titik gagal: `lib/features/shell/screens/main_screen.dart` (`_startScanFlow`) dan `lib/features/shell/widgets/add_transaction_sheet.dart:22`.
     Perilaku lama: dua pop; beranda hilang; setelah simpan form stack kosong → layar hitam.
     Perbaikan: hapus pop kedua; sheet pemanggil bertanggung jawab menutup dirinya.
     Bukti: `Scan Struk menutup sheet tanpa mem-pop route host` (lulus).
  2. Skenario: simpan transaksi dari form hasil scan.
     Titik gagal: route stack `[Scan] → [Form]`.
     Perilaku lama: `Navigator.pop` meninggalkan stack kosong.
     Perbaikan: stack sekarang `[Main, Scan] → [Main, Form]`; pop kembali ke beranda.
     Bukti: test widget sheet + verifikasi alur manual di perangkat.

## Recently Completed (2026-12-06) — Fix Scan Kamera Hitam

- **Root cause**: awalnya log berhenti setelah `DocumentScanner dibuka` (activity native hitam). Setelah ganti ke `image_picker`, log justru berhenti setelah `ImagePicker hasil=true` tanpa `ScanReceiptScreen`; log native menunjukkan decode 3000×4000 + encode 1950×2600 lalu error gralloc/GraphicBufferAllocator. Jadi kombinasi activity kamera + push route/pemrosesan gambar native membuat surface Flutter tidak menghasilkan frame.
- **Perbaikan**: layar scan dibuka **sebelum** kamera (`autoStartScan`), jadi tidak ada `Navigator.push` tepat setelah activity kamera kembali; `OcrService.scanDocument()` memakai `image_picker` kamera sistem **tanpa** `maxWidth`/`maxHeight`/`imageQuality` agar tidak memicu decode/encode native yang meninggalkan surface/GPU rusak. Resize tetap dilakukan oleh `receipt_image_compressor` di isolate. Dependency `google_mlkit_document_scanner` dan izin `CAMERA` dihapus.
- **Bukti log pengguna**: `ImagePicker hasil=true` lalu tidak ada log `ScanReceiptScreen`; log native menunjukkan `SkJpegCodec 3000x4000`, `JpegEncoder 1950x2600`, dan error `gralloc4`/`GraphicBufferAllocator`.
- **Preview**: `Image.file` memakai `cacheWidth: 1080` + `FilterQuality.medium`; log `[OCR] Scan image bytes=... ext=...`; file 0 byte menampilkan pesan “Gambar hasil scan kosong”.
- **Test baru (3)**: picker null → cancelled; picker sukses → path; izin kamera ditolak → permissionDenied.
- **Verifikasi**: `dart analyze` 0 error/0 warning (9 info pre-existing); `flutter test --reporter=compact` **432/432 lulus**.
- **Chaos Note — Fix Scan Kamera**:
  1. Skenario: activity Document Scanner native hitam dan tidak mengembalikan hasil.
     Titik gagal: `lib/services/ocr_service.dart` (`scanDocument` lama).
     Perilaku lama: layar hitam; log berhenti setelah `DocumentScanner dibuka`; tidak ada OCR.
     Perbaikan: ganti ke `image_picker` kamera sistem; hapus dependency scanner native.
     Bukti: seam `scanDocumentWithPicker` (null/sukses/izin) lulus; log perangkat pengguna menjadi dasar diagnosis.
  2. Skenario: user menolak izin kamera / membatalkan kamera.
     Titik gagal: `lib/services/ocr_service.dart` (`scanDocumentWithRunner`).
     Perilaku lama: exception mentah bisa muncul.
     Perbaikan: mapping `permissionDenied`/`cancelled` yang sudah ada dipakai jalur picker.
     Bukti: `picker null berarti user membatalkan`, `izin kamera ditolak tetap permissionDenied` (lulus).
- **Workaround Impeller dicabut**: setelah root cause double-pop ditemukan, manifest kembali normal; tidak perlu fallback renderer.
- **Catatan**: fix sudah terverifikasi statis + test; perlu konfirmasi scan di perangkat fisik.

## Recently Completed (2026-12-06) — OCR Struk Hybrid (Task 4)

- **Model & kontrak**: `lib/models/receipt_ocr_result.dart` (`ReceiptOcrResult`, `ReceiptOcrItem`, `ReceiptOcrSource.gateway/local`); `lib/services/receipt_ocr_service.dart` (interface `extractReceipt`/`cancel`, `ReceiptOcrException`, `ReceiptOcrCancelled`).
- **Kompresi**: `receipt_image_compressor.dart` memakai `compute()` isolate — orientasi, resize sisi terpanjang 1600/quality 80, lalu 1200/quality 65 jika hasil > 1.3 MiB; hasil bytes + Base64.
- **3 layer service**: `GatewayOcrService` (`POST /v1/ocr`, `AbortableRequest`, timeout 30 detik, mapping 200/4xx/5xx/network/config), `LocalOcrService` (MLKit + `ReceiptParser` + merchant baris pertama), `HybridOcrService` (online-first + fallback lokal, tidak fallback saat cancel).
- **DI**: `main.dart` mendaftarkan `Provider<ReceiptOcrService>` → `HybridOcrService`; `DeviceIdentityService` dipakai bersama `GatewayAiService`.
- **UI**: `ScanReceiptScreen` memakai provider OCR, `cancel()` + `OcrService.dispose()` saat dispose, `AppLogger` menggantikan `debugPrint`; `ScanResultView` menampilkan merchant/tanggal/kategori/confidence/item + banner fallback, accordion raw hanya jika ada; tombol dan pill responsif untuk layar sempit/TextScaler besar. `AddExpenseScreen` menerima `preFilledDate` dan mencocokkan kategori case-insensitive.
- **TextRecognizer**: lazy (`_textRecognizer ??= ...`) dan `dispose()` menutup + mereset agar scan berikutnya membuat recognizer baru.
- **Test baru (18)**: kompresi 3; gateway 6 (200, 429, 504, cancel, config kosong, respons invalid); hybrid 6 (gateway sukses, 429, 502, offline, cancel tidak fallback, cancel diteruskan); widget 3 (gateway tanpa raw, lokal dengan raw, 320px + TextScaler 2.0).
- **Verifikasi**: `dart analyze` 0 error/0 warning (9 info pre-existing); `flutter test --reporter=compact` **429/429 lulus**; `dart format` seluruh file baru/berubah.
- **Chaos Note — OCR Struk Hybrid**:
  1. Skenario: worker membalas 429/502 atau perangkat offline saat scan.
     Titik gagal: `lib/services/gateway_ocr_service.dart:138` dan `lib/services/hybrid_ocr_service.dart:25`.
     Perilaku lama: scan struk gagal total; user tidak bisa melanjutkan transaksi.
     Perbaikan: `ReceiptOcrException` membawa `fallbackReason`; hybrid menjalankan MLKit lokal dan menandai hasilnya.
     Bukti: `fallback ke lokal saat kuota 429`, `fallback ke lokal saat 502`, `fallback ke lokal saat offline` (lulus).
  2. Skenario: user menutup layar saat request gateway masih berjalan.
     Titik gagal: `lib/services/gateway_ocr_service.dart:136`, `lib/features/scan/screens/scan_receipt_screen.dart:58`.
     Perilaku lama: respons basi bisa memperbarui state setelah dispose atau memicu fallback yang tidak diminta.
     Perbaikan: `cancel()` mengabort HTTP; `ReceiptOcrCancelled` diteruskan tanpa fallback; screen membatalkan di `dispose`.
     Bukti: `cancel menghentikan request yang sedang berjalan`, `tidak fallback saat user membatalkan` (lulus).
  3. Skenario: worker 200 tetapi `total` null/<=0 dan `merchant` kosong.
     Titik gagal: `lib/services/gateway_ocr_service.dart` (`_parseSuccess`).
     Perilaku lama: UI menampilkan Rp 0 seolah hasil valid.
     Perbaikan: respons dianggap `INVALID_RESPONSE` → fallback lokal; total hanya diisi jika > 0.
     Bukti: `200 tanpa total dan merchant dianggap respons tidak valid` (lulus).
  4. Skenario: foto struk besar melewati batas body worker 2 MiB.
     Titik gagal: `lib/services/receipt_image_compressor.dart:75-77`.
     Perilaku lama: HTTP 413 dan scan gagal.
     Perbaikan: kompres ulang ke 1200px/quality 65 setelah hasil pertama > 1.3 MiB.
     Bukti: `kompres ulang ke 1200px saat hasil pertama melewati budget` (lulus).
- **Catatan uang**: OCR hanya mengisi form; tidak ada penulisan Hive sampai user menyimpan, sehingga jalur atomik `SavingsService` yang sudah ada tetap berlaku.
- **Next**: uji perangkat nyata untuk scan kamera/galeri + worker OCR; pertimbangkan indikator kuota `remainingQuota` bila UI membutuhkannya.

## Recently Completed (2026-12-06) — Logging Terpusat & Diagnosis AI

- **Diagnosis AI**: `GET /v1/health` → 200 (auth lolos); `POST /v1/chat` → 502 `UPSTREAM_ERROR`; `wrangler tail` mencatat `Gemini upstream status 404`. Artinya token/header/URL aplikasi benar; masalah ada di worker: `GEMINI_MODEL`/endpoint Gemini tidak ditemukan. UI sebelumnya menampilkan judul default karena kode `UPSTREAM_ERROR` belum dipetakan.
- **`lib/utils/app_logger.dart` [NEW]**: logger debug terpusat dengan timestamp, level, dan tag (`[AI]`, `[STARTUP]`, `[OCR]`, `[SPEECH]`, `[SAVINGS]`, `[BACKUP]`, `[IMPORT]`, `[EXPORT]`, `[SETTINGS]`, `[FLUTTER]`, `[PLATFORM]`). `enabled = kDebugMode`; `_safePrint` menelan kegagalan sink agar logging tidak pernah mengganggu alur aplikasi.
- **Handler global**: `main.dart` memasang `FlutterError.onError` dan `PlatformDispatcher.onError` untuk error yang tidak tertangkap, plus log startup/non-kritis.
- **AI**: `GatewayAiService` mencatat status HTTP, kode, `retryable`, dan pesan worker; tidak mencatat token, header, body, atau device ID. `AiChatProvider` mencatat transisi `success/error/cancel/reset`. Error codes `UPSTREAM_ERROR`, `UPSTREAM_REJECTED`, `UPSTREAM_RATE_LIMITED`, `INVALID_UPSTREAM_RESPONSE`, `SERVER_ERROR`, `INTERNAL_ERROR`, `INVALID_REQUEST`, `PAYLOAD_TOO_LARGE`, `INVALID_DEVICE_ID`, `CLIENT_ERROR` dipetakan ke judul Indonesia yang ramah.
- **Fitur lain**: log error ditambahkan ke `SpeechService`, `SavingsService` (mutasi + rollback), `BackupRestoreService`, `ImportService`, `ExportService`, `SettingsProvider`, dan `OcrService`. Log teks mentah OCR dihapus (privasi); hanya panjang teks yang dicatat.
- **Test baru (3)**: `test/utils/app_logger_test.dart` (2: output log dan sink gagal), `test/services/gateway_ai_service_test.dart` (+1: log `UPSTREAM_ERROR`).
- **Verifikasi**: `dart analyze` 0 error/0 warning (9 info pre-existing); `flutter test --reporter=compact` **411/411 lulus**; `dart format` file baru/berubah.
- **Chaos Note — Logging**:
  1. Skenario: worker membalas 502 `UPSTREAM_ERROR`; UI harus tetap bisa menampilkan error dan debug console mencatat kode/pesan.
     Titik gagal: `lib/services/gateway_ai_service.dart` (`_parseError`) dan `lib/features/ai/widgets/ai_error_view.dart`.
     Perilaku lama: UI menampilkan "Asisten belum bisa menjawab" tanpa detail; penyebab hanya terlihat lewat `wrangler tail`.
     Perbaikan: log `HTTP 502 code=UPSTREAM_ERROR retryable=true message=...`; judul UI menjadi "Layanan AI sedang bermasalah".
     Bukti: `HTTP 502 UPSTREAM_ERROR tercatat di log debug` (lulus).
  2. Skenario: sink `debugPrint` melempar error (lingkungan debug rusak).
     Titik gagal: `lib/utils/app_logger.dart` (`_safePrint`).
     Perilaku lama: exception logging bisa menggagalkan operasi bisnis.
     Perbaikan: seluruh penulisan log dibungkus try/catch.
     Bukti: `logger tidak melempar saat sink debugPrint gagal` (lulus).
- **Next**: perbaiki worker `money_tracker_ai_proxy` — cek `GEMINI_MODEL` yang tersedia untuk `GEMINI_API_KEY` (404 dari Gemini), redeploy, lalu verifikasi lewat `wrangler tail` dan `/v1/chat`. Log aplikasi sekarang menunjukkan kode/pesan worker di debug console.
- **Update (2026-12-06)**: worker sudah diperbaiki; AI Agent berjalan dengan aman (dikonfirmasi user). Jika worker sudah mengirim `insight_card`/`suggested_actions`, UI akan merendernya otomatis; jika belum, tinggal samakan schema sukses worker.

## Recently Completed (2026-12-05) — Fase AI Gateway (HTTP + financialContext)

- **Konfigurasi**: tidak ada konfigurasi worker/HTTP di `lib/` sebelumnya (OCR masih MLKit lokal; `http` hanya dependency transitif). Dibuat satu sumber `lib/services/ai_gateway_config.dart` (`AI_GATEWAY_BASE_URL`, `AI_GATEWAY_APP_TOKEN`, timeout 30 dtk) — tanpa duplikasi karena belum ada yang bisa dipakai ulang.
- **`lib/services/gateway_ai_service.dart`**: `POST {base}/v1/chat`, header `Content-Type`, `Accept`, `X-App-Token`, `X-Device-Id`; body `AiChatRequest.toJson()`; `AbortableRequest` + `cancel()` benar-benar menghentikan request; timeout 30 dtk. Mapping: 200 → `AiChatSuccess.fromJson` (reply kosong → `INVALID_RESPONSE`), 4xx/5xx → normalisasi `{error, message}` worker lalu `AiChatError.fromJson` (`retryable` diturunkan dari status bila tidak ada; `Retry-After` dibaca), Socket/ClientException → `NETWORK_ERROR`, timeout → `CLIENT_TIMEOUT`, config kosong → `CONFIG_ERROR`.
- **`lib/services/device_identity_service.dart`**: UUID v4 sekali, disimpan di settings Hive key `ai_device_id`, dipakai ulang; ID <8/>128 karakter diganti.
- **`lib/utils/ai_financial_context.dart`**: `periodStartDay`, `periodLabel`, `availableCash`, `periodIncome`, `periodExpense`, dan maks 5 `topCategories` (nama + nominal Rupiah); nilai NaN/negatif disaring; payload diuji jauh <100 KiB.
- **`lib/providers/analysis_provider.dart`**: `activePeriodTransactions(payDay)` untuk periode aktif, tidak bergantung filter laporan.
- **`lib/providers/ai_chat_provider.dart`**: `financialContextBuilder` dipanggil setiap `ask`; builder gagal → konteks kosong, request tetap dikirim.
- **`lib/main.dart`**: `MockAiService` diganti `GatewayAiService` (mock tetap ada untuk test); wiring `DeviceIdentityService` + builder konteks dari `AnalysisProvider`/`SettingsProvider`.
- **UI**: judul error untuk `NETWORK_ERROR`, `CLIENT_TIMEOUT`, `INVALID_RESPONSE`, `UNAUTHORIZED`, `CONFIG_ERROR`, `DEVICE_ID_ERROR`.
- **Dokumentasi**: README bagian AI Gateway (`--dart-define` + device ID).
- **Test baru (15)**: `test/services/gateway_ai_service_test.dart` (8), `test/services/device_identity_service_test.dart` (3), `test/utils/ai_financial_context_test.dart` (2), `test/providers/ai_chat_provider_test.dart` (+2); total suite **408/408 lulus**.
- **Verifikasi**: `dart analyze` 0 error/0 warning (9 info pre-existing); `flutter test --reporter=compact` 408/408 lulus; `dart format` file baru/berubah.
- **Chaos Note — Fase AI Gateway**:
  1. Skenario: Stop ditekan saat HTTP request masih berjalan.
     Titik gagal: `lib/services/gateway_ai_service.dart` (`cancel`/`AbortableRequest`).
     Perilaku lama: request tetap berjalan dan respons bisa menimpa state idle.
     Perbaikan: abort trigger diselesaikan; `send` menangkap `RequestAbortedException` → `AiChatCancelled`; provider juga membuang hasil dengan token lama.
     Bukti: `cancel menghentikan request yang sedang berjalan` (lulus).
  2. Skenario: worker membalas 504/429 dengan format `{error, message}` tanpa `retryable`.
     Titik gagal: `GatewayAiService._parseError`.
     Perilaku lama: `AiChatError.fromJson` menganggap code `UNKNOWN_ERROR` dan `retryable: false` untuk semua error.
     Perbaikan: `error` dinormalisasi menjadi `code`; `retryable` diturunkan dari status (504/5xx true, 429/4xx false); `Retry-After` dibaca.
     Bukti: `HTTP 504 timeout menjadi GATEWAY_TIMEOUT retryable` dan `HTTP 429 rate limit menjadi retryable: false` (lulus).
  3. Skenario: HTTP 200 tetapi `reply` kosong / body bukan JSON.
     Titik gagal: `GatewayAiService._parseSuccess`.
     Perilaku lama: UI bisa menampilkan kartu jawaban kosong.
     Perbaikan: `reply.trim().isEmpty` atau parse gagal → `INVALID_RESPONSE` retryable.
     Bukti: `HTTP 200 dengan reply kosong menjadi INVALID_RESPONSE` (lulus).
  4. Skenario: builder `financialContext` melempar error saat mengirim pesan.
     Titik gagal: `lib/providers/ai_chat_provider.dart` (`_buildFinancialContext`).
     Perilaku lama: request tidak terkirim / provider crash.
     Perbaikan: builder dibungkus try/catch; konteks kosong dipakai dan request tetap berjalan.
     Bukti: `builder gagal tetap mengirim request dengan konteks kosong` (lulus).
  5. Skenario: `X-Device-Id` belum ada / tersimpan terlalu pendek.
     Titik gagal: `lib/services/device_identity_service.dart`.
     Perilaku lama: worker menolak dengan 400 `INVALID_DEVICE_ID`.
     Perbaikan: UUID v4 dibuat dan disimpan; ID valid dipakai ulang.
     Bukti: 3 test `DeviceIdentityService` (lulus).
- **Catatan worker**: schema sukses worker saat ini masih `{reply, draftTransaction}`; `insight_card` dan `suggested_actions` belum dikirim. Client sudah siap menampilkannya jika ada, dan mengabaikan `draftTransaction`.
- **Next**: samakan schema sukses worker (`insight_card`, `suggested_actions`); pertimbangkan menyimpan token di secure storage/remote config bila distribusi production.

## Recently Completed (2026-12-05) — Fase AI (Slicing UI + Mock Layer)

- **Kontrak data**: `lib/models/ai_chat.dart` — `AiChatRequest`, `AiChatSuccess` (`reply`, `insight_card` opsional, `suggested_actions`), `AiChatError` (`code`, `message`, `retryable`, `retry_after_seconds`), plus `AiChatMessage`, `AiInsightCard`, `AiInsightRow`, `AiSuggestedAction`.
- **Interface & mock**: `lib/services/ai_service.dart` (kontrak `send`/`cancel`), `lib/services/mock_ai_service.dart` (delay 2 detik; prompt mengandung `error`/`timeout` → `GATEWAY_TIMEOUT`, `retryable: true`, `retry_after_seconds: 8`; selain itu success lengkap dengan insight & 3 aksi).
- **State**: `lib/providers/ai_chat_provider.dart` — 4 status (`idle`, `loading`, `success`, `error`), token request untuk membuang respons basi, `retry()` memakai prompt terakhir, `cancel()` kembali idle, `reset()` untuk percakapan baru, guard `_disposed`.
- **UI 4 state**: `lib/features/ai/screens/ai_assistant_screen.dart` + `features/ai/widgets/` (`ai_top_bar`, `ai_idle_view`, `ai_loading_view`, `ai_result_view`, `ai_error_view`, `ai_input_bar`, `ai_insight_card`, `ai_thread_parts`). Idle menampilkan 3 quick prompt; loading menampilkan skeleton + Stop; result menampilkan teks, mini insight card, dan aksi Salin/Buat Ulang/Statistik; error menampilkan pesan ramah, Coba Lagi, dan Buka Statistik.
- **Entry point**: baris `Asisten Keuangan` di Pengaturan (`settings_ai_assistant_tile`) membuka layar; aksi Statistik menutup layar lalu memindahkan tab ke Statistik lewat callback `MainScreen`. `AiChatProvider` didaftarkan di `main.dart` dengan `MockAiService` (belum ada endpoint asli).
- **Test baru (20)**: `test/services/mock_ai_service_test.dart` (4), `test/providers/ai_chat_provider_test.dart` (6), `test/widgets/ai_assistant_screen_test.dart` (10), helper `test/helpers/fake_ai_service.dart`; total suite **393/393 lulus** (sebelum fase ini 373).
- **Verifikasi**: `dart analyze` 0 error/0 warning (9 info pre-existing); `flutter test --reporter=compact` 393/393 lulus; layout diuji di 390×844 dan 320×640 dengan `TextScaler` 2.0.
- **Batasan visual**: belum ada emulator/browser surface di sesi ini; bukti visual berupa widget test yang merender keempat state dan assertion tidak overflow. Screenshot FigCraft referensi: `exports/money-tracker-04-ai-assistant-states.png`.
- **Chaos Note — Fase AI (Mock Layer)**:
  1. Skenario: pengguna menekan Stop saat request masih berjalan, lalu respons sukses datang terlambat.
     Titik gagal: `lib/providers/ai_chat_provider.dart` (`cancel`/`_requestId`).
     Perilaku lama: respons basi bisa menimpa state idle dan menampilkan jawaban yang sudah dibatalkan.
     Perbaikan: setiap request memakai token urut; hasil dengan token lama dibuang.
     Bukti: `AiChatProvider Stop membatalkan request dan hasil terlambat diabaikan` dan `Stop kembali ke idle dan respons telat tidak dirender` (lulus).
  2. Skenario: provider di-dispose saat request masih berjalan, lalu respons datang.
     Titik gagal: `lib/providers/ai_chat_provider.dart` (`dispose`/`_notify`).
     Perilaku lama: `notifyListeners()` setelah dispose berpotensi melempar.
     Perbaikan: flag `_disposed` + `_requestId` dinaikkan saat dispose; service dibatalkan.
     Bukti: `dispose saat request berjalan tidak melempar setelah respons telat` (lulus).
  3. Skenario: layar 320px dengan `TextScaler` 2.0 pada kartu insight.
     Titik gagal: `lib/features/ai/widgets/ai_insight_card.dart` (baris label/nominal).
     Perilaku lama: `RenderFlex overflow` karena label dan nominal dipaksa satu baris.
     Perbaikan: header dan baris rincian ditumpuk vertikal saat skala teks ≥ 1.4.
     Bukti: `320px dan text scale 2.0 tidak overflow pada result` dan `... pada error` (lulus).
  4. Skenario: cancel saat request berjalan, lalu kirim request baru.
     Titik gagal: `lib/services/mock_ai_service.dart` (`_cancelPending`/`send`).
     Perilaku lama: completer lama bisa menggantung atau request baru tertolak.
     Perbaikan: cancel menyelesaikan request lama sebagai `AiChatCancelled`; `send` selalu membuat completer baru.
     Bukti: `cancel menyelesaikan request sebagai AiChatCancelled` dan `request baru setelah cancel tetap bisa sukses` (lulus).
- **Next**: hubungkan `AiService` ke AI Gateway asli (`/v1/chat`) setelah kontrak backend disamakan (`insight_card`/`suggested_actions` belum ada di worker saat ini); pertimbangkan entry point AI yang lebih menonjol di Beranda setelah desain disetujui.

## Recently Completed (2026-12-05) — Batch 7 (Penutup)

- **Batch 7 — Hardening Startup, Lifecycle, Aksesibilitas, dan Dokumentasi**:
  - `lib/main.dart`: `bootstrapApp()` memisahkan init kritis (Hive) vs non-kritis (notifikasi, kamus, locale, orientasi); kegagalan kritis merender `StartupErrorApp` dengan tombol “Coba Lagi”. Listener `HomeWidget.widgetClicked` disimpan dan dibatalkan saat `dispose`. `TextScaler.noScaling` diganti clamp `1.0..2.0`.
  - `lib/features/shell/screens/startup_error_app.dart` [NEW]: layar error startup ramah tanpa stack trace.
  - `lib/services/hive_service.dart`: guard `Hive.isAdapterRegistered`; `getIntSetting()` toleran `int`/`double`/`String`/NaN.
  - `lib/providers/{analysis,budget}_provider.dart`: `removeListener` saat dispose.
  - `lib/features/shell/screens/main_screen.dart`: callback global `onWidgetVoiceTrigger` dinull-kan saat dispose.
  - Dead code: getter `balance` dan `PlanProvider.addFundToPlan`/`withdrawFromPlan` dihapus; `category_detail_budget_card.dart` yatim dihapus.
  - `notification_service.dart`: `resolveOffsetLocation()` memetakan offset menit termasuk `+5:30`, `+9:30`, `+5:45`, `-3:30`.
  - `settings_provider.dart`: status izin runtime + warning; toggle tetap ON walau izin ditolak (sesuai AGENTS.md). Banner `notification_permission_banner.dart` + aksi buka pengaturan di Settings/Reminder.
  - `add_plan_screen.dart` + `plan_amount_validator.dart`: tolak saldo awal > target dengan pesan Indonesia.
  - Migrasi hardcode UI di `monthly_report_detail_screen.dart`, `add_expense_screen.dart`, `plan_screen.dart` ke `AppTheme`/`TextTheme`.
  - Test baru 9: getIntSetting, offset, validator, startup error, lifecycle, status izin, TextScaler 2.0 HomeHero/AddPlan.
  - **Verifikasi**: `flutter analyze` 0 error/0 warning (9 info pre-existing); `flutter test --reporter=compact` **368/368 lulus**; `AndroidManifest.xml` tetap tanpa `MANAGE_EXTERNAL_STORAGE`, `<queries>` STT ada.
  - **Chaos Note — Batch 7**:
    1. Skenario: `HiveService.init()` gagal (box korup/data tidak terbaca).
       Titik gagal: `lib/main.dart` bootstrap.
       Perilaku lama: exception sebelum `runApp` -> layar blank/putih.
       Perbaikan: `StartupErrorApp` + tombol Coba Lagi; error mentah hanya `debugPrint`.
       Bukti: `StartupErrorApp menampilkan pesan ramah dan tombol Coba Lagi` (lulus).
    2. Skenario: setting legacy `period_start_day` tersimpan sebagai `25.0` atau `"25"`.
       Titik gagal: `HiveService.getIntSetting()`.
       Perilaku lama: cast `int` melempar `TypeError`.
       Perbaikan: normalisasi tipe + fallback aman.
       Bukti: `HiveService.getIntSetting toleran tipe` (lulus).
    3. Skenario: izin notifikasi ditolak saat toggle diaktifkan.
       Titik gagal: `SettingsProvider`.
       Perilaku lama: toggle tersimpan tetapi UI tidak jujur.
       Perbaikan: persistence tetap ON + `notificationWarningReason` + banner.
       Bukti: `toggle tetap ON walau izin ditolak dan warning aktif` (lulus).
    4. Skenario: `AnalysisProvider`/`BudgetProvider` di-dispose lalu `ExpenseProvider` notify.
       Titik gagal: listener lifecycle.
       Perilaku lama: listener yatim memanggil provider mati.
       Perbaikan: `removeListener` eksplisit.
       Bukti: `dispose AnalysisProvider dan BudgetProvider melepas listener` (lulus).
    5. Skenario: pengguna memakai text scale 2.0 pada layar sempit.
       Titik gagal: `HomeHeroCard`, `AddPlanScreen`.
       Perilaku lama: `TextScaler.noScaling` memblokir aksesibilitas.
       Perbaikan: clamp 1.0–2.0 + layout FittedBox/Wrap/scroll.
       Bukti: `HomeHeroCard/AddPlanScreen tidak overflow pada TextScaler 2.0` (lulus).

## Riwayat Batch 4–6 (ringkas)

- **Batch 6 (359 test)**: periode gajian di Statistik, `WeekBucketHelper` 5 bucket, yearly net saving per tahun terpilih, widget sync saat `period_start_day` berubah, validasi tanggal impor + pembulatan Rupiah.
- **Batch 5 (341 test)**: konversi budget simetris, anti-duplikasi kategori, evaluasi alert O(N+B) berbasis `dataVersion`, namespace ID notifikasi.
- **Batch 4 (313 test)**: parsing nominal OCR/STT, filter tahun struk, error mapping OCR, whitelist deep link, audit manifest.

## Recently Completed (2026-12-05) — Batch 3

- **Batch 3 — Single-Flight Guard, Service Serialization, dan Idempotency Aksi Uang**:
  - `lib/utils/single_flight_guard.dart` [NEW]: `SingleFlightExecutor`, `IdempotencyGuard` (TTL + LRU completed cache), dan `runSingleFlight`; murni Dart tanpa Flutter.
  - `lib/services/savings_service.dart`: seluruh mutasi uang masuk antrean `_serialize`; dukungan `idempotencyKey` pada deposit/withdraw/create/delete/pay/save/update/delete-ledger/edit; plan selalu dibaca ulang dari Hive di dalam antrean; `adjustPlanBalance` untuk jalur plan-only lama.
  - `lib/providers/plan_provider.dart`: idempotency key diteruskan ke `SavingsService`; `addFundToPlan`/`withdrawFromPlan` dirutekan ke `adjustPlanBalance` yang terserialisasi.
  - `lib/providers/expense_provider.dart`: idempotency key diteruskan pada add/addAll/save/edit/update/delete.
  - `lib/features/transaction/screens/{add,edit}_expense_screen.dart`: `_isSaving` sinkron di awal handler, key sekali per form, CTA disabled + label "Menyimpan...", reset saat batal/error.
  - `lib/features/plan/screens/add_plan_screen.dart`, `lib/features/plan/widgets/{add_fund,withdraw_fund,add_budget}_bottom_sheet.dart`: guard yang sama; withdraw memakai plan fresh; budget memakai key sebagai ID agar retry idempoten.
  - `lib/features/home/widgets/expense_options_sheet.dart`: stateful delete guard (`_isDeleting`, `_isDeleteDialogOpen`), dialog mengembalikan keputusan lalu eksekusi satu kali.
  - `lib/features/shell/screens/main_screen.dart`: `_stopAndSave` dibungkus `SingleFlightExecutor`, guard start/cancel, dan `idempotencyKey` untuk batch voice.
  - Test baru: `test/utils/single_flight_guard_test.dart` (7), `test/services/savings_service_concurrency_test.dart` (5), widget double-tap Add (1).
  - **Verifikasi**: `flutter analyze` 0 error/0 warning (9 info pre-existing); `flutter test --reporter=compact` **292/292 lulus (0 failed)**; `dart format` file Batch 3 dijalankan.
  - **Chaos Note — Batch 3**:
    1. Skenario: dua `deposit` paralel 600.000 pada plan snapshot 1.000.000.
       Titik gagal: `lib/services/savings_service.dart` (`deposit`/`_serialize`).
       Perilaku lama: kedua penulisan memakai snapshot 1.000.000 → plan 1.600.000.
       Perbaikan: antrean mutasi + fresh plan dari Hive.
       Bukti: `dua setoran paralel memakai saldo plan terbaru` → plan 2.200.000, 2 expense (lulus).
    2. Skenario: dua `withdraw` paralel 600.000 pada plan 1.000.000.
       Titik gagal: `savings_service.dart` (`withdraw`).
       Perilaku lama: dompet +1.200.000, plan bisa tertimpa snapshot basi.
       Perbaikan: eksekusi serial; penarikan kedua divalidasi terhadap saldo 400.000.
       Bukti: `dua penarikan paralel: hanya satu yang lolos` → plan 400.000, 1 income (lulus).
    3. Skenario: handler Simpan Pengeluaran dipanggil dua kali tanpa pump.
       Titik gagal: `lib/features/transaction/screens/add_expense_screen.dart` (`_saveExpense`).
       Perilaku lama: dua expense identik bisa tertulis.
       Perbaikan: `_isSaving` dijaga sebelum await + idempotency key.
       Bukti: `Tap ganda Simpan Pengeluaran hanya menulis satu transaksi` (lulus).
    4. Skenario: `failAfterWrites=0` saat menyimpan transaksi dengan key, lalu retry key yang sama.
       Titik gagal: `savings_service.dart` (`_runMutation`/`IdempotencyGuard`).
       Perilaku lama: key bisa dianggap selesai walau write gagal, atau retry dobel.
       Perbaikan: key hanya completed setelah sukses; error melepas in-flight.
       Bukti: `gagal tulis tidak menandai completed; retry key sama boleh` (lulus).
    5. Skenario: dua `_stopAndSave` voice / tap overlay saat `stopListening()` masih await.
       Titik gagal: `lib/features/shell/screens/main_screen.dart` (`_stopAndSave`).
       Perilaku lama: dua batch voice diproses dari teks yang sama.
       Perbaikan: `SingleFlightExecutor('voice-stop-save')` + guard cancel/start.
       Bukti: `panggilan paralel dengan operationKey sama menjalankan aksi sekali` (lulus).
  - **Next**: Batch 4 — parser OCR/STT dan AndroidManifest (`HIGH-09`, `HIGH-10`, `HIGH-11`), lalu Batch 5 budget/notification.

## Recently Completed (2026-12-05)

- **Batch 2 — Atomisitas Transaksi, Ledger Tabungan, dan Integritas Restore**:
  - `lib/services/savings_service.dart`: `saveExpensesWithAllocations()` (add/voice/split), `updateExpenseWithAllocations()` (edit), `deleteSavingsTransaction()`, `updateSavingsTransactionAmount()`. Plan selalu dibaca ulang dari Hive; validasi sebelum tulis; rollback gabungan plan + income penarikan + expense utama + metadata subscription; legacy orphan aman.
  - `lib/services/savings_exceptions.dart` [NEW] + `lib/utils/transaction_error_mapper.dart` [NEW]: domain error dan pesan bahasa Indonesia terpusat.
  - `lib/providers/expense_provider.dart`: add/edit/delete didelegasikan ke `SavingsService`; edit/hapus transaksi `Tabungan`/`planId` otomatis menyinkronkan plan; callback `onPlanDataChanged`; koreksi kamus setelah commit; subscription async/awaited.
  - `lib/features/transaction/screens/add_expense_screen.dart`: split "Bayar dari Tabungan" (Tabungan + kas), fresh plan dari `PlanProvider` + Hive, komit atomik, kategori manual tanpa `Tabungan`, error mapper.
  - `lib/features/transaction/screens/edit_expense_screen.dart`: field Tipe/Kategori/plan dikunci untuk mutasi tabungan; edit nominal/date/title lewat `SavingsService.updateSavingsTransactionAmount()`; non-savings memakai edit atomik + alokasi.
  - `lib/features/shell/screens/main_screen.dart`: voice batch memakai `saveExpensesWithAllocations()` + rollback penuh; `lib/features/home/widgets/expense_options_sheet.dart`: edit/hapus memakai jalur atomik + error mapper.
  - `lib/services/import_service.dart`: validasi numerik ketat Plan/Budget (`NaN`/`Infinity`/negatif/0/threshold 50..100, alias `alertThreshold`), aman tanpa `AssertionError`.
  - `lib/services/backup_restore_service.dart`: snapshot + rollback penuh `expenses`, `plans`, dan `budgets`.
  - `lib/utils/constants.dart`: `manualExpenseCategories`/`manualIncomeCategories` tanpa `Tabungan`; `CategoryPicker` memakai daftar manual.
  - `lib/main.dart`: satu `SavingsService` untuk `PlanProvider` + `ExpenseProvider`, callback refresh plan.
  - Test baru/ubah: `savings_service_atomic_test.dart` (14), `expense_provider_savings_test.dart` (8), `constants_test.dart` (3), import +2, widget transaction +3, backup rollback diperkuat.
  - **Verifikasi**: `flutter analyze` 0 error/0 warning (9 info pre-existing); `flutter test --reporter=compact` **279/279 lulus (0 failed)**.
  - **Chaos Note — Batch 2**:
    1. Skenario: add expense 200.000 + alokasi 200.000, `failAfterWrites=2` tepat saat expense utama.
       Titik gagal: `lib/services/savings_service.dart` (`saveExpensesWithAllocations`).
       Perilaku lama: plan/penarikan bisa tertulis atau transaksi utama parsial.
       Perbaikan: rollback plan, income penarikan, dan expense utama; rethrow.
       Bukti: `rollback add: gagal tulis expense utama -> plan, income, expense bersih` (lulus).
    2. Skenario: voice batch 2 expense + alokasi, gagal pada expense ke-2.
       Titik gagal: `savings_service.dart` (`saveExpensesWithAllocations`).
       Perilaku lama: expense pertama tertinggal saat batch gagal.
       Perbaikan: seluruh ID main/penarikan dihapus dan plan dipulihkan.
       Bukti: `rollback voice batch: gagal tulis expense ke-2 -> semua bersih` (lulus).
    3. Skenario: hapus setoran 1.000.000 setelah penarikan 600.000 (sisa plan 400.000).
       Titik gagal: `savings_service.dart` (`deleteSavingsTransaction`).
       Perilaku lama: plan bisa minus atau setoran terhapus tanpa sinkron.
       Perbaikan: tolak dengan `InsufficientSavingsException`; record + plan tetap.
       Bukti: `hapus setoran ditolak jika saldo plan sudah terpakai` (lulus).
    4. Skenario: restore backup dengan budgets lama, `addAllBudgets` gagal.
       Titik gagal: `lib/services/backup_restore_service.dart`.
       Perilaku lama: budgets lama tidak ikut dirollback.
       Perbaikan: snapshot/rollback ketiga box.
       Bukti: `rollback 2: addAllBudgets gagal -> expenses, plans, dan budgets rollback penuh` (lulus).
    5. Skenario: simpan metadata subscription gagal setelah expense/plan tertulis.
       Titik gagal: `savings_service.dart` (`saveExpensesWithAllocations`).
       Perilaku lama: transaksi tersimpan tanpa metadata langganan.
       Perbaikan: subscription masuk komit atomik; gagal → seluruh transaksi batal.
       Bukti: `rollback subscription: metadata gagal -> transaksi & plan ikut batal` (lulus).
  - **Next**: Batch 3 single-flight/double-submit sudah selesai (lihat entri Batch 3); lanjut Batch 4 parser OCR/STT, Batch 5 budget/notification.

## Recently Completed (2026-12-05) — Batch 1

- **Batch 1 — Satu Definisi Kas, Validasi Murni, Decoupling UI**:
  - `lib/services/cash_balance_service.dart` [NEW]: kas riil all-time (termasuk seluruh mutasi `Tabungan`), `PeriodOperationalFlow`, `ShortfallEvaluation`, `evaluateNewTransaction`, `evaluateEditTransaction`; murni tanpa Flutter.
  - `lib/providers/expense_provider.dart`: hapus `showModalBottomSheet`, import widget, `PlanProvider`, `PeriodHelper`; tambah `availableCash` + evaluator murni; label widget `Kas Tersedia`; opsi test `syncRecentWidget`.
  - `lib/providers/analysis_provider.dart`: `availableCash`/`allTimeBalance` memakai `CashBalanceService`; flow periode memakai service yang sama.
  - `lib/shared/widgets/overspend_flow_coordinator.dart` [NEW]: dialog defisit eksplisit (tanpa plan) atau `OverspendBottomSheet`.
  - `lib/shared/widgets/overspend_bottom_sheet.dart`: `currentCash`/`cashNeeded`, aksi `Tarik & Tetap Minus Rp X` dan `Catat Tanpa Tarik Tabungan`, proyeksi kas.
  - `lib/features/{transaction,shell,home}`: Add/Edit/voice memakai evaluator + coordinator; hero `Saldo Tersedia` (kas all-time), arus periode berlabel terpisah.
  - `lib/services/overspend_service.dart`: `calculateEditCashImpact` memakai kontribusi lama/baru tanpa bypass `Tabungan`.
  - Test baru: `cash_balance_service_test.dart` (14), `expense_provider_cash_test.dart` (3), `overspend_flow_coordinator_test.dart` (4), dan 1 test sheet eksplisit.
  - **Verifikasi**: `flutter analyze` 0 error/0 warning (9 info pre-existing); `flutter test --reporter=compact` **249/249 lulus (0 failed)**.
  - **Chaos Note — Batch 1**:
    1. Skenario: carry-over periode lalu (`payDay=1`, `FixedClock(2026-12-01)`), November income 8.000.000/expense 6.500.000, Desember kosong, expense 50.000.
       Titik gagal: `lib/providers/expense_provider.dart` (`checkShortfall` lama).
       Perilaku lama: validasi arus Desember 0 → shortfall 50.000 walau kas 1.500.000.
       Perbaikan: kas riil all-time; hero/validator sama.
       Bukti: `evaluateNewTransaction carry-over lintas periode tidak memicu shortfall` (lulus).
    2. Skenario: penarikan `Tabungan` 500.000 lalu expense 600.000.
       Titik gagal: `CashBalanceService`/`ExpenseProvider` (asimetri `Tabungan`).
       Perilaku lama: `income Tabungan` dikecualikan → shortfall 400.000.
       Perbaikan: seluruh mutasi `Tabungan` dihitung simetris.
       Bukti: `penarikan Tabungan menambah kas riil` (lulus).
    3. Skenario: kas riil `-700.000`, expense 100.000.
       Titik gagal: `CashBalanceService.evaluateNewTransaction`.
       Perilaku lama: shortfall 800.000.
       Perbaikan: `effectiveAvailable = max(0, currentCash)` → shortfall 100.000.
       Bukti: `defisit lama tidak ditagih ulang` (lulus).
    4. Skenario: shortfall 500.000, plan 100.000, alokasi parsial 1; serta tanpa plan.
       Titik gagal: `OverspendBottomSheet`/`handleOverspendFlow`.
       Perilaku lama: alokasi parsial dianggap lunas; `plans.isEmpty` lolos diam-diam.
       Perbaikan: status evaluasi + aksi eksplisit + dialog defisit.
       Bukti: `alokasi parsial mengeksekusi callback dan tetap lanjut`, `tanpa plan bersaldo meminta konfirmasi defisit eksplisit` (lulus).

## Recently Completed (2026-11-28)

- **Redesain Rincian Kategori Laporan Bulanan (Varian C — Subtle Depth Bar, Monokrom 60-30-10)**:
  - **FigCraft**: Redesain `Rincian Kategori Card` (`id: 2162`) di `03 · Statistik — Bulanan` (`D:\Zarva\design\figcraft\projects\money-tracker.figcraft`) dengan 1 kartu kaca terpadu, ikon lingkaran putih monokrom (`#141824`), hierarki tipografi 3-tingkat (`15px Bold` nominal, `14px SemiBold` kategori, `11.5px` sub-label & persen), dan Subtle Depth Bar (`D:\Zarva\design\figcraft\exports\money-tracker-03-statistik-rincian.png`).
  - `lib/features/report/widgets/category_breakdown_list.dart`: Tambah `formatCompactRupiah()` dan widget reusable `CategoryDepthRow` (`LayoutBuilder` + `Stack` depth bar proporsional, lingkaran ikon `HugeIcon` monokrom `#141824`, `FittedBox` nominal kanan, tap drill-down `CategoryDetailBottomSheet`). Ubah `ExpenseCategoryBreakdown` menjadi 1 `GlassCard` terpadu dengan aksen Cobalt (#1), Deep Ink (lainnya), dan Merah hanya saat `Over`; migrasi `EmptyCategoryCard` ke `HugeIcon` dan tambah guard `budget.limitAmount > 0` / `NaN`.
  - `lib/features/report/widgets/income_category_breakdown.dart`: Selaraskan `IncomeCategoryBreakdown` ke 1 `GlassCard` terpadu menggunakan `CategoryDepthRow` dengan aksen emerald terkontrol dan `EmptyCategoryCard` `HugeIcon`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`ExpenseCategoryBreakdown` Varian C + state Over + drill-down di `320px`, nilai ekstrem `limitAmount = 0`/`grandTotal = 0`/`NaN` + empty state, dan `IncomeCategoryBreakdown` di `320px` + empty state).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **227/227 lulus (0 failed)**.
  - **Chaos Note — Redesain Rincian Kategori (Varian C)**:
    1. Skenario: `ExpenseCategoryBreakdown` menerima `budget.limitAmount = 0`, `grandTotal = 0`, nominal `double.nan`, dan nominal besar `999.999.999` pada layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (pembagian anggaran & perhitungan lebar `category_depth_fill`).
       Perilaku lama: `spentAmount / budget.limitAmount` saat `limitAmount == 0` menghasilkan `Infinity%`/`NaN%` dan berpotensi error pada `LinearProgressIndicator` / teks.
       Perbaikan: Guard `b.limitAmount.isFinite && b.limitAmount > 0` sebelum mencocokkan budget, sanitasi `NaN`/`Infinite`/`< 0` ke `0.0`, serta clamp lebar depth bar di `CategoryDepthRow`.
       Bukti: `ExpenseCategoryBreakdown tahan nilai ekstrem (limitAmount 0, grandTotal 0, NaN) dan empty state` (lulus).
    2. Skenario: Menampilkan 4 kategori lengkap (Aman, Waspada, `Over +Rp 15rb` `105%`, Tanpa Anggaran `4 transaksi`) dan mengetuk baris untuk drill-down di viewport sempit `320×844`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (`CategoryDepthRow`) & `income_category_breakdown.dart`.
       Perilaku aman: Seluruh teks (`Batas Rp 1jt`, `Over +Rp 15rb`, `105%`, `4 transaksi`) tampil tanpa overflow, 4 depth bar terender dengan lebar `> 0`, dan tap baris membuka `CategoryDetailBottomSheet`.
       Bukti: `ExpenseCategoryBreakdown Varian C: 1 GlassCard, depth bar proporsional, state Over & drill-down aman di 320px` & `IncomeCategoryBreakdown Varian C aman di 320px + empty state` (lulus).

- **Perbaikan Tab Bulanan Statistik (`MonthlySplineCard` Presisi FigCraft + Hapus Double Tab Bar)**:
  - `lib/providers/analysis_provider.dart`: Tambah `getPreviousPeriodOperationalExpenses()` (non-Tabungan) untuk perbandingan penghematan bulan lalu.
  - `lib/features/report/widgets/monthly_spline_card.dart`: Rombak dari Syncfusion default menjadi grafik **Fritsch–Carlson Monotonic Cubic Hermite Spline** via `CustomPaint` + `GestureDetector` (membentang penuh kiri–kanan dengan padding kartu `14px` & `padX = 8px`, 3 garis grid horizontal tipis & samar `alpha 0.35`, garis panduan vertikal dari titik aktif ke sumbu X, pill gelap `Mg X · Rp ...` mengambang di atas titik aktif via `AnimatedAlign`, badge `↓ X% Hemat` / `↑ X% Naik`, tanpa subtitle tambahan di bawah nominal, serta tap interaktif pada `Mg 1..Mg 4`).
  - `lib/features/report/widgets/monthly_donut_card.dart`: Tambah tombol switch 1-tap `onToggleMode` (`[Pengeluaran ⇄]` / `[Pemasukan ⇄]` dengan `strokeRoundedArrowDataTransferHorizontal`) di pojok kanan atas kartu; ganti em dash `—` ke `·`.
  - `lib/features/report/screens/monthly_report_screen.dart` & hapus `report_mode_segment.dart`: Hapus double tab bar `ReportModeSegment` di bagian atas tab Bulanan, teruskan `incomeTotal`, `previousExpenseTotal`, dan `onToggleMode`, serta migrasikan `_showYearPickerSheet` ke `AppGlassSheet`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`MonthlySplineCard` data ekstrem 320px + Hemat/Naik, interaktif tap `Mg 1..Mg 4`, dan switch 1-tap `MonthlyDonutCard` 320px).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **224/224 lulus (0 failed)**.
  - **Chaos Note — Perbaikan Tab Bulanan Statistik**:
    1. Skenario: `MonthlySplineCard` menerima data ekstrem hanya di tepi (`Mg 1` saja atau `Mg 4` saja) dengan nominal ratusan juta di layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (posisi callout pill & kurva spline).
       Perilaku lama: Kurva `SplineAreaSeries` default overshoot & terpotong tepi; pill berada di kanan nominal sehingga mendesak angka utama.
       Perbaikan: Monotonic Cubic Hermite `CustomPaint` tanpa overshoot + `AnimatedAlign` untuk pill gelap di atas titik aktif sehingga tidak pernah terpotong di `Mg 1`/`Mg 4`.
       Bukti: `MonthlySplineCard tahan data ekstrem di 320px (hanya Mg 1 atau Mg 4, nominal besar, Hemat/Naik) tanpa overflow` (lulus).
    2. Skenario: Pengguna mengetuk minggu lain (`Mg 1`) saat puncak awal di `Mg 3`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (`_selectIndex` & `_selectNearest`).
       Perilaku baru: Callout pill, garis vertikal, titik cobalt, dan highlight label X berpindah mulus ke `Mg 1`.
       Bukti: `MonthlySplineCard interaktif: tap label Mg 1..Mg 4 memindahkan callout pill ke minggu terpilih` (lulus).
    3. Skenario: Switch 1-tap `Pengeluaran ↔ Pemasukan` di `MonthlyDonutCard` pada layar `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_donut_card.dart` (header `Row` + `onToggleMode`).
       Perilaku lama: Memakai double tab bar `ReportModeSegment` terpisah di atas layar.
       Perbaikan: Switch 1-tap langsung di pojok kanan kartu kategori tanpa memakan ruang vertikal dan nol overflow di `320px`.
       Bukti: `MonthlyDonutCard tombol switch 1-tap memicu perpindahan Pengeluaran <-> Pemasukan di 320px tanpa overflow` (lulus).

## Recently Completed (2026-11-27)

- **Perbaikan Warna Bar Progres `PacingProgressBar` (Bottom Sheet Jatah Hari Ini & Kartu Jatah)**:
  - `lib/shared/widgets/data_viz_widgets.dart`: Ganti `FractionallySizedBox` (yang menyusut menjadi `width: 0.0` di dalam *loose constraints* `Stack` karena `Container` tidak memiliki ukuran/child eksplisit) menjadi `Container` dengan `width` eksplisit proporsional `math.min(width, math.max(height, width * safeProgress))`, serta tambah parameter opsional `trackColor`.
  - `lib/features/home/widgets/today_budget_card.dart`: Gunakan `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)` pada `PacingProgressBar` di `_BreakdownBottomSheet` agar track kontras di atas latar *frosted glass*.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 2 regression/chaos tests untuk lebar fill bar presisi (`0.5`, `0.01`, `0.0`, `NaN`) dan tampilan bar berwarna di `_BreakdownBottomSheet` saat `spentToday > 0`.
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **221/221 lulus (0 failed)**.
  - **Chaos Note — Perbaikan `PacingProgressBar`**:
    1. Skenario: `PacingProgressBar` dirender pada `progress: 0.5` & `progress: 0.01` di dalam `Stack` (`LayoutBuilder`).
       Titik gagal: `lib/shared/widgets/data_viz_widgets.dart:318-327` (`FractionallySizedBox` + `Container` kosong).
       Perilaku lama: `Container` menyusut ke `width = 0.0` di bawah *loose constraints* `Stack`, sehingga warna bar progres tidak terlihat sama sekali.
       Perbaikan: Hitung lebar eksplisit `math.min(width, math.max(height, width * safeProgress))` ketika `safeProgress > 0 && width > 0`, dan tetap skip render untuk `0.0`/`NaN`.
       Bukti: `PacingProgressBar merender lebar fill berwarna secara presisi (bukan 0px) dan aman di nilai ekstrem` (lulus).
    2. Skenario: Membuka Bottom Sheet Rincian Jatah Hari Ini saat ada pengeluaran hari ini (`spentToday > 0`).
       Titik gagal: `lib/features/home/widgets/today_budget_card.dart:338` (`_BreakdownBottomSheet`).
       Perilaku lama: Track pucat dan fill bar tidak tampak (`width = 0`).
       Perbaikan: `PacingProgressBar` fill bar tampil proporsional + `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)`.
       Bukti: `Bottom sheet Rincian Jatah Hari Ini merender bar progres berwarna dengan lebar > 0 saat spentToday > 0` (lulus).

- **Redesain Catat & Edit Transaksi (Selaras FigCraft `02 · Tambah Transaksi` + HugeIcons Tahap 2)**:
  - **FigCraft**: Perbarui `02 · Tambah Transaksi` (`id: 1143`) — hapus segmented tab bar, tambah tombol switch 1-tap ringkas (`Pengeluaran ⇄`) di pojok kanan atas kartu `Nominal`, serta kartu toggle terpadu (`Bayar dari Tabungan` + `Langganan Rutin`) dengan micro-badge `28×28` dan *inset divider* (`D:\Zarva\design\figcraft\exports\money-tracker-02-add.png`).
  - `lib/features/transaction/widgets/amount_hero_input.dart`: Tambah tombol switch 1-tap opsional `onToggleType` (kapsul `Pengeluaran`/`Pemasukan` + `strokeRoundedArrowDataTransferHorizontal`), padatkan padding & pill cepat, ganti ikon clear ke `strokeRoundedCancel01`, serta tambah `Flexible` pada label `Nominal` & `FittedBox` pada pill cepat agar tahan `320px`.
  - `lib/features/transaction/widgets/category_picker.dart`: Ubah dari grid 2 baris menjadi 1 baris *horizontal scroll* (`h=62`) dengan `HugeIcon(style.hugeIcon)` sehingga menghemat ruang vertikal ±`113px`.
  - `lib/features/transaction/widgets/modern_input_field.dart`: Tambah dukungan `hugeIcon` & mode `compact` untuk input catatan ramping (`42px`).
  - `lib/features/transaction/widgets/transaction_options_card.dart` [NEW]: Satukan `Bayar dari Tabungan` (lengkap dengan dropdown `Pilih Tabungan` saat aktif) dan `Langganan Rutin` ke 1 kartu kaca dengan micro-badge `28×28`, *inset hairline divider*, dan `_SlimToggleSwitch` (`38×22`).
  - `lib/features/transaction/widgets/numeric_keyboard.dart`: Tambah `transparentContainer` + `padding` opsional serta migrasi ikon ke `HugeIcons` (`strokeRoundedDeletePutBack`, `strokeRoundedArrowLeft01/Right01`, `strokeRoundedKeyboard`).
  - `lib/features/transaction/screens/add_expense_screen.dart` & `edit_expense_screen.dart`: Hapus `TransactionModeSegment` (`transaction_mode_segment.dart` dihapus), terapkan layout padat + `HugeIcons` (`strokeRoundedArrowLeft02`, `strokeRoundedPencilEdit01`, `strokeRoundedTick02`), tambah `_toggleTransactionType()`, dan perbaiki `addPostFrameCallback` di `AddExpenseScreen` agar memanggil `setState()` saat memuat `_plans`.
  - `test/widgets/transaction_screen_test.dart` [NEW]: Tambah 3 chaos & widget tests (switch 1-tap + reset `Bayar dari Tabungan`, layar sempit `320×640` dengan nominal/goal panjang, serta simulasi kegagalan `FakeHiveService`).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **219/219 lulus (0 failed)**.
  - **Chaos Note — Redesain Catat Transaksi**:
    1. Skenario: `Bayar dari Tabungan` aktif lalu mode dibalik via tombol 1-tap `Pengeluaran ⇄` → `Pemasukan` → `Pengeluaran`.
       Titik gagal: `add_expense_screen.dart:107-118` (`_plans` di-assign tanpa `setState()` di `addPostFrameCallback`) & `_toggleTransactionType()`.
       Perilaku lama: `_plans` telat tampil di frame awal sebelum ada interaksi; risiko state `_payFromSavings` terbawa ke mode pemasukan.
       Perbaikan: `setState()` eksplisit di `addPostFrameCallback` dan reset `_payFromSavings = false`, `_selectedGoal = null` saat flip mode.
       Bukti: `Switch 1-tap membalik Pengeluaran <-> Pemasukan, sinkron kategori, dan mereset Bayar dari Tabungan` (merah sebelum perbaikan `setState`, hijau sesudah).
    2. Skenario: Layar sempit `320×640` dengan nominal `Rp 999.999.999.999` dan nama goal panjang `'Tabungan Dana Darurat Keluarga Jangka Panjang 2026'`.
       Titik gagal: `amount_hero_input.dart` baris header (`Nominal` + pill `Pengeluaran ⇄`).
       Perilaku lama: `RenderFlex overflowed by 13 pixels on the right` pada font metrik lebar/skala teks besar.
       Perbaikan: Bungkus label `Nominal` dengan `Flexible(..., overflow: TextOverflow.ellipsis)` + `SizedBox(width: 8)`, `FittedBox` pada judul `AppBar` dan pill nominal cepat.
       Bukti: `Layar sempit 320x640 dengan nominal besar & nama goal panjang tidak overflow` (merah 13px sebelum, hijau sesudah).
    3. Skenario: Kegagalan penulisan Hive (`FakeHiveService.failAfterWrites = 0`) saat menekan `'Simpan Pengeluaran'`.
       Titik gagal: `add_expense_screen.dart` `_saveExpense()`.
       Perilaku aman: Exception tertangkap, tidak crash, muncul SnackBar `'Gagal menyimpan transaksi. Silakan coba lagi.'`.
       Bukti: `Kegagalan penulisan Hive saat simpan transaksi menampilkan pesan aman tanpa crash` (hijau).

## Recently Completed (2026-11-26)

- **Implementasi Sistem Floating Frosted Glass Bottom Sheet (Selaras FigCraft `03 · Key Flows & Sheets`)**:
  - `lib/shared/widgets/app_glass_sheet.dart` [NEW]: Reusable `AppGlassSheet` (`margin 12px` kiri/kanan/bawah, `radius 32`, `BackdropFilter` blur `24`, gradient putih translucent + *white rim* `1.5px`, scrim dingin ringan `0x24141824`), helper `hairlineDivider` & `headerRow`.
  - `lib/themes/app_theme.dart` & `numeric_keyboard.dart`: Tambah `bottomSheetTheme` transparan & `transparentBackground` pada `NumericKeyboard` agar keypad terbuka menyatu di atas kaca.
  - Migrasi seluruh 11 bottom sheet aplikasi (`07 Catat Baru`, `10 Saldo Kas Kurang`, `11 Detail Transaksi`, `12 Rincian Jatah Harian` + tombol `Atur`, `13 Filter & Urutkan`, `14 Detail Kategori Laporan`, `15 Setor/Tarik Tabungan`, `16 Atur Anggaran`, `17 Tanggal Gajian`, `18 Ekspor/Impor`, serta `MonthPicker` & `WidgetSettings`) memakai *open rows* transparan tanpa kotak putih ganda maupun banner filler.
- **Presisi Navbar Lingkaran Simple & Kartu Jatah `Frame 138` FigCraft**:
  - `lib/features/shell/widgets/main_bottom_nav.dart`: Sederhanakan `isSelected` kembali ke lingkaran murni (`BoxShape.circle`) lebih besar `50×50` (vs `40×40` non-aktif) dengan warna Soft Cobalt Tint (`electricCobalt` alpha `0.14`) + micro-scale ikon `1.08x` (`easeOutBack`) agar kontras dan tidak nyaru dengan background dock; padding dock `16px`/`8px` + tengah `64px` agar muat lega di `320px`.
  - `lib/features/home/screens/home_screen.dart` & `transaction_list_view.dart`: Hilangkan penumpukan margin bawah-atas di sekitar `TodayBudgetCard` sehingga jarak Quick Actions → Kartu Jatah → Header Hari tepat `16px` persis FigCraft.
  - `lib/features/home/widgets/today_budget_card.dart`: Sesuaikan padding & spacing dalam persis `Frame 138` (`fromLTRB(18, 14, 18, 11)`, gap `6px`, 1 baris `Jatah Hari Ini · Sisa X hr` + pill persentase/`Habis`/`Over` tanpa chevron, nominal `Rp X  /  Rp Y`, `PacingProgressBar(height: 8)`).
- **Penyelarasan Beranda, Kartu Jatah FigCraft, Motion Navbar & Adopsi `hugeicons` (Tahap 1)**:
  - `pubspec.yaml`: Tambah `hugeicons: ^1.1.7` (terpasang `1.2.0`), `font_awesome_flutter` dipertahankan sementara untuk halaman lain.
  - `lib/utils/constants.dart`: Tambah `hugeIcon` (`List<List<dynamic>>`) ke `CategoryStyle` untuk seluruh kategori tanpa memecah `FaIconData` atau `PlanItem.iconCodePoint` di Hive.
  - `lib/features/home/widgets/home_hero_card.dart`: Ubah label quick action pertama `'Pengeluaran'` → **`'Catat'`** (`Key('home_add_expense_action')`) dan migrasikan ikon hero/filter/visibility/quick actions ke `HugeIcon`.
  - `lib/features/home/widgets/today_budget_card.dart`: Sederhanakan kartu Jatah Hari Ini selaras FigCraft `01 Beranda` (`Jatah Hari Ini` + `Sisa X hari periode` di kiri, pill `Aman`/`Waspada`/`Habis`/`Over` di kanan tanpa chevron `›`, jarak vertikal lapang `14px`, 1 baris nominal `Rp X / Rp Y` dalam `FittedBox`, jarak `10px`, `PacingProgressBar`), tetap mendukung `hideAmount` & `Batas periode tercapai`, serta ikon `HugeIcon` di sheet rincian.
  - `lib/features/home/widgets/transaction_list_view.dart` & `expense_options_sheet.dart`: Migrasikan ikon transaksi, empty state, dan tombol Edit/Hapus ke `HugeIcon`.
  - `lib/features/shell/widgets/voice_fab.dart`: Hapus *Micro Mic Affordance Badge* di kanan bawah FAB tengah, ganti ikon `+`/`stop` ke `HugeIcon` dengan `AnimatedSwitcher` (gesture long-press voice STT & geser atas batal tetap aktif).
  - `lib/features/shell/widgets/main_bottom_nav.dart`: Upgrade state `isSelected` dengan pill gradient glass-cobalt, `AnimatedSlide` + `AnimatedScale` (`Curves.easeOutBack`), animated cobalt indicator bar menyala, `HapticFeedback.selectionClick()`, serta ikon `HugeIcon` — tetap muat tanpa overflow di viewport `320px`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Chaos & widget test untuk label `Catat`, state normal/exhausted/over+hideAmount di `TodayBudgetCard`, ketiadaan mic badge di `VoiceFab`, dan transisi tab `MainBottomNav` di `320px`.

## Recently Completed (2026-09-04)

- **Fix overspend false-positive (P0)**: 3 file diubah:
  - `lib/utils/period_helper.dart` — `getPeriodEnd` sekarang return `23:59:59` (bukan `00:00:00`), `isInPeriod` pakai date-only comparison → transaksi hari ini tidak lagi kepotong tengah malam.
  - `lib/providers/expense_provider.dart` — `checkShortfall` exclude `category == 'Tabungan'` dari kedua sisi (`periodIncome` & `periodExpenses`) → alokasi tabungan tidak lagi ngurangin saldo belanja periode.
  - `lib/providers/analysis_provider.dart` — `getPeriodIncome` & `getPeriodExpenses` konsisten exclude `Tabungan` → hero card Pemasukan/Pengeluaran periode akurat.
  - `dart analyze` clean (0 error baru).

- **OCR Phase 1 — Receipt Parser Fix**: `lib/utils/receipt_parser.dart` (167→196 baris):
  - **1.1** Tambah 8 keyword anchor: `GRAND`, `TOTAL HARGA`, `TOTAL BELANJA`, `JUMLAH`, `BAYAR`, `KEMBALI`, `NET TOTAL`, `CHARGE` → `docs/plan-ocr-improvement.md`
  - **1.2** Expand window 3→5 baris setelah keyword ditemukan
  - **1.3** Context-aware `_normalizeLine()`: O→0, I→1, B→8 HANYA jika diapit digit → `INDOMARET` tidak jadi `0N0MARET`
  - **1.4** `_extractPrices()` exclude barcode >13 digit, timestamp (`:`), quantity <3 digit tanpa `Rp`
  - **1.5** `_parsePrice()` deteksi format berdasarkan separator TERAKHIR (`15.000,00` vs `15,000.00`) → akurat Indonesian & international
  - `dart analyze` clean (0 error, 1 info pre-existing)

- **OCR Phase 2 — Preprocessing Improvement**: `lib/services/ocr_service.dart` (144→187 baris):
  - **2.1** `_ensureMinWidth()`: gambar < 1000px di-resize 2x → karakter minimal 16x16px untuk MLKit
  - **2.2** `_addWhiteBorder()`: white border 10px di tepi gambar → mencegah MLKit salah crop edge detection
  - **2.3** `img.gaussianBlur(gray, radius: 1)` sebelum binarization → noise reduction untuk struk thermal kabur
  - **2.4** Pass 4 `_preprocessCombined()`: grayscale + blur + bw + contrast + sharpen sekaligus → kasus yang tidak tertangani pass 1-3
  - **2.5** `_hasReadableText()`: ganti `text.length > 10` dengan validasi minimal ada 1 angka terbaca
  - **2.6** Ganti semua `print()` → `debugPrint()` + import `package:flutter/foundation.dart`
  - `dart analyze` No issues found

- **OCR Phase 3 — UI/UX Scan Screen**: `lib/screens/scan_receipt_screen.dart` (378→421 baris):
  - **3.1** Inline amount editing: icon edit/checkmark di samping nominal terdeteksi → TextField numerik yang bisa diedit langsung
  - **3.3** Confidence badge: hijau (tinggi, total terdeteksi), kuning (sedang, teks terbaca tanpa total), merah (rendah, gagal) → badge pill di header amount
  - **3.2** Skipped: `AddExpenseScreen` belum punya `preFilledNote` parameter
  - `dart analyze` 0 error

## Recently Completed (2026-08-20)

- **Notification fix (timezone)**: Rewrite `NotificationService` — 3-tier timezone fallback (IANA → system name → offset-based). Cancel reminder tanpa affect budget alerts (`cancelReminder()` ID base 100 vs `showBudgetAlert()` ID base 200). `rescheduleAll()` sekarang hanya cancel reminders, bukan `cancelAll()`. Detail logging `[NOTIF]` untuk debugging. **✅ Verified on device** — notif muncul di tray sesuai jadwal.
- **OCR improvement plan**: Disimpan di `docs/plan-ocr-improvement.md`. 3 phase: parser fix, preprocessing improvement, UI/UX inline editing.
- **AGENTS.md cleanup**: Pindahkan semua progress data ke `progress/progress.md`. AGENTS.md sekarang hanya berisi rules/instruksi.

---

## Done (Riwayat Lengkap)

### Period Feature
- Added `periodStartDay` to `SettingsProvider` (Hive). Created `PeriodHelper` utility (`getPeriodStart`, `getPeriodEnd`, `isInPeriod`, `formatPeriodRange`). Added period-based getters to `ExpenseProvider`. Modified `checkShortfall` to accept `payDay` parameter. Hero card shows "Saldo Periode" with date range subtitle when `periodStartDay > 1`. Settings screen has "Tanggal Mulai Periode" picker with scroll wheel (1-31) and reset-to-default button. All overspend callers pass `settingsProvider.periodStartDay`.

### Notification Fixes
- Rewrote `NotificationService` — creates channel explicitly with `Importance.max`, uses `areNotificationsEnabled()` for permission check, `scheduleDaily` returns `bool`, icon fixed to `@mipmap/launcher_icon`. `SettingsProvider.updateReminder` separates Hive save from notification scheduling (no rollback). `ReminderSettingsScreen` toggle converted to `StatelessWidget`, reads `rem.isActive` directly from provider.

### Monthly Report Detail Screen
- Converted to `StatefulWidget` with `_showIncome` toggle, dual hero (income + expense + sisa), dual weekly bar chart, top income list, toggle for category distribution (expense/income).

### Home Widget QuickActionWidget
- Emoji icons + category color passed via `fav_cat_N_icon` and `fav_cat_N_color` from `WidgetProvider._syncToWidget()`. Layouts (`widget_layout.xml`, `widget_layout_row.xml`) updated with emoji `TextView`. `QuickActionWidget.kt` sets `setTextViewText` for icon + `setTextColor` for each slot.

### QuickRecentWidget Provider + Layout
- Created `RecentWidgetProvider` (saves balance, period expenses, 15 transactions as JSON). Created `widget_recent_layout.xml` (header with balance/expenses side-by-side, 5 weighted transaction rows, pagination footer with prev/next/voice/add buttons). `ExpenseProvider.loadExpenses()` calls `_syncRecentWidget()` after every operation.

### QuickRecentWidget Complete
- Created `widget_recent_info.xml`, `QuickRecentWidget.kt` (parses JSON, renders 5 rows per page, prev/next pagination via deep links). Registered receiver in `AndroidManifest.xml`. `main.dart` handles `widget?action=page` deep links (save page → update widget) and `voice=true` (auto-trigger STT via `onWidgetVoiceTrigger` callback for warm start, `pendingWidgetUri` for cold start). `main_screen.dart` sets `onWidgetVoiceTrigger = _startRecording`.

### Monthly Report Screen Overflow Fix
- Compacted income/expense toggle from two-icon → single "In/Out" button (~69px). Header layout uses `Row(Expanded + Toggle + MonthPicker)` — subtitle wraps if needed.

### STT Parser Refactor (Data-Driven)
- Replaced petitparser-based clause splitter with monetary-anchor regex splitting (Rightmost Rule + Monetary Weighting). Created `DictionaryService` (singleton, load dictionary.json). Updated `AmountParserService` with `extractRightmost()` that returns amount + remaining text. Rewrote `TextParserService` — split klausa via monetary anchors, stopwords elimination. Rewrote `TransactionParserService` — flow: split → rightmost amount → intent removal → stopwords → infer category → merge same-category. Updated `dictionary.json` dengan separators, monetary_suffixes, unit_words, category_keywords (dari keyword files).

### Lainnya
- Fixed `withOpacity` deprecation → `withValues(alpha:)`.
- Redesigned voice recording overlay.
- Added 'Tabungan' category to Constants + `isSavingsCategory()` helper.
- Added all income chart helpers, income category breakdown, yearly dual bar chart, wealth card, goals summary with net saving.
- STT rp normalization, multi-transaction merge, income pattern detection, slide-up-to-cancel.

### Local Budgeting Alerts
- Added `threshold` field (50-100%) ke `BudgetItem` model + regenerate `.g.dart`. `NotificationService` mendapat channel `budget_alerts_channel` + `showBudgetAlert()` dengan sound+vibration (ID 200+index). `BudgetProvider` memiliki `checkAndNotify()` yang dipicu lewat listener ke `ExpenseProvider`, 3 level notifikasi (threshold kustom, 100%, 120%) dengan anti-spam via Hive (`budget_alert_<kategori>`). `AddBudgetBottomSheet` punya slider threshold 50-100%. `BudgetTab` menampilkan indikator threshold + warna progress bar berdasarkan threshold (orange di threshold, merah di 100%). `SettingsProvider` punya toggle `budgetAlertsEnabled`. `SettingsScreen` punya toggle "Peringatan Anggaran". `main.dart` menghubungkan `BudgetProvider` ↔ `ExpenseProvider` via `linkToExpenseProvider()` dan `addPostFrameCallback`.

---

### Sprint 1 — Selesai
- **Dependency Injection**: `HiveService` dikonversi dari static ke instance-based. Semua provider (`ExpenseProvider`, `PlanProvider`, `BudgetProvider`, `SettingsProvider`, `WidgetProvider`) menerima `HiveService` via constructor DI. `SettingsProvider` dan `WidgetProvider` tidak lagi akses `Hive.box()` langsung. `OnboardingScreen` menggunakan `SettingsProvider` daripada panggil `HiveService` langsung.
- **OverspendService** (`lib/services/overspend_service.dart`): Ekstraksi `calculateProportionalAllocation()` (alokasi proporsional) dan `executeAllocations()` (eksekusi withdrawal) — menghilangkan 3x duplikasi logika overspend di main_screen, add_expense_screen, edit_expense_screen. OverspendBottomSheet menggunakan `OverspendService.calculateProportionalAllocation()`.
- **NumericInputController** (`lib/utils/numeric_input_controller.dart`): Ekstraksi logika keyboard numerik — menghilangkan 4x duplikasi di add_expense_screen, edit_expense_screen, add_plan_screen, add_fund_bottom_sheet. Menangani key press, backspace, cursor adjustment, formatting.
- **Emoji mapping**: Fungsi `_emojiFor` + `_colorHex` dipindahkan ke `Constants.getCategoryEmoji()` + `Constants.colorHex()`. Digunakan oleh `WidgetProvider` dan `RecentWidgetProvider`.

### Sprint 2 — Selesai
- **VoiceTransactionService** (`lib/services/voice_transaction_service.dart`): Ekstraksi logika `calculateNetExpense()` dan `buildExpenses()` dari `main_screen.dart` — menghilangkan 2 duplikasi logika manual STT expense building.
- **TransactionTypeToggle** (`lib/widgets/transaction_type_toggle.dart`): Ekstraksi toggle expense/income reusable widget — menghilangkan duplikasi `_buildTypeToggle()` + `_buildToggleItem()` di add_expense_screen dan edit_expense_screen.
- **CategoryPicker** (`lib/widgets/category_picker.dart`): Ekstraksi grid kategori reusable widget — menghilangkan duplikasi `_buildCategoryItem()` + `AnimatedContainer` + `FaIcon` circle logic di add_expense_screen dan edit_expense_screen.

### Sprint 3 — Selesai
- **AnalysisProvider** (`lib/providers/analysis_provider.dart`): Provider baru untuk semua logika agregasi dan analitik (all-time totals, period balance, chart helpers, income helpers, top transactions, monthly/yearly aggregations). Menerima `ExpenseProvider` via constructor DI dan `addListener(notifyListeners)` untuk sinkronisasi otomatis.
- **ExpenseProvider** ramping: hanya CRUD + filter state + filtered view totals (`balance`, `totalIncome`, `totalExpenses`). Tersisa ~250 baris dari 552.
- **`main.dart`**: `AnalysisProvider` didaftarkan via `ChangeNotifierProvider(create: (ctx) => AnalysisProvider(expenseProvider: ctx.read<ExpenseProvider>()))`.
- **`home_screen.dart`** dan **`montly_report_screen.dart`** diperbarui menggunakan `AnalysisProvider` untuk semua data analitik.

---

## Key Decisions

- **Period formula**: `getPeriodStart(payDay)` returns the most recent payDay occurrence (or clamped to month end). Period runs `[start, start + 1 month - 1 day]`. Edge cases (Feb 28/29, months with < 31 days) handled via `_clampDay`.
- **Wealth formula**: `Total Kekayaan = allTimeBalance + sum(goals.currentAmount)`. All-time balance already reduced by Tabungan expense transactions → no double-count.
- **Notification toggle no rollback**: Hive save always commits; `scheduleDaily` failure shows snackbar but never reverts toggle.
- **Widget icons**: Emoji + category color instead of custom drawables — simpler, recognizable, works on Android 7+.
- **Recent widget pagination**: 3 pages × 5 transactions. Page index stored in SharedPreferences; tap prev/next triggers deep link → Flutter saves new page + `updateWidget`.
- **Overspend split**: Auto-proportional based on goal balances; user edits individual amounts in bottom sheet. Set to 0 → goal excluded; remaining shortfall redistributed.
- **Income in reports**: Income data gets full parity with expense — own donut chart, own breakdown, dual bars in yearly chart, income stats card.
- **Voice loading overlay**: Replaces recording overlay during STT parse + save phase to bridge the millisecond delay gap.
- Cancel direction is slide-UP, with cancel zone visually below the recording card.
- **STT Rightmost Rule**: Amount paling kanan dalam klausa adalah harga (monetary anchor). Angka yang diikuti unit word (botol/pcs) ditolak sebagai monetary. Monetary suffix (ribu/rb/k/juta/jt) mengonfirmasi nominal uang.
- **Merge strategy**: Klausa same-category + same-type di-merge jadi 1 transaksi (title comma-joined, amount summed). Beda category → transaksi terpisah.
- **Threshold alert levels**: 3 level — threshold kustom (warning), 100% (habis), 120% (kelebihan). Anti-spam via Hive `budget_alert_<kategori>` menyimpan persentase terakhir yang di-notify. Reset ke 0 saat pengeluaran turun di bawah threshold.

## Next Steps

1. ~~Test notifikasi end-to-end setelah fix timezone~~ ✅ Verified on device
2. OCR improvement Phase 2: preprocessing (upscaling, noise reduction, white border, combined pass)
3. OCR improvement Phase 3: UI/UX inline editing (amount edit, confidence badge, gunakan teks ini)
4. E2E testing untuk period-based balance dan overspend

## Critical Context

- `parser_constants.dart` uses `static final` initializer (not `const`); full restart required after keyword changes.
- STT (`speech_to_text` v7) typically omits commas/punctuation; rp normalization must run before regex split.
- Overspend check uses current period balance (income - expenses within period); `checkShortfall(amount, payDay: ...)` computes this.
- Edit screen overspend only triggers on delta (newAmount - oldAmount > 0).
- Home widget RemoteViews cannot use scroll, EditText, or microphone. Recent widget uses pagination via deep links + `HomeWidget.updateWidget`.
- `saveWidgetData` stores values in Android SharedPreferences; `QuickRecentWidget.kt` reads them via `widgetData.getString(key)`.

## Relevant Files

- `assets/json/dictionary.json`: Kamus utama — intents, stopwords, separators, monetary_suffixes, unit_words, category_keywords.
- `lib/services/dictionary_service.dart`: Singleton loader dictionary.json, hash lookup O(1) untuk stopword/suffix/category.
- `lib/services/amount_parser_service.dart`: `extractAmount()` (leftmost — backward compat) + `extractRightmost()` (Rightmost Rule + Monetary Weighting).
- `lib/services/text_parser_service.dart`: `splitIntoClauses()` via monetary anchors, `removeStopwords()`.
- `lib/services/transaction_parser_service.dart`: Orchestrator — split → rightmost amount → intent removal → stopwords → infer category → merge same-category.
- `lib/services/voice_transaction_service.dart`: `calculateNetExpense()`, `buildExpenses()` dari hasil ParsedTransaction.
- `lib/providers/recent_widget_provider.dart`: Syncs balance, period expenses, 15 transactions (JSON) to widget SharedPreferences.
- `lib/providers/expense_provider.dart`: `_syncRecentWidget()` called from `loadExpenses()` after every add/edit/delete.
- `lib/providers/widget_provider.dart`: Emoji + color sync for QuickActionWidget.
- `lib/providers/settings_provider.dart`: `periodStartDay`, reminder update (no rollback).
- `lib/utils/period_helper.dart`: Period start/end computation, `isInPeriod`, `formatPeriodRange`.
- `lib/services/notification_service.dart`: Channel creation, permission check, `scheduleDaily` returns bool.
- `lib/screens/reminder_settings_screen.dart`: `_ReminderTileItem` converted to `StatelessWidget`.
- `res/layout/widget_recent_layout.xml`: Header (balance+expenses), 5 transaction rows, pagination footer.
- `res/xml/widget_recent_info.xml`: AppWidgetProvider metadata for QuickRecentWidget.
- `android/.../QuickRecentWidget.kt`: Renders 5 transaction rows per page, pagination + action buttons.
- `res/layout/widget_layout.xml` / `widget_layout_row.xml`: Emoji `TextView` replacing `ImageView` for category slots.
- `android/.../QuickActionWidget.kt`: Sets emoji + text color from `fav_cat_N_icon` / `fav_cat_N_color`.
- `lib/main.dart`: `pendingWidgetUri`, `onWidgetVoiceTrigger`, `_handleWidgetClick` for all deep links.
- `lib/screens/home_screen.dart`: Hero card with period-aware "Saldo Periode".
- `lib/screens/montly_report_screen.dart`: Monthly/yearly tabs, income/expense toggle, dual charts, wealth card.
- `lib/screens/monthly_report_detail_screen.dart`: Dual hero, dual weekly, top income, toggle kategori.
- `lib/widgets/overspend_bottom_sheet.dart`: Goal selection + auto-split + editable amounts.
- `lib/screens/main_screen.dart`: FAB voice recording, processing overlay, slide-up cancel, overspend check, widget voice trigger.
- `lib/providers/plan_provider.dart`: `withdrawFromPlan()`.
- `lib/providers/budget_provider.dart`: Budget allocations state management.
- `lib/utils/constants.dart`: Category styles, `isSavingsCategory()`.
- `lib/utils/parser_constants.dart` + `lib/utils/keywords/` (9 files): STT voice parsing data.
- `lib/utils/category_colors.dart`: Category color mapping.
- `lib/utils/formartters.dart`: Number/date formatting helpers.
- `lib/utils/receipt_parser.dart`: Receipt OCR text parsing logic.
- `lib/services/hive_service.dart`: Centralized Hive CRUD operations.
- `lib/services/export_service.dart`: CSV export logic.
- `lib/services/import_service.dart`: CSV import logic.
- `lib/services/speech_service.dart`: STT recording & transcription.
- `lib/services/amount_parser_service.dart`: Amount extraction from STT text.
- `lib/services/ocr_service.dart`: MLKit document scanning & text recognition.
- `lib/services/text_parser_service.dart`: Generic text parsing.
- `lib/services/transaction_parser_service.dart`: Transaction creation from parsed text.

## Session Log

| Tanggal | Sesi | Yang Dikerjakan | Status |
|---------|------|-----------------|--------|
| 2026-08-20 | Notif Fix | Timezone handling, cancel separation, logging | ✅ Done |
| 2026-08-20 | OCR Plan | Riset + plan penyempurnaan OCR | ✅ Done |
| 2026-08-20 | AGENTS.md | SOLID rules, progress tracking, cleanup | ✅ Done |
| 2026-09-04 | Overspend Fix | Fix false-positive: period end midnight, exclude Tabungan dari checkShortfall & getPeriodIncome/Expenses | ✅ Done |
| 2026-09-04 | Settings Animasi | Tambah import flutter_animate, per-section fadeIn+slideY delay 80ms (0→400ms) sesuai gaya Report | ✅ Done |
| 2026-09-04 | Notif Verify | Notif verified on device — muncul di tray sesuai jadwal, timezone fallback bekerja | ✅ Done |
| 2026-09-04 | OCR Phase 1 | ReceiptParser: 8 keyword anchor, context-aware normalize, extractPrices filter, parsePrice last-sep format | ✅ Done |
| 2026-09-04 | OCR Phase 1.5 | ReceiptParser: Exclude quantity `2X 5.500`. Logika pencarian Relasi Matematik `CASH - KEMBALI` pada mode Fallback bottom-40% | ✅ Done |
| 2026-09-04 | OCR Phase 1.6 | ReceiptParser: Leveling Prioritas kata kunci & Relasi Matematika Smart Cash-Change langsung di baris pemindai Cash | ✅ Done |
| 2026-09-04 | OCR Phase 2 | OcrService: upscaling, white border, gaussian blur, combined pass 4, readable text threshold, print→debugPrint | ✅ Done |
| 2026-09-04 | Hapus Heatmap | Hapus Heatmap Waktu dari monthly_report_screen + helper heatmap di analysis_provider (~148 baris) | ✅ Done |
| 2026-09-04 | Search Keyboard Fix | Sembunyikan FAB+navbar saat keyboard terbuka (main_screen), hapus Scaffold ganda HomeScreen, padding list dinamis 100→20, auto-scroll ke search bar, hapus bounce easeOutBack di SimpleFab | ✅ Done |
| 2026-09-04 | Search Clear Button | Tambah TextEditingController di search bar; tombol silang clear teks + reset filter provider + tutup keyboard (unfocus) | ✅ Done |
| 2026-09-04 | Search Scroll Fix | Ganti hardcoded animateTo(200) dengan Scrollable.ensureVisible via GlobalKey + spacer dinamis setinggi keyboard + koreksi offset header sticky 124px; atasi maxScrollExtent=0 saat item sedikit | ✅ Done |
| 2026-09-04 | Search Glitch Fix | Hapus listener manual + jumpTo penyebab glitch; ganti dengan scrollPadding bawaan TextField (top 130, bottom 20) — 1 transisi mulus sinkron dengan keyboard | ✅ Done |
| 2026-09-04 | Search Auto-Center | Kembalikan auto-center via 1 animateTo presisi: getOffsetToReveal - header sticky 116px, tanpa jumpTo/animasi ganda; GlobalKey + import rendering | ✅ Done |
| 2026-09-04 | Category Detail Sheet | Opsi B: CategoryDetailBottomSheet (header + budget progress + statistik + full list transaksi); tap baris kategori income/expense buka sheet; hapus expand inline take(5) + _expandedCategories | ✅ Done |
| 2026-09-04 | Category Sheet Revamp | Desain ulang bottom sheet: hero card gradien + badge %, kartu anggaran + badge status, kartu statistik ikon, tile transaksi + badge tanggal, empty state, animasi staggered; betulkan tipe FaIconData | ✅ Done |
| 2026-09-04 | Monthly Tab Revamp | Restruktur tab Bulanan: header + MonthPicker, segmented Pengeluaran/Pemasukan, hero arus kas (pemasukan/pengeluaran/net + badge Surplus/Defisit), kartu donut + pill kategori terbesar, baris kategori jadi kartu individual + caption %, empty state card; hapus _buildTypeToggle | ✅ Done |
| 2026-09-04 | Month Picker Revamp | Desain ulang bottom sheet periode: header + badge tahun, 3 pintasan (Bulan Ini/Lalu/Semua), grid 4x3 dengan penanda titik bulan berjalan + selected glow; tombol pemicu polished | ✅ Done |
| 2026-09-04 | Yearly Tab Revamp | Year picker + tombol Tahun Ini, YoY card dengan badge tren bermakna, dual-bar rounded + legenda pill, cashflow SplineArea gradien, stat card border + badge subtitle, riwayat bulanan jadi kartu + pill Surplus/Defisit; hapus _legendDot tak terpakai | ✅ Done |
| 2026-09-04 | Legend Overflow Fix | Ganti Row legenda grafik tahunan & arus kas jadi Wrap (spacing 8, runSpacing 6), rampingkan padding _legendPill 10/5 → 8/4; atasi RenderFlex overflow 1.3px | ✅ Done |
| 2026-09-04 | Detail Screen Revamp | Judul + tahun dinamis, hero arus kas putih + badge Surplus/Defisit, weekly chart pill Wrap + bar rounded-8, top list tile badge tanggal, segmented kategori, kategori jadi kartu tap-to-sheet, animasi staggered | ✅ Done |
| 2026-09-04 | Detail Toggle Overflow | Pisah judul + toggle distribusi kategori jadi 2 baris + toggle full-width Expanded 50:50; atasi RenderFlex overflow 42px | ✅ Done |
| 2026-09-04 | Detail Donut Unify | Ganti donut polos dengan ExpenseChart + kartu distribusi + pill kategori terbesar (identik Tab Bulanan); hapus _buildCategoryDonut & _DetailChartData | ✅ Done |
| 2026-09-04 | ListTile Invisible Fix | Bungkus SwitchListTile & ListTile di add_expense, reminder_settings, settings, dan expense_tile dengan Material(color: Colors.transparent, clipBehavior: Clip.antiAlias) agar error ink splash invisible saat ditaruh di dalam Container putih teratasi | ✅ Done |
| 2026-09-05 | Revamp PlanScreen (Goals & Budget) | Hero card modern, segmented tab controller (Anggaran default), empty state responsif, budget & goal card design alignment, shortcut quick chips di AddFund/Withdraw sheet. | ✅ Done |
| 2026-09-05 | Fix Import/Export JSON | Mengganti string parsing manual dengan jsonDecode/jsonEncode dari dart:convert untuk parsing aman. | ✅ Done |
| 2026-09-05 | Batch Import & Loading UX | Implementasi addAllExpenses ke HiveService & ExpenseProvider untuk 1 kali eksekusi I/O. Loading dialog ditambahkan ke SettingsScreen saat proses import CSV/JSON. | ✅ Done |
| 2026-09-04 | Home Revamp | AppBar sapaan dinamis + badge transaksi, hero pill switcher + hapus infinite anim, sticky bar shadow, kartu transaksi border, sheet opsi (nominal +/−, kartu Sebelum➔Sesudah, tombol Edit/Hapus berdampingan); hapus _buildMonthBadges + withOpacity → analyze bersih | ✅ Done |
| 2026-09-04 | Jatah Revamp | Kartu putih + ikon glow + sub-status + hero angka 24px + progress 8px + footer ikon kalender + pill Rincian; sheet jadi geser (ringkasan Terpakai/Jatah/Sisa + tile kategori + progres mini + badge sisa/over + animasi staggered) | ✅ Done |
| 2026-09-04 | Jatah Overflow Fix | Header Row kartu: judul dibungkus Expanded + ellipsis + gap badge; atasi RenderFlex overflow 12px | ✅ Done |
| 2026-09-04 | Tambah/Edit Revamp | Widget baru TransactionModeSegment + AmountHeroInput (pill +10rb-100rb, reset); preFilledNote + wire OCR; tanggal dd MMM yyyy; savings piggy icon; tombol simpan berikon; hapus TransactionTypeToggle | ✅ Done |
| 2026-09-04 | Bottom Sheet Revamp | Pilih transaksi jadi 4 kartu full-width (subtitle + badge Otomatis + staggered); filter jadi kartu sort grid 2x2 berikon + range Rp auto-format + shortcut <50rb/50-200rb/>200rb + Terapkan berikon | ✅ Done |
| 2026-09-04 | Scan Flow + Revamp | Alur langsung modal→kamera→hasil (initialImagePath, tanpa klik ganda); hero total+merchant, Gunakan & Lanjut full-width, accordion OCR, panduan awal, guard context.mounted | ✅ Done |
| 2026-09-04 | Scan Nav Bugfix | _startScanFlow pakai State.context (bukan context modal yang unmount) agar push hasil selalu jalan; initState set _image+_isProcessing langsung tanpa kedip | ✅ Done |
| 2026-09-05 | CategoryStyle Typed | Refactor `Constants.getCategoryStyle` dari `Map<String,dynamic>` ke class `CategoryStyle(icon: FaIconData, color: Color)`; batch replace `['color'/'icon']` → `.color/.icon` di 16 file; revert replace salah di onboarding (`Map<String,String>`) & subscription (`style.color? ??`); `dart analyze` 0 error | ✅ Done |
| 2026-09-05 | Revamp Settings & Reminder | Tulis ulang `ReminderSettingsScreen` (banner pastel, empty state, tile list, sheet hero time picker, dialog hapus) + `SettingsScreen` Fase2 (hero wallet, preferensi, widget preview, kartu format JSON/CSV/PDF, preset periode Tgl 1/25/28 + ListWheelScrollView) | ✅ Done |
| 2026-09-05 | Fix Icon & Overflow | Icon dompet hero Money Tracker tidak center → tambah `alignment: Alignment.center`; bottom sheet periode/impor/ekspor/widget overflow (tanpa `isScrollControlled`, capped 56% layar) → tambah `isScrollControlled: true` + `ConstrainedBox(maxHeight 85%)` + `SingleChildScrollView`; wheel periode 180→150px; `dart analyze` 0 error | ✅ Done |
| 2026-09-05 | Handle Casting / Strong Typing | `Constants.getPlanIcon` & `planIcons` → `FaIconData`; `PlanItem.icon` typed; `PdfExportService` `List<PlanItem>` + hapus redundant `toDouble`/`toInt`; `monthly_report_screen` hapus `.cast<dynamic>()`; semua widget/screen `dynamic icon` → `IconData`/`FaIconData`; `ModernInputField` bersihkan import; `period_helper_test` diperbaiki (end 23:59:59); `flutter test` 112/112 passed | ✅ Done |
| 2026-09-06 | Fix CastError deletePlan | `PlanProvider.deletePlan`: `firstWhere(orElse: () => null as PlanItem)` (crash CastError saat id tidak ditemukan) → pola `indexWhere` + guard `index != -1`, konsisten dengan `addFundToPlan`/`withdrawFromPlan`; import `../providers/expense_provider.dart` → `expense_provider.dart`; `dart analyze` 0 error, `flutter test` 112/112 passed | ✅ Done |
| 2026-09-06 | Hardening print/deps | `transaction_parser_service.dart`: 2 `print()` → `debugPrint` + import foundation; `pubspec.yaml`: hapus `petitparser` (tak ada import di lib/test sejak refactor regex; `flutter pub get` sukses, jadi transitif); `uuid` diaudit — tetap dipakai 3 file; `dart analyze` 0 error, `flutter test` 112/112 passed | ✅ Done |
| 2026-09-06 | Ekstraksi home_screen | 1301→335 baris. Baru: `home_hero_card.dart` (HomeHeroCard + Consumer4 + _HeroModeItem/_HeroRowItem), `transaction_list_view.dart` (TransactionListView grup harian + TransactionCard), `expense_options_sheet.dart` (showExpenseOptionsSheet + _BalanceImpactCard; NavigatorState/ScaffoldMessenger dicapture di build agar aman setelah pop); Consumer3→Consumer; `dart analyze` 0 error, `flutter test` 112/112 passed | ✅ Done |
| 2026-09-06 | Ekstraksi main_screen | 894→331 baris. Baru: `voice_recording_overlay.dart` (VoiceRecordingOverlay + VoiceProcessingOverlay), `voice_fab.dart` (VoiceFab: gesture tahan-geser-batal internal + mirror progres via onCancelStateChanged), `add_transaction_sheet.dart` (4 kartu + dismissThen; scan menutup via State.context), `main_bottom_nav.dart` (MainBottomNav notch + _MainNavItem); info use_build_context_synchronously pindah 590→227 (pre-existing, pola sama); `dart analyze` 0 error, `flutter test` 112/112 passed | ✅ Done |
| 2026-09-06 | Ekstraksi settings_screen | 1689→435 baris. Baru: `settings_section.dart` (Header/Section/Tile/ToggleTile/Divider), `settings_hero_card.dart`, `export_import_sheet.dart` (JSON/CSV/PDF + FormatCard/InfoCard), `settings_dialogs.dart` (loading/success/error/clear-all), `widget_settings_sheet.dart` (Consumer internal + category picker), `period_start_picker_sheet.dart` (preset + wheel, provider dibaca sebelum sheet), `pdf_range_dialog.dart` (enum publik PdfReportRange); logika export/import/clear tetap di screen; `dart analyze` 0 error, `flutter test` 112/112 passed | ✅ Done |
| 2026-09-06 | Ekstraksi monthly_report | 2187→428 baris. Baru: `report_mode_segment.dart`, `cash_flow_hero.dart` (Hero + TopCategoryPill), `monthly_donut_card.dart`, `category_breakdown_list.dart` (Empty + Expense), `income_category_breakdown.dart`, `report_year_picker.dart`, `yoy_comparison_card.dart`, `yearly_charts.dart` (YearlyChartData + bar + cashflow + legend; forecast regresi ikut pindah), `report_stat_grid.dart`, `monthly_cashflow_list.dart` (navigasi detail internal), `wealth_summary_card.dart` (Wealth + Goals); komputasi agregasi tetap di tab; 2 lint to_list_in_spreads hilang; `dart analyze` 0 error, `flutter test` 112/112 passed | ✅ Done |
| 2026-09-06 | Ekstraksi scan_receipt | 865→145 baris. Baru: `scan_processing_view.dart`, `scan_initial_view.dart` (+ _GuideRow), `scan_result_view.dart` (komposisi, Stateless), `scan_total_hero.dart` (Stateful: controller + mode edit pindah ke sini, onAmountEdited ke screen), `scan_confidence_badge.dart`; alur OCR + navigasi tetap di screen; `dart analyze` 0 error, `flutter test` 112/112 passed | ✅ Done |
| 2026-09-06 | Migrasi feature-first (Opsi B) | 66 file UI via `git mv`/Move-Item → `lib/features/` (home/shell/transaction/plan/report/scan/settings, masing-masing screens+widgets) + `lib/shared/widgets` (animated_tap, simple_fab, filter_bar, filter_bottom_sheet, month_picker_button, month_filter_selector, category_chip, overspend_bottom_sheet); `lib/screens/` & `lib/widgets/` kosong. Import: `../models|providers|services|utils|themes|main.dart` → `package:` absolut (script), cross-feature (edit_expense, animated_tap, overspend, numeric/modern, filter) → `package:`; `main.dart` + `expense_provider.dart` diperbaiki manual. Insiden: script PS `Get/Set-Content` merusak encoding UTF-8 (byte 0x95) → 4 file invisible (`uri_does_not_exist` palsu); recovery cp1252→UTF-8 tanpa BOM, byte-perfect (offset 13749 = U+2022). `dart analyze` 0 error (34 pre-existing), `flutter test` 112/112 passed | ✅ Done |
## Fase 1: Tabungan & Integritas Saldo
Status: KOMPLET (kompilasi bersih, test hijau, Chaos Note lengkap)
Perubahan utama: plan_item.copyWith, expense.copyWith, expense_provider (3 lokasi), savings_service.dart (baru), fake_hive_service.dart + fixed_clock.dart, 3 file test baru
Chaos Note: rollback deposit (updatePlan gagal), rollback delete (deletePlan gagal), validasi withdraw (ArgumentError), rollback createPlanWithInitial

## Recently Completed (2026-11-06)

- **Implementasi SavingsService (P0)**: `lib/services/savings_service.dart` diimplementasikan penuh:
  - `deposit`, `withdraw`, `createPlanWithInitial`, `deleteWithRefund` dengan validasi nominal sebelum penulisan dan rollback transaksional.
  - `resetFailureInjection()` ditambahkan ke `HiveService` (no-op) agar rollback bisa diuji dengan `FakeHiveService`.
- **Fix PlanProvider**: constructor DI diperbaiki, import `SavingsService` dipindah ke atas, `addFundToPlan`/`withdrawFromPlan` memakai `copyWith` agar `targetDate`/`isArchived` tidak hilang, `deletePlan` memakai `SavingsService.deleteWithRefund` bila tersedia.
- **Wiring main.dart**: `PlanProvider` menerima `SavingsService(hiveService: hs)`.
- Verifikasi: `flutter test` 141 pass, `dart analyze` 0 error/0 warning (30 info pre-existing).

## Recently Completed (2026-11-28)

- **Redesain Rincian Kategori Laporan Bulanan (Varian C — Subtle Depth Bar, Monokrom 60-30-10)**:
  - **FigCraft**: Redesain `Rincian Kategori Card` (`id: 2162`) di `03 · Statistik — Bulanan` (`D:\Zarva\design\figcraft\projects\money-tracker.figcraft`) dengan 1 kartu kaca terpadu, ikon lingkaran putih monokrom (`#141824`), hierarki tipografi 3-tingkat (`15px Bold` nominal, `14px SemiBold` kategori, `11.5px` sub-label & persen), dan Subtle Depth Bar (`D:\Zarva\design\figcraft\exports\money-tracker-03-statistik-rincian.png`).
  - `lib/features/report/widgets/category_breakdown_list.dart`: Tambah `formatCompactRupiah()` dan widget reusable `CategoryDepthRow` (`LayoutBuilder` + `Stack` depth bar proporsional, lingkaran ikon `HugeIcon` monokrom `#141824`, `FittedBox` nominal kanan, tap drill-down `CategoryDetailBottomSheet`). Ubah `ExpenseCategoryBreakdown` menjadi 1 `GlassCard` terpadu dengan aksen Cobalt (#1), Deep Ink (lainnya), dan Merah hanya saat `Over`; migrasi `EmptyCategoryCard` ke `HugeIcon` dan tambah guard `budget.limitAmount > 0` / `NaN`.
  - `lib/features/report/widgets/income_category_breakdown.dart`: Selaraskan `IncomeCategoryBreakdown` ke 1 `GlassCard` terpadu menggunakan `CategoryDepthRow` dengan aksen emerald terkontrol dan `EmptyCategoryCard` `HugeIcon`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`ExpenseCategoryBreakdown` Varian C + state Over + drill-down di `320px`, nilai ekstrem `limitAmount = 0`/`grandTotal = 0`/`NaN` + empty state, dan `IncomeCategoryBreakdown` di `320px` + empty state).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **227/227 lulus (0 failed)**.
  - **Chaos Note — Redesain Rincian Kategori (Varian C)**:
    1. Skenario: `ExpenseCategoryBreakdown` menerima `budget.limitAmount = 0`, `grandTotal = 0`, nominal `double.nan`, dan nominal besar `999.999.999` pada layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (pembagian anggaran & perhitungan lebar `category_depth_fill`).
       Perilaku lama: `spentAmount / budget.limitAmount` saat `limitAmount == 0` menghasilkan `Infinity%`/`NaN%` dan berpotensi error pada `LinearProgressIndicator` / teks.
       Perbaikan: Guard `b.limitAmount.isFinite && b.limitAmount > 0` sebelum mencocokkan budget, sanitasi `NaN`/`Infinite`/`< 0` ke `0.0`, serta clamp lebar depth bar di `CategoryDepthRow`.
       Bukti: `ExpenseCategoryBreakdown tahan nilai ekstrem (limitAmount 0, grandTotal 0, NaN) dan empty state` (lulus).
    2. Skenario: Menampilkan 4 kategori lengkap (Aman, Waspada, `Over +Rp 15rb` `105%`, Tanpa Anggaran `4 transaksi`) dan mengetuk baris untuk drill-down di viewport sempit `320×844`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (`CategoryDepthRow`) & `income_category_breakdown.dart`.
       Perilaku aman: Seluruh teks (`Batas Rp 1jt`, `Over +Rp 15rb`, `105%`, `4 transaksi`) tampil tanpa overflow, 4 depth bar terender dengan lebar `> 0`, dan tap baris membuka `CategoryDetailBottomSheet`.
       Bukti: `ExpenseCategoryBreakdown Varian C: 1 GlassCard, depth bar proporsional, state Over & drill-down aman di 320px` & `IncomeCategoryBreakdown Varian C aman di 320px + empty state` (lulus).

- **Perbaikan Tab Bulanan Statistik (`MonthlySplineCard` Presisi FigCraft + Hapus Double Tab Bar)**:
  - `lib/providers/analysis_provider.dart`: Tambah `getPreviousPeriodOperationalExpenses()` (non-Tabungan) untuk perbandingan penghematan bulan lalu.
  - `lib/features/report/widgets/monthly_spline_card.dart`: Rombak dari Syncfusion default menjadi grafik **Fritsch–Carlson Monotonic Cubic Hermite Spline** via `CustomPaint` + `GestureDetector` (membentang penuh kiri–kanan dengan padding kartu `14px` & `padX = 8px`, 3 garis grid horizontal tipis & samar `alpha 0.35`, garis panduan vertikal dari titik aktif ke sumbu X, pill gelap `Mg X · Rp ...` mengambang di atas titik aktif via `AnimatedAlign`, badge `↓ X% Hemat` / `↑ X% Naik`, tanpa subtitle tambahan di bawah nominal, serta tap interaktif pada `Mg 1..Mg 4`).
  - `lib/features/report/widgets/monthly_donut_card.dart`: Tambah tombol switch 1-tap `onToggleMode` (`[Pengeluaran ⇄]` / `[Pemasukan ⇄]` dengan `strokeRoundedArrowDataTransferHorizontal`) di pojok kanan atas kartu; ganti em dash `—` ke `·`.
  - `lib/features/report/screens/monthly_report_screen.dart` & hapus `report_mode_segment.dart`: Hapus double tab bar `ReportModeSegment` di bagian atas tab Bulanan, teruskan `incomeTotal`, `previousExpenseTotal`, dan `onToggleMode`, serta migrasikan `_showYearPickerSheet` ke `AppGlassSheet`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`MonthlySplineCard` data ekstrem 320px + Hemat/Naik, interaktif tap `Mg 1..Mg 4`, dan switch 1-tap `MonthlyDonutCard` 320px).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **224/224 lulus (0 failed)**.
  - **Chaos Note — Perbaikan Tab Bulanan Statistik**:
    1. Skenario: `MonthlySplineCard` menerima data ekstrem hanya di tepi (`Mg 1` saja atau `Mg 4` saja) dengan nominal ratusan juta di layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (posisi callout pill & kurva spline).
       Perilaku lama: Kurva `SplineAreaSeries` default overshoot & terpotong tepi; pill berada di kanan nominal sehingga mendesak angka utama.
       Perbaikan: Monotonic Cubic Hermite `CustomPaint` tanpa overshoot + `AnimatedAlign` untuk pill gelap di atas titik aktif sehingga tidak pernah terpotong di `Mg 1`/`Mg 4`.
       Bukti: `MonthlySplineCard tahan data ekstrem di 320px (hanya Mg 1 atau Mg 4, nominal besar, Hemat/Naik) tanpa overflow` (lulus).
    2. Skenario: Pengguna mengetuk minggu lain (`Mg 1`) saat puncak awal di `Mg 3`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (`_selectIndex` & `_selectNearest`).
       Perilaku baru: Callout pill, garis vertikal, titik cobalt, dan highlight label X berpindah mulus ke `Mg 1`.
       Bukti: `MonthlySplineCard interaktif: tap label Mg 1..Mg 4 memindahkan callout pill ke minggu terpilih` (lulus).
    3. Skenario: Switch 1-tap `Pengeluaran ↔ Pemasukan` di `MonthlyDonutCard` pada layar `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_donut_card.dart` (header `Row` + `onToggleMode`).
       Perilaku lama: Memakai double tab bar `ReportModeSegment` terpisah di atas layar.
       Perbaikan: Switch 1-tap langsung di pojok kanan kartu kategori tanpa memakan ruang vertikal dan nol overflow di `320px`.
       Bukti: `MonthlyDonutCard tombol switch 1-tap memicu perpindahan Pengeluaran <-> Pemasukan di 320px tanpa overflow` (lulus).

## Recently Completed (2026-11-27)

- **Perbaikan Warna Bar Progres `PacingProgressBar` (Bottom Sheet Jatah Hari Ini & Kartu Jatah)**:
  - `lib/shared/widgets/data_viz_widgets.dart`: Ganti `FractionallySizedBox` (yang menyusut menjadi `width: 0.0` di dalam *loose constraints* `Stack` karena `Container` tidak memiliki ukuran/child eksplisit) menjadi `Container` dengan `width` eksplisit proporsional `math.min(width, math.max(height, width * safeProgress))`, serta tambah parameter opsional `trackColor`.
  - `lib/features/home/widgets/today_budget_card.dart`: Gunakan `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)` pada `PacingProgressBar` di `_BreakdownBottomSheet` agar track kontras di atas latar *frosted glass*.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 2 regression/chaos tests untuk lebar fill bar presisi (`0.5`, `0.01`, `0.0`, `NaN`) dan tampilan bar berwarna di `_BreakdownBottomSheet` saat `spentToday > 0`.
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **221/221 lulus (0 failed)**.
  - **Chaos Note — Perbaikan `PacingProgressBar`**:
    1. Skenario: `PacingProgressBar` dirender pada `progress: 0.5` & `progress: 0.01` di dalam `Stack` (`LayoutBuilder`).
       Titik gagal: `lib/shared/widgets/data_viz_widgets.dart:318-327` (`FractionallySizedBox` + `Container` kosong).
       Perilaku lama: `Container` menyusut ke `width = 0.0` di bawah *loose constraints* `Stack`, sehingga warna bar progres tidak terlihat sama sekali.
       Perbaikan: Hitung lebar eksplisit `math.min(width, math.max(height, width * safeProgress))` ketika `safeProgress > 0 && width > 0`, dan tetap skip render untuk `0.0`/`NaN`.
       Bukti: `PacingProgressBar merender lebar fill berwarna secara presisi (bukan 0px) dan aman di nilai ekstrem` (lulus).
    2. Skenario: Membuka Bottom Sheet Rincian Jatah Hari Ini saat ada pengeluaran hari ini (`spentToday > 0`).
       Titik gagal: `lib/features/home/widgets/today_budget_card.dart:338` (`_BreakdownBottomSheet`).
       Perilaku lama: Track pucat dan fill bar tidak tampak (`width = 0`).
       Perbaikan: `PacingProgressBar` fill bar tampil proporsional + `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)`.
       Bukti: `Bottom sheet Rincian Jatah Hari Ini merender bar progres berwarna dengan lebar > 0 saat spentToday > 0` (lulus).

- **Redesain Catat & Edit Transaksi (Selaras FigCraft `02 · Tambah Transaksi` + HugeIcons Tahap 2)**:
  - **FigCraft**: Perbarui `02 · Tambah Transaksi` (`id: 1143`) — hapus segmented tab bar, tambah tombol switch 1-tap ringkas (`Pengeluaran ⇄`) di pojok kanan atas kartu `Nominal`, serta kartu toggle terpadu (`Bayar dari Tabungan` + `Langganan Rutin`) dengan micro-badge `28×28` dan *inset divider* (`D:\Zarva\design\figcraft\exports\money-tracker-02-add.png`).
  - `lib/features/transaction/widgets/amount_hero_input.dart`: Tambah tombol switch 1-tap opsional `onToggleType` (kapsul `Pengeluaran`/`Pemasukan` + `strokeRoundedArrowDataTransferHorizontal`), padatkan padding & pill cepat, ganti ikon clear ke `strokeRoundedCancel01`, serta tambah `Flexible` pada label `Nominal` & `FittedBox` pada pill cepat agar tahan `320px`.
  - `lib/features/transaction/widgets/category_picker.dart`: Ubah dari grid 2 baris menjadi 1 baris *horizontal scroll* (`h=62`) dengan `HugeIcon(style.hugeIcon)` sehingga menghemat ruang vertikal ±`113px`.
  - `lib/features/transaction/widgets/modern_input_field.dart`: Tambah dukungan `hugeIcon` & mode `compact` untuk input catatan ramping (`42px`).
  - `lib/features/transaction/widgets/transaction_options_card.dart` [NEW]: Satukan `Bayar dari Tabungan` (lengkap dengan dropdown `Pilih Tabungan` saat aktif) dan `Langganan Rutin` ke 1 kartu kaca dengan micro-badge `28×28`, *inset hairline divider*, dan `_SlimToggleSwitch` (`38×22`).
  - `lib/features/transaction/widgets/numeric_keyboard.dart`: Tambah `transparentContainer` + `padding` opsional serta migrasi ikon ke `HugeIcons` (`strokeRoundedDeletePutBack`, `strokeRoundedArrowLeft01/Right01`, `strokeRoundedKeyboard`).
  - `lib/features/transaction/screens/add_expense_screen.dart` & `edit_expense_screen.dart`: Hapus `TransactionModeSegment` (`transaction_mode_segment.dart` dihapus), terapkan layout padat + `HugeIcons` (`strokeRoundedArrowLeft02`, `strokeRoundedPencilEdit01`, `strokeRoundedTick02`), tambah `_toggleTransactionType()`, dan perbaiki `addPostFrameCallback` di `AddExpenseScreen` agar memanggil `setState()` saat memuat `_plans`.
  - `test/widgets/transaction_screen_test.dart` [NEW]: Tambah 3 chaos & widget tests (switch 1-tap + reset `Bayar dari Tabungan`, layar sempit `320×640` dengan nominal/goal panjang, serta simulasi kegagalan `FakeHiveService`).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **219/219 lulus (0 failed)**.
  - **Chaos Note — Redesain Catat Transaksi**:
    1. Skenario: `Bayar dari Tabungan` aktif lalu mode dibalik via tombol 1-tap `Pengeluaran ⇄` → `Pemasukan` → `Pengeluaran`.
       Titik gagal: `add_expense_screen.dart:107-118` (`_plans` di-assign tanpa `setState()` di `addPostFrameCallback`) & `_toggleTransactionType()`.
       Perilaku lama: `_plans` telat tampil di frame awal sebelum ada interaksi; risiko state `_payFromSavings` terbawa ke mode pemasukan.
       Perbaikan: `setState()` eksplisit di `addPostFrameCallback` dan reset `_payFromSavings = false`, `_selectedGoal = null` saat flip mode.
       Bukti: `Switch 1-tap membalik Pengeluaran <-> Pemasukan, sinkron kategori, dan mereset Bayar dari Tabungan` (merah sebelum perbaikan `setState`, hijau sesudah).
    2. Skenario: Layar sempit `320×640` dengan nominal `Rp 999.999.999.999` dan nama goal panjang `'Tabungan Dana Darurat Keluarga Jangka Panjang 2026'`.
       Titik gagal: `amount_hero_input.dart` baris header (`Nominal` + pill `Pengeluaran ⇄`).
       Perilaku lama: `RenderFlex overflowed by 13 pixels on the right` pada font metrik lebar/skala teks besar.
       Perbaikan: Bungkus label `Nominal` dengan `Flexible(..., overflow: TextOverflow.ellipsis)` + `SizedBox(width: 8)`, `FittedBox` pada judul `AppBar` dan pill nominal cepat.
       Bukti: `Layar sempit 320x640 dengan nominal besar & nama goal panjang tidak overflow` (merah 13px sebelum, hijau sesudah).
    3. Skenario: Kegagalan penulisan Hive (`FakeHiveService.failAfterWrites = 0`) saat menekan `'Simpan Pengeluaran'`.
       Titik gagal: `add_expense_screen.dart` `_saveExpense()`.
       Perilaku aman: Exception tertangkap, tidak crash, muncul SnackBar `'Gagal menyimpan transaksi. Silakan coba lagi.'`.
       Bukti: `Kegagalan penulisan Hive saat simpan transaksi menampilkan pesan aman tanpa crash` (hijau).

## Recently Completed (2026-11-26) — Fase 0 & Fase 1B (Integritas Uang, Tabungan & Overspend)

- **Fase 0 — Sinkronisasi Aturan & Kebersihan Baseline**:
  - `AGENTS.md` (tetap di `.gitignore`) diperbarui: hapus referensi `petitparser` & folder legacy `screens/`/`widgets/`, perbarui info `QuickRecentWidget`, ganti `FailingHiveService` → `FakeHiveService`, dan `lib/utils/keywords/` → `assets/json/dictionary.json`.
  - `dart analyze` bersih dari warning (`unused_import` di `savings_service_test.dart` & lint `overspend_service_test.dart` selesai).
- **Fase 1B — Wiring `SavingsService` & `OverspendService` ke Provider + UI**:
  - `lib/services/savings_service.dart`: tambah `payExpenseFromSavings` (3-langkah atomik + rollback penuh) dan `withdrawMultiple` (validasi seluruh alokasi sebelum tulis + rollback berantai multi-goal).
  - `lib/services/overspend_service.dart`: perketat toleransi pembulatan `_rebalanceAllocations` (`> 0.01`), tambah `calculateEditCashImpact` (termasuk kasus `income → expense` dan `income → income` turun), arahkan `executeAllocations` ke `SavingsService.withdrawMultiple`.
  - `lib/providers/plan_provider.dart`: `_savingsService` non-nullable dengan default instance; tambah `createPlanWithInitial`, `depositToPlan`, `withdrawFromPlanWithSync`, `payExpenseFromPlan`, dan `reload()`; `deletePlan` menyinkronkan `ExpenseProvider`.
  - Layar & Sheet (`add_plan_screen.dart`, `add_fund_bottom_sheet.dart`, `withdraw_fund_bottom_sheet.dart`, `plan_screen.dart`, `add_expense_screen.dart`, `edit_expense_screen.dart`): seluruh operasi uang tabungan memakai `PlanProvider` + `SavingsService` dengan validasi saldo, `copyWith` (menjaga `planId`, `targetDate`, `isArchived`), dan error handling ramah pengguna.
  - `lib/shared/widgets/overspend_bottom_sheet.dart`: hilangkan deadlock tombol Konfirmasi saat `totalPlansBalance < shortfall`, perbaiki teks selisih agar tidak muncul `kurang -Rp...`, dan guard overflow.
- **Chaos Note — Fase 1B**:
  1. Skenario: Gagal tulis Hive pada langkah ke-2 (`updatePlan`) atau ke-3 (`addExpense`) saat "Bayar dari Tabungan", serta nominal melebihi saldo goal.
     Titik gagal: `add_expense_screen.dart` → `SavingsService.payExpenseFromSavings`.
     Perilaku lama: Tidak ada validasi saldo goal (menciptakan kekayaan fiktif) & tanpa rollback jika salah satu write gagal.
     Perbaikan: Validasi saldo sebelum tulis + rollback berurutan pada `payExpenseFromSavings`.
     Bukti: `test/services/savings_service_test.dart` (`nominal melebihi saldo goal ditolak...`, `rollback 1`, `rollback 2`) & `test/providers/plan_provider_sync_test.dart` (`payExpenseFromPlan...`).
  2. Skenario: Gagal tulis Hive pada goal ke-2 saat eksekusi alokasi multi-goal overspend.
     Titik gagal: `overspend_service.dart` (`executeAllocations`) → `SavingsService.withdrawMultiple`.
     Perilaku lama: Goal ke-1 sudah terpotong saat goal ke-2 melempar error.
     Perbaikan: Validasi awal seluruh entri + rollback seluruh goal yang sudah terpotong pada `withdrawMultiple`.
     Bukti: `test/services/savings_service_test.dart` (`rollback 3`, `rollback 4`) & `test/services/overspend_service_test.dart` (`rollback penuh saat gagal menulis goal ke-2`).
  3. Skenario: Total semua tabungan lebih kecil dari `shortfall` pada `OverspendBottomSheet`, dan input user melebihi `shortfall`.
     Titik gagal: `lib/shared/widgets/overspend_bottom_sheet.dart`.
     Perilaku lama: Tombol `Konfirmasi & Simpan` terkunci selamanya; label menampilkan `kurang -Rp...`.
     Perbaikan: Target disesuaikan ke `totalPlansBalance` saat tabungan tidak cukup, dan label selisih dipisah `kurang` vs `lebih`.
     Bukti: `test/widgets/overspend_bottom_sheet_test.dart`.
  4. Skenario: Edit transaksi `income → expense` atau edit metadata transaksi/plan.
     Titik gagal: `edit_expense_screen.dart` & `add_plan_screen.dart`.
     Perilaku lama: `income → expense` melewati cek overspend; `planId`, `targetDate`, `isArchived` terhapus saat edit.
     Perbaikan: `OverspendService.calculateEditCashImpact` + `copyWith` di kedua screen.
     Bukti: `test/services/overspend_service_test.dart` (`OverspendService.calculateEditCashImpact`).
- **Verifikasi**: `dart analyze` → 0 error, 0 warning (22 info pre-existing); `flutter test` → **166 passed, 0 failed**.
- **Next**: Fase 2 (Backup/Restore JSON/CSV & Reset Data Atomik).

## Recently Completed (2026-11-28)

- **Redesain Rincian Kategori Laporan Bulanan (Varian C — Subtle Depth Bar, Monokrom 60-30-10)**:
  - **FigCraft**: Redesain `Rincian Kategori Card` (`id: 2162`) di `03 · Statistik — Bulanan` (`D:\Zarva\design\figcraft\projects\money-tracker.figcraft`) dengan 1 kartu kaca terpadu, ikon lingkaran putih monokrom (`#141824`), hierarki tipografi 3-tingkat (`15px Bold` nominal, `14px SemiBold` kategori, `11.5px` sub-label & persen), dan Subtle Depth Bar (`D:\Zarva\design\figcraft\exports\money-tracker-03-statistik-rincian.png`).
  - `lib/features/report/widgets/category_breakdown_list.dart`: Tambah `formatCompactRupiah()` dan widget reusable `CategoryDepthRow` (`LayoutBuilder` + `Stack` depth bar proporsional, lingkaran ikon `HugeIcon` monokrom `#141824`, `FittedBox` nominal kanan, tap drill-down `CategoryDetailBottomSheet`). Ubah `ExpenseCategoryBreakdown` menjadi 1 `GlassCard` terpadu dengan aksen Cobalt (#1), Deep Ink (lainnya), dan Merah hanya saat `Over`; migrasi `EmptyCategoryCard` ke `HugeIcon` dan tambah guard `budget.limitAmount > 0` / `NaN`.
  - `lib/features/report/widgets/income_category_breakdown.dart`: Selaraskan `IncomeCategoryBreakdown` ke 1 `GlassCard` terpadu menggunakan `CategoryDepthRow` dengan aksen emerald terkontrol dan `EmptyCategoryCard` `HugeIcon`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`ExpenseCategoryBreakdown` Varian C + state Over + drill-down di `320px`, nilai ekstrem `limitAmount = 0`/`grandTotal = 0`/`NaN` + empty state, dan `IncomeCategoryBreakdown` di `320px` + empty state).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **227/227 lulus (0 failed)**.
  - **Chaos Note — Redesain Rincian Kategori (Varian C)**:
    1. Skenario: `ExpenseCategoryBreakdown` menerima `budget.limitAmount = 0`, `grandTotal = 0`, nominal `double.nan`, dan nominal besar `999.999.999` pada layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (pembagian anggaran & perhitungan lebar `category_depth_fill`).
       Perilaku lama: `spentAmount / budget.limitAmount` saat `limitAmount == 0` menghasilkan `Infinity%`/`NaN%` dan berpotensi error pada `LinearProgressIndicator` / teks.
       Perbaikan: Guard `b.limitAmount.isFinite && b.limitAmount > 0` sebelum mencocokkan budget, sanitasi `NaN`/`Infinite`/`< 0` ke `0.0`, serta clamp lebar depth bar di `CategoryDepthRow`.
       Bukti: `ExpenseCategoryBreakdown tahan nilai ekstrem (limitAmount 0, grandTotal 0, NaN) dan empty state` (lulus).
    2. Skenario: Menampilkan 4 kategori lengkap (Aman, Waspada, `Over +Rp 15rb` `105%`, Tanpa Anggaran `4 transaksi`) dan mengetuk baris untuk drill-down di viewport sempit `320×844`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (`CategoryDepthRow`) & `income_category_breakdown.dart`.
       Perilaku aman: Seluruh teks (`Batas Rp 1jt`, `Over +Rp 15rb`, `105%`, `4 transaksi`) tampil tanpa overflow, 4 depth bar terender dengan lebar `> 0`, dan tap baris membuka `CategoryDetailBottomSheet`.
       Bukti: `ExpenseCategoryBreakdown Varian C: 1 GlassCard, depth bar proporsional, state Over & drill-down aman di 320px` & `IncomeCategoryBreakdown Varian C aman di 320px + empty state` (lulus).

- **Perbaikan Tab Bulanan Statistik (`MonthlySplineCard` Presisi FigCraft + Hapus Double Tab Bar)**:
  - `lib/providers/analysis_provider.dart`: Tambah `getPreviousPeriodOperationalExpenses()` (non-Tabungan) untuk perbandingan penghematan bulan lalu.
  - `lib/features/report/widgets/monthly_spline_card.dart`: Rombak dari Syncfusion default menjadi grafik **Fritsch–Carlson Monotonic Cubic Hermite Spline** via `CustomPaint` + `GestureDetector` (membentang penuh kiri–kanan dengan padding kartu `14px` & `padX = 8px`, 3 garis grid horizontal tipis & samar `alpha 0.35`, garis panduan vertikal dari titik aktif ke sumbu X, pill gelap `Mg X · Rp ...` mengambang di atas titik aktif via `AnimatedAlign`, badge `↓ X% Hemat` / `↑ X% Naik`, tanpa subtitle tambahan di bawah nominal, serta tap interaktif pada `Mg 1..Mg 4`).
  - `lib/features/report/widgets/monthly_donut_card.dart`: Tambah tombol switch 1-tap `onToggleMode` (`[Pengeluaran ⇄]` / `[Pemasukan ⇄]` dengan `strokeRoundedArrowDataTransferHorizontal`) di pojok kanan atas kartu; ganti em dash `—` ke `·`.
  - `lib/features/report/screens/monthly_report_screen.dart` & hapus `report_mode_segment.dart`: Hapus double tab bar `ReportModeSegment` di bagian atas tab Bulanan, teruskan `incomeTotal`, `previousExpenseTotal`, dan `onToggleMode`, serta migrasikan `_showYearPickerSheet` ke `AppGlassSheet`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`MonthlySplineCard` data ekstrem 320px + Hemat/Naik, interaktif tap `Mg 1..Mg 4`, dan switch 1-tap `MonthlyDonutCard` 320px).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **224/224 lulus (0 failed)**.
  - **Chaos Note — Perbaikan Tab Bulanan Statistik**:
    1. Skenario: `MonthlySplineCard` menerima data ekstrem hanya di tepi (`Mg 1` saja atau `Mg 4` saja) dengan nominal ratusan juta di layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (posisi callout pill & kurva spline).
       Perilaku lama: Kurva `SplineAreaSeries` default overshoot & terpotong tepi; pill berada di kanan nominal sehingga mendesak angka utama.
       Perbaikan: Monotonic Cubic Hermite `CustomPaint` tanpa overshoot + `AnimatedAlign` untuk pill gelap di atas titik aktif sehingga tidak pernah terpotong di `Mg 1`/`Mg 4`.
       Bukti: `MonthlySplineCard tahan data ekstrem di 320px (hanya Mg 1 atau Mg 4, nominal besar, Hemat/Naik) tanpa overflow` (lulus).
    2. Skenario: Pengguna mengetuk minggu lain (`Mg 1`) saat puncak awal di `Mg 3`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (`_selectIndex` & `_selectNearest`).
       Perilaku baru: Callout pill, garis vertikal, titik cobalt, dan highlight label X berpindah mulus ke `Mg 1`.
       Bukti: `MonthlySplineCard interaktif: tap label Mg 1..Mg 4 memindahkan callout pill ke minggu terpilih` (lulus).
    3. Skenario: Switch 1-tap `Pengeluaran ↔ Pemasukan` di `MonthlyDonutCard` pada layar `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_donut_card.dart` (header `Row` + `onToggleMode`).
       Perilaku lama: Memakai double tab bar `ReportModeSegment` terpisah di atas layar.
       Perbaikan: Switch 1-tap langsung di pojok kanan kartu kategori tanpa memakan ruang vertikal dan nol overflow di `320px`.
       Bukti: `MonthlyDonutCard tombol switch 1-tap memicu perpindahan Pengeluaran <-> Pemasukan di 320px tanpa overflow` (lulus).

## Recently Completed (2026-11-27)

- **Perbaikan Warna Bar Progres `PacingProgressBar` (Bottom Sheet Jatah Hari Ini & Kartu Jatah)**:
  - `lib/shared/widgets/data_viz_widgets.dart`: Ganti `FractionallySizedBox` (yang menyusut menjadi `width: 0.0` di dalam *loose constraints* `Stack` karena `Container` tidak memiliki ukuran/child eksplisit) menjadi `Container` dengan `width` eksplisit proporsional `math.min(width, math.max(height, width * safeProgress))`, serta tambah parameter opsional `trackColor`.
  - `lib/features/home/widgets/today_budget_card.dart`: Gunakan `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)` pada `PacingProgressBar` di `_BreakdownBottomSheet` agar track kontras di atas latar *frosted glass*.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 2 regression/chaos tests untuk lebar fill bar presisi (`0.5`, `0.01`, `0.0`, `NaN`) dan tampilan bar berwarna di `_BreakdownBottomSheet` saat `spentToday > 0`.
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **221/221 lulus (0 failed)**.
  - **Chaos Note — Perbaikan `PacingProgressBar`**:
    1. Skenario: `PacingProgressBar` dirender pada `progress: 0.5` & `progress: 0.01` di dalam `Stack` (`LayoutBuilder`).
       Titik gagal: `lib/shared/widgets/data_viz_widgets.dart:318-327` (`FractionallySizedBox` + `Container` kosong).
       Perilaku lama: `Container` menyusut ke `width = 0.0` di bawah *loose constraints* `Stack`, sehingga warna bar progres tidak terlihat sama sekali.
       Perbaikan: Hitung lebar eksplisit `math.min(width, math.max(height, width * safeProgress))` ketika `safeProgress > 0 && width > 0`, dan tetap skip render untuk `0.0`/`NaN`.
       Bukti: `PacingProgressBar merender lebar fill berwarna secara presisi (bukan 0px) dan aman di nilai ekstrem` (lulus).
    2. Skenario: Membuka Bottom Sheet Rincian Jatah Hari Ini saat ada pengeluaran hari ini (`spentToday > 0`).
       Titik gagal: `lib/features/home/widgets/today_budget_card.dart:338` (`_BreakdownBottomSheet`).
       Perilaku lama: Track pucat dan fill bar tidak tampak (`width = 0`).
       Perbaikan: `PacingProgressBar` fill bar tampil proporsional + `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)`.
       Bukti: `Bottom sheet Rincian Jatah Hari Ini merender bar progres berwarna dengan lebar > 0 saat spentToday > 0` (lulus).

- **Redesain Catat & Edit Transaksi (Selaras FigCraft `02 · Tambah Transaksi` + HugeIcons Tahap 2)**:
  - **FigCraft**: Perbarui `02 · Tambah Transaksi` (`id: 1143`) — hapus segmented tab bar, tambah tombol switch 1-tap ringkas (`Pengeluaran ⇄`) di pojok kanan atas kartu `Nominal`, serta kartu toggle terpadu (`Bayar dari Tabungan` + `Langganan Rutin`) dengan micro-badge `28×28` dan *inset divider* (`D:\Zarva\design\figcraft\exports\money-tracker-02-add.png`).
  - `lib/features/transaction/widgets/amount_hero_input.dart`: Tambah tombol switch 1-tap opsional `onToggleType` (kapsul `Pengeluaran`/`Pemasukan` + `strokeRoundedArrowDataTransferHorizontal`), padatkan padding & pill cepat, ganti ikon clear ke `strokeRoundedCancel01`, serta tambah `Flexible` pada label `Nominal` & `FittedBox` pada pill cepat agar tahan `320px`.
  - `lib/features/transaction/widgets/category_picker.dart`: Ubah dari grid 2 baris menjadi 1 baris *horizontal scroll* (`h=62`) dengan `HugeIcon(style.hugeIcon)` sehingga menghemat ruang vertikal ±`113px`.
  - `lib/features/transaction/widgets/modern_input_field.dart`: Tambah dukungan `hugeIcon` & mode `compact` untuk input catatan ramping (`42px`).
  - `lib/features/transaction/widgets/transaction_options_card.dart` [NEW]: Satukan `Bayar dari Tabungan` (lengkap dengan dropdown `Pilih Tabungan` saat aktif) dan `Langganan Rutin` ke 1 kartu kaca dengan micro-badge `28×28`, *inset hairline divider*, dan `_SlimToggleSwitch` (`38×22`).
  - `lib/features/transaction/widgets/numeric_keyboard.dart`: Tambah `transparentContainer` + `padding` opsional serta migrasi ikon ke `HugeIcons` (`strokeRoundedDeletePutBack`, `strokeRoundedArrowLeft01/Right01`, `strokeRoundedKeyboard`).
  - `lib/features/transaction/screens/add_expense_screen.dart` & `edit_expense_screen.dart`: Hapus `TransactionModeSegment` (`transaction_mode_segment.dart` dihapus), terapkan layout padat + `HugeIcons` (`strokeRoundedArrowLeft02`, `strokeRoundedPencilEdit01`, `strokeRoundedTick02`), tambah `_toggleTransactionType()`, dan perbaiki `addPostFrameCallback` di `AddExpenseScreen` agar memanggil `setState()` saat memuat `_plans`.
  - `test/widgets/transaction_screen_test.dart` [NEW]: Tambah 3 chaos & widget tests (switch 1-tap + reset `Bayar dari Tabungan`, layar sempit `320×640` dengan nominal/goal panjang, serta simulasi kegagalan `FakeHiveService`).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **219/219 lulus (0 failed)**.
  - **Chaos Note — Redesain Catat Transaksi**:
    1. Skenario: `Bayar dari Tabungan` aktif lalu mode dibalik via tombol 1-tap `Pengeluaran ⇄` → `Pemasukan` → `Pengeluaran`.
       Titik gagal: `add_expense_screen.dart:107-118` (`_plans` di-assign tanpa `setState()` di `addPostFrameCallback`) & `_toggleTransactionType()`.
       Perilaku lama: `_plans` telat tampil di frame awal sebelum ada interaksi; risiko state `_payFromSavings` terbawa ke mode pemasukan.
       Perbaikan: `setState()` eksplisit di `addPostFrameCallback` dan reset `_payFromSavings = false`, `_selectedGoal = null` saat flip mode.
       Bukti: `Switch 1-tap membalik Pengeluaran <-> Pemasukan, sinkron kategori, dan mereset Bayar dari Tabungan` (merah sebelum perbaikan `setState`, hijau sesudah).
    2. Skenario: Layar sempit `320×640` dengan nominal `Rp 999.999.999.999` dan nama goal panjang `'Tabungan Dana Darurat Keluarga Jangka Panjang 2026'`.
       Titik gagal: `amount_hero_input.dart` baris header (`Nominal` + pill `Pengeluaran ⇄`).
       Perilaku lama: `RenderFlex overflowed by 13 pixels on the right` pada font metrik lebar/skala teks besar.
       Perbaikan: Bungkus label `Nominal` dengan `Flexible(..., overflow: TextOverflow.ellipsis)` + `SizedBox(width: 8)`, `FittedBox` pada judul `AppBar` dan pill nominal cepat.
       Bukti: `Layar sempit 320x640 dengan nominal besar & nama goal panjang tidak overflow` (merah 13px sebelum, hijau sesudah).
    3. Skenario: Kegagalan penulisan Hive (`FakeHiveService.failAfterWrites = 0`) saat menekan `'Simpan Pengeluaran'`.
       Titik gagal: `add_expense_screen.dart` `_saveExpense()`.
       Perilaku aman: Exception tertangkap, tidak crash, muncul SnackBar `'Gagal menyimpan transaksi. Silakan coba lagi.'`.
       Bukti: `Kegagalan penulisan Hive saat simpan transaksi menampilkan pesan aman tanpa crash` (hijau).

## Recently Completed (2026-11-26) — Fase 2 (Backup/Restore JSON & CSV + Reset Data Atomik)

- **Model & Storage Atomik**:
  - `lib/models/budget_item.dart`: `fromMap` sekarang melakukan clamp `threshold` (`50..100`), sanitasi `granularity`, dan clamp `limitAmount >= 0`.
  - `lib/services/hive_service.dart` & `test/helpers/fake_hive_service.dart`: tambah `deleteAllExpensesByIds`, `clearAllPlans`, `deleteAllPlansByIds`, `clearAllBudgets`, `deleteAllBudgetsByIds`, `clearAllWordCorrections`, `clearAllSubscriptions`.
  - `lib/services/backup_restore_service.dart` (baru) & `lib/main.dart`: `restoreBackup` (impor expenses/plans/budgets atomik dengan rollback snapshot) dan `clearAllData` (bersihkan 5 box sekaligus dengan rollback jika gagal); didaftarkan di `MultiProvider`.
- **Ekspor/Impor Tangguh**:
  - `lib/services/export_service.dart`: pindah ke Scoped Storage (`getApplicationDocumentsDirectory()/exports`) + `SharePlus.instance.share(...)`; CSV kini menyertakan kolom `Tipe` dan `PlanId` serta bersih dari info lint.
  - `lib/services/import_service.dart`: `decodeFileBytes` (UTF-8 + strip BOM), batal picker mengembalikan `null` (bukan throw), parser murni `parseJsonContent` & `parseCsvContent` mendukung delimiter `,`/`;`, header fleksibel ID/EN, tanggal `dd/MM/yyyy` + waktu, format angka `1.500,00` / `2,500,000.75`, dan skip baris korup.
- **UI Pengaturan & Provider**:
  - `lib/providers/budget_provider.dart`: tambah `reload()`.
  - `lib/features/settings/widgets/settings_dialogs.dart`: selaraskan teks dialog hapus semua data.
  - `lib/features/settings/screens/settings_screen.dart`: wiring `BackupRestoreService`, tutup loading dialog aman tanpa `popUntil`, tangani cancel FilePicker tanpa dialog error, petakan seluruh pesan error ke Bahasa Indonesia ramah pengguna, dan bungkus `_launchPrivacyPolicy` dengan `try/catch`.
- **Chaos Note — Fase 2**:
  1. Skenario: Gagal tulis Hive di tengah `restoreBackup` (`addAllPlans` atau `addAllBudgets` melempar `HiveError`) dan gagal di tengah `clearAllData` (`clearAllBudgets` melempar `HiveError`).
     Titik gagal: `settings_screen.dart` → `BackupRestoreService.restoreBackup` / `clearAllData`.
     Perilaku lama: Impor JSON menulis 3 box tanpa rollback (data setengah masuk); reset data hanya menghapus transaksi sehingga saldo fiktif dari goal lama tersisa.
     Perbaikan: Snapshot sebelum mutasi + rollback penuh pada `BackupRestoreService` serta clear seluruh 5 box.
     Bukti: `test/services/backup_restore_service_test.dart` (5 test, termasuk `rollback 1`, `rollback 2`, `rollback clearAllData`).
  2. Skenario: File CSV dengan UTF-8 BOM, delimiter `;`, angka Indonesia `1.500.000,50`, header Bahasa Inggris urutan acak, baris korup, dan beban 10.000 baris, serta JSON dengan `BudgetItem.threshold` di luar 50–100.
     Titik gagal: `lib/services/import_service.dart` & `lib/models/budget_item.dart`.
     Perilaku lama: `String.fromCharCodes` merusak UTF-8/BOM, kolom `type` hilang di CSV sehingga pemasukan berubah jadi pengeluaran, delimiter `;` & format `1.500,00` gagal, dan `threshold` di luar batas memicu `AssertionError`.
     Perbaikan: `utf8.decode` + strip BOM, deteksi delimiter otomatis, `parseFlexibleAmount`, pemetaan header fleksibel, kolom `Tipe` & `PlanId` di CSV, dan clamp di `BudgetItem.fromMap`.
     Bukti: `test/services/import_export_service_test.dart` (8 test termasuk 10.000 baris & `BudgetItem` clamp).
- **Verifikasi**: `dart analyze` → 0 error, 0 warning (20 info pre-existing); `flutter test` → **179 passed, 0 failed**.
- **Next**: Fase 3 (Anggaran, Periode & Konsistensi Laporan).

## Recently Completed (2026-11-28)

- **Redesain Rincian Kategori Laporan Bulanan (Varian C — Subtle Depth Bar, Monokrom 60-30-10)**:
  - **FigCraft**: Redesain `Rincian Kategori Card` (`id: 2162`) di `03 · Statistik — Bulanan` (`D:\Zarva\design\figcraft\projects\money-tracker.figcraft`) dengan 1 kartu kaca terpadu, ikon lingkaran putih monokrom (`#141824`), hierarki tipografi 3-tingkat (`15px Bold` nominal, `14px SemiBold` kategori, `11.5px` sub-label & persen), dan Subtle Depth Bar (`D:\Zarva\design\figcraft\exports\money-tracker-03-statistik-rincian.png`).
  - `lib/features/report/widgets/category_breakdown_list.dart`: Tambah `formatCompactRupiah()` dan widget reusable `CategoryDepthRow` (`LayoutBuilder` + `Stack` depth bar proporsional, lingkaran ikon `HugeIcon` monokrom `#141824`, `FittedBox` nominal kanan, tap drill-down `CategoryDetailBottomSheet`). Ubah `ExpenseCategoryBreakdown` menjadi 1 `GlassCard` terpadu dengan aksen Cobalt (#1), Deep Ink (lainnya), dan Merah hanya saat `Over`; migrasi `EmptyCategoryCard` ke `HugeIcon` dan tambah guard `budget.limitAmount > 0` / `NaN`.
  - `lib/features/report/widgets/income_category_breakdown.dart`: Selaraskan `IncomeCategoryBreakdown` ke 1 `GlassCard` terpadu menggunakan `CategoryDepthRow` dengan aksen emerald terkontrol dan `EmptyCategoryCard` `HugeIcon`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`ExpenseCategoryBreakdown` Varian C + state Over + drill-down di `320px`, nilai ekstrem `limitAmount = 0`/`grandTotal = 0`/`NaN` + empty state, dan `IncomeCategoryBreakdown` di `320px` + empty state).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **227/227 lulus (0 failed)**.
  - **Chaos Note — Redesain Rincian Kategori (Varian C)**:
    1. Skenario: `ExpenseCategoryBreakdown` menerima `budget.limitAmount = 0`, `grandTotal = 0`, nominal `double.nan`, dan nominal besar `999.999.999` pada layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (pembagian anggaran & perhitungan lebar `category_depth_fill`).
       Perilaku lama: `spentAmount / budget.limitAmount` saat `limitAmount == 0` menghasilkan `Infinity%`/`NaN%` dan berpotensi error pada `LinearProgressIndicator` / teks.
       Perbaikan: Guard `b.limitAmount.isFinite && b.limitAmount > 0` sebelum mencocokkan budget, sanitasi `NaN`/`Infinite`/`< 0` ke `0.0`, serta clamp lebar depth bar di `CategoryDepthRow`.
       Bukti: `ExpenseCategoryBreakdown tahan nilai ekstrem (limitAmount 0, grandTotal 0, NaN) dan empty state` (lulus).
    2. Skenario: Menampilkan 4 kategori lengkap (Aman, Waspada, `Over +Rp 15rb` `105%`, Tanpa Anggaran `4 transaksi`) dan mengetuk baris untuk drill-down di viewport sempit `320×844`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (`CategoryDepthRow`) & `income_category_breakdown.dart`.
       Perilaku aman: Seluruh teks (`Batas Rp 1jt`, `Over +Rp 15rb`, `105%`, `4 transaksi`) tampil tanpa overflow, 4 depth bar terender dengan lebar `> 0`, dan tap baris membuka `CategoryDetailBottomSheet`.
       Bukti: `ExpenseCategoryBreakdown Varian C: 1 GlassCard, depth bar proporsional, state Over & drill-down aman di 320px` & `IncomeCategoryBreakdown Varian C aman di 320px + empty state` (lulus).

- **Perbaikan Tab Bulanan Statistik (`MonthlySplineCard` Presisi FigCraft + Hapus Double Tab Bar)**:
  - `lib/providers/analysis_provider.dart`: Tambah `getPreviousPeriodOperationalExpenses()` (non-Tabungan) untuk perbandingan penghematan bulan lalu.
  - `lib/features/report/widgets/monthly_spline_card.dart`: Rombak dari Syncfusion default menjadi grafik **Fritsch–Carlson Monotonic Cubic Hermite Spline** via `CustomPaint` + `GestureDetector` (membentang penuh kiri–kanan dengan padding kartu `14px` & `padX = 8px`, 3 garis grid horizontal tipis & samar `alpha 0.35`, garis panduan vertikal dari titik aktif ke sumbu X, pill gelap `Mg X · Rp ...` mengambang di atas titik aktif via `AnimatedAlign`, badge `↓ X% Hemat` / `↑ X% Naik`, tanpa subtitle tambahan di bawah nominal, serta tap interaktif pada `Mg 1..Mg 4`).
  - `lib/features/report/widgets/monthly_donut_card.dart`: Tambah tombol switch 1-tap `onToggleMode` (`[Pengeluaran ⇄]` / `[Pemasukan ⇄]` dengan `strokeRoundedArrowDataTransferHorizontal`) di pojok kanan atas kartu; ganti em dash `—` ke `·`.
  - `lib/features/report/screens/monthly_report_screen.dart` & hapus `report_mode_segment.dart`: Hapus double tab bar `ReportModeSegment` di bagian atas tab Bulanan, teruskan `incomeTotal`, `previousExpenseTotal`, dan `onToggleMode`, serta migrasikan `_showYearPickerSheet` ke `AppGlassSheet`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`MonthlySplineCard` data ekstrem 320px + Hemat/Naik, interaktif tap `Mg 1..Mg 4`, dan switch 1-tap `MonthlyDonutCard` 320px).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **224/224 lulus (0 failed)**.
  - **Chaos Note — Perbaikan Tab Bulanan Statistik**:
    1. Skenario: `MonthlySplineCard` menerima data ekstrem hanya di tepi (`Mg 1` saja atau `Mg 4` saja) dengan nominal ratusan juta di layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (posisi callout pill & kurva spline).
       Perilaku lama: Kurva `SplineAreaSeries` default overshoot & terpotong tepi; pill berada di kanan nominal sehingga mendesak angka utama.
       Perbaikan: Monotonic Cubic Hermite `CustomPaint` tanpa overshoot + `AnimatedAlign` untuk pill gelap di atas titik aktif sehingga tidak pernah terpotong di `Mg 1`/`Mg 4`.
       Bukti: `MonthlySplineCard tahan data ekstrem di 320px (hanya Mg 1 atau Mg 4, nominal besar, Hemat/Naik) tanpa overflow` (lulus).
    2. Skenario: Pengguna mengetuk minggu lain (`Mg 1`) saat puncak awal di `Mg 3`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (`_selectIndex` & `_selectNearest`).
       Perilaku baru: Callout pill, garis vertikal, titik cobalt, dan highlight label X berpindah mulus ke `Mg 1`.
       Bukti: `MonthlySplineCard interaktif: tap label Mg 1..Mg 4 memindahkan callout pill ke minggu terpilih` (lulus).
    3. Skenario: Switch 1-tap `Pengeluaran ↔ Pemasukan` di `MonthlyDonutCard` pada layar `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_donut_card.dart` (header `Row` + `onToggleMode`).
       Perilaku lama: Memakai double tab bar `ReportModeSegment` terpisah di atas layar.
       Perbaikan: Switch 1-tap langsung di pojok kanan kartu kategori tanpa memakan ruang vertikal dan nol overflow di `320px`.
       Bukti: `MonthlyDonutCard tombol switch 1-tap memicu perpindahan Pengeluaran <-> Pemasukan di 320px tanpa overflow` (lulus).

## Recently Completed (2026-11-27)

- **Perbaikan Warna Bar Progres `PacingProgressBar` (Bottom Sheet Jatah Hari Ini & Kartu Jatah)**:
  - `lib/shared/widgets/data_viz_widgets.dart`: Ganti `FractionallySizedBox` (yang menyusut menjadi `width: 0.0` di dalam *loose constraints* `Stack` karena `Container` tidak memiliki ukuran/child eksplisit) menjadi `Container` dengan `width` eksplisit proporsional `math.min(width, math.max(height, width * safeProgress))`, serta tambah parameter opsional `trackColor`.
  - `lib/features/home/widgets/today_budget_card.dart`: Gunakan `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)` pada `PacingProgressBar` di `_BreakdownBottomSheet` agar track kontras di atas latar *frosted glass*.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 2 regression/chaos tests untuk lebar fill bar presisi (`0.5`, `0.01`, `0.0`, `NaN`) dan tampilan bar berwarna di `_BreakdownBottomSheet` saat `spentToday > 0`.
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **221/221 lulus (0 failed)**.
  - **Chaos Note — Perbaikan `PacingProgressBar`**:
    1. Skenario: `PacingProgressBar` dirender pada `progress: 0.5` & `progress: 0.01` di dalam `Stack` (`LayoutBuilder`).
       Titik gagal: `lib/shared/widgets/data_viz_widgets.dart:318-327` (`FractionallySizedBox` + `Container` kosong).
       Perilaku lama: `Container` menyusut ke `width = 0.0` di bawah *loose constraints* `Stack`, sehingga warna bar progres tidak terlihat sama sekali.
       Perbaikan: Hitung lebar eksplisit `math.min(width, math.max(height, width * safeProgress))` ketika `safeProgress > 0 && width > 0`, dan tetap skip render untuk `0.0`/`NaN`.
       Bukti: `PacingProgressBar merender lebar fill berwarna secara presisi (bukan 0px) dan aman di nilai ekstrem` (lulus).
    2. Skenario: Membuka Bottom Sheet Rincian Jatah Hari Ini saat ada pengeluaran hari ini (`spentToday > 0`).
       Titik gagal: `lib/features/home/widgets/today_budget_card.dart:338` (`_BreakdownBottomSheet`).
       Perilaku lama: Track pucat dan fill bar tidak tampak (`width = 0`).
       Perbaikan: `PacingProgressBar` fill bar tampil proporsional + `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)`.
       Bukti: `Bottom sheet Rincian Jatah Hari Ini merender bar progres berwarna dengan lebar > 0 saat spentToday > 0` (lulus).

- **Redesain Catat & Edit Transaksi (Selaras FigCraft `02 · Tambah Transaksi` + HugeIcons Tahap 2)**:
  - **FigCraft**: Perbarui `02 · Tambah Transaksi` (`id: 1143`) — hapus segmented tab bar, tambah tombol switch 1-tap ringkas (`Pengeluaran ⇄`) di pojok kanan atas kartu `Nominal`, serta kartu toggle terpadu (`Bayar dari Tabungan` + `Langganan Rutin`) dengan micro-badge `28×28` dan *inset divider* (`D:\Zarva\design\figcraft\exports\money-tracker-02-add.png`).
  - `lib/features/transaction/widgets/amount_hero_input.dart`: Tambah tombol switch 1-tap opsional `onToggleType` (kapsul `Pengeluaran`/`Pemasukan` + `strokeRoundedArrowDataTransferHorizontal`), padatkan padding & pill cepat, ganti ikon clear ke `strokeRoundedCancel01`, serta tambah `Flexible` pada label `Nominal` & `FittedBox` pada pill cepat agar tahan `320px`.
  - `lib/features/transaction/widgets/category_picker.dart`: Ubah dari grid 2 baris menjadi 1 baris *horizontal scroll* (`h=62`) dengan `HugeIcon(style.hugeIcon)` sehingga menghemat ruang vertikal ±`113px`.
  - `lib/features/transaction/widgets/modern_input_field.dart`: Tambah dukungan `hugeIcon` & mode `compact` untuk input catatan ramping (`42px`).
  - `lib/features/transaction/widgets/transaction_options_card.dart` [NEW]: Satukan `Bayar dari Tabungan` (lengkap dengan dropdown `Pilih Tabungan` saat aktif) dan `Langganan Rutin` ke 1 kartu kaca dengan micro-badge `28×28`, *inset hairline divider*, dan `_SlimToggleSwitch` (`38×22`).
  - `lib/features/transaction/widgets/numeric_keyboard.dart`: Tambah `transparentContainer` + `padding` opsional serta migrasi ikon ke `HugeIcons` (`strokeRoundedDeletePutBack`, `strokeRoundedArrowLeft01/Right01`, `strokeRoundedKeyboard`).
  - `lib/features/transaction/screens/add_expense_screen.dart` & `edit_expense_screen.dart`: Hapus `TransactionModeSegment` (`transaction_mode_segment.dart` dihapus), terapkan layout padat + `HugeIcons` (`strokeRoundedArrowLeft02`, `strokeRoundedPencilEdit01`, `strokeRoundedTick02`), tambah `_toggleTransactionType()`, dan perbaiki `addPostFrameCallback` di `AddExpenseScreen` agar memanggil `setState()` saat memuat `_plans`.
  - `test/widgets/transaction_screen_test.dart` [NEW]: Tambah 3 chaos & widget tests (switch 1-tap + reset `Bayar dari Tabungan`, layar sempit `320×640` dengan nominal/goal panjang, serta simulasi kegagalan `FakeHiveService`).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **219/219 lulus (0 failed)**.
  - **Chaos Note — Redesain Catat Transaksi**:
    1. Skenario: `Bayar dari Tabungan` aktif lalu mode dibalik via tombol 1-tap `Pengeluaran ⇄` → `Pemasukan` → `Pengeluaran`.
       Titik gagal: `add_expense_screen.dart:107-118` (`_plans` di-assign tanpa `setState()` di `addPostFrameCallback`) & `_toggleTransactionType()`.
       Perilaku lama: `_plans` telat tampil di frame awal sebelum ada interaksi; risiko state `_payFromSavings` terbawa ke mode pemasukan.
       Perbaikan: `setState()` eksplisit di `addPostFrameCallback` dan reset `_payFromSavings = false`, `_selectedGoal = null` saat flip mode.
       Bukti: `Switch 1-tap membalik Pengeluaran <-> Pemasukan, sinkron kategori, dan mereset Bayar dari Tabungan` (merah sebelum perbaikan `setState`, hijau sesudah).
    2. Skenario: Layar sempit `320×640` dengan nominal `Rp 999.999.999.999` dan nama goal panjang `'Tabungan Dana Darurat Keluarga Jangka Panjang 2026'`.
       Titik gagal: `amount_hero_input.dart` baris header (`Nominal` + pill `Pengeluaran ⇄`).
       Perilaku lama: `RenderFlex overflowed by 13 pixels on the right` pada font metrik lebar/skala teks besar.
       Perbaikan: Bungkus label `Nominal` dengan `Flexible(..., overflow: TextOverflow.ellipsis)` + `SizedBox(width: 8)`, `FittedBox` pada judul `AppBar` dan pill nominal cepat.
       Bukti: `Layar sempit 320x640 dengan nominal besar & nama goal panjang tidak overflow` (merah 13px sebelum, hijau sesudah).
    3. Skenario: Kegagalan penulisan Hive (`FakeHiveService.failAfterWrites = 0`) saat menekan `'Simpan Pengeluaran'`.
       Titik gagal: `add_expense_screen.dart` `_saveExpense()`.
       Perilaku aman: Exception tertangkap, tidak crash, muncul SnackBar `'Gagal menyimpan transaksi. Silakan coba lagi.'`.
       Bukti: `Kegagalan penulisan Hive saat simpan transaksi menampilkan pesan aman tanpa crash` (hijau).

## Recently Completed (2026-11-26) — Fase 3 (Anggaran, Periode & Konsistensi Laporan)

- **Periode & Anggaran**:
  - `lib/utils/period_helper.dart`: tambah `_safePayDay` (clamp `1..31` di semua method) dan `getPeriodKey` (`yyyy-MM-dd`) untuk stempel periode unik.
  - `lib/providers/budget_provider.dart` & `lib/features/plan/widgets/budget_tab.dart`:
    - Perbaiki rumus `weekly` di akhir periode (`remainingWeeks` di-clamp minimal `1.0` agar jatah tidak menggelembung saat sisa hari `< 7`).
    - Samakan `totalSpent`, `totalSpentForPeriod`, dan `spentForCategory` memakai `PeriodHelper.isInPeriod(..., payDay)`.
    - Kunci anti-spam notifikasi sekarang memakai `budget_alert_<kategori>_<periodKey>` dan memeriksa level dari tertinggi ke terendah.
    - Tambah DI opsional `now` & `notify` di constructor untuk chaos test deterministik; perbaiki `progress` saat `dailyAllowance == 0` dan `spentToday > 0`.
- **Konsistensi Operasional `Tabungan` & PDF**:
  - `lib/providers/analysis_provider.dart`: tambah `filteredOperationalIncome` & `filteredOperationalExpenses`; `getMonthlyExpenseTotals` & `getMonthlyIncomeTotals` mengecualikan `Tabungan` secara default.
  - `lib/features/home/widgets/home_hero_card.dart`: selalu gunakan arus kas periode operasional (`getPeriodIncome`/`getPeriodExpenses`), tidak terpengaruh filter search.
  - `lib/features/report/screens/monthly_report_screen.dart` & `monthly_report_detail_screen.dart`: gunakan angka operasional (exclude `Tabungan`) sehingga konsisten dengan potongan Donut Chart.
  - `lib/services/pdf_export_service.dart`: exclude `Tabungan` pada ringkasan periode/kategori/tren bulanan, tambah `sanitizePdfText` untuk karakter non-WinAnsi/emoji, dan ekspos `buildReportBytes`.
- **Chaos Note — Fase 3**:
  1. Skenario: Budget `weekly` tersisa 2 hari di akhir periode, `limitAmount = 0`, sisa jatah `0` dengan belanja hari ini, serta loncatan pemakaian lintas pergantian bulan/periode (`oct` 100% → `nov` 85%).
     Titik gagal: `lib/providers/budget_provider.dart` (`getSmartDailyBudgetInfo`, `checkAndNotify`, `progress`).
     Perilaku lama: Jatah mingguan menggelembung menjadi 3.5x sisa budget, tab Anggaran berbeda hitungan dengan Kartu Jatah Hari Ini saat `periodStartDay > 1`, dan alert bulan lalu memblokir alert 80% di bulan baru.
     Perbaikan: Clamp pembagi mingguan minimal `1.0`, hitung berbasis `periodStartDay`, kunci anti-spam per `periodKey`, dan cek level dari tertinggi.
     Bukti: `test/providers/budget_provider_test.dart` (7 test dengan `FixedClock`).
  2. Skenario: Setor/tarik `Tabungan` dalam laporan bulanan/tahunan/PDF, PDF dengan 0 transaksi, goal `targetAmount = 0`, dan judul transaksi/goal ber-emoji, serta `payDay` di luar rentang (`0`, `-5`, `99`) & batas `00:00:00` / kabisat.
     Titik gagal: `analysis_provider.dart`, `home_hero_card.dart`, `monthly_report_screen.dart`, `pdf_export_service.dart`, `period_helper.dart`.
     Perilaku lama: Setoran tabungan mengotori pengeluaran laporan & PDF, dan emoji pada judul gagal di-encode font Helvetica PDF.
     Perbaikan: Definisi operasional seragam (exclude `Tabungan`), `sanitizePdfText`, dan clamp `payDay`.
     Bukti: `test/providers/analysis_and_pdf_consistency_test.dart` (4 test) & `test/utils/period_helper_test.dart` (+4 test baru).
- **Verifikasi**: `dart analyze` → 0 error, 0 warning (18 info pre-existing); `flutter test` → **194 passed, 0 failed**.
- **Next**: Fase 4 (Platform Android Widget, Performa `SubscriptionService`, `OcrService`, `SpeechService`, `NotificationService`, & Cleanup).

## Recently Completed (2026-11-28)

- **Redesain Rincian Kategori Laporan Bulanan (Varian C — Subtle Depth Bar, Monokrom 60-30-10)**:
  - **FigCraft**: Redesain `Rincian Kategori Card` (`id: 2162`) di `03 · Statistik — Bulanan` (`D:\Zarva\design\figcraft\projects\money-tracker.figcraft`) dengan 1 kartu kaca terpadu, ikon lingkaran putih monokrom (`#141824`), hierarki tipografi 3-tingkat (`15px Bold` nominal, `14px SemiBold` kategori, `11.5px` sub-label & persen), dan Subtle Depth Bar (`D:\Zarva\design\figcraft\exports\money-tracker-03-statistik-rincian.png`).
  - `lib/features/report/widgets/category_breakdown_list.dart`: Tambah `formatCompactRupiah()` dan widget reusable `CategoryDepthRow` (`LayoutBuilder` + `Stack` depth bar proporsional, lingkaran ikon `HugeIcon` monokrom `#141824`, `FittedBox` nominal kanan, tap drill-down `CategoryDetailBottomSheet`). Ubah `ExpenseCategoryBreakdown` menjadi 1 `GlassCard` terpadu dengan aksen Cobalt (#1), Deep Ink (lainnya), dan Merah hanya saat `Over`; migrasi `EmptyCategoryCard` ke `HugeIcon` dan tambah guard `budget.limitAmount > 0` / `NaN`.
  - `lib/features/report/widgets/income_category_breakdown.dart`: Selaraskan `IncomeCategoryBreakdown` ke 1 `GlassCard` terpadu menggunakan `CategoryDepthRow` dengan aksen emerald terkontrol dan `EmptyCategoryCard` `HugeIcon`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`ExpenseCategoryBreakdown` Varian C + state Over + drill-down di `320px`, nilai ekstrem `limitAmount = 0`/`grandTotal = 0`/`NaN` + empty state, dan `IncomeCategoryBreakdown` di `320px` + empty state).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **227/227 lulus (0 failed)**.
  - **Chaos Note — Redesain Rincian Kategori (Varian C)**:
    1. Skenario: `ExpenseCategoryBreakdown` menerima `budget.limitAmount = 0`, `grandTotal = 0`, nominal `double.nan`, dan nominal besar `999.999.999` pada layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (pembagian anggaran & perhitungan lebar `category_depth_fill`).
       Perilaku lama: `spentAmount / budget.limitAmount` saat `limitAmount == 0` menghasilkan `Infinity%`/`NaN%` dan berpotensi error pada `LinearProgressIndicator` / teks.
       Perbaikan: Guard `b.limitAmount.isFinite && b.limitAmount > 0` sebelum mencocokkan budget, sanitasi `NaN`/`Infinite`/`< 0` ke `0.0`, serta clamp lebar depth bar di `CategoryDepthRow`.
       Bukti: `ExpenseCategoryBreakdown tahan nilai ekstrem (limitAmount 0, grandTotal 0, NaN) dan empty state` (lulus).
    2. Skenario: Menampilkan 4 kategori lengkap (Aman, Waspada, `Over +Rp 15rb` `105%`, Tanpa Anggaran `4 transaksi`) dan mengetuk baris untuk drill-down di viewport sempit `320×844`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (`CategoryDepthRow`) & `income_category_breakdown.dart`.
       Perilaku aman: Seluruh teks (`Batas Rp 1jt`, `Over +Rp 15rb`, `105%`, `4 transaksi`) tampil tanpa overflow, 4 depth bar terender dengan lebar `> 0`, dan tap baris membuka `CategoryDetailBottomSheet`.
       Bukti: `ExpenseCategoryBreakdown Varian C: 1 GlassCard, depth bar proporsional, state Over & drill-down aman di 320px` & `IncomeCategoryBreakdown Varian C aman di 320px + empty state` (lulus).

- **Perbaikan Tab Bulanan Statistik (`MonthlySplineCard` Presisi FigCraft + Hapus Double Tab Bar)**:
  - `lib/providers/analysis_provider.dart`: Tambah `getPreviousPeriodOperationalExpenses()` (non-Tabungan) untuk perbandingan penghematan bulan lalu.
  - `lib/features/report/widgets/monthly_spline_card.dart`: Rombak dari Syncfusion default menjadi grafik **Fritsch–Carlson Monotonic Cubic Hermite Spline** via `CustomPaint` + `GestureDetector` (membentang penuh kiri–kanan dengan padding kartu `14px` & `padX = 8px`, 3 garis grid horizontal tipis & samar `alpha 0.35`, garis panduan vertikal dari titik aktif ke sumbu X, pill gelap `Mg X · Rp ...` mengambang di atas titik aktif via `AnimatedAlign`, badge `↓ X% Hemat` / `↑ X% Naik`, tanpa subtitle tambahan di bawah nominal, serta tap interaktif pada `Mg 1..Mg 4`).
  - `lib/features/report/widgets/monthly_donut_card.dart`: Tambah tombol switch 1-tap `onToggleMode` (`[Pengeluaran ⇄]` / `[Pemasukan ⇄]` dengan `strokeRoundedArrowDataTransferHorizontal`) di pojok kanan atas kartu; ganti em dash `—` ke `·`.
  - `lib/features/report/screens/monthly_report_screen.dart` & hapus `report_mode_segment.dart`: Hapus double tab bar `ReportModeSegment` di bagian atas tab Bulanan, teruskan `incomeTotal`, `previousExpenseTotal`, dan `onToggleMode`, serta migrasikan `_showYearPickerSheet` ke `AppGlassSheet`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`MonthlySplineCard` data ekstrem 320px + Hemat/Naik, interaktif tap `Mg 1..Mg 4`, dan switch 1-tap `MonthlyDonutCard` 320px).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **224/224 lulus (0 failed)**.
  - **Chaos Note — Perbaikan Tab Bulanan Statistik**:
    1. Skenario: `MonthlySplineCard` menerima data ekstrem hanya di tepi (`Mg 1` saja atau `Mg 4` saja) dengan nominal ratusan juta di layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (posisi callout pill & kurva spline).
       Perilaku lama: Kurva `SplineAreaSeries` default overshoot & terpotong tepi; pill berada di kanan nominal sehingga mendesak angka utama.
       Perbaikan: Monotonic Cubic Hermite `CustomPaint` tanpa overshoot + `AnimatedAlign` untuk pill gelap di atas titik aktif sehingga tidak pernah terpotong di `Mg 1`/`Mg 4`.
       Bukti: `MonthlySplineCard tahan data ekstrem di 320px (hanya Mg 1 atau Mg 4, nominal besar, Hemat/Naik) tanpa overflow` (lulus).
    2. Skenario: Pengguna mengetuk minggu lain (`Mg 1`) saat puncak awal di `Mg 3`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (`_selectIndex` & `_selectNearest`).
       Perilaku baru: Callout pill, garis vertikal, titik cobalt, dan highlight label X berpindah mulus ke `Mg 1`.
       Bukti: `MonthlySplineCard interaktif: tap label Mg 1..Mg 4 memindahkan callout pill ke minggu terpilih` (lulus).
    3. Skenario: Switch 1-tap `Pengeluaran ↔ Pemasukan` di `MonthlyDonutCard` pada layar `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_donut_card.dart` (header `Row` + `onToggleMode`).
       Perilaku lama: Memakai double tab bar `ReportModeSegment` terpisah di atas layar.
       Perbaikan: Switch 1-tap langsung di pojok kanan kartu kategori tanpa memakan ruang vertikal dan nol overflow di `320px`.
       Bukti: `MonthlyDonutCard tombol switch 1-tap memicu perpindahan Pengeluaran <-> Pemasukan di 320px tanpa overflow` (lulus).

## Recently Completed (2026-11-27)

- **Perbaikan Warna Bar Progres `PacingProgressBar` (Bottom Sheet Jatah Hari Ini & Kartu Jatah)**:
  - `lib/shared/widgets/data_viz_widgets.dart`: Ganti `FractionallySizedBox` (yang menyusut menjadi `width: 0.0` di dalam *loose constraints* `Stack` karena `Container` tidak memiliki ukuran/child eksplisit) menjadi `Container` dengan `width` eksplisit proporsional `math.min(width, math.max(height, width * safeProgress))`, serta tambah parameter opsional `trackColor`.
  - `lib/features/home/widgets/today_budget_card.dart`: Gunakan `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)` pada `PacingProgressBar` di `_BreakdownBottomSheet` agar track kontras di atas latar *frosted glass*.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 2 regression/chaos tests untuk lebar fill bar presisi (`0.5`, `0.01`, `0.0`, `NaN`) dan tampilan bar berwarna di `_BreakdownBottomSheet` saat `spentToday > 0`.
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **221/221 lulus (0 failed)**.
  - **Chaos Note — Perbaikan `PacingProgressBar`**:
    1. Skenario: `PacingProgressBar` dirender pada `progress: 0.5` & `progress: 0.01` di dalam `Stack` (`LayoutBuilder`).
       Titik gagal: `lib/shared/widgets/data_viz_widgets.dart:318-327` (`FractionallySizedBox` + `Container` kosong).
       Perilaku lama: `Container` menyusut ke `width = 0.0` di bawah *loose constraints* `Stack`, sehingga warna bar progres tidak terlihat sama sekali.
       Perbaikan: Hitung lebar eksplisit `math.min(width, math.max(height, width * safeProgress))` ketika `safeProgress > 0 && width > 0`, dan tetap skip render untuk `0.0`/`NaN`.
       Bukti: `PacingProgressBar merender lebar fill berwarna secara presisi (bukan 0px) dan aman di nilai ekstrem` (lulus).
    2. Skenario: Membuka Bottom Sheet Rincian Jatah Hari Ini saat ada pengeluaran hari ini (`spentToday > 0`).
       Titik gagal: `lib/features/home/widgets/today_budget_card.dart:338` (`_BreakdownBottomSheet`).
       Perilaku lama: Track pucat dan fill bar tidak tampak (`width = 0`).
       Perbaikan: `PacingProgressBar` fill bar tampil proporsional + `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)`.
       Bukti: `Bottom sheet Rincian Jatah Hari Ini merender bar progres berwarna dengan lebar > 0 saat spentToday > 0` (lulus).

- **Redesain Catat & Edit Transaksi (Selaras FigCraft `02 · Tambah Transaksi` + HugeIcons Tahap 2)**:
  - **FigCraft**: Perbarui `02 · Tambah Transaksi` (`id: 1143`) — hapus segmented tab bar, tambah tombol switch 1-tap ringkas (`Pengeluaran ⇄`) di pojok kanan atas kartu `Nominal`, serta kartu toggle terpadu (`Bayar dari Tabungan` + `Langganan Rutin`) dengan micro-badge `28×28` dan *inset divider* (`D:\Zarva\design\figcraft\exports\money-tracker-02-add.png`).
  - `lib/features/transaction/widgets/amount_hero_input.dart`: Tambah tombol switch 1-tap opsional `onToggleType` (kapsul `Pengeluaran`/`Pemasukan` + `strokeRoundedArrowDataTransferHorizontal`), padatkan padding & pill cepat, ganti ikon clear ke `strokeRoundedCancel01`, serta tambah `Flexible` pada label `Nominal` & `FittedBox` pada pill cepat agar tahan `320px`.
  - `lib/features/transaction/widgets/category_picker.dart`: Ubah dari grid 2 baris menjadi 1 baris *horizontal scroll* (`h=62`) dengan `HugeIcon(style.hugeIcon)` sehingga menghemat ruang vertikal ±`113px`.
  - `lib/features/transaction/widgets/modern_input_field.dart`: Tambah dukungan `hugeIcon` & mode `compact` untuk input catatan ramping (`42px`).
  - `lib/features/transaction/widgets/transaction_options_card.dart` [NEW]: Satukan `Bayar dari Tabungan` (lengkap dengan dropdown `Pilih Tabungan` saat aktif) dan `Langganan Rutin` ke 1 kartu kaca dengan micro-badge `28×28`, *inset hairline divider*, dan `_SlimToggleSwitch` (`38×22`).
  - `lib/features/transaction/widgets/numeric_keyboard.dart`: Tambah `transparentContainer` + `padding` opsional serta migrasi ikon ke `HugeIcons` (`strokeRoundedDeletePutBack`, `strokeRoundedArrowLeft01/Right01`, `strokeRoundedKeyboard`).
  - `lib/features/transaction/screens/add_expense_screen.dart` & `edit_expense_screen.dart`: Hapus `TransactionModeSegment` (`transaction_mode_segment.dart` dihapus), terapkan layout padat + `HugeIcons` (`strokeRoundedArrowLeft02`, `strokeRoundedPencilEdit01`, `strokeRoundedTick02`), tambah `_toggleTransactionType()`, dan perbaiki `addPostFrameCallback` di `AddExpenseScreen` agar memanggil `setState()` saat memuat `_plans`.
  - `test/widgets/transaction_screen_test.dart` [NEW]: Tambah 3 chaos & widget tests (switch 1-tap + reset `Bayar dari Tabungan`, layar sempit `320×640` dengan nominal/goal panjang, serta simulasi kegagalan `FakeHiveService`).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **219/219 lulus (0 failed)**.
  - **Chaos Note — Redesain Catat Transaksi**:
    1. Skenario: `Bayar dari Tabungan` aktif lalu mode dibalik via tombol 1-tap `Pengeluaran ⇄` → `Pemasukan` → `Pengeluaran`.
       Titik gagal: `add_expense_screen.dart:107-118` (`_plans` di-assign tanpa `setState()` di `addPostFrameCallback`) & `_toggleTransactionType()`.
       Perilaku lama: `_plans` telat tampil di frame awal sebelum ada interaksi; risiko state `_payFromSavings` terbawa ke mode pemasukan.
       Perbaikan: `setState()` eksplisit di `addPostFrameCallback` dan reset `_payFromSavings = false`, `_selectedGoal = null` saat flip mode.
       Bukti: `Switch 1-tap membalik Pengeluaran <-> Pemasukan, sinkron kategori, dan mereset Bayar dari Tabungan` (merah sebelum perbaikan `setState`, hijau sesudah).
    2. Skenario: Layar sempit `320×640` dengan nominal `Rp 999.999.999.999` dan nama goal panjang `'Tabungan Dana Darurat Keluarga Jangka Panjang 2026'`.
       Titik gagal: `amount_hero_input.dart` baris header (`Nominal` + pill `Pengeluaran ⇄`).
       Perilaku lama: `RenderFlex overflowed by 13 pixels on the right` pada font metrik lebar/skala teks besar.
       Perbaikan: Bungkus label `Nominal` dengan `Flexible(..., overflow: TextOverflow.ellipsis)` + `SizedBox(width: 8)`, `FittedBox` pada judul `AppBar` dan pill nominal cepat.
       Bukti: `Layar sempit 320x640 dengan nominal besar & nama goal panjang tidak overflow` (merah 13px sebelum, hijau sesudah).
    3. Skenario: Kegagalan penulisan Hive (`FakeHiveService.failAfterWrites = 0`) saat menekan `'Simpan Pengeluaran'`.
       Titik gagal: `add_expense_screen.dart` `_saveExpense()`.
       Perilaku aman: Exception tertangkap, tidak crash, muncul SnackBar `'Gagal menyimpan transaksi. Silakan coba lagi.'`.
       Bukti: `Kegagalan penulisan Hive saat simpan transaksi menampilkan pesan aman tanpa crash` (hijau).

## Recently Completed (2026-11-26) — Fase 4 (Platform, Performa & Cleanup)

- **Home Widget Flutter & Android Kotlin**:
  - `lib/providers/recent_widget_provider.dart` & `lib/providers/expense_provider.dart`: tambah `buildPayload(...)` sehingga `periodExpenses` mengirim pengeluaran operasional periode (bukan saldo bersih `balance`) dan maks 10 transaksi terbaru.
  - `android/.../QuickRecentWidget.kt`: panggil `notifyAppWidgetViewDataChanged` agar `ListView` selalu refresh dan hapus `setEmptyView` yang menunjuk ke dirinya sendiri.
  - `android/.../QuickRecentWidgetService.kt`: pakai `optJSONObject(position)` agar aman dari elemen JSON tidak valid.
  - `android/.../QuickActionWidget.kt`: tambah `safeParseColor` (try/catch fallback) dan `Uri.encode(cat)` pada deep link.
- **Performa & Stabilitas Layanan**:
  - `lib/services/subscription_service.dart` & `expense_provider.dart`: optimasi `detectSubscriptions` dari `O(n²)` ke bucketing `O(n)` + fuzzy merge dengan *length-ratio pruning*, serta simpan ke Hive hanya saat ada langganan baru.
  - `lib/services/ocr_service.dart` & `lib/utils/receipt_parser.dart`: offload preprocessing ke `compute()`, tutup `DocumentScanner` di `finally`, hapus file temp di `finally`, guard gambar `0×0` pada `ensureMinWidth` & `adaptiveThreshold`, dan bersihkan dead branch di `ReceiptParser`.
  - `lib/services/speech_service.dart`, `voice_transaction_service.dart`, & `main_screen.dart`: hubungkan `onError` & `onStatus` di `SpeechToText.initialize()`, pakai `Uuid().v4()`, dan simpan multi-transaksi suara via batch atomik `addAllExpenses` dengan error handling ramah pengguna.
  - `lib/services/notification_service.dart`: tambah `resolveReminderNotificationId` & `resolveBudgetAlertNotificationId` untuk menghilangkan double-offset ID serta bersihkan legacy ID saat cancel.
- **Cleanup Dead Code & Sinkronisasi Dokumen**:
  - Hapus 10 file dead code legacy STT (`lib/utils/parser_constants.dart` dan 9 file di `lib/utils/keywords/`) serta getter mati `totalSavingsAllTime`/`totalSavings` di `analysis_provider.dart`.
  - Perbarui `.agents/rules/project-context.md` dan `AGENTS.md` (tetap di `.gitignore`).
- **Chaos Note — Fase 4**:
  1. Skenario: Beban 3.000 transaksi pada deteksi langganan, serta simpan multi-transaksi suara saat Hive gagal menulis (`failAfterWrites = 0`).
     Titik gagal: `subscription_service.dart`, `voice_transaction_service.dart`, `main_screen.dart`.
     Perilaku lama: Loop `O(n²)` pada tiap `loadExpenses()`; loop `addExpense` satu per satu meninggalkan transaksi parsial jika salah satu gagal.
     Perbaikan: Bucketing `O(n)` + pruning, batch atomik `addAllExpenses`, dan `Uuid().v4()`.
     Bukti: `test/services/subscription_service_test.dart` (`3.000 transaksi selesai cepat...`) & `test/services/platform_and_ocr_chaos_test.dart` (`Voice batch atomik (chaos)`).
  2. Skenario: Gambar OCR berdimensi `0×0`, `periodExpenses` widget berisi pemasukan + tabungan, dan double-offset ID notifikasi (`101` menjadi `201`, `200` menjadi `400`).
     Titik gagal: `ocr_service.dart`, `recent_widget_provider.dart`, `notification_service.dart`.
     Perilaku lama: Pembagian nol di `adaptiveThreshold`, widget menampilkan `balance` di kolom pengeluaran, dan ID notifikasi keluar dari rentang 100–199.
     Perbaikan: Guard dimensi `0×0`, `RecentWidgetProvider.buildPayload`, dan resolver ID tanpa double-offset.
     Bukti: `test/services/platform_and_ocr_chaos_test.dart`.
- **Verifikasi**: `dart analyze` → 0 error, 0 warning (16 info pre-existing); `flutter test` → **201 passed, 0 failed**.
- **Status Roadmap**: Seluruh fase audit & chaos engineering (Fase 0, 1B, 2, 3, 4) selesai 100%.


## Recently Completed (2026-11-28)

- **Redesain Rincian Kategori Laporan Bulanan (Varian C — Subtle Depth Bar, Monokrom 60-30-10)**:
  - **FigCraft**: Redesain `Rincian Kategori Card` (`id: 2162`) di `03 · Statistik — Bulanan` (`D:\Zarva\design\figcraft\projects\money-tracker.figcraft`) dengan 1 kartu kaca terpadu, ikon lingkaran putih monokrom (`#141824`), hierarki tipografi 3-tingkat (`15px Bold` nominal, `14px SemiBold` kategori, `11.5px` sub-label & persen), dan Subtle Depth Bar (`D:\Zarva\design\figcraft\exports\money-tracker-03-statistik-rincian.png`).
  - `lib/features/report/widgets/category_breakdown_list.dart`: Tambah `formatCompactRupiah()` dan widget reusable `CategoryDepthRow` (`LayoutBuilder` + `Stack` depth bar proporsional, lingkaran ikon `HugeIcon` monokrom `#141824`, `FittedBox` nominal kanan, tap drill-down `CategoryDetailBottomSheet`). Ubah `ExpenseCategoryBreakdown` menjadi 1 `GlassCard` terpadu dengan aksen Cobalt (#1), Deep Ink (lainnya), dan Merah hanya saat `Over`; migrasi `EmptyCategoryCard` ke `HugeIcon` dan tambah guard `budget.limitAmount > 0` / `NaN`.
  - `lib/features/report/widgets/income_category_breakdown.dart`: Selaraskan `IncomeCategoryBreakdown` ke 1 `GlassCard` terpadu menggunakan `CategoryDepthRow` dengan aksen emerald terkontrol dan `EmptyCategoryCard` `HugeIcon`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`ExpenseCategoryBreakdown` Varian C + state Over + drill-down di `320px`, nilai ekstrem `limitAmount = 0`/`grandTotal = 0`/`NaN` + empty state, dan `IncomeCategoryBreakdown` di `320px` + empty state).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **227/227 lulus (0 failed)**.
  - **Chaos Note — Redesain Rincian Kategori (Varian C)**:
    1. Skenario: `ExpenseCategoryBreakdown` menerima `budget.limitAmount = 0`, `grandTotal = 0`, nominal `double.nan`, dan nominal besar `999.999.999` pada layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (pembagian anggaran & perhitungan lebar `category_depth_fill`).
       Perilaku lama: `spentAmount / budget.limitAmount` saat `limitAmount == 0` menghasilkan `Infinity%`/`NaN%` dan berpotensi error pada `LinearProgressIndicator` / teks.
       Perbaikan: Guard `b.limitAmount.isFinite && b.limitAmount > 0` sebelum mencocokkan budget, sanitasi `NaN`/`Infinite`/`< 0` ke `0.0`, serta clamp lebar depth bar di `CategoryDepthRow`.
       Bukti: `ExpenseCategoryBreakdown tahan nilai ekstrem (limitAmount 0, grandTotal 0, NaN) dan empty state` (lulus).
    2. Skenario: Menampilkan 4 kategori lengkap (Aman, Waspada, `Over +Rp 15rb` `105%`, Tanpa Anggaran `4 transaksi`) dan mengetuk baris untuk drill-down di viewport sempit `320×844`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (`CategoryDepthRow`) & `income_category_breakdown.dart`.
       Perilaku aman: Seluruh teks (`Batas Rp 1jt`, `Over +Rp 15rb`, `105%`, `4 transaksi`) tampil tanpa overflow, 4 depth bar terender dengan lebar `> 0`, dan tap baris membuka `CategoryDetailBottomSheet`.
       Bukti: `ExpenseCategoryBreakdown Varian C: 1 GlassCard, depth bar proporsional, state Over & drill-down aman di 320px` & `IncomeCategoryBreakdown Varian C aman di 320px + empty state` (lulus).

- **Perbaikan Tab Bulanan Statistik (`MonthlySplineCard` Presisi FigCraft + Hapus Double Tab Bar)**:
  - `lib/providers/analysis_provider.dart`: Tambah `getPreviousPeriodOperationalExpenses()` (non-Tabungan) untuk perbandingan penghematan bulan lalu.
  - `lib/features/report/widgets/monthly_spline_card.dart`: Rombak dari Syncfusion default menjadi grafik **Fritsch–Carlson Monotonic Cubic Hermite Spline** via `CustomPaint` + `GestureDetector` (membentang penuh kiri–kanan dengan padding kartu `14px` & `padX = 8px`, 3 garis grid horizontal tipis & samar `alpha 0.35`, garis panduan vertikal dari titik aktif ke sumbu X, pill gelap `Mg X · Rp ...` mengambang di atas titik aktif via `AnimatedAlign`, badge `↓ X% Hemat` / `↑ X% Naik`, tanpa subtitle tambahan di bawah nominal, serta tap interaktif pada `Mg 1..Mg 4`).
  - `lib/features/report/widgets/monthly_donut_card.dart`: Tambah tombol switch 1-tap `onToggleMode` (`[Pengeluaran ⇄]` / `[Pemasukan ⇄]` dengan `strokeRoundedArrowDataTransferHorizontal`) di pojok kanan atas kartu; ganti em dash `—` ke `·`.
  - `lib/features/report/screens/monthly_report_screen.dart` & hapus `report_mode_segment.dart`: Hapus double tab bar `ReportModeSegment` di bagian atas tab Bulanan, teruskan `incomeTotal`, `previousExpenseTotal`, dan `onToggleMode`, serta migrasikan `_showYearPickerSheet` ke `AppGlassSheet`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`MonthlySplineCard` data ekstrem 320px + Hemat/Naik, interaktif tap `Mg 1..Mg 4`, dan switch 1-tap `MonthlyDonutCard` 320px).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **224/224 lulus (0 failed)**.
  - **Chaos Note — Perbaikan Tab Bulanan Statistik**:
    1. Skenario: `MonthlySplineCard` menerima data ekstrem hanya di tepi (`Mg 1` saja atau `Mg 4` saja) dengan nominal ratusan juta di layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (posisi callout pill & kurva spline).
       Perilaku lama: Kurva `SplineAreaSeries` default overshoot & terpotong tepi; pill berada di kanan nominal sehingga mendesak angka utama.
       Perbaikan: Monotonic Cubic Hermite `CustomPaint` tanpa overshoot + `AnimatedAlign` untuk pill gelap di atas titik aktif sehingga tidak pernah terpotong di `Mg 1`/`Mg 4`.
       Bukti: `MonthlySplineCard tahan data ekstrem di 320px (hanya Mg 1 atau Mg 4, nominal besar, Hemat/Naik) tanpa overflow` (lulus).
    2. Skenario: Pengguna mengetuk minggu lain (`Mg 1`) saat puncak awal di `Mg 3`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (`_selectIndex` & `_selectNearest`).
       Perilaku baru: Callout pill, garis vertikal, titik cobalt, dan highlight label X berpindah mulus ke `Mg 1`.
       Bukti: `MonthlySplineCard interaktif: tap label Mg 1..Mg 4 memindahkan callout pill ke minggu terpilih` (lulus).
    3. Skenario: Switch 1-tap `Pengeluaran ↔ Pemasukan` di `MonthlyDonutCard` pada layar `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_donut_card.dart` (header `Row` + `onToggleMode`).
       Perilaku lama: Memakai double tab bar `ReportModeSegment` terpisah di atas layar.
       Perbaikan: Switch 1-tap langsung di pojok kanan kartu kategori tanpa memakan ruang vertikal dan nol overflow di `320px`.
       Bukti: `MonthlyDonutCard tombol switch 1-tap memicu perpindahan Pengeluaran <-> Pemasukan di 320px tanpa overflow` (lulus).

## Recently Completed (2026-11-27)

- **Perbaikan Warna Bar Progres `PacingProgressBar` (Bottom Sheet Jatah Hari Ini & Kartu Jatah)**:
  - `lib/shared/widgets/data_viz_widgets.dart`: Ganti `FractionallySizedBox` (yang menyusut menjadi `width: 0.0` di dalam *loose constraints* `Stack` karena `Container` tidak memiliki ukuran/child eksplisit) menjadi `Container` dengan `width` eksplisit proporsional `math.min(width, math.max(height, width * safeProgress))`, serta tambah parameter opsional `trackColor`.
  - `lib/features/home/widgets/today_budget_card.dart`: Gunakan `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)` pada `PacingProgressBar` di `_BreakdownBottomSheet` agar track kontras di atas latar *frosted glass*.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 2 regression/chaos tests untuk lebar fill bar presisi (`0.5`, `0.01`, `0.0`, `NaN`) dan tampilan bar berwarna di `_BreakdownBottomSheet` saat `spentToday > 0`.
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **221/221 lulus (0 failed)**.
  - **Chaos Note — Perbaikan `PacingProgressBar`**:
    1. Skenario: `PacingProgressBar` dirender pada `progress: 0.5` & `progress: 0.01` di dalam `Stack` (`LayoutBuilder`).
       Titik gagal: `lib/shared/widgets/data_viz_widgets.dart:318-327` (`FractionallySizedBox` + `Container` kosong).
       Perilaku lama: `Container` menyusut ke `width = 0.0` di bawah *loose constraints* `Stack`, sehingga warna bar progres tidak terlihat sama sekali.
       Perbaikan: Hitung lebar eksplisit `math.min(width, math.max(height, width * safeProgress))` ketika `safeProgress > 0 && width > 0`, dan tetap skip render untuk `0.0`/`NaN`.
       Bukti: `PacingProgressBar merender lebar fill berwarna secara presisi (bukan 0px) dan aman di nilai ekstrem` (lulus).
    2. Skenario: Membuka Bottom Sheet Rincian Jatah Hari Ini saat ada pengeluaran hari ini (`spentToday > 0`).
       Titik gagal: `lib/features/home/widgets/today_budget_card.dart:338` (`_BreakdownBottomSheet`).
       Perilaku lama: Track pucat dan fill bar tidak tampak (`width = 0`).
       Perbaikan: `PacingProgressBar` fill bar tampil proporsional + `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)`.
       Bukti: `Bottom sheet Rincian Jatah Hari Ini merender bar progres berwarna dengan lebar > 0 saat spentToday > 0` (lulus).

- **Redesain Catat & Edit Transaksi (Selaras FigCraft `02 · Tambah Transaksi` + HugeIcons Tahap 2)**:
  - **FigCraft**: Perbarui `02 · Tambah Transaksi` (`id: 1143`) — hapus segmented tab bar, tambah tombol switch 1-tap ringkas (`Pengeluaran ⇄`) di pojok kanan atas kartu `Nominal`, serta kartu toggle terpadu (`Bayar dari Tabungan` + `Langganan Rutin`) dengan micro-badge `28×28` dan *inset divider* (`D:\Zarva\design\figcraft\exports\money-tracker-02-add.png`).
  - `lib/features/transaction/widgets/amount_hero_input.dart`: Tambah tombol switch 1-tap opsional `onToggleType` (kapsul `Pengeluaran`/`Pemasukan` + `strokeRoundedArrowDataTransferHorizontal`), padatkan padding & pill cepat, ganti ikon clear ke `strokeRoundedCancel01`, serta tambah `Flexible` pada label `Nominal` & `FittedBox` pada pill cepat agar tahan `320px`.
  - `lib/features/transaction/widgets/category_picker.dart`: Ubah dari grid 2 baris menjadi 1 baris *horizontal scroll* (`h=62`) dengan `HugeIcon(style.hugeIcon)` sehingga menghemat ruang vertikal ±`113px`.
  - `lib/features/transaction/widgets/modern_input_field.dart`: Tambah dukungan `hugeIcon` & mode `compact` untuk input catatan ramping (`42px`).
  - `lib/features/transaction/widgets/transaction_options_card.dart` [NEW]: Satukan `Bayar dari Tabungan` (lengkap dengan dropdown `Pilih Tabungan` saat aktif) dan `Langganan Rutin` ke 1 kartu kaca dengan micro-badge `28×28`, *inset hairline divider*, dan `_SlimToggleSwitch` (`38×22`).
  - `lib/features/transaction/widgets/numeric_keyboard.dart`: Tambah `transparentContainer` + `padding` opsional serta migrasi ikon ke `HugeIcons` (`strokeRoundedDeletePutBack`, `strokeRoundedArrowLeft01/Right01`, `strokeRoundedKeyboard`).
  - `lib/features/transaction/screens/add_expense_screen.dart` & `edit_expense_screen.dart`: Hapus `TransactionModeSegment` (`transaction_mode_segment.dart` dihapus), terapkan layout padat + `HugeIcons` (`strokeRoundedArrowLeft02`, `strokeRoundedPencilEdit01`, `strokeRoundedTick02`), tambah `_toggleTransactionType()`, dan perbaiki `addPostFrameCallback` di `AddExpenseScreen` agar memanggil `setState()` saat memuat `_plans`.
  - `test/widgets/transaction_screen_test.dart` [NEW]: Tambah 3 chaos & widget tests (switch 1-tap + reset `Bayar dari Tabungan`, layar sempit `320×640` dengan nominal/goal panjang, serta simulasi kegagalan `FakeHiveService`).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **219/219 lulus (0 failed)**.
  - **Chaos Note — Redesain Catat Transaksi**:
    1. Skenario: `Bayar dari Tabungan` aktif lalu mode dibalik via tombol 1-tap `Pengeluaran ⇄` → `Pemasukan` → `Pengeluaran`.
       Titik gagal: `add_expense_screen.dart:107-118` (`_plans` di-assign tanpa `setState()` di `addPostFrameCallback`) & `_toggleTransactionType()`.
       Perilaku lama: `_plans` telat tampil di frame awal sebelum ada interaksi; risiko state `_payFromSavings` terbawa ke mode pemasukan.
       Perbaikan: `setState()` eksplisit di `addPostFrameCallback` dan reset `_payFromSavings = false`, `_selectedGoal = null` saat flip mode.
       Bukti: `Switch 1-tap membalik Pengeluaran <-> Pemasukan, sinkron kategori, dan mereset Bayar dari Tabungan` (merah sebelum perbaikan `setState`, hijau sesudah).
    2. Skenario: Layar sempit `320×640` dengan nominal `Rp 999.999.999.999` dan nama goal panjang `'Tabungan Dana Darurat Keluarga Jangka Panjang 2026'`.
       Titik gagal: `amount_hero_input.dart` baris header (`Nominal` + pill `Pengeluaran ⇄`).
       Perilaku lama: `RenderFlex overflowed by 13 pixels on the right` pada font metrik lebar/skala teks besar.
       Perbaikan: Bungkus label `Nominal` dengan `Flexible(..., overflow: TextOverflow.ellipsis)` + `SizedBox(width: 8)`, `FittedBox` pada judul `AppBar` dan pill nominal cepat.
       Bukti: `Layar sempit 320x640 dengan nominal besar & nama goal panjang tidak overflow` (merah 13px sebelum, hijau sesudah).
    3. Skenario: Kegagalan penulisan Hive (`FakeHiveService.failAfterWrites = 0`) saat menekan `'Simpan Pengeluaran'`.
       Titik gagal: `add_expense_screen.dart` `_saveExpense()`.
       Perilaku aman: Exception tertangkap, tidak crash, muncul SnackBar `'Gagal menyimpan transaksi. Silakan coba lagi.'`.
       Bukti: `Kegagalan penulisan Hive saat simpan transaksi menampilkan pesan aman tanpa crash` (hijau).

## Recently Completed (2026-11-26) — Redesain UI di FigCraft (`money-tracker.figcraft`)

- **File Desain Baru**: `D:\Zarva\design\figcraft\projects\money-tracker.figcraft` (`Adulaga.figcraft` tidak disentuh).
- **Sistem Visual**: Adaptasi *Soft Glassmorphism Fintech* (`DESIGN.md`) ke fitur asli `money_tracker`:
  - Kanvas **Pastel Mesh** (`#F4F5F8` + Lilac, Sky, Mint, Blush), permukaan *frosted glass*, **Plus Jakarta Sans** (`tnum` aktif).
  - **Varian A — Center Elevated Halo Voice FAB**: Floating Glass Dock (`2 · FAB · 2`) dengan Hero Voice FAB (`#222325`) + *micro mic badge* yang mempertahankan gesture **Tap (`+` Sheet)** dan **Tahan (`Voice STT` + geser atas untuk batal)**.
- **Cakupan Artboard (3 Halaman, 11 Layar/Sheet)**:
  - `01 · Design System`: Mesh swatches, Color/Glass/Semantic tokens, Typography scale, 3 state Voice FAB + Floating Dock, Component Kit.
  - `02 · Core Screens`: `01 Beranda`, `02 Tambah Transaksi`, `03 Statistik`, `04 Rencana — Anggaran`, `05 Rencana — Target Impian`, `06 Pengaturan`.
  - `03 · Key Flows & Sheets`: `07 Add Transaction Sheet`, `08 Voice Recording Overlay`, `09 Scan Struk (OCR)`, `10 Overspend Bottom Sheet`, `11 Detail Transaksi Sheet`.
- **Verifikasi**: `file.fontReport` (`Plus Jakarta Sans` tersedia, 0 missing) dan inspeksi visual seluruh ekspor PNG di `D:\Zarva\design\figcraft\exports\money-tracker-*.png`.
- **Next**: Tinjau desain di FigCraft; jika disetujui, lanjutkan implementasi tema & UI ke Flutter secara bertahap.

- **Revisi v2 FigCraft (`60 · 30 · 10` Electric Cobalt)**:
  - Mengganti palet v1 ke identitas warna orisinal **Racikan C**: `60%` Ivory Fog (`#F6F7FA`) + Glass, `30%` Deep Ink (`#141824`), `10% Loud` Electric Cobalt (`#2563FF`).
  - Memperkaya visualisasi grafik & memangkas teks: `03 Statistik Bulanan` (Spline Area + tooltip, Thick Donut + mini-bars, Wealth Split Bar), layar baru `03B Statistik Tahunan` (Dual Rounded Bar 6 bulan + Dark Ink Savings Sparkline), `04 Rencana Anggaran` (Semi-Circular Arc Gauge 180° + pacing markers), `05 Target Impian` (Dark Hero Composition Bar + Radial Progress Rings), `06 Pengaturan` (ikon squircle di setiap baris), plus penyelarasan `01 Design System` & `03 Key Flows`.
  - Seluruh PNG `scale: 2` di `D:\Zarva\design\figcraft\exports\` telah diinspeksi visual dan diperbaiki alignment micro-icon FAB.


## Recently Completed (2026-11-28)

- **Redesain Rincian Kategori Laporan Bulanan (Varian C — Subtle Depth Bar, Monokrom 60-30-10)**:
  - **FigCraft**: Redesain `Rincian Kategori Card` (`id: 2162`) di `03 · Statistik — Bulanan` (`D:\Zarva\design\figcraft\projects\money-tracker.figcraft`) dengan 1 kartu kaca terpadu, ikon lingkaran putih monokrom (`#141824`), hierarki tipografi 3-tingkat (`15px Bold` nominal, `14px SemiBold` kategori, `11.5px` sub-label & persen), dan Subtle Depth Bar (`D:\Zarva\design\figcraft\exports\money-tracker-03-statistik-rincian.png`).
  - `lib/features/report/widgets/category_breakdown_list.dart`: Tambah `formatCompactRupiah()` dan widget reusable `CategoryDepthRow` (`LayoutBuilder` + `Stack` depth bar proporsional, lingkaran ikon `HugeIcon` monokrom `#141824`, `FittedBox` nominal kanan, tap drill-down `CategoryDetailBottomSheet`). Ubah `ExpenseCategoryBreakdown` menjadi 1 `GlassCard` terpadu dengan aksen Cobalt (#1), Deep Ink (lainnya), dan Merah hanya saat `Over`; migrasi `EmptyCategoryCard` ke `HugeIcon` dan tambah guard `budget.limitAmount > 0` / `NaN`.
  - `lib/features/report/widgets/income_category_breakdown.dart`: Selaraskan `IncomeCategoryBreakdown` ke 1 `GlassCard` terpadu menggunakan `CategoryDepthRow` dengan aksen emerald terkontrol dan `EmptyCategoryCard` `HugeIcon`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`ExpenseCategoryBreakdown` Varian C + state Over + drill-down di `320px`, nilai ekstrem `limitAmount = 0`/`grandTotal = 0`/`NaN` + empty state, dan `IncomeCategoryBreakdown` di `320px` + empty state).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **227/227 lulus (0 failed)**.
  - **Chaos Note — Redesain Rincian Kategori (Varian C)**:
    1. Skenario: `ExpenseCategoryBreakdown` menerima `budget.limitAmount = 0`, `grandTotal = 0`, nominal `double.nan`, dan nominal besar `999.999.999` pada layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (pembagian anggaran & perhitungan lebar `category_depth_fill`).
       Perilaku lama: `spentAmount / budget.limitAmount` saat `limitAmount == 0` menghasilkan `Infinity%`/`NaN%` dan berpotensi error pada `LinearProgressIndicator` / teks.
       Perbaikan: Guard `b.limitAmount.isFinite && b.limitAmount > 0` sebelum mencocokkan budget, sanitasi `NaN`/`Infinite`/`< 0` ke `0.0`, serta clamp lebar depth bar di `CategoryDepthRow`.
       Bukti: `ExpenseCategoryBreakdown tahan nilai ekstrem (limitAmount 0, grandTotal 0, NaN) dan empty state` (lulus).
    2. Skenario: Menampilkan 4 kategori lengkap (Aman, Waspada, `Over +Rp 15rb` `105%`, Tanpa Anggaran `4 transaksi`) dan mengetuk baris untuk drill-down di viewport sempit `320×844`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (`CategoryDepthRow`) & `income_category_breakdown.dart`.
       Perilaku aman: Seluruh teks (`Batas Rp 1jt`, `Over +Rp 15rb`, `105%`, `4 transaksi`) tampil tanpa overflow, 4 depth bar terender dengan lebar `> 0`, dan tap baris membuka `CategoryDetailBottomSheet`.
       Bukti: `ExpenseCategoryBreakdown Varian C: 1 GlassCard, depth bar proporsional, state Over & drill-down aman di 320px` & `IncomeCategoryBreakdown Varian C aman di 320px + empty state` (lulus).

- **Perbaikan Tab Bulanan Statistik (`MonthlySplineCard` Presisi FigCraft + Hapus Double Tab Bar)**:
  - `lib/providers/analysis_provider.dart`: Tambah `getPreviousPeriodOperationalExpenses()` (non-Tabungan) untuk perbandingan penghematan bulan lalu.
  - `lib/features/report/widgets/monthly_spline_card.dart`: Rombak dari Syncfusion default menjadi grafik **Fritsch–Carlson Monotonic Cubic Hermite Spline** via `CustomPaint` + `GestureDetector` (membentang penuh kiri–kanan dengan padding kartu `14px` & `padX = 8px`, 3 garis grid horizontal tipis & samar `alpha 0.35`, garis panduan vertikal dari titik aktif ke sumbu X, pill gelap `Mg X · Rp ...` mengambang di atas titik aktif via `AnimatedAlign`, badge `↓ X% Hemat` / `↑ X% Naik`, tanpa subtitle tambahan di bawah nominal, serta tap interaktif pada `Mg 1..Mg 4`).
  - `lib/features/report/widgets/monthly_donut_card.dart`: Tambah tombol switch 1-tap `onToggleMode` (`[Pengeluaran ⇄]` / `[Pemasukan ⇄]` dengan `strokeRoundedArrowDataTransferHorizontal`) di pojok kanan atas kartu; ganti em dash `—` ke `·`.
  - `lib/features/report/screens/monthly_report_screen.dart` & hapus `report_mode_segment.dart`: Hapus double tab bar `ReportModeSegment` di bagian atas tab Bulanan, teruskan `incomeTotal`, `previousExpenseTotal`, dan `onToggleMode`, serta migrasikan `_showYearPickerSheet` ke `AppGlassSheet`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`MonthlySplineCard` data ekstrem 320px + Hemat/Naik, interaktif tap `Mg 1..Mg 4`, dan switch 1-tap `MonthlyDonutCard` 320px).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **224/224 lulus (0 failed)**.
  - **Chaos Note — Perbaikan Tab Bulanan Statistik**:
    1. Skenario: `MonthlySplineCard` menerima data ekstrem hanya di tepi (`Mg 1` saja atau `Mg 4` saja) dengan nominal ratusan juta di layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (posisi callout pill & kurva spline).
       Perilaku lama: Kurva `SplineAreaSeries` default overshoot & terpotong tepi; pill berada di kanan nominal sehingga mendesak angka utama.
       Perbaikan: Monotonic Cubic Hermite `CustomPaint` tanpa overshoot + `AnimatedAlign` untuk pill gelap di atas titik aktif sehingga tidak pernah terpotong di `Mg 1`/`Mg 4`.
       Bukti: `MonthlySplineCard tahan data ekstrem di 320px (hanya Mg 1 atau Mg 4, nominal besar, Hemat/Naik) tanpa overflow` (lulus).
    2. Skenario: Pengguna mengetuk minggu lain (`Mg 1`) saat puncak awal di `Mg 3`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (`_selectIndex` & `_selectNearest`).
       Perilaku baru: Callout pill, garis vertikal, titik cobalt, dan highlight label X berpindah mulus ke `Mg 1`.
       Bukti: `MonthlySplineCard interaktif: tap label Mg 1..Mg 4 memindahkan callout pill ke minggu terpilih` (lulus).
    3. Skenario: Switch 1-tap `Pengeluaran ↔ Pemasukan` di `MonthlyDonutCard` pada layar `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_donut_card.dart` (header `Row` + `onToggleMode`).
       Perilaku lama: Memakai double tab bar `ReportModeSegment` terpisah di atas layar.
       Perbaikan: Switch 1-tap langsung di pojok kanan kartu kategori tanpa memakan ruang vertikal dan nol overflow di `320px`.
       Bukti: `MonthlyDonutCard tombol switch 1-tap memicu perpindahan Pengeluaran <-> Pemasukan di 320px tanpa overflow` (lulus).

## Recently Completed (2026-11-27)

- **Perbaikan Warna Bar Progres `PacingProgressBar` (Bottom Sheet Jatah Hari Ini & Kartu Jatah)**:
  - `lib/shared/widgets/data_viz_widgets.dart`: Ganti `FractionallySizedBox` (yang menyusut menjadi `width: 0.0` di dalam *loose constraints* `Stack` karena `Container` tidak memiliki ukuran/child eksplisit) menjadi `Container` dengan `width` eksplisit proporsional `math.min(width, math.max(height, width * safeProgress))`, serta tambah parameter opsional `trackColor`.
  - `lib/features/home/widgets/today_budget_card.dart`: Gunakan `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)` pada `PacingProgressBar` di `_BreakdownBottomSheet` agar track kontras di atas latar *frosted glass*.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 2 regression/chaos tests untuk lebar fill bar presisi (`0.5`, `0.01`, `0.0`, `NaN`) dan tampilan bar berwarna di `_BreakdownBottomSheet` saat `spentToday > 0`.
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **221/221 lulus (0 failed)**.
  - **Chaos Note — Perbaikan `PacingProgressBar`**:
    1. Skenario: `PacingProgressBar` dirender pada `progress: 0.5` & `progress: 0.01` di dalam `Stack` (`LayoutBuilder`).
       Titik gagal: `lib/shared/widgets/data_viz_widgets.dart:318-327` (`FractionallySizedBox` + `Container` kosong).
       Perilaku lama: `Container` menyusut ke `width = 0.0` di bawah *loose constraints* `Stack`, sehingga warna bar progres tidak terlihat sama sekali.
       Perbaikan: Hitung lebar eksplisit `math.min(width, math.max(height, width * safeProgress))` ketika `safeProgress > 0 && width > 0`, dan tetap skip render untuk `0.0`/`NaN`.
       Bukti: `PacingProgressBar merender lebar fill berwarna secara presisi (bukan 0px) dan aman di nilai ekstrem` (lulus).
    2. Skenario: Membuka Bottom Sheet Rincian Jatah Hari Ini saat ada pengeluaran hari ini (`spentToday > 0`).
       Titik gagal: `lib/features/home/widgets/today_budget_card.dart:338` (`_BreakdownBottomSheet`).
       Perilaku lama: Track pucat dan fill bar tidak tampak (`width = 0`).
       Perbaikan: `PacingProgressBar` fill bar tampil proporsional + `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)`.
       Bukti: `Bottom sheet Rincian Jatah Hari Ini merender bar progres berwarna dengan lebar > 0 saat spentToday > 0` (lulus).

- **Redesain Catat & Edit Transaksi (Selaras FigCraft `02 · Tambah Transaksi` + HugeIcons Tahap 2)**:
  - **FigCraft**: Perbarui `02 · Tambah Transaksi` (`id: 1143`) — hapus segmented tab bar, tambah tombol switch 1-tap ringkas (`Pengeluaran ⇄`) di pojok kanan atas kartu `Nominal`, serta kartu toggle terpadu (`Bayar dari Tabungan` + `Langganan Rutin`) dengan micro-badge `28×28` dan *inset divider* (`D:\Zarva\design\figcraft\exports\money-tracker-02-add.png`).
  - `lib/features/transaction/widgets/amount_hero_input.dart`: Tambah tombol switch 1-tap opsional `onToggleType` (kapsul `Pengeluaran`/`Pemasukan` + `strokeRoundedArrowDataTransferHorizontal`), padatkan padding & pill cepat, ganti ikon clear ke `strokeRoundedCancel01`, serta tambah `Flexible` pada label `Nominal` & `FittedBox` pada pill cepat agar tahan `320px`.
  - `lib/features/transaction/widgets/category_picker.dart`: Ubah dari grid 2 baris menjadi 1 baris *horizontal scroll* (`h=62`) dengan `HugeIcon(style.hugeIcon)` sehingga menghemat ruang vertikal ±`113px`.
  - `lib/features/transaction/widgets/modern_input_field.dart`: Tambah dukungan `hugeIcon` & mode `compact` untuk input catatan ramping (`42px`).
  - `lib/features/transaction/widgets/transaction_options_card.dart` [NEW]: Satukan `Bayar dari Tabungan` (lengkap dengan dropdown `Pilih Tabungan` saat aktif) dan `Langganan Rutin` ke 1 kartu kaca dengan micro-badge `28×28`, *inset hairline divider*, dan `_SlimToggleSwitch` (`38×22`).
  - `lib/features/transaction/widgets/numeric_keyboard.dart`: Tambah `transparentContainer` + `padding` opsional serta migrasi ikon ke `HugeIcons` (`strokeRoundedDeletePutBack`, `strokeRoundedArrowLeft01/Right01`, `strokeRoundedKeyboard`).
  - `lib/features/transaction/screens/add_expense_screen.dart` & `edit_expense_screen.dart`: Hapus `TransactionModeSegment` (`transaction_mode_segment.dart` dihapus), terapkan layout padat + `HugeIcons` (`strokeRoundedArrowLeft02`, `strokeRoundedPencilEdit01`, `strokeRoundedTick02`), tambah `_toggleTransactionType()`, dan perbaiki `addPostFrameCallback` di `AddExpenseScreen` agar memanggil `setState()` saat memuat `_plans`.
  - `test/widgets/transaction_screen_test.dart` [NEW]: Tambah 3 chaos & widget tests (switch 1-tap + reset `Bayar dari Tabungan`, layar sempit `320×640` dengan nominal/goal panjang, serta simulasi kegagalan `FakeHiveService`).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **219/219 lulus (0 failed)**.
  - **Chaos Note — Redesain Catat Transaksi**:
    1. Skenario: `Bayar dari Tabungan` aktif lalu mode dibalik via tombol 1-tap `Pengeluaran ⇄` → `Pemasukan` → `Pengeluaran`.
       Titik gagal: `add_expense_screen.dart:107-118` (`_plans` di-assign tanpa `setState()` di `addPostFrameCallback`) & `_toggleTransactionType()`.
       Perilaku lama: `_plans` telat tampil di frame awal sebelum ada interaksi; risiko state `_payFromSavings` terbawa ke mode pemasukan.
       Perbaikan: `setState()` eksplisit di `addPostFrameCallback` dan reset `_payFromSavings = false`, `_selectedGoal = null` saat flip mode.
       Bukti: `Switch 1-tap membalik Pengeluaran <-> Pemasukan, sinkron kategori, dan mereset Bayar dari Tabungan` (merah sebelum perbaikan `setState`, hijau sesudah).
    2. Skenario: Layar sempit `320×640` dengan nominal `Rp 999.999.999.999` dan nama goal panjang `'Tabungan Dana Darurat Keluarga Jangka Panjang 2026'`.
       Titik gagal: `amount_hero_input.dart` baris header (`Nominal` + pill `Pengeluaran ⇄`).
       Perilaku lama: `RenderFlex overflowed by 13 pixels on the right` pada font metrik lebar/skala teks besar.
       Perbaikan: Bungkus label `Nominal` dengan `Flexible(..., overflow: TextOverflow.ellipsis)` + `SizedBox(width: 8)`, `FittedBox` pada judul `AppBar` dan pill nominal cepat.
       Bukti: `Layar sempit 320x640 dengan nominal besar & nama goal panjang tidak overflow` (merah 13px sebelum, hijau sesudah).
    3. Skenario: Kegagalan penulisan Hive (`FakeHiveService.failAfterWrites = 0`) saat menekan `'Simpan Pengeluaran'`.
       Titik gagal: `add_expense_screen.dart` `_saveExpense()`.
       Perilaku aman: Exception tertangkap, tidak crash, muncul SnackBar `'Gagal menyimpan transaksi. Silakan coba lagi.'`.
       Bukti: `Kegagalan penulisan Hive saat simpan transaksi menampilkan pesan aman tanpa crash` (hijau).

## Recently Completed (2026-11-26) — Implementasi Redesain UI v2 Flutter (`60 · 30 · 10` Electric Cobalt)

- **Tema & Shared Components**:
  - `lib/themes/app_theme.dart`: Palet `60 · 30 · 10` (`scaffoldBg #F6F7FA`, `deepInk #141824`, `electricCobalt #2563FF`, `chartPalette`), tipografi global `Plus Jakarta Sans` + helper `tabularFigures`.
  - `lib/shared/widgets/pastel_mesh_background.dart`, `glass_card.dart` (`GlassCard`, `DarkInkCard`), `data_viz_widgets.dart` (`BudgetArcGauge`, `RadialGoalRing`, `PacingProgressBar`, `SegmentedSplitBar` dengan guard `NaN`/infinity/nilai nol).
- **Shell, Home & Transaction**:
  - Floating Glass Dock (`MainBottomNav`), Center Elevated Halo `VoiceFab` (`#2563FF` + gesture tap/tahan/geser-atas-batal), `AddTransactionSheet`, `VoiceRecordingOverlay`, `MainScreen` dengan `PastelMeshBackground` & callback quick actions beranda.
  - `HomeHeroCard` (Open Glass + 4 quick action squircle), `TodayBudgetCard` (`PacingProgressBar` + breakdown `DarkInkCard`), `TransactionListView` (`GlassCard` + padding dock `116px`), `ExpenseOptionsSheet`, `HomeScreen` (SliverAppBar transparan + sticky filter bar).
  - `TransactionModeSegment`, `AmountHeroInput`, `CategoryPicker`, `NumericKeyboard`.
- **Report, Plan & Settings**:
  - `MonthlySplineCard` (tren mingguan operasional `Mg 1..Mg 4`, mengecualikan `Tabungan`), `MonthlyDonutCard` & `ExpenseChart` (`innerRadius: 62%` + top-4 mini bars), `WealthSummaryCard` (`SegmentedSplitBar`), `YearlyCharts` (`YearlyBarChart` & `CashFlowChart` dalam `DarkInkCard`), `ReportModeSegment`, `MonthlyReportScreen`.
  - `BudgetTab` (`BudgetArcGauge` 180° + marker pacing berbasis `PeriodHelper`), `PlanScreen` (`DarkInkCard` total tabungan + `SegmentedSplitBar` + `RadialGoalRing` per goal), `SettingsHeroCard` (`DarkInkCard`), `SettingsSection`, `SettingsScreen`.
- **Chaos Note — Redesain UI v2 Flutter**:
  1. Skenario      : Input grafik & indikator progres menerima nilai ekstrem (`NaN`, `infinity`, nilai negatif, `target <= 0`, atau `segments` kosong) serta transaksi hanya berisi `Tabungan` / 0 transaksi pada tren mingguan.
     Titik gagal   : `lib/shared/widgets/data_viz_widgets.dart`, `lib/features/report/widgets/monthly_spline_card.dart`.
     Perilaku lama : Berpotensi menyebabkan `AssertionError`/`RenderBox` NaN atau memunculkan alokasi tabungan sebagai pengeluaran di grafik mingguan.
     Perbaikan     : Guard `isFinite`/`clamp` pada `BudgetArcGauge`, `RadialGoalRing`, `PacingProgressBar`, dan `SegmentedSplitBar`, serta filter `category != 'Tabungan'` di `MonthlySplineCard`.
     Bukti         : `test/widgets/redesign_v2_widgets_test.dart` (`DataViz widgets tahan nilai NaN, negatif, infinity, dan target nol`, `SegmentedSplitBar aman saat segments kosong atau seluruh nilai <= 0`, `MonthlySplineCard aman pada 0 transaksi dan mengecualikan Tabungan`).
  2. Skenario      : Interaksi `VoiceFab` (tap vs long-press + geser atas `>80px` untuk batal) dan `MainBottomNav` di layar sempit (`320px`).
     Titik gagal   : `lib/features/shell/widgets/voice_fab.dart`, `lib/features/shell/widgets/main_bottom_nav.dart`.
     Perilaku lama : Berisiko overflow horizontal di viewport sempit atau salah memicu selesai/batal gesture suara.
     Perbaikan     : Layout proporsional `MainBottomNav` (`Expanded` kiri/kanan + gap tengah tetap) dan pelacakan offset vertical drag `VoiceFab`.
     Bukti         : `test/widgets/redesign_v2_widgets_test.dart` (`VoiceFab mempertahankan tap, long-press, dan geser atas untuk batal`, `MainBottomNav tidak overflow pada lebar sempit 320px dan switch tab bekerja`).
- **Verifikasi**: `dart analyze` → 0 error, 0 warning (16 info pre-existing); `flutter test` → **206 passed, 0 failed** (201 eksisting + 5 test baru di `test/widgets/redesign_v2_widgets_test.dart`).
- **Next**: Review hasil visual di emulator/device; jika siap, lakukan `git commit` dan `git push`.


## Recently Completed (2026-11-28)

- **Redesain Rincian Kategori Laporan Bulanan (Varian C — Subtle Depth Bar, Monokrom 60-30-10)**:
  - **FigCraft**: Redesain `Rincian Kategori Card` (`id: 2162`) di `03 · Statistik — Bulanan` (`D:\Zarva\design\figcraft\projects\money-tracker.figcraft`) dengan 1 kartu kaca terpadu, ikon lingkaran putih monokrom (`#141824`), hierarki tipografi 3-tingkat (`15px Bold` nominal, `14px SemiBold` kategori, `11.5px` sub-label & persen), dan Subtle Depth Bar (`D:\Zarva\design\figcraft\exports\money-tracker-03-statistik-rincian.png`).
  - `lib/features/report/widgets/category_breakdown_list.dart`: Tambah `formatCompactRupiah()` dan widget reusable `CategoryDepthRow` (`LayoutBuilder` + `Stack` depth bar proporsional, lingkaran ikon `HugeIcon` monokrom `#141824`, `FittedBox` nominal kanan, tap drill-down `CategoryDetailBottomSheet`). Ubah `ExpenseCategoryBreakdown` menjadi 1 `GlassCard` terpadu dengan aksen Cobalt (#1), Deep Ink (lainnya), dan Merah hanya saat `Over`; migrasi `EmptyCategoryCard` ke `HugeIcon` dan tambah guard `budget.limitAmount > 0` / `NaN`.
  - `lib/features/report/widgets/income_category_breakdown.dart`: Selaraskan `IncomeCategoryBreakdown` ke 1 `GlassCard` terpadu menggunakan `CategoryDepthRow` dengan aksen emerald terkontrol dan `EmptyCategoryCard` `HugeIcon`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`ExpenseCategoryBreakdown` Varian C + state Over + drill-down di `320px`, nilai ekstrem `limitAmount = 0`/`grandTotal = 0`/`NaN` + empty state, dan `IncomeCategoryBreakdown` di `320px` + empty state).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **227/227 lulus (0 failed)**.
  - **Chaos Note — Redesain Rincian Kategori (Varian C)**:
    1. Skenario: `ExpenseCategoryBreakdown` menerima `budget.limitAmount = 0`, `grandTotal = 0`, nominal `double.nan`, dan nominal besar `999.999.999` pada layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (pembagian anggaran & perhitungan lebar `category_depth_fill`).
       Perilaku lama: `spentAmount / budget.limitAmount` saat `limitAmount == 0` menghasilkan `Infinity%`/`NaN%` dan berpotensi error pada `LinearProgressIndicator` / teks.
       Perbaikan: Guard `b.limitAmount.isFinite && b.limitAmount > 0` sebelum mencocokkan budget, sanitasi `NaN`/`Infinite`/`< 0` ke `0.0`, serta clamp lebar depth bar di `CategoryDepthRow`.
       Bukti: `ExpenseCategoryBreakdown tahan nilai ekstrem (limitAmount 0, grandTotal 0, NaN) dan empty state` (lulus).
    2. Skenario: Menampilkan 4 kategori lengkap (Aman, Waspada, `Over +Rp 15rb` `105%`, Tanpa Anggaran `4 transaksi`) dan mengetuk baris untuk drill-down di viewport sempit `320×844`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (`CategoryDepthRow`) & `income_category_breakdown.dart`.
       Perilaku aman: Seluruh teks (`Batas Rp 1jt`, `Over +Rp 15rb`, `105%`, `4 transaksi`) tampil tanpa overflow, 4 depth bar terender dengan lebar `> 0`, dan tap baris membuka `CategoryDetailBottomSheet`.
       Bukti: `ExpenseCategoryBreakdown Varian C: 1 GlassCard, depth bar proporsional, state Over & drill-down aman di 320px` & `IncomeCategoryBreakdown Varian C aman di 320px + empty state` (lulus).

- **Perbaikan Tab Bulanan Statistik (`MonthlySplineCard` Presisi FigCraft + Hapus Double Tab Bar)**:
  - `lib/providers/analysis_provider.dart`: Tambah `getPreviousPeriodOperationalExpenses()` (non-Tabungan) untuk perbandingan penghematan bulan lalu.
  - `lib/features/report/widgets/monthly_spline_card.dart`: Rombak dari Syncfusion default menjadi grafik **Fritsch–Carlson Monotonic Cubic Hermite Spline** via `CustomPaint` + `GestureDetector` (membentang penuh kiri–kanan dengan padding kartu `14px` & `padX = 8px`, 3 garis grid horizontal tipis & samar `alpha 0.35`, garis panduan vertikal dari titik aktif ke sumbu X, pill gelap `Mg X · Rp ...` mengambang di atas titik aktif via `AnimatedAlign`, badge `↓ X% Hemat` / `↑ X% Naik`, tanpa subtitle tambahan di bawah nominal, serta tap interaktif pada `Mg 1..Mg 4`).
  - `lib/features/report/widgets/monthly_donut_card.dart`: Tambah tombol switch 1-tap `onToggleMode` (`[Pengeluaran ⇄]` / `[Pemasukan ⇄]` dengan `strokeRoundedArrowDataTransferHorizontal`) di pojok kanan atas kartu; ganti em dash `—` ke `·`.
  - `lib/features/report/screens/monthly_report_screen.dart` & hapus `report_mode_segment.dart`: Hapus double tab bar `ReportModeSegment` di bagian atas tab Bulanan, teruskan `incomeTotal`, `previousExpenseTotal`, dan `onToggleMode`, serta migrasikan `_showYearPickerSheet` ke `AppGlassSheet`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`MonthlySplineCard` data ekstrem 320px + Hemat/Naik, interaktif tap `Mg 1..Mg 4`, dan switch 1-tap `MonthlyDonutCard` 320px).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **224/224 lulus (0 failed)**.
  - **Chaos Note — Perbaikan Tab Bulanan Statistik**:
    1. Skenario: `MonthlySplineCard` menerima data ekstrem hanya di tepi (`Mg 1` saja atau `Mg 4` saja) dengan nominal ratusan juta di layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (posisi callout pill & kurva spline).
       Perilaku lama: Kurva `SplineAreaSeries` default overshoot & terpotong tepi; pill berada di kanan nominal sehingga mendesak angka utama.
       Perbaikan: Monotonic Cubic Hermite `CustomPaint` tanpa overshoot + `AnimatedAlign` untuk pill gelap di atas titik aktif sehingga tidak pernah terpotong di `Mg 1`/`Mg 4`.
       Bukti: `MonthlySplineCard tahan data ekstrem di 320px (hanya Mg 1 atau Mg 4, nominal besar, Hemat/Naik) tanpa overflow` (lulus).
    2. Skenario: Pengguna mengetuk minggu lain (`Mg 1`) saat puncak awal di `Mg 3`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (`_selectIndex` & `_selectNearest`).
       Perilaku baru: Callout pill, garis vertikal, titik cobalt, dan highlight label X berpindah mulus ke `Mg 1`.
       Bukti: `MonthlySplineCard interaktif: tap label Mg 1..Mg 4 memindahkan callout pill ke minggu terpilih` (lulus).
    3. Skenario: Switch 1-tap `Pengeluaran ↔ Pemasukan` di `MonthlyDonutCard` pada layar `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_donut_card.dart` (header `Row` + `onToggleMode`).
       Perilaku lama: Memakai double tab bar `ReportModeSegment` terpisah di atas layar.
       Perbaikan: Switch 1-tap langsung di pojok kanan kartu kategori tanpa memakan ruang vertikal dan nol overflow di `320px`.
       Bukti: `MonthlyDonutCard tombol switch 1-tap memicu perpindahan Pengeluaran <-> Pemasukan di 320px tanpa overflow` (lulus).

## Recently Completed (2026-11-27)

- **Perbaikan Warna Bar Progres `PacingProgressBar` (Bottom Sheet Jatah Hari Ini & Kartu Jatah)**:
  - `lib/shared/widgets/data_viz_widgets.dart`: Ganti `FractionallySizedBox` (yang menyusut menjadi `width: 0.0` di dalam *loose constraints* `Stack` karena `Container` tidak memiliki ukuran/child eksplisit) menjadi `Container` dengan `width` eksplisit proporsional `math.min(width, math.max(height, width * safeProgress))`, serta tambah parameter opsional `trackColor`.
  - `lib/features/home/widgets/today_budget_card.dart`: Gunakan `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)` pada `PacingProgressBar` di `_BreakdownBottomSheet` agar track kontras di atas latar *frosted glass*.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 2 regression/chaos tests untuk lebar fill bar presisi (`0.5`, `0.01`, `0.0`, `NaN`) dan tampilan bar berwarna di `_BreakdownBottomSheet` saat `spentToday > 0`.
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **221/221 lulus (0 failed)**.
  - **Chaos Note — Perbaikan `PacingProgressBar`**:
    1. Skenario: `PacingProgressBar` dirender pada `progress: 0.5` & `progress: 0.01` di dalam `Stack` (`LayoutBuilder`).
       Titik gagal: `lib/shared/widgets/data_viz_widgets.dart:318-327` (`FractionallySizedBox` + `Container` kosong).
       Perilaku lama: `Container` menyusut ke `width = 0.0` di bawah *loose constraints* `Stack`, sehingga warna bar progres tidak terlihat sama sekali.
       Perbaikan: Hitung lebar eksplisit `math.min(width, math.max(height, width * safeProgress))` ketika `safeProgress > 0 && width > 0`, dan tetap skip render untuk `0.0`/`NaN`.
       Bukti: `PacingProgressBar merender lebar fill berwarna secara presisi (bukan 0px) dan aman di nilai ekstrem` (lulus).
    2. Skenario: Membuka Bottom Sheet Rincian Jatah Hari Ini saat ada pengeluaran hari ini (`spentToday > 0`).
       Titik gagal: `lib/features/home/widgets/today_budget_card.dart:338` (`_BreakdownBottomSheet`).
       Perilaku lama: Track pucat dan fill bar tidak tampak (`width = 0`).
       Perbaikan: `PacingProgressBar` fill bar tampil proporsional + `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)`.
       Bukti: `Bottom sheet Rincian Jatah Hari Ini merender bar progres berwarna dengan lebar > 0 saat spentToday > 0` (lulus).

- **Redesain Catat & Edit Transaksi (Selaras FigCraft `02 · Tambah Transaksi` + HugeIcons Tahap 2)**:
  - **FigCraft**: Perbarui `02 · Tambah Transaksi` (`id: 1143`) — hapus segmented tab bar, tambah tombol switch 1-tap ringkas (`Pengeluaran ⇄`) di pojok kanan atas kartu `Nominal`, serta kartu toggle terpadu (`Bayar dari Tabungan` + `Langganan Rutin`) dengan micro-badge `28×28` dan *inset divider* (`D:\Zarva\design\figcraft\exports\money-tracker-02-add.png`).
  - `lib/features/transaction/widgets/amount_hero_input.dart`: Tambah tombol switch 1-tap opsional `onToggleType` (kapsul `Pengeluaran`/`Pemasukan` + `strokeRoundedArrowDataTransferHorizontal`), padatkan padding & pill cepat, ganti ikon clear ke `strokeRoundedCancel01`, serta tambah `Flexible` pada label `Nominal` & `FittedBox` pada pill cepat agar tahan `320px`.
  - `lib/features/transaction/widgets/category_picker.dart`: Ubah dari grid 2 baris menjadi 1 baris *horizontal scroll* (`h=62`) dengan `HugeIcon(style.hugeIcon)` sehingga menghemat ruang vertikal ±`113px`.
  - `lib/features/transaction/widgets/modern_input_field.dart`: Tambah dukungan `hugeIcon` & mode `compact` untuk input catatan ramping (`42px`).
  - `lib/features/transaction/widgets/transaction_options_card.dart` [NEW]: Satukan `Bayar dari Tabungan` (lengkap dengan dropdown `Pilih Tabungan` saat aktif) dan `Langganan Rutin` ke 1 kartu kaca dengan micro-badge `28×28`, *inset hairline divider*, dan `_SlimToggleSwitch` (`38×22`).
  - `lib/features/transaction/widgets/numeric_keyboard.dart`: Tambah `transparentContainer` + `padding` opsional serta migrasi ikon ke `HugeIcons` (`strokeRoundedDeletePutBack`, `strokeRoundedArrowLeft01/Right01`, `strokeRoundedKeyboard`).
  - `lib/features/transaction/screens/add_expense_screen.dart` & `edit_expense_screen.dart`: Hapus `TransactionModeSegment` (`transaction_mode_segment.dart` dihapus), terapkan layout padat + `HugeIcons` (`strokeRoundedArrowLeft02`, `strokeRoundedPencilEdit01`, `strokeRoundedTick02`), tambah `_toggleTransactionType()`, dan perbaiki `addPostFrameCallback` di `AddExpenseScreen` agar memanggil `setState()` saat memuat `_plans`.
  - `test/widgets/transaction_screen_test.dart` [NEW]: Tambah 3 chaos & widget tests (switch 1-tap + reset `Bayar dari Tabungan`, layar sempit `320×640` dengan nominal/goal panjang, serta simulasi kegagalan `FakeHiveService`).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **219/219 lulus (0 failed)**.
  - **Chaos Note — Redesain Catat Transaksi**:
    1. Skenario: `Bayar dari Tabungan` aktif lalu mode dibalik via tombol 1-tap `Pengeluaran ⇄` → `Pemasukan` → `Pengeluaran`.
       Titik gagal: `add_expense_screen.dart:107-118` (`_plans` di-assign tanpa `setState()` di `addPostFrameCallback`) & `_toggleTransactionType()`.
       Perilaku lama: `_plans` telat tampil di frame awal sebelum ada interaksi; risiko state `_payFromSavings` terbawa ke mode pemasukan.
       Perbaikan: `setState()` eksplisit di `addPostFrameCallback` dan reset `_payFromSavings = false`, `_selectedGoal = null` saat flip mode.
       Bukti: `Switch 1-tap membalik Pengeluaran <-> Pemasukan, sinkron kategori, dan mereset Bayar dari Tabungan` (merah sebelum perbaikan `setState`, hijau sesudah).
    2. Skenario: Layar sempit `320×640` dengan nominal `Rp 999.999.999.999` dan nama goal panjang `'Tabungan Dana Darurat Keluarga Jangka Panjang 2026'`.
       Titik gagal: `amount_hero_input.dart` baris header (`Nominal` + pill `Pengeluaran ⇄`).
       Perilaku lama: `RenderFlex overflowed by 13 pixels on the right` pada font metrik lebar/skala teks besar.
       Perbaikan: Bungkus label `Nominal` dengan `Flexible(..., overflow: TextOverflow.ellipsis)` + `SizedBox(width: 8)`, `FittedBox` pada judul `AppBar` dan pill nominal cepat.
       Bukti: `Layar sempit 320x640 dengan nominal besar & nama goal panjang tidak overflow` (merah 13px sebelum, hijau sesudah).
    3. Skenario: Kegagalan penulisan Hive (`FakeHiveService.failAfterWrites = 0`) saat menekan `'Simpan Pengeluaran'`.
       Titik gagal: `add_expense_screen.dart` `_saveExpense()`.
       Perilaku aman: Exception tertangkap, tidak crash, muncul SnackBar `'Gagal menyimpan transaksi. Silakan coba lagi.'`.
       Bukti: `Kegagalan penulisan Hive saat simpan transaksi menampilkan pesan aman tanpa crash` (hijau).

## Recently Completed (2026-11-26) — Penyelarasan Parity FigCraft v2 & Responsivitas Nominal Beranda

- **Beranda (`home_hero_card.dart`, `home_screen.dart`, `month_filter_selector.dart`, `month_picker_button.dart`)**:
  - Tombol **Filter** kaca bulat (`42×42`, indikator aktif) menggantikan posisi tombol visibilitas di kanan mode switcher `Uang Saya | Total Kekayaan`.
  - Tombol **Visibility** (`eye` / `eyeSlash`, `34×34`) dipindahkan ke baris angka nominal utama, berdampingan dengan `FittedBox(fit: BoxFit.scaleDown)` agar nominal panjang otomatis mengecil tanpa overflow; nilai pada `_FlowPill` juga dibungkus `FittedBox`.
  - `SliverAppBar` Beranda menampilkan pill periode kaca di kiri (`MonthPickerButton` dengan dukungan rentang periode `PeriodHelper`) dan **tetap mempertahankan badge total transaksi di kanan atas**.
- **Statistik (`monthly_report_screen.dart`, `monthly_spline_card.dart`, `expense_chart.dart`, `monthly_donut_card.dart`, `yearly_charts.dart`, `report_stat_grid.dart`, `category_breakdown_list.dart`, `income_category_breakdown.dart`, `monthly_cashflow_list.dart`)**:
  - Header 1 baris (`Statistik` + switcher `Bulanan | Tahunan` + pill bulan/tahun + export PDF), menghapus subheader & `ReportYearPicker` duplikat.
  - Callout gelap `#141824` untuk minggu puncak di `MonthlySplineCard` & bulan aktif/tertinggi di `YearlyBarChart`; `FittedBox` pada seluruh nominal besar + tengah `ExpenseChart`; pill `Terbesar` pada `MonthlyDonutCard` membuka `CategoryDetailBottomSheet`.
  - Seluruh kartu `ReportStatGrid`, breakdown kategori, dan `MonthlyCashflowList` bermigrasi ke `GlassCard` + palet `AppTheme`.
- **Rencana, Pengaturan, Transaksi, Overspend & Scan**:
  - `BudgetArcGauge` (`strokeWidth = 16`, `FittedBox` nilai tengah), subtitle jatah harian per kategori pada `BudgetTab`, `FittedBox` total tabungan & border/shadow tombol `+` di `PlanScreen`.
  - `SettingsTile` mendukung `trailingText`/`trailingColor` (`Tgl <payDay>`, `Recent`) dan `SettingsScreen` memakai penuh token `AppTheme` + `GlassCard`.
  - `AmountHeroInput` (`FittedBox`), `AddExpenseScreen` & `EditExpenseScreen` (`PastelMeshBackground`, AppBar + pill tanggal kaca di kanan, kartu `GlassCard`, CTA stadium `electricCobalt`), `OverspendBottomSheet` (frosted glass v2, kompatibel dengan seluruh test), serta `ScanResultView` (`GlassCard` + `AppTheme`).
- **Chaos Note — Penyelarasan Parity FigCraft v2**:
  1. Skenario      : Nominal kuadriliun (`999999999999999`) pada `HomeHeroCard` & `AmountHeroInput`, serta nilai nol/besar pada `ReportStatGrid` dirender di viewport sempit (`320px`).
     Titik gagal   : `home_hero_card.dart`, `amount_hero_input.dart`, `report_stat_grid.dart`.
     Perilaku lama : Teks nominal panjang berisiko overflow horizontal di viewport sempit (`320px`) dan tombol filter/visibilitas belum berada di posisi baru.
     Perbaikan     : `Expanded` + `FittedBox(fit: BoxFit.scaleDown)` pada nominal utama, pemisahan tombol filter & visibilitas di `HomeHeroCard`, serta `FittedBox` pada `AmountHeroInput` dan `ReportStatGrid`.
     Bukti         : `test/widgets/redesign_v2_widgets_test.dart` (`HomeHeroCard tahan nominal kuadriliun di 320px, toggle visibility & tombol filter bekerja`, `AmountHeroInput tahan nominal panjang tanpa overflow di layar 320px`, `ReportStatGrid aman merender nilai nol dan angka besar di layar 320px`).
  2. Skenario      : Restyle `OverspendBottomSheet` ke frosted glass v2 saat total tabungan lebih kecil dari `shortfall` dan saat input user melebihi `shortfall`.
     Titik gagal   : `lib/shared/widgets/overspend_bottom_sheet.dart`.
     Perilaku lama : Tampilan masih memakai kartu putih/oranye lama.
     Perbaikan     : Migrasi ke `GlassCard` + `AppTheme.redTint`/`AppTheme.electricCobalt` dengan mempertahankan validasi dan pesan peringatan.
     Bukti         : `test/widgets/overspend_bottom_sheet_test.dart` (2 test lulus).
- **Verifikasi**: `dart analyze` → 0 error, 0 warning (14 info pre-existing); `flutter test --reporter=compact` → **209 passed, 0 failed**.
- **Next**: Review hasil di emulator/device; jika sesuai, lakukan `git commit` dan `git push`.


## Recently Completed (2026-11-28)

- **Redesain Rincian Kategori Laporan Bulanan (Varian C — Subtle Depth Bar, Monokrom 60-30-10)**:
  - **FigCraft**: Redesain `Rincian Kategori Card` (`id: 2162`) di `03 · Statistik — Bulanan` (`D:\Zarva\design\figcraft\projects\money-tracker.figcraft`) dengan 1 kartu kaca terpadu, ikon lingkaran putih monokrom (`#141824`), hierarki tipografi 3-tingkat (`15px Bold` nominal, `14px SemiBold` kategori, `11.5px` sub-label & persen), dan Subtle Depth Bar (`D:\Zarva\design\figcraft\exports\money-tracker-03-statistik-rincian.png`).
  - `lib/features/report/widgets/category_breakdown_list.dart`: Tambah `formatCompactRupiah()` dan widget reusable `CategoryDepthRow` (`LayoutBuilder` + `Stack` depth bar proporsional, lingkaran ikon `HugeIcon` monokrom `#141824`, `FittedBox` nominal kanan, tap drill-down `CategoryDetailBottomSheet`). Ubah `ExpenseCategoryBreakdown` menjadi 1 `GlassCard` terpadu dengan aksen Cobalt (#1), Deep Ink (lainnya), dan Merah hanya saat `Over`; migrasi `EmptyCategoryCard` ke `HugeIcon` dan tambah guard `budget.limitAmount > 0` / `NaN`.
  - `lib/features/report/widgets/income_category_breakdown.dart`: Selaraskan `IncomeCategoryBreakdown` ke 1 `GlassCard` terpadu menggunakan `CategoryDepthRow` dengan aksen emerald terkontrol dan `EmptyCategoryCard` `HugeIcon`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`ExpenseCategoryBreakdown` Varian C + state Over + drill-down di `320px`, nilai ekstrem `limitAmount = 0`/`grandTotal = 0`/`NaN` + empty state, dan `IncomeCategoryBreakdown` di `320px` + empty state).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **227/227 lulus (0 failed)**.
  - **Chaos Note — Redesain Rincian Kategori (Varian C)**:
    1. Skenario: `ExpenseCategoryBreakdown` menerima `budget.limitAmount = 0`, `grandTotal = 0`, nominal `double.nan`, dan nominal besar `999.999.999` pada layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (pembagian anggaran & perhitungan lebar `category_depth_fill`).
       Perilaku lama: `spentAmount / budget.limitAmount` saat `limitAmount == 0` menghasilkan `Infinity%`/`NaN%` dan berpotensi error pada `LinearProgressIndicator` / teks.
       Perbaikan: Guard `b.limitAmount.isFinite && b.limitAmount > 0` sebelum mencocokkan budget, sanitasi `NaN`/`Infinite`/`< 0` ke `0.0`, serta clamp lebar depth bar di `CategoryDepthRow`.
       Bukti: `ExpenseCategoryBreakdown tahan nilai ekstrem (limitAmount 0, grandTotal 0, NaN) dan empty state` (lulus).
    2. Skenario: Menampilkan 4 kategori lengkap (Aman, Waspada, `Over +Rp 15rb` `105%`, Tanpa Anggaran `4 transaksi`) dan mengetuk baris untuk drill-down di viewport sempit `320×844`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (`CategoryDepthRow`) & `income_category_breakdown.dart`.
       Perilaku aman: Seluruh teks (`Batas Rp 1jt`, `Over +Rp 15rb`, `105%`, `4 transaksi`) tampil tanpa overflow, 4 depth bar terender dengan lebar `> 0`, dan tap baris membuka `CategoryDetailBottomSheet`.
       Bukti: `ExpenseCategoryBreakdown Varian C: 1 GlassCard, depth bar proporsional, state Over & drill-down aman di 320px` & `IncomeCategoryBreakdown Varian C aman di 320px + empty state` (lulus).

- **Perbaikan Tab Bulanan Statistik (`MonthlySplineCard` Presisi FigCraft + Hapus Double Tab Bar)**:
  - `lib/providers/analysis_provider.dart`: Tambah `getPreviousPeriodOperationalExpenses()` (non-Tabungan) untuk perbandingan penghematan bulan lalu.
  - `lib/features/report/widgets/monthly_spline_card.dart`: Rombak dari Syncfusion default menjadi grafik **Fritsch–Carlson Monotonic Cubic Hermite Spline** via `CustomPaint` + `GestureDetector` (membentang penuh kiri–kanan dengan padding kartu `14px` & `padX = 8px`, 3 garis grid horizontal tipis & samar `alpha 0.35`, garis panduan vertikal dari titik aktif ke sumbu X, pill gelap `Mg X · Rp ...` mengambang di atas titik aktif via `AnimatedAlign`, badge `↓ X% Hemat` / `↑ X% Naik`, tanpa subtitle tambahan di bawah nominal, serta tap interaktif pada `Mg 1..Mg 4`).
  - `lib/features/report/widgets/monthly_donut_card.dart`: Tambah tombol switch 1-tap `onToggleMode` (`[Pengeluaran ⇄]` / `[Pemasukan ⇄]` dengan `strokeRoundedArrowDataTransferHorizontal`) di pojok kanan atas kartu; ganti em dash `—` ke `·`.
  - `lib/features/report/screens/monthly_report_screen.dart` & hapus `report_mode_segment.dart`: Hapus double tab bar `ReportModeSegment` di bagian atas tab Bulanan, teruskan `incomeTotal`, `previousExpenseTotal`, dan `onToggleMode`, serta migrasikan `_showYearPickerSheet` ke `AppGlassSheet`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`MonthlySplineCard` data ekstrem 320px + Hemat/Naik, interaktif tap `Mg 1..Mg 4`, dan switch 1-tap `MonthlyDonutCard` 320px).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **224/224 lulus (0 failed)**.
  - **Chaos Note — Perbaikan Tab Bulanan Statistik**:
    1. Skenario: `MonthlySplineCard` menerima data ekstrem hanya di tepi (`Mg 1` saja atau `Mg 4` saja) dengan nominal ratusan juta di layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (posisi callout pill & kurva spline).
       Perilaku lama: Kurva `SplineAreaSeries` default overshoot & terpotong tepi; pill berada di kanan nominal sehingga mendesak angka utama.
       Perbaikan: Monotonic Cubic Hermite `CustomPaint` tanpa overshoot + `AnimatedAlign` untuk pill gelap di atas titik aktif sehingga tidak pernah terpotong di `Mg 1`/`Mg 4`.
       Bukti: `MonthlySplineCard tahan data ekstrem di 320px (hanya Mg 1 atau Mg 4, nominal besar, Hemat/Naik) tanpa overflow` (lulus).
    2. Skenario: Pengguna mengetuk minggu lain (`Mg 1`) saat puncak awal di `Mg 3`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (`_selectIndex` & `_selectNearest`).
       Perilaku baru: Callout pill, garis vertikal, titik cobalt, dan highlight label X berpindah mulus ke `Mg 1`.
       Bukti: `MonthlySplineCard interaktif: tap label Mg 1..Mg 4 memindahkan callout pill ke minggu terpilih` (lulus).
    3. Skenario: Switch 1-tap `Pengeluaran ↔ Pemasukan` di `MonthlyDonutCard` pada layar `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_donut_card.dart` (header `Row` + `onToggleMode`).
       Perilaku lama: Memakai double tab bar `ReportModeSegment` terpisah di atas layar.
       Perbaikan: Switch 1-tap langsung di pojok kanan kartu kategori tanpa memakan ruang vertikal dan nol overflow di `320px`.
       Bukti: `MonthlyDonutCard tombol switch 1-tap memicu perpindahan Pengeluaran <-> Pemasukan di 320px tanpa overflow` (lulus).

## Recently Completed (2026-11-27)

- **Perbaikan Warna Bar Progres `PacingProgressBar` (Bottom Sheet Jatah Hari Ini & Kartu Jatah)**:
  - `lib/shared/widgets/data_viz_widgets.dart`: Ganti `FractionallySizedBox` (yang menyusut menjadi `width: 0.0` di dalam *loose constraints* `Stack` karena `Container` tidak memiliki ukuran/child eksplisit) menjadi `Container` dengan `width` eksplisit proporsional `math.min(width, math.max(height, width * safeProgress))`, serta tambah parameter opsional `trackColor`.
  - `lib/features/home/widgets/today_budget_card.dart`: Gunakan `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)` pada `PacingProgressBar` di `_BreakdownBottomSheet` agar track kontras di atas latar *frosted glass*.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 2 regression/chaos tests untuk lebar fill bar presisi (`0.5`, `0.01`, `0.0`, `NaN`) dan tampilan bar berwarna di `_BreakdownBottomSheet` saat `spentToday > 0`.
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **221/221 lulus (0 failed)**.
  - **Chaos Note — Perbaikan `PacingProgressBar`**:
    1. Skenario: `PacingProgressBar` dirender pada `progress: 0.5` & `progress: 0.01` di dalam `Stack` (`LayoutBuilder`).
       Titik gagal: `lib/shared/widgets/data_viz_widgets.dart:318-327` (`FractionallySizedBox` + `Container` kosong).
       Perilaku lama: `Container` menyusut ke `width = 0.0` di bawah *loose constraints* `Stack`, sehingga warna bar progres tidak terlihat sama sekali.
       Perbaikan: Hitung lebar eksplisit `math.min(width, math.max(height, width * safeProgress))` ketika `safeProgress > 0 && width > 0`, dan tetap skip render untuk `0.0`/`NaN`.
       Bukti: `PacingProgressBar merender lebar fill berwarna secara presisi (bukan 0px) dan aman di nilai ekstrem` (lulus).
    2. Skenario: Membuka Bottom Sheet Rincian Jatah Hari Ini saat ada pengeluaran hari ini (`spentToday > 0`).
       Titik gagal: `lib/features/home/widgets/today_budget_card.dart:338` (`_BreakdownBottomSheet`).
       Perilaku lama: Track pucat dan fill bar tidak tampak (`width = 0`).
       Perbaikan: `PacingProgressBar` fill bar tampil proporsional + `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)`.
       Bukti: `Bottom sheet Rincian Jatah Hari Ini merender bar progres berwarna dengan lebar > 0 saat spentToday > 0` (lulus).

- **Redesain Catat & Edit Transaksi (Selaras FigCraft `02 · Tambah Transaksi` + HugeIcons Tahap 2)**:
  - **FigCraft**: Perbarui `02 · Tambah Transaksi` (`id: 1143`) — hapus segmented tab bar, tambah tombol switch 1-tap ringkas (`Pengeluaran ⇄`) di pojok kanan atas kartu `Nominal`, serta kartu toggle terpadu (`Bayar dari Tabungan` + `Langganan Rutin`) dengan micro-badge `28×28` dan *inset divider* (`D:\Zarva\design\figcraft\exports\money-tracker-02-add.png`).
  - `lib/features/transaction/widgets/amount_hero_input.dart`: Tambah tombol switch 1-tap opsional `onToggleType` (kapsul `Pengeluaran`/`Pemasukan` + `strokeRoundedArrowDataTransferHorizontal`), padatkan padding & pill cepat, ganti ikon clear ke `strokeRoundedCancel01`, serta tambah `Flexible` pada label `Nominal` & `FittedBox` pada pill cepat agar tahan `320px`.
  - `lib/features/transaction/widgets/category_picker.dart`: Ubah dari grid 2 baris menjadi 1 baris *horizontal scroll* (`h=62`) dengan `HugeIcon(style.hugeIcon)` sehingga menghemat ruang vertikal ±`113px`.
  - `lib/features/transaction/widgets/modern_input_field.dart`: Tambah dukungan `hugeIcon` & mode `compact` untuk input catatan ramping (`42px`).
  - `lib/features/transaction/widgets/transaction_options_card.dart` [NEW]: Satukan `Bayar dari Tabungan` (lengkap dengan dropdown `Pilih Tabungan` saat aktif) dan `Langganan Rutin` ke 1 kartu kaca dengan micro-badge `28×28`, *inset hairline divider*, dan `_SlimToggleSwitch` (`38×22`).
  - `lib/features/transaction/widgets/numeric_keyboard.dart`: Tambah `transparentContainer` + `padding` opsional serta migrasi ikon ke `HugeIcons` (`strokeRoundedDeletePutBack`, `strokeRoundedArrowLeft01/Right01`, `strokeRoundedKeyboard`).
  - `lib/features/transaction/screens/add_expense_screen.dart` & `edit_expense_screen.dart`: Hapus `TransactionModeSegment` (`transaction_mode_segment.dart` dihapus), terapkan layout padat + `HugeIcons` (`strokeRoundedArrowLeft02`, `strokeRoundedPencilEdit01`, `strokeRoundedTick02`), tambah `_toggleTransactionType()`, dan perbaiki `addPostFrameCallback` di `AddExpenseScreen` agar memanggil `setState()` saat memuat `_plans`.
  - `test/widgets/transaction_screen_test.dart` [NEW]: Tambah 3 chaos & widget tests (switch 1-tap + reset `Bayar dari Tabungan`, layar sempit `320×640` dengan nominal/goal panjang, serta simulasi kegagalan `FakeHiveService`).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **219/219 lulus (0 failed)**.
  - **Chaos Note — Redesain Catat Transaksi**:
    1. Skenario: `Bayar dari Tabungan` aktif lalu mode dibalik via tombol 1-tap `Pengeluaran ⇄` → `Pemasukan` → `Pengeluaran`.
       Titik gagal: `add_expense_screen.dart:107-118` (`_plans` di-assign tanpa `setState()` di `addPostFrameCallback`) & `_toggleTransactionType()`.
       Perilaku lama: `_plans` telat tampil di frame awal sebelum ada interaksi; risiko state `_payFromSavings` terbawa ke mode pemasukan.
       Perbaikan: `setState()` eksplisit di `addPostFrameCallback` dan reset `_payFromSavings = false`, `_selectedGoal = null` saat flip mode.
       Bukti: `Switch 1-tap membalik Pengeluaran <-> Pemasukan, sinkron kategori, dan mereset Bayar dari Tabungan` (merah sebelum perbaikan `setState`, hijau sesudah).
    2. Skenario: Layar sempit `320×640` dengan nominal `Rp 999.999.999.999` dan nama goal panjang `'Tabungan Dana Darurat Keluarga Jangka Panjang 2026'`.
       Titik gagal: `amount_hero_input.dart` baris header (`Nominal` + pill `Pengeluaran ⇄`).
       Perilaku lama: `RenderFlex overflowed by 13 pixels on the right` pada font metrik lebar/skala teks besar.
       Perbaikan: Bungkus label `Nominal` dengan `Flexible(..., overflow: TextOverflow.ellipsis)` + `SizedBox(width: 8)`, `FittedBox` pada judul `AppBar` dan pill nominal cepat.
       Bukti: `Layar sempit 320x640 dengan nominal besar & nama goal panjang tidak overflow` (merah 13px sebelum, hijau sesudah).
    3. Skenario: Kegagalan penulisan Hive (`FakeHiveService.failAfterWrites = 0`) saat menekan `'Simpan Pengeluaran'`.
       Titik gagal: `add_expense_screen.dart` `_saveExpense()`.
       Perilaku aman: Exception tertangkap, tidak crash, muncul SnackBar `'Gagal menyimpan transaksi. Silakan coba lagi.'`.
       Bukti: `Kegagalan penulisan Hive saat simpan transaksi menampilkan pesan aman tanpa crash` (hijau).

## Recently Completed (2026-11-26) — Audit Desain Menyeluruh & Penyelarasan Penuh FigCraft v2

- **Beranda (`home_screen.dart`, `transaction_list_view.dart`, `filter_bottom_sheet.dart`)**:
  - Menghapus filter chip bulan (`MonthFilterSelector`) dan search bar (`TextField`) dari Beranda; mempertahankan `MonthPickerButton` di kiri AppBar dan badge total transaksi di kanan atas.
  - Label grup harian di `TransactionListView` dirapikan menjadi `Hari Ini · d MMM` / `Kemarin · d MMM` / `d MMM · EEEE`.
  - `FilterBottomSheet` dimigrasi ke `AppTheme.scaffoldBg`, `GlassCard`, `AppTheme.electricCobalt`, dan tombol CTA stadium `borderRadius: 26`.
- **Statistik & Grafik (`monthly_report_screen.dart`, `monthly_spline_card.dart`, `expense_chart.dart`, `yearly_charts.dart`, `report_stat_grid.dart`, `yoy_comparison_card.dart`, `category_detail_*.dart`)**:
  - Menghapus tombol PDF dari header `MonthlyReportScreen` dan memindahkan akses langsung **Laporan PDF** ke `SettingsScreen` (seksi *Data & Laporan*, sesuai FigCraft `06`).
  - `MonthlySplineCard`: marker dot tunggal pada titik minggu puncak + highlight sumbu X puncak; `ExpenseChart`: `innerRadius: 60%`, `strokeWidth: 3.5`, `CornerStyle.bothFlat`, angka tengah ringkas tanpa `Rp `.
  - `YearlyBarChart`: 6 bulan terakhir berujung membulat penuh, pill `6 Bulan` + dark callout pill, tanpa dashed forecast; `CashFlowChart`: judul `Pertumbuhan Tabungan Bersih` + marker tunggal di titik terakhir.
  - `ReportStatGrid` diselaraskan (`Rata-rata Masuk` / `Rata-rata Keluar` per `/bln`), serta `YoyComparisonCard` dan kartu detail kategori dimigrasi ke `GlassCard` + `AppTheme`.
- **Rencana & Pengaturan**:
  - `BudgetArcGauge` memakai `StrokeCap.butt`; `BudgetTab` mengganti menu titik-tiga dengan tap-kartu -> bottom sheet aksi Edit/Hapus; `PlanScreen` menampilkan nominal penuh + tombol `+ Setor` dan `− Tarik` simetris.
  - `AddPlanScreen`, `AddBudgetBottomSheet`, `AddFundBottomSheet`, `WithdrawFundBottomSheet` dimigrasi ke `PastelMeshBackground` / `AppTheme.scaffoldBg` + `GlassCard`.
  - `SettingsScreen` disusun menjadi 2 grup (*Preferensi* & *Data & Laporan* termasuk `Laporan PDF`); `SubscriptionScreen` (fix counter aktif), `ReminderSettingsScreen`, `ExportImportSheet`, `PeriodStartPickerSheet`, `WidgetSettingsSheet`, `SettingsDialogs` dimigrasi penuh ke `AppTheme`.
- **Tambah/Edit Transaksi & Scan Struk**:
  - `TransactionModeSegment` tanpa ikon panah, `AmountHeroInput` dengan label `Nominal` + tombol clear di kanan angka, `CategoryPicker` grid 4 kolom responsif, `ModernInputField` frosted glass, `NumericKeyboard(showToolbar: false)` dengan `000` di atas tombol CTA `electricCobalt` pada `AddExpenseScreen` & `EditExpenseScreen`.
  - `ScanReceiptScreen`, `ScanInitialView`, dan `ScanTotalHero` dimigrasi ke `PastelMeshBackground` + `GlassCard` + `AppTheme`.
- **Chaos Note — Audit Desain Menyeluruh FigCraft v2**:
  1. Skenario      : Verifikasi Beranda setelah penghapusan filter chip bulan & search bar.
     Titik gagal   : `lib/features/home/screens/home_screen.dart`.
     Perilaku lama : Masih merender `SliverPersistentHeader` (`MonthFilterSelector`) dan search `TextField`.
     Perbaikan     : Menghapus sticky header filter bulan dan search bar sambil mempertahankan `MonthPickerButton`, badge total transaksi, `HomeHeroCard`, `TodayBudgetCard`, dan `TransactionListView`.
     Bukti         : `test/widgets/redesign_v2_widgets_test.dart` (`HomeScreen tidak merender MonthFilterSelector maupun search TextField dan tetap tampilkan total transaksi`).
  2. Skenario      : Grid kategori 4 kolom (`CategoryPicker`) dan numpad tanpa toolbar (`NumericKeyboard(showToolbar: false)`) di viewport sempit (`320px`).
     Titik gagal   : `category_picker.dart`, `numeric_keyboard.dart`.
     Perilaku lama : `Wrap` lebar tetap dan toolbar numpad memakan tinggi layar.
     Perbaikan     : `GridView.builder` 4 kolom responsif dan flag `showToolbar: false`.
     Bukti         : `test/widgets/redesign_v2_widgets_test.dart` (`CategoryPicker dan NumericKeyboard(showToolbar: false) tidak overflow di layar 320px`).
- **Verifikasi**: `dart analyze` → 0 error, 0 warning (13 info pre-existing); `flutter test --reporter=compact` → **211 passed, 0 failed**.
- **Next**: Review hasil di emulator/device; jika sesuai, lakukan `git commit` dan `git push`.


## Recently Completed (2026-11-28)

- **Redesain Rincian Kategori Laporan Bulanan (Varian C — Subtle Depth Bar, Monokrom 60-30-10)**:
  - **FigCraft**: Redesain `Rincian Kategori Card` (`id: 2162`) di `03 · Statistik — Bulanan` (`D:\Zarva\design\figcraft\projects\money-tracker.figcraft`) dengan 1 kartu kaca terpadu, ikon lingkaran putih monokrom (`#141824`), hierarki tipografi 3-tingkat (`15px Bold` nominal, `14px SemiBold` kategori, `11.5px` sub-label & persen), dan Subtle Depth Bar (`D:\Zarva\design\figcraft\exports\money-tracker-03-statistik-rincian.png`).
  - `lib/features/report/widgets/category_breakdown_list.dart`: Tambah `formatCompactRupiah()` dan widget reusable `CategoryDepthRow` (`LayoutBuilder` + `Stack` depth bar proporsional, lingkaran ikon `HugeIcon` monokrom `#141824`, `FittedBox` nominal kanan, tap drill-down `CategoryDetailBottomSheet`). Ubah `ExpenseCategoryBreakdown` menjadi 1 `GlassCard` terpadu dengan aksen Cobalt (#1), Deep Ink (lainnya), dan Merah hanya saat `Over`; migrasi `EmptyCategoryCard` ke `HugeIcon` dan tambah guard `budget.limitAmount > 0` / `NaN`.
  - `lib/features/report/widgets/income_category_breakdown.dart`: Selaraskan `IncomeCategoryBreakdown` ke 1 `GlassCard` terpadu menggunakan `CategoryDepthRow` dengan aksen emerald terkontrol dan `EmptyCategoryCard` `HugeIcon`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`ExpenseCategoryBreakdown` Varian C + state Over + drill-down di `320px`, nilai ekstrem `limitAmount = 0`/`grandTotal = 0`/`NaN` + empty state, dan `IncomeCategoryBreakdown` di `320px` + empty state).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **227/227 lulus (0 failed)**.
  - **Chaos Note — Redesain Rincian Kategori (Varian C)**:
    1. Skenario: `ExpenseCategoryBreakdown` menerima `budget.limitAmount = 0`, `grandTotal = 0`, nominal `double.nan`, dan nominal besar `999.999.999` pada layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (pembagian anggaran & perhitungan lebar `category_depth_fill`).
       Perilaku lama: `spentAmount / budget.limitAmount` saat `limitAmount == 0` menghasilkan `Infinity%`/`NaN%` dan berpotensi error pada `LinearProgressIndicator` / teks.
       Perbaikan: Guard `b.limitAmount.isFinite && b.limitAmount > 0` sebelum mencocokkan budget, sanitasi `NaN`/`Infinite`/`< 0` ke `0.0`, serta clamp lebar depth bar di `CategoryDepthRow`.
       Bukti: `ExpenseCategoryBreakdown tahan nilai ekstrem (limitAmount 0, grandTotal 0, NaN) dan empty state` (lulus).
    2. Skenario: Menampilkan 4 kategori lengkap (Aman, Waspada, `Over +Rp 15rb` `105%`, Tanpa Anggaran `4 transaksi`) dan mengetuk baris untuk drill-down di viewport sempit `320×844`.
       Titik gagal: `lib/features/report/widgets/category_breakdown_list.dart` (`CategoryDepthRow`) & `income_category_breakdown.dart`.
       Perilaku aman: Seluruh teks (`Batas Rp 1jt`, `Over +Rp 15rb`, `105%`, `4 transaksi`) tampil tanpa overflow, 4 depth bar terender dengan lebar `> 0`, dan tap baris membuka `CategoryDetailBottomSheet`.
       Bukti: `ExpenseCategoryBreakdown Varian C: 1 GlassCard, depth bar proporsional, state Over & drill-down aman di 320px` & `IncomeCategoryBreakdown Varian C aman di 320px + empty state` (lulus).

- **Perbaikan Tab Bulanan Statistik (`MonthlySplineCard` Presisi FigCraft + Hapus Double Tab Bar)**:
  - `lib/providers/analysis_provider.dart`: Tambah `getPreviousPeriodOperationalExpenses()` (non-Tabungan) untuk perbandingan penghematan bulan lalu.
  - `lib/features/report/widgets/monthly_spline_card.dart`: Rombak dari Syncfusion default menjadi grafik **Fritsch–Carlson Monotonic Cubic Hermite Spline** via `CustomPaint` + `GestureDetector` (membentang penuh kiri–kanan dengan padding kartu `14px` & `padX = 8px`, 3 garis grid horizontal tipis & samar `alpha 0.35`, garis panduan vertikal dari titik aktif ke sumbu X, pill gelap `Mg X · Rp ...` mengambang di atas titik aktif via `AnimatedAlign`, badge `↓ X% Hemat` / `↑ X% Naik`, tanpa subtitle tambahan di bawah nominal, serta tap interaktif pada `Mg 1..Mg 4`).
  - `lib/features/report/widgets/monthly_donut_card.dart`: Tambah tombol switch 1-tap `onToggleMode` (`[Pengeluaran ⇄]` / `[Pemasukan ⇄]` dengan `strokeRoundedArrowDataTransferHorizontal`) di pojok kanan atas kartu; ganti em dash `—` ke `·`.
  - `lib/features/report/screens/monthly_report_screen.dart` & hapus `report_mode_segment.dart`: Hapus double tab bar `ReportModeSegment` di bagian atas tab Bulanan, teruskan `incomeTotal`, `previousExpenseTotal`, dan `onToggleMode`, serta migrasikan `_showYearPickerSheet` ke `AppGlassSheet`.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 3 chaos & widget tests (`MonthlySplineCard` data ekstrem 320px + Hemat/Naik, interaktif tap `Mg 1..Mg 4`, dan switch 1-tap `MonthlyDonutCard` 320px).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **224/224 lulus (0 failed)**.
  - **Chaos Note — Perbaikan Tab Bulanan Statistik**:
    1. Skenario: `MonthlySplineCard` menerima data ekstrem hanya di tepi (`Mg 1` saja atau `Mg 4` saja) dengan nominal ratusan juta di layar sempit `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (posisi callout pill & kurva spline).
       Perilaku lama: Kurva `SplineAreaSeries` default overshoot & terpotong tepi; pill berada di kanan nominal sehingga mendesak angka utama.
       Perbaikan: Monotonic Cubic Hermite `CustomPaint` tanpa overshoot + `AnimatedAlign` untuk pill gelap di atas titik aktif sehingga tidak pernah terpotong di `Mg 1`/`Mg 4`.
       Bukti: `MonthlySplineCard tahan data ekstrem di 320px (hanya Mg 1 atau Mg 4, nominal besar, Hemat/Naik) tanpa overflow` (lulus).
    2. Skenario: Pengguna mengetuk minggu lain (`Mg 1`) saat puncak awal di `Mg 3`.
       Titik gagal: `lib/features/report/widgets/monthly_spline_card.dart` (`_selectIndex` & `_selectNearest`).
       Perilaku baru: Callout pill, garis vertikal, titik cobalt, dan highlight label X berpindah mulus ke `Mg 1`.
       Bukti: `MonthlySplineCard interaktif: tap label Mg 1..Mg 4 memindahkan callout pill ke minggu terpilih` (lulus).
    3. Skenario: Switch 1-tap `Pengeluaran ↔ Pemasukan` di `MonthlyDonutCard` pada layar `320px`.
       Titik gagal: `lib/features/report/widgets/monthly_donut_card.dart` (header `Row` + `onToggleMode`).
       Perilaku lama: Memakai double tab bar `ReportModeSegment` terpisah di atas layar.
       Perbaikan: Switch 1-tap langsung di pojok kanan kartu kategori tanpa memakan ruang vertikal dan nol overflow di `320px`.
       Bukti: `MonthlyDonutCard tombol switch 1-tap memicu perpindahan Pengeluaran <-> Pemasukan di 320px tanpa overflow` (lulus).

## Recently Completed (2026-11-27)

- **Perbaikan Warna Bar Progres `PacingProgressBar` (Bottom Sheet Jatah Hari Ini & Kartu Jatah)**:
  - `lib/shared/widgets/data_viz_widgets.dart`: Ganti `FractionallySizedBox` (yang menyusut menjadi `width: 0.0` di dalam *loose constraints* `Stack` karena `Container` tidak memiliki ukuran/child eksplisit) menjadi `Container` dengan `width` eksplisit proporsional `math.min(width, math.max(height, width * safeProgress))`, serta tambah parameter opsional `trackColor`.
  - `lib/features/home/widgets/today_budget_card.dart`: Gunakan `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)` pada `PacingProgressBar` di `_BreakdownBottomSheet` agar track kontras di atas latar *frosted glass*.
  - `test/widgets/redesign_v2_widgets_test.dart`: Tambah 2 regression/chaos tests untuk lebar fill bar presisi (`0.5`, `0.01`, `0.0`, `NaN`) dan tampilan bar berwarna di `_BreakdownBottomSheet` saat `spentToday > 0`.
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **221/221 lulus (0 failed)**.
  - **Chaos Note — Perbaikan `PacingProgressBar`**:
    1. Skenario: `PacingProgressBar` dirender pada `progress: 0.5` & `progress: 0.01` di dalam `Stack` (`LayoutBuilder`).
       Titik gagal: `lib/shared/widgets/data_viz_widgets.dart:318-327` (`FractionallySizedBox` + `Container` kosong).
       Perilaku lama: `Container` menyusut ke `width = 0.0` di bawah *loose constraints* `Stack`, sehingga warna bar progres tidak terlihat sama sekali.
       Perbaikan: Hitung lebar eksplisit `math.min(width, math.max(height, width * safeProgress))` ketika `safeProgress > 0 && width > 0`, dan tetap skip render untuk `0.0`/`NaN`.
       Bukti: `PacingProgressBar merender lebar fill berwarna secara presisi (bukan 0px) dan aman di nilai ekstrem` (lulus).
    2. Skenario: Membuka Bottom Sheet Rincian Jatah Hari Ini saat ada pengeluaran hari ini (`spentToday > 0`).
       Titik gagal: `lib/features/home/widgets/today_budget_card.dart:338` (`_BreakdownBottomSheet`).
       Perilaku lama: Track pucat dan fill bar tidak tampak (`width = 0`).
       Perbaikan: `PacingProgressBar` fill bar tampil proporsional + `trackColor: AppTheme.deepInk.withValues(alpha: 0.12)`.
       Bukti: `Bottom sheet Rincian Jatah Hari Ini merender bar progres berwarna dengan lebar > 0 saat spentToday > 0` (lulus).

- **Redesain Catat & Edit Transaksi (Selaras FigCraft `02 · Tambah Transaksi` + HugeIcons Tahap 2)**:
  - **FigCraft**: Perbarui `02 · Tambah Transaksi` (`id: 1143`) — hapus segmented tab bar, tambah tombol switch 1-tap ringkas (`Pengeluaran ⇄`) di pojok kanan atas kartu `Nominal`, serta kartu toggle terpadu (`Bayar dari Tabungan` + `Langganan Rutin`) dengan micro-badge `28×28` dan *inset divider* (`D:\Zarva\design\figcraft\exports\money-tracker-02-add.png`).
  - `lib/features/transaction/widgets/amount_hero_input.dart`: Tambah tombol switch 1-tap opsional `onToggleType` (kapsul `Pengeluaran`/`Pemasukan` + `strokeRoundedArrowDataTransferHorizontal`), padatkan padding & pill cepat, ganti ikon clear ke `strokeRoundedCancel01`, serta tambah `Flexible` pada label `Nominal` & `FittedBox` pada pill cepat agar tahan `320px`.
  - `lib/features/transaction/widgets/category_picker.dart`: Ubah dari grid 2 baris menjadi 1 baris *horizontal scroll* (`h=62`) dengan `HugeIcon(style.hugeIcon)` sehingga menghemat ruang vertikal ±`113px`.
  - `lib/features/transaction/widgets/modern_input_field.dart`: Tambah dukungan `hugeIcon` & mode `compact` untuk input catatan ramping (`42px`).
  - `lib/features/transaction/widgets/transaction_options_card.dart` [NEW]: Satukan `Bayar dari Tabungan` (lengkap dengan dropdown `Pilih Tabungan` saat aktif) dan `Langganan Rutin` ke 1 kartu kaca dengan micro-badge `28×28`, *inset hairline divider*, dan `_SlimToggleSwitch` (`38×22`).
  - `lib/features/transaction/widgets/numeric_keyboard.dart`: Tambah `transparentContainer` + `padding` opsional serta migrasi ikon ke `HugeIcons` (`strokeRoundedDeletePutBack`, `strokeRoundedArrowLeft01/Right01`, `strokeRoundedKeyboard`).
  - `lib/features/transaction/screens/add_expense_screen.dart` & `edit_expense_screen.dart`: Hapus `TransactionModeSegment` (`transaction_mode_segment.dart` dihapus), terapkan layout padat + `HugeIcons` (`strokeRoundedArrowLeft02`, `strokeRoundedPencilEdit01`, `strokeRoundedTick02`), tambah `_toggleTransactionType()`, dan perbaiki `addPostFrameCallback` di `AddExpenseScreen` agar memanggil `setState()` saat memuat `_plans`.
  - `test/widgets/transaction_screen_test.dart` [NEW]: Tambah 3 chaos & widget tests (switch 1-tap + reset `Bayar dari Tabungan`, layar sempit `320×640` dengan nominal/goal panjang, serta simulasi kegagalan `FakeHiveService`).
  - **Verifikasi**: `dart analyze` 0 error & 0 warning (9 info pre-existing); `flutter test --reporter=compact` **219/219 lulus (0 failed)**.
  - **Chaos Note — Redesain Catat Transaksi**:
    1. Skenario: `Bayar dari Tabungan` aktif lalu mode dibalik via tombol 1-tap `Pengeluaran ⇄` → `Pemasukan` → `Pengeluaran`.
       Titik gagal: `add_expense_screen.dart:107-118` (`_plans` di-assign tanpa `setState()` di `addPostFrameCallback`) & `_toggleTransactionType()`.
       Perilaku lama: `_plans` telat tampil di frame awal sebelum ada interaksi; risiko state `_payFromSavings` terbawa ke mode pemasukan.
       Perbaikan: `setState()` eksplisit di `addPostFrameCallback` dan reset `_payFromSavings = false`, `_selectedGoal = null` saat flip mode.
       Bukti: `Switch 1-tap membalik Pengeluaran <-> Pemasukan, sinkron kategori, dan mereset Bayar dari Tabungan` (merah sebelum perbaikan `setState`, hijau sesudah).
    2. Skenario: Layar sempit `320×640` dengan nominal `Rp 999.999.999.999` dan nama goal panjang `'Tabungan Dana Darurat Keluarga Jangka Panjang 2026'`.
       Titik gagal: `amount_hero_input.dart` baris header (`Nominal` + pill `Pengeluaran ⇄`).
       Perilaku lama: `RenderFlex overflowed by 13 pixels on the right` pada font metrik lebar/skala teks besar.
       Perbaikan: Bungkus label `Nominal` dengan `Flexible(..., overflow: TextOverflow.ellipsis)` + `SizedBox(width: 8)`, `FittedBox` pada judul `AppBar` dan pill nominal cepat.
       Bukti: `Layar sempit 320x640 dengan nominal besar & nama goal panjang tidak overflow` (merah 13px sebelum, hijau sesudah).
    3. Skenario: Kegagalan penulisan Hive (`FakeHiveService.failAfterWrites = 0`) saat menekan `'Simpan Pengeluaran'`.
       Titik gagal: `add_expense_screen.dart` `_saveExpense()`.
       Perilaku aman: Exception tertangkap, tidak crash, muncul SnackBar `'Gagal menyimpan transaksi. Silakan coba lagi.'`.
       Bukti: `Kegagalan penulisan Hive saat simpan transaksi menampilkan pesan aman tanpa crash` (hijau).

## Recently Completed (2026-11-26) — Penyempurnaan Halaman Beranda (`Home`) & Jatah Hari Ini

- **Hero & Quick Actions Beranda (`home_hero_card.dart`, `home_screen.dart`, `main_screen.dart`)**:
  - Tombol **Filter** rata kanan (`MainAxisAlignment.spaceBetween` dengan tetap menjaga `Flexible` + `ConstrainedBox(maxWidth: 236)`).
  - Mengganti tombol cepat pertama `Suara` menjadi **Pengeluaran** berikon `+` (`FontAwesomeIcons.plus`) yang langsung membuka `AddExpenseScreen(initialTransactionType: 'expense')`.
  - Membungkus teks `_HeroModeItem`, label `_QuickActionSquircle`, dan badge total transaksi agar aman dari wrap/overflow.
- **Jatah Hari Ini (`budget_provider.dart`, `today_budget_card.dart`, `budget_tab.dart`)**:
  - Menambah `dailyPerDay` (dan `dailyProgress`, `remainingTodayPerDay`, `isDailyOver`) pada `CategoryAllowanceInfo` agar rincian harian per kategori konsisten membagi sisa anggaran terhadap sisa hari periode (termasuk untuk anggaran `monthly`), tanpa mengubah perilaku `dailyAllowance` pada test `weekly` eksisting.
  - `TodayBudgetCard` kini mengikuti mode privasi `hideAmount` (`Rp •••`), menampilkan langsung **Sisa** aman hari ini + chevron `›`, serta menangani edge case saat batas periode sudah terpakai penuh (`Batas periode tercapai`).
- **Daftar Transaksi (`transaction_list_view.dart`)**:
  - Membungkus label tanggal grup harian (`Expanded` + ellipsis), subtitle kategori · jam (`maxLines: 1, overflow: TextOverflow.ellipsis`), dan kolom nominal kanan (`ConstrainedBox(maxWidth: 136)` + `FittedBox`).
- **Chaos Note — Penyempurnaan Beranda**:
  1. Skenario      : `HomeScreen` lengkap dengan saldo kuadriliun, `TodayBudgetCard`, dan transaksi judul panjang + nominal ratusan juta dirender di viewport sempit `320px` + `TextScaler.linear(1.25)`.
     Titik gagal   : `home_hero_card.dart`, `today_budget_card.dart`, `transaction_list_view.dart`.
     Perilaku lama : Tombol filter tidak menempel kanan, teks panjang berpotensi overflow pada skala font besar, dan tombol cepat pertama masih `Suara`.
     Perbaikan     : `MainAxisAlignment.spaceBetween` pada baris switcher+filter, tombol cepat `+ Pengeluaran`, dan `FittedBox`/`Expanded` di seluruh teks Beranda.
     Bukti         : `test/widgets/redesign_v2_widgets_test.dart` (`HomeHeroCard tombol filter rata kanan di 390px dan tombol cepat pertama membuka Pengeluaran`, `HomeScreen lengkap tahan nominal ekstrem pada viewport 320px dan TextScaler 1.25 tanpa overflow`).
  2. Skenario      : `TodayBudgetCard` menerima jatah harian nol (`globalDailyAllowance == 0 && globalSpentToday == 0`) dan mode privasi `hideAmount == true`.
     Titik gagal   : `lib/features/home/widgets/today_budget_card.dart`.
     Perilaku lama : Menampilkan `Rp 0 / Rp 0` yang membingungkan dan tetap menampilkan nominal saat `hideAmount == true`.
     Perbaikan     : Status khusus `Batas periode tercapai` dan masking `Rp •••` mengikuti `SettingsProvider.hideAmount`.
     Bukti         : `test/widgets/redesign_v2_widgets_test.dart` (`TodayBudgetCard mengikuti hideAmount dan menampilkan Batas periode tercapai saat jatah nol`).
- **Verifikasi**: `dart analyze` → 0 error, 0 warning (13 info pre-existing); `flutter test --reporter=compact` → **214 passed, 0 failed**.
- **Next**: Lanjutkan peninjauan & penyelarasan halaman berikutnya (Statistik / Rencana / Pengaturan / Tambah Transaksi) satu per satu sesuai prioritas user, atau commit perubahan Beranda terlebih dahulu.
