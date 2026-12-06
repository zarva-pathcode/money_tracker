# Desain Fitur: Langganan Rutin Berbasis Konfirmasi & Pengingat

**Tanggal:** 6 Desember 2026  
**Status:** Disetujui 6 Desember 2026  
**Acuan Desain:** `DESIGN.md` (Soft Glassmorphism, Charcoal Anchor, `tabular-nums`)  
**Area:** `subscription_service`, `SubscriptionScreen`, `AddExpenseScreen`, `NotificationService`

---

## 1. Ringkasan & Tujuan (Intent & Why)

Fitur "Langganan Rutin" saat ini adalah detektor pengeluaran berulang yang **langsung menyimpan** hasil deteksi tanpa persetujuan user. Akibatnya:

- transaksi harian yang kebetulan mirip bisa dianggap langganan;
- data yang sudah terdeteksi tidak pernah hilang walaupun pola berhenti;
- user tidak bisa menambah langganan baru secara manual;
- tidak ada tanggal jatuh tempo, pengingat, atau status pembayaran.

Tujuan perubahan ini:

1. Menjadikan **tambah manual sebagai jalur utama** agar user bisa mencatat langganan kapan saja.
2. Menjadikan deteksi otomatis sebagai **kandidat** yang harus dikonfirmasi atau diabaikan.
3. Mendukung frekuensi **bulanan dan tahunan**.
4. Mengingatkan user lewat notifikasi **H-3 dan H-0 pukul 09.00**.
5. Menjaga pencatatan uang tetap aman: saat menandai langganan sudah dibayar, user ditanya apakah ingin mencatat pengeluaran.

## 2. Goals, Non-Goals, & Anti-Goals

### Goals
- User dapat menambah, mengedit, menghapus, dan mem-pause langganan.
- Kandidat otomatis tidak pernah masuk daftar aktif tanpa konfirmasi.
- Kandidat yang diabaikan tidak muncul lagi.
- Tanggal berikutnya dihitung benar untuk bulanan/tahunan, termasuk akhir bulan dan tahun kabisat.
- Notifikasi H-3 dan H-0 dapat diaktifkan per langganan.
- Total komitmen menampilkan rata-rata per bulan serta rincian bulanan/tahunan.
- Data lama tetap aman dan termigrasi.

### Non-Goals
- Tidak ada auto-bayar, integrasi bank, atau pembuatan transaksi tanpa persetujuan.
- Tidak ada dukungan frekuensi mingguan/custom pada versi ini.
- Tidak ada sinkronisasi cloud untuk langganan.
- Tidak mengubah alur overspend yang sudah ada; pencatatan pengeluaran tetap lewat `AddExpenseScreen`.

### Anti-Goals
- Kandidat otomatis langsung dihitung sebagai pengeluaran rutin.
- Notifikasi dikirim untuk langganan yang di-pause atau sudah dibayar.
- Tanggal 31 menjadi tanggal 3 di bulan berikutnya.
- Layar kosong/crash saat izin notifikasi ditolak atau data lama tidak lengkap.
- Logika tanggal, Hive, atau penjadwalan notifikasi di dalam widget UI.

## 3. Batasan & Standar Proyek

1. **Design System:** kanvas `#F6F7FA`, kartu kaca, Charcoal Anchor `#141824`, `Plus Jakarta Sans`, `tabular-nums`, aman di 320px + `TextScaler.linear(2.0)`.
2. **Arsitektur:** UI hanya presentasi; kalkulasi tanggal dan deteksi di `services/`; state di `providers/`; dependensi lewat constructor.
3. **Uang:** penulisan langganan dan transaksi tidak boleh parsial. Jika pencatatan pengeluaran dibatalkan, status langganan tidak boleh berubah.
4. **Notifikasi:** memakai `NotificationService` dan timezone yang sudah ada. Izin ditolak tidak boleh membuat layar gagal.
5. **Hive:** field baru wajib punya nilai default saat membaca record lama.
6. **Dokumentasi:** `.agents/rules/project-context.md` dan `progress/progress.md` diperbarui.

## 4. Pendekatan yang Dipertimbangkan & Keputusan

