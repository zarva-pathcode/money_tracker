# Rencana Implementasi: Penempatan Asisten AI & Custom Camera OCR ("Frosted Optical Studio")

> **Untuk pekerja agentik:** WAJIB gunakan sub-skill `superpowers:subagent-driven-development` (direkomendasikan) atau `superpowers:executing-plans` untuk menjalankan rencana ini task demi task. Gunakan kotak centang (`- [ ]`) untuk melacak progres.

**Tujuan:** Memindahkan akses Asisten Keuangan AI ke titik harian & kontekstual (Beranda `Tanya AI` & Statistik `ReportAiEntryCard`), memfokuskan Pengaturan pada kontrol teknis (`ocrOfflineOnly` & `Status & Kuota AI` dari `remainingQuota`), serta membangun alur pemindaian struk custom (`CustomCameraScreen` → `ReceiptPreviewCropScreen` → `OpticalProcessingView` → `ScanResultView`) yang konsisten dengan `DESIGN.md`.

**Arsitektur:** Entry point AI disambungkan dari `MainScreen` ke `HomeScreen` dan `MonthlyReportScreen`, sedangkan `SettingsProvider` menyimpan preferensi `ocrOfflineOnly` dan sisa kuota terakhir (`remainingQuota` harian dari HTTP 200 `/v1/chat` dan `/v1/ocr`, atau `0` saat HTTP 429) ke Hive. Alur scan memakai kontrak Navigator Stack berkedalaman maksimal 2 di atas `MainScreen` (`push` awal, lalu `pushReplacement` antar layar hingga `AddExpenseScreen` agar `MainScreen` tidak pernah ikut ter-pop) dengan pemrosesan crop/rotasi di `compute()` isolate dan eksekusi paralel MLKit Quick-Pass (`boundingBox` + *reuse* pass-0) + `HybridOcrService` *stage events*.

**Tech Stack:** Flutter, `provider`, `camera: ^0.11.1`, `image_picker: ^1.2.1`, `permission_handler: ^12.0.1`, `google_mlkit_text_recognition: ^0.15.1`, `image: ^4.5.4`, `http: ^1.6.0`, `hive_flutter`, `hugeicons: ^1.1.7`.

