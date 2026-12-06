# Desain Fitur: Penempatan Asisten Keuangan AI & Custom Camera OCR ("Frosted Optical Studio")

**Tanggal:** 6 Desember 2026  
**Status:** Menunggu Persetujuan  
**Acuan Desain:** `DESIGN.md` (Soft Glassmorphism & Pastel Mesh)  
**Referensi Visual FigCraft:** `Money Tracker.figcraft` — Halaman `04 · Asisten Keuangan AI` (`05 · OCR — Custom Camera Viewfinder`, `06 · OCR — Optical Processing`, `07 · OCR — Fallback / Izin Kamera`; export: `D:\Zarva\design\figcraft\exports\money-tracker-05-ocr-camera-states.png`)

---

## 1. Ringkasan & Tujuan (Intent & Why)

Dokumen ini merangkum desain dua perubahan yang saling melengkapi pada **Money Tracker**:

1. **Penempatan Asisten Keuangan AI (Topik 1):**
   Saat ini pintu masuk `Asisten Keuangan` tersembunyi di dalam tab `Pengaturan` (`SettingsScreen`), sehingga pengguna harian jarang menemukannya saat membuka aplikasi maupun saat mengevaluasi pengeluaran. Perubahan ini memindahkan akses AI ke dua titik paling relevan—**Beranda** (sebagai *quick action* harian) dan **Statistik** (sebagai *entry card* kontekstual)—sementara **Pengaturan** difokuskan pada kontrol teknis (mode OCR offline & informasi status/kuota AI).
2. **Custom Camera UI + Preview/Crop + Optical Processing OCR (Topik 2):**
   Saat ini pemindaian struk masih melempar pengguna ke kamera sistem lewat `image_picker` dan menampilkan lingkaran spinner polos di `ScanProcessingView`, sehingga foto struk disembunyikan dan proses terasa seperti "kotak hitam". Perubahan ini menghadirkan pengalaman kamera milik Money Tracker sendiri (*Frosted Optical Studio*) dengan alur **Viewfinder (`camera` + Galeri) → Preview & Crop Singkat → Optical Processing Berbasis Data Nyata → Scan Result**, tetap 100% monokromatik sesuai `DESIGN.md`.

---

## 2. Goals, Non-Goals, & Anti-Goals

### Goals
- Menjadikan Asisten Keuangan AI mudah ditemukan dari **Beranda** (Quick Action `Tanya AI`) dan **Statistik** (`ReportAiEntryCard` kontekstual).
- Memfokuskan **Pengaturan** pada kontrol teknis: toggle **"Scan Struk Offline Saja"** (`ocrOfflineOnly`, tersimpan di Hive via `SettingsProvider`) serta informasi **Status & Kuota AI** secara jujur berdasarkan konfigurasi dan respons gateway terakhir yang diketahui.
- Menggantikan pemanggilan kamera sistem langsung dengan `CustomCameraScreen` berbasis package `camera`, lengkap dengan tombol ambil dari galeri (`image_picker`), kontrol flash, panduan bingkai, dan fallback state ramah bila izin/kamera gagal.
- Menambahkan tahap **Preview & Crop Singkat** (`ReceiptPreviewCropScreen`) murni di Flutter bergaya `DESIGN.md` (4 sudut crop + rotasi 90° + reset) sebelum proses OCR dimulai.
- Menggantikan spinner polos `ScanProcessingView` dengan **Optical Processing Visualizer** yang memproses **paralel**: MLKit quick-pass untuk menggambar `boundingBox` teks asli di atas foto struk + stage events nyata dari `HybridOcrService` + *reuse* teks pass-0 bila harus fallback ke OCR lokal.