| Pendekatan | Kelebihan | Kekurangan | Status |
|---|---|---|---|
| A. Pertahankan auto-save, hanya perbaiki kriteria deteksi | Perubahan paling kecil | User tetap tidak punya kendali; data kotor tetap tersimpan | Ditolak |
| B. Manual saja, hapus deteksi otomatis | Paling sederhana dan akurat | Langganan lama yang terlupakan tidak pernah ditemukan | Ditolak |
| C. Manual sebagai jalur utama + kandidat otomatis yang dikonfirmasi + notifikasi | Akurat, fleksibel, tetap membantu menemukan langganan terlupakan | Perlu model baru, migrasi, dan penjadwalan notifikasi | **Dipilih User** |

Keputusan pendukung:
- Frekuensi: **bulanan + tahunan**.
- Saat "Tandai sudah dibayar": **dialog tanya** apakah ingin mencatat pengeluaran (default dicentang).
- Deteksi otomatis hanya untuk pola **bulanan**; tahunan ditambahkan manual.
- Total: rata-rata per bulan = total bulanan + (total tahunan ÷ 12).

## 5. Model Data

### 5.1 Model Baru `lib/models/subscription.dart`

```dart
enum SubscriptionFrequency { monthly, yearly }
enum SubscriptionSource { manual, detected }

class Subscription {
  final String key;                 // identitas stabil, normalized title
  String title;
  String category;
  double amount;
  SubscriptionFrequency frequency;
  DateTime nextDueDate;             // tanggal tagihan berikutnya
  int anchorDay;                    // 1..31, untuk hitung akhir bulan
  int anchorMonth;                  // 1..12, dipakai tahunan
  bool reminderEnabled;
  bool isActive;                    // false = pause
  bool isConfirmed;                 // false = kandidat/migrasi lama
  bool isIgnored;                   // kandidat yang diabaikan
  SubscriptionSource source;
  DateTime? lastPaidAt;
}
```

Aturan:
- `nextDueDate` disimpan sebagai tanggal (tanpa jam); jam pengingat selalu 09.00 lokal.
- `anchorDay`/`anchorMonth` dipertahankan agar 31 Jan → 28/29 Feb → 31 Mar.
- `isActive = false` menghentikan notifikasi dan mengeluarkan dari total.
- `isConfirmed = false` tidak ditampilkan di daftar aktif.
- `isIgnored = true` tidak ditampilkan sebagai kandidat.
- `key` memakai `normalizeTitle(title)` agar konsisten dengan deteksi. Key bersifat tetap; mengubah judul tidak mengubah key, dan pencocokan duplikat memakai judul ternormalisasi saat ini.
- `SubscriptionInfo` lama tidak dipertahankan sebagai alias publik. Semua referensi dimigrasikan ke `Subscription`; hanya pembaca map lama yang tetap ada di `fromMap`.

### 5.2 Migrasi dari `SubscriptionInfo`

`Subscription.fromMap` membaca map lama sebagai pembaca kompatibilitas:

| Data lama | Data baru |
|---|---|
| `isAutoDetected: true` | `source: detected`, `isConfirmed: false` → masuk kandidat |
| `isAutoDetected: false` | `source: manual`, `isConfirmed: true` |
| `dayOfMonth` | `anchorDay`, `nextDueDate` = kemunculan berikutnya |
| `isActive` | tetap |
| field baru yang tidak ada | `frequency: monthly`, `reminderEnabled: false` untuk migrasi lama (record baru default `true`), `anchorMonth` dari tanggal |

Record lama tidak dihapus saat migrasi. Setelah user mengonfirmasi atau mengabaikan, record diperbarui.

## 6. Layanan & Provider

### 6.1 `SubscriptionService`
- `detectCandidates(List<Expense> expenses, List<Subscription> existing)` → `List<SubscriptionCandidate>`.
- `nextOccurrence(Subscription, {DateTime? from})` → `DateTime`.
- `advanceAfterPayment(Subscription, {DateTime? now})`.
- `matchesExisting(String title, List<Subscription>)` untuk mencegah duplikat.
- `normalizeKey(String title)`.