**Spec:** [2026-12-06-ai-placement-and-custom-ocr-camera-design.md](file:///D:/Zarva/project/Application/money_tracker/docs/superpowers/specs/2026-12-06-ai-placement-and-custom-ocr-camera-design.md)

---

## Global Constraints

- **Design System (`DESIGN.md` Mutlak):** Kanvas `#F6F7FA` + Pastel Mesh (`#E1EAFF`, `#ECEAF7`, `#D1FAE5`, `#FEE2E2`), kartu kaca `rgba(255,255,255,0.58–0.80)`, Charcoal Anchor `#141824` (maks 1 fokus utama per area), `Plus Jakarta Sans`, `AppTheme.tabularFigures` (`tabular-nums`) pada semua angka/telemetri, sudut squircle `20–24px` / pill `9999px`. **DILARANG** warna laser/neon hijau atau ungu generik; `#10B981` hanya untuk *monetary anchor* (`Total terdeteksi`).
- **SOLID & Layer Separation (`AGENTS.md`):** Semua dependensi masuk via constructor DI; tidak ada akses Hive, MLKit, atau pemrosesan gambar di dalam widget UI; semua kerja CPU gambar (crop, rotasi 90°, kompresi JPEG) dijalankan di `compute()` isolate.
- **Bahasa & Error Handling:** Seluruh penjelasan, komentar kode (`//`), UI copy, dan saran commit wajib **Bahasa Indonesia**; jangan pernah tampilkan error mentah ke pengguna.
- **Platform & Performa:** `AndroidManifest.xml` wajib memiliki `<uses-permission android:name="android.permission.CAMERA" />`; kamera dikunci ke `ResolutionPreset.high` + `enableAudio: false`; preview gambar pakai `cacheWidth: 1080`; overlay `boundingBox` & sapuan optik diisolasi dalam `RepaintBoundary` + `CustomPainter`.
- **Git & Verifikasi (`AGENTS.md`):** **DILARANG** menjalankan `git commit` atau `git push` secara otomatis; sebelum selesai, jalankan `dart analyze` (0 error, 0 warning), `flutter test` (100% lulus), tulis Chaos Note (min 2 skenario per area), perbarui `.agents/rules/project-context.md` & `progress/progress.md`, lalu tawarkan commit Conventional Commits ke user.

---

## Review Focus

Lima kelas input dan mode kegagalan kritis yang wajib dikunci dengan test pada task pemiliknya:

1. **Navigator Stack & Black Screen (Task 6, 7, 8):** `MainScreen` tidak boleh pernah ikut ter-pop atau menyisakan layar hitam pada seluruh alur: `MainScreen -> CustomCameraScreen -> ReceiptPreviewCropScreen -> ScanReceiptScreen -> AddExpenseScreen` (termasuk jalur `Foto Ulang`, `Catat manual saja`, `Batalkan Scan`, dan `Simpan` / `Back`).
2. **`remainingQuota` Tidak Valid / Kedaluwarsa (Task 2):** Field `remainingQuota` / `remaining_quota` yang hilang, bertipe string/float/negatif/NaN, atau tercatat pada hari kemarin harus ditangani aman tanpa crash dan tidak ditampilkan sebagai sisa kuota hari ini.
3. **Lifecycle Kamera & Double-Tap Shutter (Task 6):** Perubahan `AppLifecycleState.inactive`/`paused` → `resumed`, penolakan izin permanen, atau tap ganda tombol shutter tidak boleh memicu `CameraException`, freeze, atau pemrosesan ganda.
4. **Crop Rect Ekstrem, Gambar Korup, & File Galeri Asli (Task 4, 7):** `Rect` terbalik/kolaps (`< 15%`)/di luar `0..1` harus di-clamp aman; gambar 0 byte/korup tidak boleh memicu `RangeError`/`DivideByZero`; pembatalan/pembersihan file sementara **tidak boleh** menghapus file asli dari galeri pengguna (`isTemporaryFile == false`).
5. **Cancel Paralel & Mode `ocrOfflineOnly = true` (Task 5, 8):** Pembatalan di tengah proses paralel (`MLKit Quick-Pass` + kompresi + `POST /v1/ocr`) wajib menghentikan HTTP request, membuang hasil terlambat tanpa `setState` setelah `dispose`, dan menghapus file crop sementara; saat `ocrOfflineOnly = true`, `GatewayOcrService` tidak boleh dipanggil sama sekali.

---

## Kontrak Terkunci

### 1. Kontrak Navigator Stack (Anti Black Screen, Kedalaman Maks 2 di atas `MainScreen`)

| Dari Layar | Aksi Pengguna | Aksi Sebelum Navigasi | Metode Navigator | Tujuan | Stack Setelah Transisi |
|---|---|---|---|---|---|
| `MainScreen` | Tap `Scan` (Beranda) / `Scan Struk` (FAB+) | — | `Navigator.push` | `CustomCameraScreen()` | `[MainScreen, CustomCameraScreen]` |
| `CustomCameraScreen` | Tap `×` / Back | Lepas `CameraController` | `Navigator.pop` | — | `[MainScreen]` |
| `CustomCameraScreen` | Fallback: Tap `Catat manual saja` | — | `Navigator.pushReplacement` | `AddExpenseScreen(initialTransactionType: 'expense')` | `[MainScreen, AddExpenseScreen]` |
| `CustomCameraScreen` | Shutter / Pilih Galeri berhasil | Lepas `CameraController` sebelum pindah | `Navigator.pushReplacement` | `ReceiptPreviewCropScreen(imagePath: path, fromCamera: isCam)` | `[MainScreen, ReceiptPreviewCropScreen]` |
| `ReceiptPreviewCropScreen` | Tap `×` / Back | Hapus `imagePath` hanya jika `fromCamera == true` | `Navigator.pop` | — | `[MainScreen]` |
| `ReceiptPreviewCropScreen` | Tap `Foto Ulang` | Hapus `imagePath` hanya jika `fromCamera == true` | `Navigator.pushReplacement` | `CustomCameraScreen()` | `[MainScreen, CustomCameraScreen]` |
| `ReceiptPreviewCropScreen` | Tap `Proses Struk` | Jalankan `ReceiptImageProcessor.process(...)`; hapus `imagePath` mentah hanya jika `fromCamera == true` | `Navigator.pushReplacement` | `ScanReceiptScreen(initialImagePath: res.outputPath, isTemporaryImage: res.isTemporaryFile)` | `[MainScreen, ScanReceiptScreen]` |
| `ScanReceiptScreen` | Tap `Batalkan Scan` / Back | `cancel()` OCR + hapus `initialImagePath` hanya jika `isTemporaryImage == true` | `Navigator.pop` | — | `[MainScreen]` |
| `ScanReceiptScreen` | Tap `Scan Ulang` | `cancel()` OCR + hapus `initialImagePath` hanya jika `isTemporaryImage == true` | `Navigator.pushReplacement` | `CustomCameraScreen()` | `[MainScreen, CustomCameraScreen]` |
| `ScanReceiptScreen` | Tap `Gunakan & Lanjut` / `Isi Manual` | Hapus `initialImagePath` hanya jika `isTemporaryImage == true` | `Navigator.pushReplacement` | `AddExpenseScreen(...)` | `[MainScreen, AddExpenseScreen]` |
| `AddExpenseScreen` | Tap `Simpan` / Back | Simpan transaksi ke Hive | `Navigator.pop` | — | `[MainScreen]` |

### 2. Kontrak Pelacakan `remainingQuota` (Tanpa Endpoint Baru)

- `GatewayAiService._parseSuccess` membaca `remainingQuota` (atau `remaining_quota`) dari body JSON HTTP 200 `/v1/chat` ke `AiChatSuccess.remainingQuota` (`int?`); pada HTTP `429` (`RATE_LIMITED`), melapor `0` via callback opsional.
- `GatewayOcrService._parseSuccess` membaca `remainingQuota` (atau `remaining_quota`) dari body JSON HTTP 200 `/v1/ocr` ke `ReceiptOcrResult.remainingQuota` (`int?`); pada HTTP `429` (`RATE_LIMITED`), melapor `0` via callback opsional.
- `AiChatProvider` dan `GatewayOcrService` menerima `void Function(int remainingQuota)? onQuotaUpdated` melalui constructor DI; di `main.dart`, keduanya memanggil `ctx.read<SettingsProvider>().recordAiQuota(quota)`.
- `SettingsProvider` menyimpan `'ai_remaining_quota'` (`int`) dan `'ai_quota_updated_at'` (ISO-8601 string) ke Hive; `lastKnownAiQuota` mengembalikan `null` jika belum pernah dicatat, nilainya `< 0`, atau tanggalnya bukan hari yang sama dengan `clock()`.

### 3. Audit Dependency `pubspec.yaml` & Platform

- **Sudah tersedia di repo:** `permission_handler: ^12.0.1` (cukup untuk `Permission.camera` & `openAppSettings()`), `image_picker: ^1.2.1` (dipakai untuk Galeri), `ios/Runner/Info.plist` sudah memiliki `NSCameraUsageDescription` & `NSPhotoLibraryUsageDescription`.
- **Sudah bersih di repo:** `google_mlkit_document_scanner` sudah tidak ada di `pubspec.yaml` (Task 1 tetap memverifikasi 0 sisa import/referensi di `lib/`, `test/`, `android/`).
- **Perlu ditambah:** `camera: ^0.11.1` di `pubspec.yaml` dan `<uses-permission android:name="android.permission.CAMERA" />` di `android/app/src/main/AndroidManifest.xml`.

---

## Peta Struktur File

| Status | Path | Tanggung Jawab Utama |
|---|---|---|
| Modify | `pubspec.yaml` | Tambah dependency `camera: ^0.11.1`; pastikan `permission_handler` aktif & `google_mlkit_document_scanner` absen |
| Modify | `android/app/src/main/AndroidManifest.xml` | Tambah `<uses-permission android:name="android.permission.CAMERA" />` |
| Modify | `lib/models/ai_chat.dart` | Tambah `int? remainingQuota` di `AiChatSuccess` & parser `remainingQuota` / `remaining_quota` |
| Modify | `lib/models/receipt_ocr_result.dart` | Tambah `int? remainingQuota` di `ReceiptOcrResult` serta model `OcrProcessingStage`, `OcrProcessingUpdate`, `OcrDetectedBox`, `ReceiptOcrPreview` |
| Modify | `lib/services/gateway_ai_service.dart` | Trigger `onQuotaUpdated` pada HTTP 200 dan HTTP 429 |
| Modify | `lib/services/gateway_ocr_service.dart` | Parse `remainingQuota`, trigger `onQuotaUpdated` pada HTTP 200/429, emit `OcrProcessingUpdate` |
| Modify | `lib/providers/ai_chat_provider.dart` | Terima `onQuotaUpdated` & teruskan kuota sukses / 429 |
| Modify | `lib/providers/settings_provider.dart` | Tambah `ocrOfflineOnly`, `lastKnownAiQuota`, `lastKnownAiQuotaUpdatedAt`, `recordAiQuota`, serta injeksi `clock` |
| Modify | `lib/main.dart` | Sambungkan `SettingsProvider.recordAiQuota` & `isOfflineOnly: () => ctx.read<SettingsProvider>().ocrOfflineOnly` |
| Modify | `lib/features/home/widgets/home_hero_card.dart` | Ganti squircle ke-4 (`Rutin`) menjadi `Tanya AI` (`onAiTap`) |
| Modify | `lib/features/home/screens/home_screen.dart` | Ganti prop `onRecurringTap` quick action dengan `onAiTap` |
| Create | `lib/features/report/widgets/report_ai_entry_card.dart` | Glass card ramping kontekstual `"Tanya AI soal periode ini"` di Statistik |
| Modify | `lib/features/report/screens/monthly_report_screen.dart` | Pasang `ReportAiEntryCard` di tab Bulanan setelah `WealthSummaryCard` |
| Modify | `lib/features/settings/screens/settings_screen.dart` | Cabut tile `Asisten Keuangan`; tambah kontrol `Scan Struk Offline Saja` & `Status & Kuota AI` |
| Modify | `lib/features/shell/screens/main_screen.dart` | Oper `_openAiAssistant` ke `HomeScreen` & `MonthlyReportScreen`; cabut dari `SettingsScreen`; `_startScanFromHome` membuka `CustomCameraScreen` |
| Create | `lib/services/receipt_image_processor.dart` | Isolate `compute()` untuk rotasi 90° + `copyCrop` dengan *rect clamping* aman & fallback gambar asli |
| Modify | `lib/services/receipt_ocr_service.dart` | Perbarui kontrak `extractReceipt(..., {onProgress, precomputedLocalText})` |
| Modify | `lib/services/ocr_service.dart` | Tambah `extractPreviewWithBoxes(String imagePath)` (1x pass MLKit + deteksi kandidat total) & dukungan reuse `precomputedText` |
| Modify | `lib/services/local_ocr_service.dart` | Terima `precomputedLocalText` agar pass-0 MLKit dari Quick-Pass dipakai ulang |
| Modify | `lib/services/hybrid_ocr_service.dart` | Hormati `isOfflineOnly`, teruskan `onProgress` & `precomputedLocalText` saat fallback lokal |
| Create | `lib/features/scan/widgets/camera_fallback_view.dart` | UI fallback ramah saat izin ditolak / kamera gagal (`Pilih dari Galeri`, `Buka Pengaturan`, `Catat manual saja`) |
| Create | `lib/features/scan/screens/custom_camera_screen.dart` | Viewfinder kamera custom (`camera` + Galeri + lifecycle observer + corner brackets monokrom) |
| Create | `lib/features/scan/widgets/receipt_crop_overlay.dart` | Overlay crop pure-Flutter 4 sudut seret + normalized `Rect` clamp ≥15% |
| Create | `lib/features/scan/screens/receipt_preview_crop_screen.dart` | Layar Preview & Crop singkat (`Putar 90°`, `Reset`, `Foto Ulang`, `Proses Struk`) |
| Create | `lib/features/scan/widgets/optical_receipt_overlay.dart` | `CustomPainter` dalam `RepaintBoundary` untuk `boundingBox` kaca monokrom, highlight `#10B981`, dan *frosted optical sweep* |
| Modify | `lib/features/scan/widgets/scan_processing_view.dart` | Ganti spinner polos menjadi `OpticalProcessingView` (`OpticalReceiptGlassCard` + `Live Pipeline Stage GlassCard` + `Batalkan Scan`) |
| Modify | `lib/features/scan/screens/scan_receipt_screen.dart` | Terima `initialImagePath` & `isTemporaryImage`, jalankan Quick-Pass + `HybridOcrService` paralel, jaga cleanup & kontrak Navigator |
| Modify | `.agents/rules/project-context.md` | Catat file baru, dependency `camera`, dan pembaruan alur scan & AI entry point |
| Modify | `progress/progress.md` | Tambah entri implementasi + Chaos Note teruji |

---

### Task 1: Dependency `camera`, Izin Android, & Audit Kebersihan `google_mlkit_document_scanner`

**Files:**
- Modify: `pubspec.yaml`
- Modify: `android/app/src/main/AndroidManifest.xml`
- Verify: `ios/Runner/Info.plist`

**Interfaces:**
- Produces: Package `camera: ^0.11.1` tersedia untuk `CustomCameraScreen`; izin `android.permission.CAMERA` terdaftar di manifest Android.

- [ ] **Step 1: Audit sisa referensi `google_mlkit_document_scanner` dan pastikan `permission_handler` terpasang**

Jalankan perintah PowerShell untuk memastikan nol sisa referensi `google_mlkit_document_scanner`:
```powershell
Select-String -Path (Get-ChildItem -Path lib, test, android, ios -Recurse -File).FullName -Pattern "google_mlkit_document_scanner|DocumentScanner"
```
Expected: Output kosong (0 kecocokan) dan `permission_handler: ^12.0.1` tercatat di `pubspec.yaml`.

- [ ] **Step 2: Tambah `camera: ^0.11.1` ke `pubspec.yaml` dan izin `CAMERA` di `AndroidManifest.xml`**

Di `pubspec.yaml` (bagian `dependencies:`), tambahkan `camera: ^0.11.1`.  
Di `android/app/src/main/AndroidManifest.xml` (di atas tag `<application>`), tambahkan:
```xml
<uses-permission android:name="android.permission.CAMERA" />
```

- [ ] **Step 3: Jalankan `flutter pub get` dan cek `dart analyze`**

Run: `flutter pub get; if ($?) { dart analyze }`
Expected: `Got dependencies!` dan `No issues found!`.

---

### Task 2: Pelacakan `remainingQuota` (`/v1/chat` & `/v1/ocr`) & State `ocrOfflineOnly` di `SettingsProvider`

**Files:**
- Modify: `lib/models/ai_chat.dart`
- Modify: `lib/models/receipt_ocr_result.dart`
- Modify: `lib/services/gateway_ai_service.dart`
- Modify: `lib/services/gateway_ocr_service.dart`
- Modify: `lib/providers/ai_chat_provider.dart`
- Modify: `lib/providers/settings_provider.dart`
- Modify: `lib/main.dart`
- Test: `test/services/gateway_ai_service_test.dart`, `test/services/gateway_ocr_service_test.dart`, `test/providers/settings_provider_ai_controls_test.dart` (Create)

**Interfaces:**
- Produces:
  - `AiChatSuccess.remainingQuota` (`int?`) & `ReceiptOcrResult.remainingQuota` (`int?`)
  - `GatewayAiService(..., {void Function(int remainingQuota)? onQuotaUpdated})`
  - `GatewayOcrService(..., {void Function(int remainingQuota)? onQuotaUpdated})`
  - `AiChatProvider(..., {void Function(int remainingQuota)? onQuotaUpdated})`
  - `SettingsProvider`: `bool get ocrOfflineOnly`, `Future<void> setOcrOfflineOnly(bool value)`, `int? get lastKnownAiQuota`, `DateTime? get lastKnownAiQuotaUpdatedAt`, `Future<void> recordAiQuota(int remainingQuota, {DateTime? at})`, plus constructor `DateTime Function()? clock`.

- [ ] **Step 1: Tulis failing tests untuk `remainingQuota` parsing & `SettingsProvider` AI controls**

Di `test/services/gateway_ai_service_test.dart`:
- Tambah test `HTTP 200 memetakan remainingQuota dan memanggil onQuotaUpdated` (assert `success.remainingQuota` & callback nilai `int`, serta test saat `remainingQuota` bernilai `"invalid"` / `-3` → `null`).
- Tambah test `HTTP 429 memanggil onQuotaUpdated(0)`.

Di `test/services/gateway_ocr_service_test.dart`:
- Tambah test `HTTP 200 memetakan remainingQuota dan memanggil onQuotaUpdated` (memanfaatkan `_successJson` yang sudah memiliki `"remainingQuota": 4`).
- Tambah test `HTTP 429 memanggil onQuotaUpdated(0)`.

Buat `test/providers/settings_provider_ai_controls_test.dart`:
```dart
// 1. setOcrOfflineOnly menyimpan ke Hive dan memanggil notifyListeners
// 2. recordAiQuota menyimpan nilai >= 0 untuk hari yang sama; nilai negatif diabaikan
// 3. lastKnownAiQuota mengembalikan null ketika tanggal pencatatan berbeda hari (FixedClock)
```

- [ ] **Step 2: Run test untuk memastikan gagal**

Run: `flutter test test/services/gateway_ai_service_test.dart test/services/gateway_ocr_service_test.dart test/providers/settings_provider_ai_controls_test.dart`
Expected: FAIL (property/method belum didefinisikan).

- [ ] **Step 3: Implementasikan `remainingQuota` di model, service, provider, dan `main.dart`**

- `lib/models/ai_chat.dart` & `lib/models/receipt_ocr_result.dart`: tambah `final int? remainingQuota;` dan helper `int? parseQuota(dynamic raw)` yang hanya menerima `num` finite `>= 0` (membaca key `'remainingQuota'` atau `'remaining_quota'`, mengembalikan `null` untuk string/negatif/NaN).
- `lib/services/gateway_ai_service.dart` & `lib/services/gateway_ocr_service.dart`: tambah parameter opsional `onQuotaUpdated`; panggil `onQuotaUpdated?.call(quota)` pada HTTP 200 jika `quota != null`, dan `onQuotaUpdated?.call(0)` pada HTTP 429.
- `lib/providers/ai_chat_provider.dart`: teruskan `success.remainingQuota` ke `onQuotaUpdated` saat `AiChatSuccess` diterima (dan `0` bila `error.code == 'RATE_LIMITED'`).
- `lib/providers/settings_provider.dart`: tambah `clock` opsional (`DateTime.now`), getter/setter `ocrOfflineOnly` (key Hive `'ocr_offline_only'`, default `false`), `recordAiQuota` (key Hive `'ai_remaining_quota'` & `'ai_quota_updated_at'`), dan `lastKnownAiQuota` yang mengembalikan `null` jika tanggal `updatedAt` tidak sama dengan tanggal `clock()`.
- `lib/main.dart`: sambungkan `onQuotaUpdated: (q) => ctx.read<SettingsProvider>().recordAiQuota(q)` ke `AiChatProvider` dan `GatewayOcrService`.

- [ ] **Step 4: Run test dan pastikan seluruhnya lulus**

Run: `flutter test test/services/gateway_ai_service_test.dart test/services/gateway_ocr_service_test.dart test/providers/settings_provider_ai_controls_test.dart`
Expected: PASS seluruhnya.

---

### Task 3: Topik 1 UI — Entry Point AI (`HomeHeroCard`, `ReportAiEntryCard`) & Kontrol Teknis `SettingsScreen`

**Files:**
- Modify: `lib/features/home/widgets/home_hero_card.dart`
- Modify: `lib/features/home/screens/home_screen.dart`
- Create: `lib/features/report/widgets/report_ai_entry_card.dart`
- Modify: `lib/features/report/screens/monthly_report_screen.dart`
- Modify: `lib/features/settings/screens/settings_screen.dart`
- Modify: `lib/features/shell/screens/main_screen.dart`
- Test: `test/widgets/ai_placement_and_settings_controls_test.dart` (Create)

**Interfaces:**
- Consumes: `SettingsProvider.ocrOfflineOnly`, `setOcrOfflineOnly`, `lastKnownAiQuota` (Task 2).
- Produces:
  - `HomeHeroCard(..., {VoidCallback? onAiTap})` dengan quick action `Tanya AI` (`Key('home_ai_action')`).
  - `HomeScreen(..., {VoidCallback? onAiTap})`.
  - `ReportAiEntryCard({super.key, required VoidCallback onTap})` (`Key('report_ai_entry_card')`).
  - `MonthlyReportScreen({super.key, this.onAiTap})`.

- [ ] **Step 1: Tulis failing widget test di `test/widgets/ai_placement_and_settings_controls_test.dart`**

Verifikasi:
1. `HomeHeroCard` menampilkan 4 quick actions: `Catat`, `Scan`, `Tabung`, `Tanya AI` (tidak ada `Rutin`), dan tap `Key('home_ai_action')` memanggil `onAiTap`.
2. `ReportAiEntryCard` merender tanpa overflow di lebar `320px` + `TextScaler.linear(2.0)` dan tap memicu `onTap`.
3. `SettingsScreen` tidak lagi menampilkan `Key('settings_ai_assistant_tile')`; menampilkan toggle `Scan Struk Offline Saja` (`Key('settings_ocr_offline_toggle')`) yang mengubah `SettingsProvider.ocrOfflineOnly`, serta baris `Status & Kuota AI` (`Key('settings_ai_quota_tile')`) yang menampilkan `"Mode Lokal"` saat offline, `"3 tersisa"` saat `lastKnownAiQuota == 3`, dan `"Aktif"` saat dikonfigurasi tanpa kuota tercatat.

- [ ] **Step 2: Run test untuk memastikan gagal**

Run: `flutter test test/widgets/ai_placement_and_settings_controls_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implementasikan perubahan UI Topik 1 sesuai `DESIGN.md`**

- `HomeHeroCard` & `HomeScreen`: ganti squircle `Rutin` (`onRecurringTap`) menjadi `Tanya AI` (`onAiTap`, `Key('home_ai_action')`, ikon `HugeIcons.strokeRoundedSparkles` warna `AppTheme.deepInk` — monokrom, tanpa neon).
- `ReportAiEntryCard`: `GlassCard(borderRadius: 20, padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14))` 1 baris: lingkaran putih `38×38` ikon `HugeIcons.strokeRoundedSparkles`, judul `"Tanya AI soal periode ini"` + subjudul `"Analisis pengeluaran & sisa jatah harian"`, pill `#141824` bertuliskan `"Tanya"`. Pasang di `MonthlyReportScreen._buildMonthlyTab` tepat setelah `WealthSummaryCard` dan sebelum header `Rincian Kategori` bila `widget.onAiTap != null`.
- `SettingsScreen`: hapus parameter `onOpenAiAssistant` dan `settings_ai_assistant_tile`; tambah seksi `"AI & Pemindai Struk"` dengan `SettingsToggleTile` (`Scan Struk Offline Saja`, `Key('settings_ocr_offline_toggle')`) dan `SettingsTile` (`Status & Kuota AI`, `Key('settings_ai_quota_tile')` + dialog ringkas info kuota saat di-tap).
- `MainScreen`: teruskan `onAiTap: _openAiAssistant` ke `HomeScreen` dan `MonthlyReportScreen`; pakai `const SettingsScreen()`.