### Non-Goals
- **Tidak** menjalankan live AR MLKit `startImageStream` di viewfinder kamera (menghindari panas/lag di HP kelas menengah dan bug rotasi YUV/NV21 antar vendor Android).
- **Tidak** membuat *auto-perspective 3D warp* / *de-skew* geometri kompleks pada kertas miring.
- **Tidak** memakai plugin crop native pihak ketiga (seperti UCrop) yang tampilannya keluar dari bahasa desain Soft Glassmorphism.
- **Tidak** mengubah alur simpan transaksi di `AddExpenseScreen` selain kontrak `prefill` yang sudah tersedia (`preSelectedCategory`, `preFilledAmount`, `preFilledNote`, `preFilledDate`).
- **Tidak** mengarang endpoint backend baru (seperti `GET /v1/quota`) apabila server AI Gateway belum menyediakannya.

### Anti-Goals
- Layar hitam atau *blank screen* saat izin kamera ditolak atau saat aplikasi berpindah ke *background* lalu kembali ke *foreground*.
- Efek laser/garis hijau atau ungu neon khas scanner/AI generik yang melanggar `DESIGN.md`.
- Animasi progress palsu yang berjalan sendiri tanpa terhubung ke tahapan nyata kompresi, deteksi blok teks, dan request jaringan.
- Logika database Hive, MLKit, atau pemrosesan gambar byte-level ditaruh di dalam widget UI (`screens/` / `widgets/`).

---

## 3. Batasan & Standar Proyek (Constraints)

1. **Design System (`DESIGN.md` Mutlak):**
   - Kanvas `#F6F7FA` + Pastel Mesh (`#E1EAFF`, `#ECEAF7`, `#D1FAE5`, `#FEE2E2`).
   - Kartu kaca `rgba(255,255,255,0.58–0.80)` dengan rim putih, sudut squircle `20–24px` / pill `9999px`.
   - Charcoal Anchor `#141824` sebagai fokus aksi utama (maks 1 fokus utama per area).
   - Tipografi `Plus Jakarta Sans` dengan `AppTheme.tabularFigures` (`tabular-nums`) pada seluruh angka/telemetri (ukuran KB, jumlah blok teks, durasi detik).
   - Warna semantik `#10B981` hanya untuk highlight *monetary anchor* (`Total terdeteksi`), bukan neon/dekoratif.
2. **Arsitektur SOLID & Layer Separation (`AGENTS.md`):**
   - Dependensi masuk via constructor DI (tidak membuat service/Hive langsung di dalam widget).
   - Seluruh operasi CPU berat (crop, rotasi 90°, resize/kompresi JPEG) wajib dijalankan di *background isolate* via `compute()`.
   - Perubahan `.dart` di `features/`, `services/`, atau `providers/`, serta penambahan dependency di `pubspec.yaml`, wajib memperbarui `.agents/rules/project-context.md`.
3. **Izin Platform (Platform Permissions):**
   - `android/app/src/main/AndroidManifest.xml` **wajib** menambahkan `<uses-permission android:name="android.permission.CAMERA" />`.
   - `ios/Runner/Info.plist` **wajib** memiliki `NSCameraUsageDescription` dan `NSPhotoLibraryUsageDescription` yang jelas dalam Bahasa Indonesia.
4. **Performa Perangkat Menengah:**
   - Kamera dikunci ke `ResolutionPreset.high` (cukup 1080p, mencegah OOM pada sensor 12–48MP).
   - Preview gambar di layar menggunakan `cacheWidth: 1080`.
   - Overlay `boundingBox` dan sapuan *frosted optical sweep* diisolasi di `RepaintBoundary` + `CustomPainter`.
5. **Chaos Engineering Gate:**
   - Minimal 2 skenario kegagalan teruji per area (kamera/izin, lifecycle, cancel mid-flight, crop ekstrem, fallback offline/gateway error).

---

## 4. Pendekatan yang Dipertimbangkan & Keputusan Final