### 6.2 `SubscriptionProvider`
Provider baru agar `ExpenseProvider` tidak terus membengkak.

- Dependensi: `HiveService`, `SubscriptionReminderService`.
- State: `subscriptions`, `candidates`, `isLoading`, `lastError`.
- Aksi:
  - `load()`
  - `add(Subscription)`
  - `update(Subscription)`
  - `delete(String key)`
  - `setActive(String key, bool)`
  - `markPaid(String key)`
  - `refreshCandidates(List<Expense>)`
  - `ignoreCandidate(String key)`
- Penulisan Hive dibungkus rollback: jika simpan gagal, state memori dikembalikan.
- `main.dart` memakai `ChangeNotifierProxyProvider<ExpenseProvider, SubscriptionProvider>` atau konstruktor dengan akses expenses; detail diserahkan ke builder selama tidak ada service dibuat di widget.
- Wrapper subscription dan `_detectSubscriptions()` di `ExpenseProvider` dihapus. `loadExpenses()` tidak lagi memicu deteksi; kandidat dihitung saat layar Langganan dibuka atau setelah transaksi disimpan.
- Semua pemakaian `ExpenseProvider.subscriptions` dipindahkan ke `SubscriptionProvider.subscriptions`, termasuk `SettingsScreen` (jumlah aktif) dan `AddExpenseScreen` (pencocokan langganan dikenal).

### 6.3 `SubscriptionReminderService`
- `sync(List<Subscription>)` membatalkan jadwal lama lalu menjadwalkan ulang.
- Hanya langganan `isActive && reminderEnabled && isConfirmed && !isIgnored`.
- Jadwal: H-3 dan H-0 pukul 09.00 lokal.
- Jika tanggal sudah lewat, lewati; status "terlambat" ditampilkan di UI.
- ID notifikasi memakai namespace baru `3000..3999` di `NotificationIds`.
- Daftar ID yang dijadwalkan disimpan di Hive agar bisa dibatalkan tanpa menyentuh notifikasi fitur lain.
- Dipanggil saat app start, setelah tambah/edit/hapus/pause, dan setelah `markPaid`.

### 6.4 `NotificationService`
Tambahan method satu kali:
- `scheduleOneShot({id, title, body, DateTime dateTime, channel})`
- Memakai `zonedSchedule` tanpa `matchDateTimeComponents`, exact lalu fallback inexact.
- `cancelReminder(id)` yang sudah ada dipakai ulang.
- `SettingsProvider.hasActiveNotification` juga mempertimbangkan adanya langganan aktif dengan pengingat, agar banner izin notifikasi muncul saat hanya fitur ini yang memakai notifikasi.

## 7. Alur UI

### 7.1 `SubscriptionScreen`
- Hero "Komitmen Rutin":
  - angka besar = rata-rata per bulan (`tabular-nums`);
  - caption `Bulanan Rp X · Tahunan Rp Y`.
- Tombol utama **Tambah Langganan** (Charcoal Anchor).
- Jika ada kandidat: kartu "N kandidat langganan" dengan tombol **Tinjau**.
- Daftar aktif diurutkan berdasarkan `nextDueDate` terdekat:
  - ikon kategori, judul, nominal + `/bulan` atau `/tahun`;
  - tanggal berikutnya dan badge `Aktif`/`Pause`/`Terlambat`;
  - menu: Edit, Pause/Aktifkan, Hapus.
- Empty state: "Belum ada langganan" + CTA tambah manual.
- Kandidat yang diabaikan tidak ditampilkan.

### 7.2 Sheet Tambah/Edit
Field:
1. Nama langganan (wajib).
2. Nominal (wajib, > 0).
3. Kategori (dropdown kategori pengeluaran).
4. Frekuensi: pill `Bulanan` / `Tahunan`.
5. Tanggal tagihan berikutnya (date picker).
6. Toggle `Ingatkan saya (H-3 & H-0)`.

Validasi:
- Nama kosong atau nominal ≤ 0 tidak bisa disimpan.
- Tanggal boleh di masa lalu; status langsung "Terlambat".
- Edit mempertahankan `lastPaidAt`.