- [ ] **Step 4: Run test Topik 1 dan `dart analyze`**

Run: `flutter test test/widgets/ai_placement_and_settings_controls_test.dart; if ($?) { dart analyze }`
Expected: PASS dan 0 error/warning.

---

### Task 4: `ReceiptImageProcessor` — Isolate Crop, Rotasi 90°, Clamping, & Cleanup File Sementara

**Files:**
- Create: `lib/services/receipt_image_processor.dart`
- Test: `test/services/receipt_image_processor_test.dart` (Create)

**Interfaces:**
- Produces:
  - `class ReceiptCropRequest { final String sourcePath; final Rect normalizedRect; final int quarterTurns; final bool sourceIsTemporary; }`
  - `class ReceiptCropResult { final String outputPath; final bool isTemporaryFile; final bool usedFallbackOriginal; }`
  - `class ReceiptImageProcessor { static Future<ReceiptCropResult> process(ReceiptCropRequest request); static Rect clampNormalizedRect(Rect rect, {double minExtent = 0.15}); static Future<void> safeDeleteIfTemporary(String? path, {required bool isTemporary}); }`

- [ ] **Step 1: Tulis failing unit tests di `test/services/receipt_image_processor_test.dart`**

Skenario wajib (termasuk Chaos):
1. `clampNormalizedRect` menormalkan `Rect` terbalik (`left > right`, `top > bottom`), di luar `[0, 1]`, dan menjaga lebar/tinggi minimal `0.15`.
2. Crop & rotasi `quarterTurns = 1` (90°) menghasilkan file JPEG valid baru di folder temp dengan dimensi terputar sesuai ekspektasi.
3. Gambar 0 byte / korup mengembalikan fallback aman ke `sourcePath` (`usedFallbackOriginal: true`) atau melempar exception terkontrol tanpa `RangeError` / `DivideByZero`.
4. `safeDeleteIfTemporary(path, isTemporary: false)` **tidak** menghapus file asli (melindungi foto galeri pengguna), sedangkan `isTemporary: true` menghapus file dengan aman.