### Topik 1 — Penempatan Asisten Keuangan AI
| Pendekatan | Kelebihan | Kekurangan | Status |
|---|---|---|---|
| **A. AppBar Beranda + Tombol Statistik** | Selalu terlihat di atas tanpa menyentuh dock | Header Beranda jadi ramai dengan badge transaksi | Ditolak |
| **B. Quick Action Beranda (`Tanya AI`) + Card Kontekstual Statistik + Pengaturan Fokus Teknis** | Sejajar dengan aksi harian (`Catat`, `Scan`, `Tabung`); `Rutin` tetap aman di sheet FAB `+`; Statistik punya pemicu analisis kontekstual | Menggeser `Rutin` dari quick action Beranda | **Dipilih User** |
| **C. Inline Banner Saja di Statistik** | Sangat kontekstual untuk evaluasi | Tersembunyi dari Beranda saat pertama buka app | Ditolak |

### Topik 2 — Arsitektur Kamera & Optical Processing OCR
| Pendekatan | Kelebihan | Kekurangan | Status |
|---|---|---|---|
| **A. Custom Camera (`camera`) → Preview/Crop Singkat → Optical Visualizer (`boundingBox` paralel pasca-foto)** | UX menyatu dari viewfinder hingga hasil; `boundingBox` presisi (tidak goyang); HP kelas menengah tetap 60fps | Tambah dependency `camera` & perlu jaga lifecycle kamera + fallback izin | **Dipilih User** |
| **B. Full Live AR (`camera` + `startImageStream` MLKit)** | Kotak muncul live sebelum jepret | Berat/panas di HP menengah, rawan bug rotasi YUV420/NV21 & miss aspect ratio | Ditolak |
| **C. Kamera Sistem (`image_picker`) + Optical Visualizer** | Nol risiko bug hardware kamera | Tidak terasa sebagai kamera milik Money Tracker | Ditolak |

---

## 5. Desain Rinci — Topik 1: Entry Point AI & Kontrol Teknis Pengaturan

### 5.1 Beranda (`HomeScreen` & `HomeHeroCard`)
- **File terkait:** `lib/features/shell/screens/main_screen.dart`, `lib/features/home/screens/home_screen.dart`, `lib/features/home/widgets/home_hero_card.dart`.
- `MainScreen` meneruskan `onAiTap: _openAiAssistant` ke `HomeScreen` (menggantikan penggunaan `onRecurringTap` di Quick Action Beranda, sementara akses `Langganan Rutin` tetap tersedia di bottom sheet FAB `+` melalui `showAddTransactionSheet` dan di `SettingsScreen`).
- Susunan 4 *Quick Action Squircles* pada `HomeHeroCard` menjadi:
  1. `Catat` (`HugeIcons.strokeRoundedAdd01`)
  2. `Scan` (`HugeIcons.strokeRoundedScan`)
  3. `Tabung` (`HugeIcons.strokeRoundedWallet01`)
  4. `Tanya AI` (`HugeIcons.strokeRoundedSparkles` atau ikon chat/AI monokrom `HugeIcons` di `AppTheme.deepInk`, tanpa gradasi neon/ungu).

### 5.2 Statistik (`MonthlyReportScreen` & `ReportAiEntryCard`)
- **File terkait:** `lib/features/report/screens/monthly_report_screen.dart`, `lib/features/report/widgets/report_ai_entry_card.dart` (baru).
- `MainScreen` meneruskan `onAiTap: _openAiAssistant` ke `MonthlyReportScreen`.
- `[Keputusan Desain]` `ReportAiEntryCard` ditampilkan pada **tab Bulanan** tepat di antara `WealthSummaryCard` dan header section `Rincian Kategori` (jarak vertikal `16px` atas, `20px` bawah), agar langsung muncul setelah ringkasan tren, donat kategori, dan total kekayaan tanpa mengganggu tab Tahunan.
- Anatomi `ReportAiEntryCard`:
  - Wadah `GlassCard` ramping (`borderRadius: 20`, padding `14px 16px`), 1 baris horizontal:
  - Kiri: lingkaran putih `38×38` dengan ikon `HugeIcons` monokrom `#141824`.
  - Tengah: judul `"Tanya AI soal periode ini"` (`14px`, `FontWeight.w700`, `#141824`) + subjudul 1 baris `"Analisis pengeluaran & sisa jatah harian"` (`12px`, `#586074`).
  - Kanan: pill aksi monokrom `#141824` (`borderRadius: 999`) bertuliskan `"Tanya"` (`12px`, `FontWeight.w700`, `#FFFFFF`).

