# money_tracker

Aplikasi pencatatan keuangan pribadi berbasis Flutter. Data disimpan lokal
(local-first) dengan Hive, tanpa server.

## Fitur

- Catat pemasukan dan pengeluaran manual, suara (STT), atau scan struk (OCR).
- Saldo kas riil all-time sebagai satu sumber kebenaran, plus arus kas periode gajian.
- Proteksi overspend dengan evaluasi shortfall, alokasi tabungan, dan konfirmasi eksplisit.
- Target tabungan dengan setoran/penarikan atomik dan ledger transaksi tabungan.
- Anggaran per kategori (harian/mingguan/bulanan) dengan alert anti-spam.
- Laporan bulanan dan tahunan: grafik, kategori, minggu, dan ekspor PDF.
- Home widget Android: saldo, arus periode, dan maksimal 10 transaksi terakhir.
- Import/export CSV dan backup/restore JSON dengan validasi ketat.
- Asisten Keuangan AI: tanya kondisi keuangan, insight card, dan aksi lanjutan
  lewat gateway Cloudflare Worker.
- Onboarding, tema Soft Glassmorphism, font Plus Jakarta Sans, dan dukungan text scaling.

## Arsitektur

```text
lib/
├── models/       # Model Hive + file *.g.dart (hasil codegen)
├── providers/    # State ChangeNotifier, DI via constructor
├── services/     # Hive, kas, tabungan, notifikasi, OCR/STT, import/export
├── features/     # UI feature-first: home, shell, transaction, plan, report, scan, settings, ai
├── shared/       # Widget lintas fitur
├── themes/       # AppTheme (token warna & tipografi)
└── utils/        # Helper murni: periode, minggu, parser, validator, formatter
```

Aturan penting:

- UI (`features/*/screens|widgets`, `shared/widgets`) tidak boleh mengakses Hive
  atau menjalankan logika bisnis.
- Provider menerima service lewat constructor.
- Semua mutasi uang tabungan melalui `SavingsService` yang serial dan atomik.
- Kas riil all-time dihitung oleh `CashBalanceService`.

## Menjalankan

```bash
flutter pub get
flutter run
```

## Verifikasi

```bash
dart analyze
flutter test
```

Generate ulang adapter Hive setelah mengubah model:

```bash
dart run build_runner build --delete-conflicting-outputs
```

Build Android:

```bash
flutter build apk --debug
```

## Data Demo (Development)

Isi data contoh realistis 6 bulan (gaji, tagihan, belanja, tabungan, anggaran)
hanya di debug build:

```bash
flutter run --dart-define=SEED_DEMO_DATA=true
```

Ganti data yang sudah ada sekali:

```bash
flutter run \
  --dart-define=SEED_DEMO_DATA=true \
  --dart-define=SEED_DEMO_DATA_RESET=true
```

Reset hanya berjalan sekali. Untuk memaksa seed ulang, tambahkan
`--dart-define=SEED_DEMO_DATA_FORCE=true`.

## AI Gateway

Layar Asisten Keuangan memakai worker `money_tracker_ai_proxy`. Isi konfigurasi
lewat `--dart-define` (jangan simpan token di source):

```bash
flutter run \
  --dart-define=AI_GATEWAY_BASE_URL=https://<worker>.workers.dev \
  --dart-define=AI_GATEWAY_APP_TOKEN=<APP_CLIENT_TOKEN>
```

`X-Device-Id` dibuat sekali sebagai UUID v4 dan disimpan di box settings Hive
dengan key `ai_device_id`. Tanpa kedua define tersebut, layar Asisten menampilkan
error konfigurasi yang ramah, bukan crash. `MockAiService` tetap tersedia untuk
unit dan widget test.

## Catatan

- Branch `main` untuk rilis stabil; pengembangan di `dev`.
- Izin notifikasi bersifat opsional: toggle tetap tersimpan, tetapi UI menampilkan
  status jujur bila izin OS belum diberikan.
- Akses file memakai Scoped Storage (`file_picker`, `share_plus`, `path_provider`);
  `MANAGE_EXTERNAL_STORAGE` tidak dipakai.