- [ ] **Step 2: Run test untuk memastikan gagal**

Run: `flutter test test/services/receipt_image_processor_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implementasikan `ReceiptImageProcessor` dengan `compute()` isolate**

- Di isolate top-level: `img.decodeImage` → `img.bakeOrientation` → `img.copyRotate(angle: quarterTurns * 90)` jika `quarterTurns % 4 != 0` → hitung koordinat piksel dari `clampNormalizedRect` → `img.copyCrop` (jika bukan full `0..1` atau `quarterTurns % 4 != 0`) → `img.encodeJpg(quality: 92)`.
- Tulis output ke `getTemporaryDirectory()` (`crop_<timestamp>.jpg`) dan kembalikan `ReceiptCropResult(outputPath: ..., isTemporaryFile: true)`. Bila tidak ada perubahan (`rect == (0,0,1,1)` & `quarterTurns % 4 == 0`), langsung kembalikan `sourcePath` dengan `isTemporaryFile: sourceIsTemporary`.

- [ ] **Step 4: Run test untuk memastikan lulus**

Run: `flutter test test/services/receipt_image_processor_test.dart`
Expected: PASS.

---

### Task 5: Upgrade Pipeline OCR — Stage Events, Quick-Pass MLKit `boundingBox`, `ocrOfflineOnly`, & Pass-0 Reuse

**Files:**
- Modify: `lib/models/receipt_ocr_result.dart`
- Modify: `lib/services/receipt_ocr_service.dart`
- Modify: `lib/services/ocr_service.dart`
- Modify: `lib/services/gateway_ocr_service.dart`
- Modify: `lib/services/local_ocr_service.dart`
- Modify: `lib/services/hybrid_ocr_service.dart`
- Modify: `lib/main.dart`
- Test: `test/services/hybrid_ocr_service_test.dart`, `test/services/ocr_quick_pass_test.dart` (Create)

**Interfaces:**
- Produces:
  - `enum OcrProcessingStage { optimizing, compressed, detectingText, analyzingCloud, fallbackLocal }`
  - `class OcrProcessingUpdate { final OcrProcessingStage stage; final int? compressedBytes; final int? detectedBlockCount; final bool isOfflineMode; }`
  - `class OcrDetectedBox { final Rect normalizedRect; final bool isMonetaryCandidate; }`
  - `class ReceiptOcrPreview { final int imageWidth; final int imageHeight; final List<OcrDetectedBox> boxes; final String rawText; }`
  - `ReceiptOcrService.extractReceipt(String imagePath, {void Function(OcrProcessingUpdate)? onProgress, Future<String?>? precomputedLocalText})`
  - `OcrService.extractPreviewWithBoxes(String imagePath)` dan `OcrService.extractText(String imagePath, {String? precomputedPass0Text})`

- [ ] **Step 1: Tulis failing tests di `test/services/hybrid_ocr_service_test.dart` dan `test/services/ocr_quick_pass_test.dart`**

- `hybrid_ocr_service_test.dart`:
  1. Saat `isOfflineOnly: () => true`, `HybridOcrService` langsung memanggil `local` dan **tidak memanggil** `gateway` sama sekali, serta memancarkan `OcrProcessingStage.fallbackLocal` (`isOfflineMode: true`).
  2. Saat gateway gagal dan `precomputedLocalText` berisi teks dengan digit valid, `LocalOcrService` memakai ulang teks tersebut tanpa memanggil MLKit pass-0 ulang.
- `ocr_quick_pass_test.dart`:
  - Uji fungsi murni pemetaan baris teks (`buildOcrDetectedBoxes` dengan input dimensi + daftar baris/boundingBox mock) memastikan koordinat di-normalize ke `0..1` secara aman (tahan `width <= 0`) dan baris `TOTAL Rp 48.500` ditandai `isMonetaryCandidate == true`.

- [ ] **Step 2: Run test untuk memastikan gagal**

Run: `flutter test test/services/hybrid_ocr_service_test.dart test/services/ocr_quick_pass_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implementasikan upgrade pipeline di `OcrService`, `GatewayOcrService`, `LocalOcrService`, `HybridOcrService`, dan `main.dart`**