### 5.3 Pengaturan (`SettingsScreen` & `SettingsProvider`)
- **File terkait:** `lib/features/settings/screens/settings_screen.dart`, `lib/providers/settings_provider.dart`, `lib/services/hybrid_ocr_service.dart`, `lib/main.dart`.
- **Pencabutan Entry Chat AI:** Hapus `onOpenAiAssistant` dari `SettingsScreen` dan hapus tile `settings_ai_assistant_tile` dari seksi `Preferensi`.
- **Kontrol Teknis AI & OCR** (ditambahkan sebagai seksi/bagian terstruktur di `SettingsScreen`, mis. seksi `"AI & Pemindai Struk"`):
  1. **Toggle `Scan Struk Offline Saja` (`ocrOfflineOnly`):**
     - Disimpan persisten di Hive box settings via `SettingsProvider` (default `false`).
     - Saat `true`, `HybridOcrService` langsung menjalankan `LocalOcrService` (MLKit on-device) dan melewati `GatewayOcrService` tanpa mengirim gambar ke jaringan.
     - `[Keputusan Desain]` Nilai `ocrOfflineOnly` dibaca oleh `HybridOcrService` melalui fungsi/provider callback `bool Function()? isOfflineOnly` yang di-inject di `main.dart` (constructor DI), sehingga tetap patuh SOLID & mudah diuji.
  2. **Baris Informasi `Status & Kuota AI`:**
     - Menampilkan status layanan secara jujur dari state konfigurasi & respons gateway terakhir (disimpan di memory/Hive ringan tanpa mengarang endpoint kuota baru):
       - Jika `AiGatewayConfig` belum terkonfigurasi: `"Mode Lokal · Gateway belum dikonfigurasi"`.
       - Jika aktif: `"AI Gateway Aktif"` (atau `"Kuota harian habis · Mode lokal aktif"` jika request terakhir terkena HTTP `429`).
       - Tap baris ini dapat membuka dialog/sheet ringkas yang menjelaskan batas kuota harian server (reset otomatis setiap hari) dan pilihan cepat mengaktifkan mode offline bila perlu.

---

## 6. Desain Rinci — Topik 2: Custom Camera + Preview/Crop + Optical Processing

### 6.1 Peta Alur Layar (4 Tahap)

```text
  [Beranda: Scan / FAB+: Scan Struk]
                 │
                 ▼
  (1) CustomCameraScreen  ──(Izin ditolak / kamera gagal)──▶ CameraFallbackView
        │            │                                           │
     [Jepret]     [Galeri]                                 [Pilih dari Galeri]
        └─────┬──────┘                                           │
              ▼ ◀────────────────────────────────────────────────┘
  (2) ReceiptPreviewCropScreen  ──(Foto Ulang)──▶ kembali ke (1)
        │
   [Proses Struk] (crop + rotasi di isolate)
        │
        ▼
  (3) ScanReceiptScreen — OpticalProcessingView
        ├─ Paralel A: MLKit Quick-Pass (boundingBox nyata + pass-0 rawText)
        └─ Paralel B: HybridOcrService (Kompresi → /v1/ocr → atau Fallback Lokal reuse pass-0)
        │
   [Selesai]  (atau [Batalkan Scan] → abort HTTP & bersih temp file)
        │
        ▼
  (4) ScanReceiptScreen — ScanResultView ──▶ AddExpenseScreen
```