### 7.3 Sheet Tinjau Kandidat
Setiap kandidat menampilkan:
- judul, kategori, nominal rata-rata;
- "3× sejak Januari · sekitar tanggal 10";
- peringatan halus jika nominal bervariasi;
- tombol **Konfirmasi** (membuka form terisi) dan **Abaikan**.

### 7.4 Tandai Sudah Dibayar
Saat user menekan **Tandai sudah dibayar**:
1. Tampilkan dialog: "Catat juga sebagai pengeluaran?" dengan checkbox default dicentang.
2. Jika dicentang:
   - buka `AddExpenseScreen` dengan prefill judul, nominal, kategori, tanggal hari ini;
   - jika user menyimpan pengeluaran, baru status langganan diperbarui;
   - jika user membatalkan, status langganan tidak berubah.
3. Jika tidak dicentang:
   - status langsung diperbarui.
4. Status diperbarui:
   - `lastPaidAt = now`;
   - `nextDueDate` dimajukan ke kemunculan berikutnya setelah hari ini;
   - notifikasi dijadwalkan ulang.

`AddExpenseScreen` perlu mengembalikan `true` saat berhasil menyimpan; pemanggil lama yang mengabaikan hasil tidak terpengaruh.

### 7.5 Toggle "Langganan Rutin" di `AddExpenseScreen`
Toggle lama tetap dipertahankan sebagai jalur cepat, tetapi memakai model baru:

- Saat transaksi pengeluaran disimpan dengan toggle aktif, tulis satu record `Subscription`:
  - `source: manual`, `isConfirmed: true`, `frequency: monthly`;
  - `lastPaidAt` = tanggal transaksi;
  - `nextDueDate` = kemunculan bulan berikutnya dari tanggal transaksi;
  - `anchorDay`/`anchorMonth` dari tanggal transaksi;
  - `reminderEnabled: true`.
- Penulisan tetap atomik lewat `SavingsService.saveExpensesWithAllocations` (parameter `subscriptionKey`/`subscriptionData`), lalu `SubscriptionProvider.load()` dipanggil agar state dan jadwal notifikasi sinkron.
- Toggle nonaktif hanya melewati pembaruan untuk transaksi ini; tidak mem-pause langganan yang sudah ada. Pause dilakukan dari layar Langganan.
- Pencocokan "sudah dikenal" memakai `SubscriptionProvider.subscriptions`, bukan `ExpenseProvider.subscriptions`.

## 8. Algoritma Deteksi Kandidat

Input: seluruh expense, bukan income, kategori bukan `Tabungan`, nominal > 0.

1. Normalisasi judul dengan `normalizeTitle()`.
2. Kelompokkan judul identik dan judul dengan similarity ≥ 0.85.
3. Buang grup dengan < 3 kemunculan.
4. Wajib ada **3 bulan kalender berbeda**.
5. Urutkan tanggal. Untuk setiap pasangan berurutan:
   - hitung `expected = addMonth(previous, 1)` dengan clamp akhir bulan;
   - selisih aktual terhadap `expected` maksimal 3 hari.
6. Nominal: median; jika ada nominal di luar ±35% median, kandidat ditolak (bukan langganan yang masuk akal).
7. Jika judul sudah cocok dengan langganan terkonfirmasi, jangan tampilkan kandidat.
8. Jika `key` ada di daftar `isIgnored`, jangan tampilkan.
9. Kandidat berisi: judul, kategori, nominal median, tanggal usulan, jumlah kemunculan, tanggal terakhir.
10. `SubscriptionCandidate.toSubscription()` menghasilkan `Subscription` terkonfirmasi (`source: detected`, `isConfirmed: true`, `frequency: monthly`, `reminderEnabled: true`) untuk membuka form terisi.

Contoh yang **ditolak**: `Kopi` tanggal 5, 6, 7 Januari (tidak ada 3 bulan berbeda).  
Contoh yang **diterima**: `Netflix` tanggal 10 Jan, 10 Feb, 10 Mar.  
Contoh akhir bulan: `31 Jan`, `28 Feb`, `31 Mar` diterima.