- Pastikan parameter opsional `{onProgress, precomputedLocalText}` tidak memutus caller/test lama.
- Di `main.dart`, inject `isOfflineOnly: () => ctx.read<SettingsProvider>().ocrOfflineOnly` ke `HybridOcrService`.

- [ ] **Step 4: Run seluruh test OCR service**

Run: `flutter test test/services/hybrid_ocr_service_test.dart test/services/gateway_ocr_service_test.dart test/services/ocr_quick_pass_test.dart`
Expected: PASS.

---

### Task 6: `CustomCameraScreen` & `CameraFallbackView` (Lifecycle-Safe, Galeri, Kontrak Navigator)

**Files:**
- Create: `lib/features/scan/widgets/camera_fallback_view.dart`
- Create: `lib/features/scan/screens/custom_camera_screen.dart`
- Test: `test/features/scan/custom_camera_screen_test.dart` (Create)

**Interfaces:**
- Produces:
  - `CameraFallbackView({super.key, required VoidCallback onPickGallery, required VoidCallback onOpenSettings, required VoidCallback onManualEntry, String? reasonMessage})`
  - `CustomCameraScreen({super.key, Future<PermissionStatus> Function()? requestCameraPermission, Future<String?> Function()? pickGalleryImage, Future<bool> Function()? openAppSettingsAction, CameraSessionAdapter? cameraAdapter})`