### 6.2 Tahap 1 — `CustomCameraScreen` (`lib/features/scan/screens/custom_camera_screen.dart`)
- **Package:** tambah `camera` di `pubspec.yaml` (tetap pertahankan `image_picker` untuk akses Galeri yang aman tanpa perlu izin storage lebar di Android modern).
- **Inisialisasi & Lifecycle:**
  - Cek izin kamera (`permission_handler` atau langsung via `availableCameras()` + `CameraController.initialize()` dengan tangkapan `CameraException`).
  - Gunakan `ResolutionPreset.high` dan `enableAudio: false` (tidak meminta izin mikrofon saat scan struk).
  - Pasang `WidgetsBindingObserver`: saat `AppLifecycleState.inactive` / `paused`, `dispose()` controller secara aman dan set null; saat `resumed`, inisialisasi ulang hanya jika route masih aktif (`ModalRoute.of(context)?.isCurrent`).
- **Tampilan (`05 · OCR — Custom Camera Viewfinder`):**
  - `CameraPreview` memenuhi layar dengan clipping proporsional agar tidak gepeng.
  - Overlay *frosted matte vignette* (`#141824` opacity `0.54`) di luar jendela tengah, plus 4 *corner brackets* putih monokrom (`28px`, tanpa laser neon) dan *focus reticle* tipis yang muncul saat pengguna mengetuk area preview (*tap-to-focus* via `setFocusPoint`).
  - Top bar mengambang: tombol Tutup (`×`), pill panduan `"Posisikan struk dalam bingkai"`, dan tombol Flash (`FlashMode.auto` → `FlashMode.always` → `FlashMode.off`).
  - Bottom frosted dock (`BackdropFilter` blur + `#141824` transparan): tombol **Galeri**, tombol **Shutter** monokrom putih (dengan *single-flight lock* agar tap ganda tidak menjepret 2x), dan pill indikator mode (`AI + Lokal` atau `Lokal` mengikuti `ocrOfflineOnly`).
- **Fallback State (`07 · OCR — Fallback / Izin Kamera`):**
  - Ditampilkan dalam widget terpisah `CameraFallbackView` (`lib/features/scan/widgets/camera_fallback_view.dart`) apabila `PermissionStatus.denied` / `permanentlyDenied`, kamera tidak ditemukan, atau `CameraException` terjadi.
  - Berisi ikon kamera tercoret monokrom `#141824`, pesan ramah `"Kamera belum bisa diakses"`, CTA utama `#141824` **"Pilih dari Galeri"**, tombol sekunder **"Buka Pengaturan"** (`openAppSettings()`), dan tautan **"Catat manual saja"** (langsung ke `AddExpenseScreen`).

### 6.3 Tahap 2 — `ReceiptPreviewCropScreen` (`lib/features/scan/screens/receipt_preview_crop_screen.dart`)
- **Tujuan:** Memberi kendali singkat ke user untuk membuang area meja/latar berlebih atau memutar struk yang miring 90° sebelum dikirim ke OCR, sehingga akurasi meningkat dan ukuran payload mengecil.
- **Implementasi Pure-Flutter (`[Keputusan Desain]`):** dibangun tanpa plugin native eksternal agar mempertahankan kanvas `#F6F7FA` + Pastel Mesh + kartu kaca `DESIGN.md`.
- **Komponen UI:**
  - Header atas: tombol kembali/tutup, judul `"Sesuaikan Struk"`, dan tombol **Putar 90°** + **Reset**.
  - Area tengah: foto struk (`Image.file(..., cacheWidth: 1080)`) dengan overlay area gelap di luar kotak crop, garis bantu tipis 3×3 opsional saat digeser, dan 4 *handle* sudut berwarna putih/charcoal (`#141824`).
  - State crop disimpan sebagai normalized `Rect` (`0.0..1.0`), default awal `Rect.fromLTRB(0.08, 0.08, 0.92, 0.92)` untuk kamera (atau `0.04..0.96` untuk galeri), dengan batas minimum lebar & tinggi `0.15` (15%) agar kotak crop tidak pernah kolaps ke 0 atau terbalik.
  - Bar bawah: tombol sekunder **"Foto Ulang"** (kembali ke kamera / buka galeri ulang) dan Primary CTA `#141824` **"Proses Struk"** (menjalankan pemrosesan crop + rotasi di `compute()` isolate lalu lanjut ke `ScanReceiptScreen`).
