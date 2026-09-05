# Plan — Revamp Fitur Tabungan (Savings Goals)

## Roadmap

Phase 1: Model & Sinkronisasi 2-Arah (Data Integrity)
- PlanItem: tambah targetDate, isArchived, getter cerdas (isCompleted, daysRemaining, monthlyRecommendation)
- Expense: tambah planId (foreign key ke PlanItem)
- build_runner regenerasi .g.dart
- ExpenseProvider/PlanProvider: sync otomatis saat edit/hapus transaksi Tabungan

Phase 2: Logika Finansial & Alur Belanja
- deletePlan: refund dana ke kas dompet jika currentAmount > 0 (dialog opsi)
- AddFundBottomSheet: warning jika melebihi saldo kas, tetap boleh lanjut
- RealizePlanBottomSheet: belanjakan target 100% (auto-withdraw + expense riil)

Phase 3: Layar Detail, Riwayat & Estimasi
- AddPlanScreen: input targetDate + live rekomendasi menabung
- PlanDetailBottomSheet: ringkasan, progress, tombol aksi, riwayat transaksi per target
- Fix initial amount di AddPlanScreen (auto-create expense allocation)

Phase 4: Arsip, Filter & Verifikasi
- PlanScreen: filter aktif vs arsip (isArchived)
- Update progress.md, run dart analyze + flutter test

## Status Saat Ini (Sesi Ini)
- Model PlanItem & Expense sudah ditambah field baru (targetDate, isArchived, planId)
- .g.dart sudah diregenerasi (build_runner berhasil)
- Casting/typing sudah dibersihkan (FaIconData, IconData, defensive parsing)
- Period helper test sudah diperbaiki (end 23:59:59)
- Sisa: implementasi Provider sync, AddPlanScreen deadline, dialog delete refund, RealizeBottomSheet, filter arsip