- [ ] **Step 1: Tulis failing widget tests di `test/features/scan/custom_camera_screen_test.dart`**

Skenario wajib (termasuk Chaos):
1. Izin kamera `permanentlyDenied` atau adapter melempar `CameraException` → menampilkan `CameraFallbackView` (`"Kamera belum bisa diakses"`, tombol `Pilih dari Galeri`, `Buka Pengaturan`, `Catat manual saja`), tanpa blank screen.
2. Tap `Catat manual saja` memakai `pushReplacement` ke `AddExpenseScreen` (verifikasi `MainScreen` tetap di stack bawah).
3. Tap `Galeri` yang mengembalikan path foto langsung melepas kamera dan `pushReplacement` ke `ReceiptPreviewCropScreen(imagePath: ..., fromCamera: false)`.
4. `didChangeAppLifecycleState(AppLifecycleState.paused)` melepas `CameraController`, dan `resumed` menginisialisasi ulang dengan aman; tap ganda tombol shutter hanya menjalankan 1 capture (*single-flight lock*).

- [ ] **Step 2: Run test untuk memastikan gagal**

Run: `flutter test test/features/scan/custom_camera_screen_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implementasikan `CameraFallbackView` & `CustomCameraScreen` sesuai FigCraft Frame `05` & `07`**

- Terapkan `WidgetsBindingObserver`, `ResolutionPreset.high`, `enableAudio: false`, top frosted controls (`×`, pill `"Posisikan struk dalam bingkai"`, Flash toggle), 4 *corner brackets* putih monokrom (tanpa neon), bottom frosted dock (`Galeri`, Shutter monokrom, badge `AI + Lokal` / `Lokal` dari `SettingsProvider.ocrOfflineOnly`).

- [ ] **Step 4: Run test `custom_camera_screen_test.dart`**

Run: `flutter test test/features/scan/custom_camera_screen_test.dart`
Expected: PASS.

---

### Task 7: `ReceiptPreviewCropScreen` & `ReceiptCropOverlay` (Pure-Flutter Soft Glassmorphism)

**Files:**
- Create: `lib/features/scan/widgets/receipt_crop_overlay.dart`
- Create: `lib/features/scan/screens/receipt_preview_crop_screen.dart`
- Test: `test/features/scan/receipt_preview_crop_screen_test.dart` (Create)

**Interfaces:**
- Consumes: `ReceiptImageProcessor`, `ReceiptCropRequest`, `ReceiptCropResult` (Task 4).
- Produces: `ReceiptPreviewCropScreen({super.key, required String imagePath, required bool fromCamera, Future<ReceiptCropResult> Function(ReceiptCropRequest)? imageProcessor})`

- [ ] **Step 1: Tulis failing widget tests di `test/features/scan/receipt_preview_crop_screen_test.dart`**

Skenario wajib:
1. Default crop rect awal terpasang aman (`0.08..0.92` kamera, `0.04..0.96` galeri); tombol `Putar 90°` & `Reset` memperbarui state tanpa error.
2. Tap `Foto Ulang` atau `Back` menghapus file mentah **hanya jika** `fromCamera == true`, dan `Foto Ulang` melakukan `pushReplacement` ke `CustomCameraScreen`.
3. Tap `Proses Struk` memanggil `imageProcessor`, menjaga single-flight selama proses isolate, dan `pushReplacement` ke `ScanReceiptScreen(initialImagePath: ..., isTemporaryImage: ...)`.

- [ ] **Step 2: Run test untuk memastikan gagal**

Run: `flutter test test/features/scan/receipt_preview_crop_screen_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implementasikan `ReceiptCropOverlay` & `ReceiptPreviewCropScreen`**