- **Service Pemrosesan Gambar (`lib/services/receipt_image_processor.dart`):**
  - Fungsi top-level untuk `compute()`: `decodeImage` → `bakeOrientation` → rotasi kelipatan 90° bila ada → `copyCrop` sesuai normalized `Rect` yang di-clamp aman ke dimensi gambar → encode JPEG quality `92` ke file sementara di `getTemporaryDirectory()`.
  - Jika crop gagal atau rect tidak valid, fallback aman menggunakan gambar asli tanpa crash.

### 6.4 Tahap 3 — `OpticalProcessingView` & Eksekusi Paralel OCR
- **File terkait:** `lib/features/scan/screens/scan_receipt_screen.dart`, `lib/features/scan/widgets/scan_processing_view.dart`, `lib/features/scan/widgets/optical_receipt_overlay.dart` (baru), `lib/services/ocr_service.dart`, `lib/services/hybrid_ocr_service.dart`, `lib/services/gateway_ocr_service.dart`, `lib/services/local_ocr_service.dart`.
- **Panggung Utama (`06 · OCR — Optical Processing`):**
  - `OpticalReceiptGlassCard`: menampilkan foto struk hasil crop (`cacheWidth: 1080`, `BoxFit.contain`) di dalam viewport gelap `#1D2230` agar kontras kertas struk dan overlay tetap tajam.
  - **Jalur Paralel A — Quick-Pass MLKit (`OcrService.extractPreviewWithBoxes`):**
    - Menjalankan 1x `TextRecognizer.processImage` pada gambar hasil crop (tanpa retry preprocessing).
    - Mengembalikan `ReceiptOcrPreview`:
      - `imageWidth`, `imageHeight` (untuk memetakan koordinat ke ukuran render `BoxFit.contain` secara akurat).
      - `List<OcrDetectedBox>` berisi normalized `Rect` per baris/blok teks + flag `isMonetaryCandidate` (baris mengandung pola nominal/total seperti `total`, `jumlah`, `rp`, atau angka nominal terbesar di paruh bawah struk).
      - `rawText` pass-0.
  - **Visualisasi di `CustomPainter` (`RepaintBoundary`):**
    - Begitu `ReceiptOcrPreview` tiba (~150–350 ms), kotak-kotak kaca tipis monokrom (`fill: #141824` 6%, `stroke: #141824` 55%) muncul berurutan di atas teks asli struk.
    - Baris kandidat total mendapat highlight `#10B981` + micro-badge `#141824` `"Total terdeteksi"`.
    - Sapuan *frosted optical sweep* (gradien putih-perak lembut + garis putih 2px) menyapu vertikal secara halus sampai hasil final OCR selesai.
  - **Jalur Paralel B — Stage Events dari `HybridOcrService`:**
    - `ReceiptOcrService.extractReceipt(imagePath, {void Function(OcrProcessingUpdate)? onProgress, Future<String?>? precomputedLocalText})` (parameter opsional agar backward-compatible dengan test yang sudah ada).
    - Tahapan `OcrProcessingStage` yang dipancarkan ke UI:
      1. `optimizing` → teks `"Mengoptimalkan gambar..."`
      2. `compressed` → memunculkan pill `"✓ XXX KB"` (`tabular-nums`)
      3. `detectingText` → saat quick-pass selesai, memunculkan pill `"✓ N blok teks"` (`tabular-nums`)
      4. `analyzingCloud` → teks `"Menganalisis item & total..."` + pill `"Cloud AI"`
      5. `fallbackLocal` → teks `"Meningkatkan kontras (lokal)..."` + pill `"Lokal"` (jika gateway gagal/timeout/429 atau `ocrOfflineOnly == true`).
    - **Optimasi Reuse Pass-0:** bila masuk jalur lokal dan `rawText` pass-0 dari Quick-Pass sudah mengandung digit valid (`_hasReadableText`), `LocalOcrService` langsung memakai `rawText` tersebut tanpa mengulang pass-0 MLKit; baru lanjut ke pass kontras/binarize/combined jika pass-0 kosong/tanpa digit.