## 9. Perhitungan Tanggal

- `addMonth(date, 1)`: bulan berikutnya, `day = min(anchorDay, jumlah hari bulan tujuan)`.
- `addYear(date, 1)`: tahun berikutnya, bulan `anchorMonth`, `day = min(anchorDay, jumlah hari bulan tujuan)`.
- Tahun kabisat: 29 Feb → 28 Feb tahun non-kabisat → 29 Feb tahun kabisat berikutnya.
- `advanceAfterPayment`: majukan satu siklus; jika hasilnya masih sebelum hari ini, majukan terus sampai tanggal berikutnya > hari ini.
- Semua perhitungan memakai tanggal lokal perangkat.

## 10. Skenario Chaos Engineering Gate

1. **Hive gagal saat menyimpan langganan baru/edit/hapus.**
   - Titik gagal: `SubscriptionProvider`.
   - Bukti: state memori kembali ke kondisi sebelumnya; UI menampilkan pesan aman; tidak ada record setengah jadi.

2. **Izin notifikasi ditolak.**
   - Titik gagal: `SubscriptionReminderService` / `NotificationService`.
   - Bukti: langganan tetap tersimpan dan tampil; UI memberi info bahwa pengingat tidak aktif; tidak crash.

3. **Tanggal 31 di Februari / tahun kabisat.**
   - Titik gagal: `nextOccurrence`.
   - Bukti: 31 Jan → 28/29 Feb → 31 Mar; 29 Feb → 28 Feb → 29 Feb.

4. **Kandidat palsu dari transaksi harian.**
   - Titik gagal: `detectCandidates`.
   - Bukti: 3 transaksi dalam bulan yang sama tidak menjadi kandidat.

5. **User membatalkan pencatatan pengeluaran saat menandai dibayar.**
   - Titik gagal: alur `markPaid`.
   - Bukti: `nextDueDate` dan `lastPaidAt` tidak berubah.

6. **Kandidat dikonfirmasi dua kali / data berubah saat sheet terbuka.**
   - Titik gagal: alur konfirmasi kandidat (`add` setelah form).
   - Bukti: idempoten; tidak ada duplikat; error ditampilkan ramah.

7. **Notifikasi lama tertinggal setelah langganan dihapus/di-pause.**
   - Titik gagal: `sync`/`cancel`.
   - Bukti: ID yang tercatat dibatalkan; tidak ada notifikasi untuk langganan nonaktif.

## 11. Pengujian

### Unit
- `nextOccurrence` bulanan/tahunan, akhir bulan, kabisat.
- `advanceAfterPayment` melewati beberapa siklus.
- Deteksi: 3 bulan berbeda, transaksi sepekan, nominal bervariasi, akhir bulan, duplikat terkonfirmasi, ignored.
- Migrasi map `SubscriptionInfo` lama.
- `SubscriptionProvider` CRUD + rollback.
- `SubscriptionReminderService` menjadwalkan H-3/H-0 dan membatalkan yang tidak aktif.

### Widget
- Empty state + CTA tambah.
- Form tambah/edit validasi dan simpan.
- Kandidat konfirmasi/abaikan.
- Dialog pembayaran (checkbox centang/tidak).
- 320px + `TextScaler.linear(2.0)` tanpa overflow.

### Verifikasi akhir
- `dart analyze` 0 error/0 warning.
- `flutter test --reporter=compact` seluruhnya lulus.
- Chaos Note minimal 2 skenario dengan bukti test.

## 12. Dokumentasi
- Perbarui `.agents/rules/project-context.md`: model, provider, service, UI, notifikasi.
- Perbarui `progress/progress.md`: ringkasan, hasil test, Chaos Note.

## 13. Diserahkan ke Builder
- Pemilihan ikon `HugeIcons` untuk tiap aksi.
- Detail animasi sheet dan transisi status.
- Cara menampilkan kandidat yang diabaikan (menu pulihkan) bila dianggap perlu.
- Penyesuaian test lama yang masih memakai tipe `SubscriptionInfo` atau `ExpenseProvider.subscriptions`.