- Pure-Flutter Soft Glassmorphism (`PastelMeshBackground`, `#141824` Primary CTA `"Proses Struk"`, tombol sekunder `"Foto Ulang"`, tombol ikon `"Putar 90°"` & `"Reset"`, 4 sudut crop yang bisa digeser dengan batas minimal 15%).

- [ ] **Step 4: Run test `receipt_preview_crop_screen_test.dart`**

Run: `flutter test test/features/scan/receipt_preview_crop_screen_test.dart`
Expected: PASS.

---

### Task 8: `OpticalProcessingView`, Integrasi `ScanReceiptScreen` & `MainScreen`, Regression Test Kontrak Navigator Stack, & Pembaruan Dokumen Proyek

**Files:**
- Create: `lib/features/scan/widgets/optical_receipt_overlay.dart`
- Modify: `lib/features/scan/widgets/scan_processing_view.dart`
- Modify: `lib/features/scan/screens/scan_receipt_screen.dart`
- Modify: `lib/features/shell/screens/main_screen.dart`
- Create: `test/features/scan/optical_processing_view_test.dart`
- Create: `test/features/scan/scan_navigation_stack_test.dart`
- Modify: `.agents/rules/project-context.md`
- Modify: `progress/progress.md`

**Interfaces:**
- Consumes: `ReceiptOcrPreview`, `OcrProcessingUpdate` (Task 5), `CustomCameraScreen` (Task 6), `ReceiptPreviewCropScreen` (Task 7), `ReceiptImageProcessor.safeDeleteIfTemporary` (Task 4).
- Produces: `ScanReceiptScreen({super.key, this.autoStartScan = false, this.initialImagePath, this.isTemporaryImage = false, Future<ReceiptOcrPreview?> Function(String)? previewExtractor})`.