- **Kartu Tahap Bawah & Tombol Batal:**
  - `Live Pipeline Stage GlassCard` (Auto-Layout vertikal fleksibel, tanpa fixed height): status aktif + timer durasi (`tabular-nums`, update per 100ms), progress bar monokrom tipis, dan baris telemetry pills.
  - Tombol **"Batalkan Scan"**: memanggil `_ocrService.cancel()` (menghentikan `AbortableRequest`), membatalkan token request UI agar hasil terlambat diabaikan, membersihkan file crop sementara, dan kembali ke preview/kamera atau state awal tanpa error.

---

## 7. Skenario Chaos Engineering Gate (Wajib Diuji saat Implementasi)

1. **Izin Kamera Ditolak Permanen / Hardware Kamera Gagal Init:**
   - Titik gagal: `CustomCameraScreen` saat `availableCameras()` kosong atau `CameraController.initialize()` melempar `CameraException`.
   - Bukti target: widget test + unit test memastikan tampil `CameraFallbackView` dengan tombol **Pilih dari Galeri**, tanpa crash atau blank screen.
2. **App Lifecycle Pause/Resume di Tengah Preview Kamera:**
   - Titik gagal: `didChangeAppLifecycleState(inactive/paused)` lalu `resumed`.
   - Bukti target: `CameraController` di-dispose sebelum masuk background dan di-reinit bersih saat kembali.
3. **Pembatalan di Tengah Proses Paralel (`Batalkan Scan` / `dispose()`):**
   - Titik gagal: user menekan Batal saat Quick-Pass MLKit + kompresi + `POST /v1/ocr` sedang berjalan bersamaan.
   - Bukti target: `AbortableRequest` terhenti, token request mencegah `setState` setelah `dispose`, file crop sementara di `tmp` terhapus bersih.
4. **Crop Rect Ekstrem / Gambar Korup 0 Byte:**
   - Titik gagal: `ReceiptImageProcessor` menerima `Rect` terbalik, terlalu kecil (`< 15%`), atau file 0 byte.
   - Bukti target: unit test membuktikan `Rect` di-clamp aman atau fallback ke gambar asli; file 0 byte menghasilkan pesan error ramah (tidak `RangeError` / `DivideByZero`).
5. **Gateway Timeout / HTTP 429 / Mode `ocrOfflineOnly = true`:**
   - Titik gagal: `HybridOcrService` saat gateway gagal atau mode offline aktif.
   - Bukti target: test membuktikan mode `ocrOfflineOnly = true` tidak memanggil `GatewayOcrService` sama sekali; saat HTTP 429, fallback ke lokal berjalan memakai hasil pass-0 bila valid dan status kuota di Pengaturan mencerminkan kondisi tersebut.

---

## 8. Hal yang Diserahkan ke Builder (Left to the Builder)

- Pemilihan ikon `HugeIcons` monokrom paling pas untuk `Tanya AI` di `HomeHeroCard` dan `ReportAiEntryCard`.
- Kurva animasi & timing kemunculan bertahap `boundingBox` serta kecepatan sapuan *frosted optical sweep* di `CustomPainter`.
- Struktur widget test tambahan dan penyesuaian test lama yang sebelumnya mencari `Key('settings_ai_assistant_tile')` di `SettingsScreen`.
- Pengecekan ukuran *cache* file crop sementara agar selalu dihapus di `dispose()` atau setelah hasil diterima `AddExpenseScreen`.