- [ ] **Step 1: Tulis failing tests di `test/features/scan/optical_processing_view_test.dart` & `test/features/scan/scan_navigation_stack_test.dart`**

- `optical_processing_view_test.dart`:
  1. Menampilkan kartu tahap `Live Pipeline Stage GlassCard` (`optimizing` → `✓ 380 KB` → `✓ 14 blok teks` → `Cloud AI` / `Lokal`) dengan `tabular-nums`, tanpa overflow di layar `320px` + `TextScaler.linear(2.0)`.
  2. Tap `Batalkan Scan` memanggil callback `onCancel` (yang memicu `ReceiptOcrService.cancel()`).
- `scan_navigation_stack_test.dart` (**Regression Test Kontrak Navigator Stack**):
  1. Simulasikan alur penuh: `MainScreen` (`push`) → `CustomCameraScreen` (`pushReplacement`) → `ReceiptPreviewCropScreen` (`pushReplacement`) → `ScanReceiptScreen` (`pushReplacement`) → `AddExpenseScreen` (`pop` saat Simpan / Back) → **assert** halaman yang tampil kembali adalah `MainScreen` (bukan black screen / stack kosong).
  2. Simulasikan jalur `Foto Ulang`, `Scan Ulang`, `Catat manual saja`, dan `Batalkan Scan` → pastikan kedalaman stack tetap konsisten dan kembali bersih ke `MainScreen`.

- [ ] **Step 2: Run test untuk memastikan gagal**

Run: `flutter test test/features/scan/optical_processing_view_test.dart test/features/scan/scan_navigation_stack_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implementasikan `OpticalReceiptOverlay`, `ScanProcessingView`, `ScanReceiptScreen`, dan `MainScreen._startScanFromHome`**

- `OpticalReceiptOverlay`: `RepaintBoundary` + `CustomPaint` menggambar kotak kaca monokrom (`#141824` 6% fill / 55% stroke) untuk `OcrDetectedBox`, highlight `#10B981` + badge `#141824` `"Total terdeteksi"` untuk `isMonetaryCandidate`, dan *frosted optical sweep* putih-perak.
- `ScanReceiptScreen`: saat menerima `initialImagePath`, jalankan `previewExtractor` (default `OcrService.extractPreviewWithBoxes`) paralel dengan `_ocrService.extractReceipt(path, onProgress: ..., precomputedLocalText: ...)`; jaga `_activeRequestId` agar hasil terlambat setelah `Batalkan Scan` atau `dispose()` tidak memanggil `setState`; hapus file sementara saat `Batalkan Scan`, `Scan Ulang`, `Gunakan & Lanjut`, `Isi Manual`, atau `dispose()` bila `isTemporaryImage == true`.
- `MainScreen._startScanFromHome`: `Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomCameraScreen()))`.

- [ ] **Step 4: Perbarui `.agents/rules/project-context.md` dan `progress/progress.md`**

Catat file baru (`report_ai_entry_card.dart`, `receipt_image_processor.dart`, `custom_camera_screen.dart`, `camera_fallback_view.dart`, `receipt_preview_crop_screen.dart`, `receipt_crop_overlay.dart`, `optical_receipt_overlay.dart`), dependency `camera`, serta Chaos Note hasil pengujian di `progress/progress.md`.

- [ ] **Step 5: Verifikasi Akhir Lengkap & Tawarkan Commit ke User**

Run:
```powershell
dart analyze; if ($?) { flutter test --reporter=compact }
```
Expected: `dart analyze` = 0 error & 0 warning; `flutter test` = 100% PASS (termasuk semua test lama & baru).  
Terakhir: periksa `git status`, ringkas hasil & Chaos Note untuk user, dan **tawarkan pesan Conventional Commits** (jangan jalankan `git commit` / `git push` sendiri tanpa instruksi user).
