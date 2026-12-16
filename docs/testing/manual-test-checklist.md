# Checklist Pengujian Manual — Money Tracker

Centang `[x]` hanya jika hasil sesuai dengan yang diharapkan.
Catat bug dengan format: **tanggal · perangkat · langkah · hasil aktual · hasil diharapkan**.

## Persiapan

- [ ] Backup data lama atau siapkan data uji sebelum menghapus/reset aplikasi.
- [ ] Siapkan perangkat Android fisik; uji juga layar sempit `320px` + `TextScaler.linear(2.0)`.
- [ ] Untuk fitur AI, jalankan dengan `--dart-define-from-file=env/dev.json`.
- [ ] Untuk uji fallback/offline, siapkan mode pesawat dan kondisi sinyal lemah.
- [ ] Untuk uji fresh install: uninstall aplikasi atau **Hapus Semua Data**.
- [ ] Untuk uji migrasi pengguna lama: siapkan data transaksi/rencana sebelum memasang versi baru.
- [ ] Pastikan izin kamera, mikrofon, notifikasi, dan file dapat diberikan/ditolak saat diminta.

## 1. Onboarding & First-Launch Planner

- [ ] Fresh install membuka onboarding, bukan langsung Beranda.
- [ ] Selesaikan onboarding → pengguna baru diarahkan ke wizard Financial Planner.
- [ ] Wizard menampilkan tombol **Lewati** di AppBar; tap **Lewati** → masuk `MainScreen` + snackbar info.
- [ ] Back fisik di Step 1 menampilkan dialog konfirmasi; pilih **Lanjut Isi** → tetap di wizard.
- [ ] Dialog back → pilih **Lewati ke Beranda** → masuk `MainScreen`, bukan layar hitam.
- [ ] Isi wizard sampai hasil → tap **Terapkan Rencana Ini** → rencana tersimpan dan masuk `MainScreen`.
- [ ] Di halaman hasil, tap **Bedah Rencana dengan AI** → masuk Asisten AI; tekan Back → kembali ke `MainScreen`, bukan layar hitam.
- [ ] Pilih **Simpan Draf & Lanjut Nanti** saat offline/kuota habis → masuk `MainScreen`; draf tetap ada.
- [ ] Tutup paksa aplikasi di tengah wizard lalu buka lagi → wizard membuka langkah terakhir dari draf tanpa popup resume.
- [ ] Pengguna lama yang sudah punya transaksi atau rencana aktif → wizard first-launch otomatis dilewati dan langsung ke `MainScreen`.
- [ ] Setelah flow first-launch selesai, buka ulang aplikasi → langsung ke `MainScreen`.
- [ ] Onboarding dan wizard aman di 320px + TextScaler 2.0 tanpa overflow.

## 2. Beranda

- [ ] Hero saldo menampilkan **Saldo Bulanan** untuk periode kalender, atau **Saldo Periode** + rentang tanggal jika `periodStartDay > 1`.
- [ ] Total Kekayaan menampilkan saldo all-time + tabungan dan konsisten dengan data transaksi.
- [ ] Pindah periode/pilih periode lain mengubah daftar transaksi dan ringkasan periode.
- [ ] Quick action Beranda berfungsi: tambah transaksi, scan struk, voice, dan buka fitur terkait.
- [ ] Kartu **Jatah Hari Ini** menampilkan sisa anggaran yang wajar; tidak negatif tanpa penjelasan.
- [ ] Daftar transaksi menampilkan data terbaru dan bisa dibuka ke halaman edit.
- [ ] Kondisi kosong menampilkan empty state yang jelas, bukan layar kosong/crash.
- [ ] Aktifkan **Sembunyikan Saldo** → semua nominal hero/daftar berubah menjadi tersamar.
- [ ] Scroll daftar panjang tetap halus; tidak ada overflow di 320px + TextScaler 2.0.

## 3. Transaksi Manual

- [ ] Tambah pengeluaran dengan judul, nominal, kategori, tanggal, dan catatan → tersimpan dan muncul di Beranda.
- [ ] Tambah pemasukan → saldo dan ringkasan pemasukan periode ikut berubah.
- [ ] Validasi: judul kosong, nominal kosong/0/negatif, atau kategori kosong → tidak bisa disimpan + pesan jelas.
- [ ] Tombol simpan double-tap tidak membuat transaksi ganda.
- [ ] Tanggal transaksi bisa diubah lewat date picker; transaksi masuk periode yang benar.
- [ ] Setelah simpan, kembali ke layar sebelumnya tanpa layar hitam atau stack kosong.
- [ ] Edit nominal/judul/tanggal/kategori → data Beranda, laporan, dan anggaran ikut terbarui.
- [ ] Hapus transaksi → muncul konfirmasi; batal tidak mengubah data; konfirmasi menghapus dan memperbarui saldo.
- [ ] Transaksi yang mengakibatkan kas kurang memicu evaluation shortfall/overspend.
- [ ] Shortfall dapat diselesaikan dengan alokasi tabungan atau konfirmasi defisit; batal tidak mengubah data.
- [ ] Setelah alokasi tabungan, muncul Expense kategori `Tabungan` dan saldo kas konsisten.
- [ ] Input nominal `Rp 1.500.000`, `1500000`, dan desimal kecil (`0.1 + 0.2`) dihitung benar.
- [ ] Back fisik dari form tidak meninggalkan layar hitam.

## 4. Scan Struk / OCR

- [ ] Buka scan dari Beranda → izin kamera diminta; izin ditolak menampilkan pesan yang bisa dipahami.
- [ ] Ambil foto struk → halaman crop/rotate tampil; rotasi 90° dan crop berfungsi.
- [ ] Pilih gambar dari galeri → preview dan alur scan berjalan sama.
- [ ] Scan online berhasil → merchant, tanggal, total, kategori, dan item terisi/ditampilkan.
- [ ] Total dengan `tabular-nums`, tanggal (jika ada), kategori (jika ada), dan ringkasan item tampil benar.
- [ ] Akordeon `rawOcrText` hanya muncul jika teks OCR tidak kosong.
- [ ] Simulasikan offline/timeout/429/502 → otomatis fallback ke pemindai lokal + alasan fallback tampil halus.
- [ ] Aktifkan **Scan Struk Offline Saja** di Pengaturan → tidak ada request gateway; langsung OCR lokal.
- [ ] BYOK OpenRouter + scan → 422 ditangani sebagai fallback lokal dengan pesan yang ramah.
- [ ] Tap tombol batal/stop saat scan berjalan → proses berhenti, tidak crash, tidak menyimpan data setengah jadi.
- [ ] Hasil scan masuk ke form transaksi; tanggal dan kategori terisi otomatis jika cocok.
- [ ] Simpan transaksi hasil scan → data tersimpan dan kembali ke alur normal tanpa layar hitam.
- [ ] Struk tanpa teks/terlalu gelap → pesan error ramah, bukan crash.
- [ ] Scan gambar besar → kompresi berjalan dan payload tetap aman; tidak ada OOM.
- [ ] Tampilan hasil scan aman di 320px + TextScaler 2.0.

## 5. Voice / STT

- [ ] Buka voice input → izin mikrofon diminta; izin ditolak menampilkan panduan yang jelas.
- [ ] Ucapkan pengeluaran, mis. “beli makan siang 25 ribu” → nominal, kategori, dan tipe terdeteksi.
- [ ] Ucapkan pemasukan, mis. “gaji 5 juta” → tipe pemasukan dan nominal benar.
- [ ] Ucapkan nominal dengan prefix `rp`/kata “ribu”/“juta” → normalisasi dan parsing benar.
- [ ] Tidak ada suara/STT tidak tersedia → berhenti aman dengan pesan, bukan crash.
- [ ] Tekan stop/batal saat mendengarkan → mikrofon berhenti dan tidak ada transaksi tersimpan.
- [ ] Hasil voice mengikuti pengecekan overspend sebelum disimpan.

## 6. Target Tabungan

- [ ] Buat target dengan judul dan target > 0 → target muncul di daftar.
- [ ] Validasi target 0, negatif, atau judul kosong → ditolak dengan pesan jelas.
- [ ] Setoran awal membuat transaksi ledger tabungan dan saldo kas berkurang sesuai.
- [ ] Setor tambahan → saldo target naik, ledger dan total kekayaan konsisten.
- [ ] Tarik tabungan ≤ saldo → saldo target turun dan kas bertambah.
- [ ] Tarik melebihi saldo → ditolak, tidak ada mutasi parsial.
- [ ] Edit target/nominal → saldo dan ledger tetap konsisten.
- [ ] Hapus target → konfirmasi, pengembalian dana diproses sesuai aturan, tidak ada data yatim.
- [ ] Alokasi overspend terbagi ke beberapa target; nominal per target bisa diedit dan total tetap sama.
- [ ] Putuskan aplikasi saat proses simpan tabungan → setelah dibuka tidak ada saldo/ledger yang setengah tersimpan.

## 7. Anggaran

- [ ] Buat anggaran kategori dengan periode harian/mingguan/bulanan → tersimpan dan tampil di tab anggaran.
- [ ] Anggaran dengan kategori yang sama tidak bisa dibuat duplikat.
- [ ] Edit nominal/periode/kategori → grafik dan sisa anggaran menyesuaikan.
- [ ] Hapus anggaran → konfirmasi dan data hilang bersih.
- [ ] Belanja melebihi anggaran → indikator over-budget dan peringatan muncul.
- [ ] Peringatan anggaran tidak spam berulang pada transaksi berikutnya.
- [ ] Nonaktifkan **Peringatan Anggaran** di Pengaturan → tidak ada alert baru.
- [ ] Anggaran tanpa transaksi menampilkan 0% yang aman, bukan pembagian nol.
- [ ] Tab anggaran aman di 320px + TextScaler 2.0.

## 8. Langganan Rutin

- [ ] Tambah langganan manual dengan nama, nominal, kategori, frekuensi bulanan/tahunan, dan tanggal → tersimpan.
- [ ] Tanggal anchor 31 diproses benar untuk Februari/April (tidak crash/geser salah).
- [ ] Pola transaksi berulang memunculkan kandidat langganan; kandidat tidak otomatis aktif sebelum dikonfirmasi.
- [ ] Tinjau kandidat → konfirmasi menjadikan langganan aktif; tolak menghilangkan kandidat.
- [ ] Edit langganan → nominal/frekuensi/tanggal terbarui.
- [ ] Pause/aktifkan kembali → status berubah dan pengingat mengikuti status.
- [ ] Hapus langganan → konfirmasi dan data hilang bersih.
- [ ] Pengingat H-3 dan H-0 muncul sesuai jadwal; tap aksi **Tandai Dibayar** menawarkan pencatatan pengeluaran.
- [ ] Izin notifikasi ditolak → toggle tetap tersimpan dan UI menjelaskan status izin.
- [ ] Layar langganan aman di 320px + TextScaler 2.0.

## 9. Laporan & Statistik

- [ ] Buka laporan → mode **Bulanan** dan **Tahunan** dapat diganti tanpa error.
- [ ] Laporan menampilkan pemasukan dan pengeluaran sekaligus dalam grafik batang ganda.
- [ ] Wealth card menampilkan saldo/kekayaan yang konsisten dengan Beranda.
- [ ] Breakdown kategori menampilkan persentase/nominal yang benar dan bisa di-scroll.
- [ ] Bucket mingguan mengikuti periode gajian, bukan selalu Senin–Minggu default.
- [ ] Periode tanpa transaksi menampilkan empty state/0 aman, tidak NaN/infinity/crash.
- [ ] Buka detail laporan bulanan → data sesuai dengan ringkasan.
- [ ] Ekspor PDF dari laporan/setting berhasil dan file bisa dibagikan/dibuka.
- [ ] Tampilan laporan dan grafik aman di 320px + TextScaler 2.0.

## 10. Financial Planner dari Statistik/Pengaturan

- [ ] Buka **Rencana Finansial** dari Pengaturan dan dari Statistik → wizard terbuka dengan data yang benar.
- [ ] Isi Step 1–3: validasi input kosong/negatif dan cabang pertanyaan kondisional.
- [ ] Diagnosis menampilkan arus kas, defisit/surplus, dana darurat, dan jatah harian secara konsisten.
- [ ] Hasil menampilkan minimal 3 opsi alokasi, opsi rekomendasi, dan perhitungan defisit (jika ada).
- [ ] **Terapkan Rencana Ini** → anggaran kategori terbentuk dan hasil tersimpan sebagai `activePlan`.
- [ ] Kembali ke wizard setelah punya `activePlan` → data terisi dari rencana aktif.
- [ ] Draf otomatis muncul sebagai banner resume di mode non-onboarding; pilih Lanjut/Restore berfungsi.
- [ ] Reset draf berfungsi dan tidak menghapus `activePlan`.
- [ ] Saat kuota habis/offline, **Simpan Draf & Lanjut Nanti** tidak membuat aplikasi macet.
- [ ] Back dari wizard/hasil mengembalikan ke halaman asal (Statistik/Pengaturan), bukan layar hitam.
- [ ] Wizard/hasil aman di 320px + TextScaler 2.0.

## 11. Asisten AI

- [ ] Buka Asisten Keuangan → state idle menampilkan quick prompt yang bisa diklik.
- [ ] Kirim pertanyaan → state loading/streaming tampil, lalu jawaban dan `insight_card`/suggested actions jika ada.
- [ ] Tombol **Stop** membatalkan request; tidak ada jawaban telat yang menimpa chat setelah batal.
- [ ] Error jaringan/timeout/504 menampilkan state error dan tombol **Coba Lagi** mengulang prompt terakhir.
- [ ] Bila gateway belum dikonfigurasi → pesan ramah “belum dikonfigurasi”, bukan crash.
- [ ] Pilih mode **Cepat** vs **Thinking** → request memakai mode yang dipilih dan caption meta sesuai.
- [ ] Caption balasan menampilkan mode, `· Server Cadangan` saat fallback, dan `· API Key Pribadi` saat BYOK.
- [ ] Saat BYOK aktif → indikator kuota diganti label **API Key Pribadi aktif**.
- [ ] Suggested action dapat dijalankan dan mengarahkan ke layar/aksi yang benar.
- [ ] Riwayat chat tersimpan di Hive; buka ulang aplikasi → sesi masih ada.
- [ ] Buat sesi baru, pindah sesi, dan hapus sesi → isi chat tidak tercampur; respons lama tidak masuk sesi baru.
- [ ] Entri riwayat korup atau sesi > 30 tidak membuat chat crash; sesi lama dipangkas.
- [ ] Tampilan chat aman di 320px + TextScaler 2.0.

## 12. BYOK (Kunci API Pribadi)

- [ ] Buka **Kunci API Pribadi (BYOK)** di Pengaturan → bottom sheet tampil rapi.
- [ ] Pilihan provider tersedia: Default Aplikasi, Gemini Pribadi, OpenRouter Pribadi, OpenAI Pribadi, DeepSeek Pribadi, Groq Pribadi.
- [ ] Input API Key tersamar; tombol tampilkan/sembunyikan berfungsi.
- [ ] Input Model Kustom menampilkan hint sesuai provider dan boleh dikosongkan.
- [ ] **Tes Koneksi** menampilkan loading lalu hasil valid/error yang jelas.
- [ ] **Simpan** menyimpan konfigurasi; status baris berubah menjadi provider aktif.
- [ ] **Hapus Kunci** menghapus konfigurasi dan mengembalikan status Default Aplikasi.
- [ ] Berpindah provider tidak membuat tombol Tes Koneksi/Simpan/Hapus macet atau error.
- [ ] Kunci tidak pernah tercatat di AppLogger/debug console; tersimpan di secure storage, bukan Hive.
- [ ] Kunci tidak valid/rate limited menampilkan pesan Bahasa Indonesia yang mengarahkan cek Pengaturan.
- [ ] BYOK OpenRouter untuk OCR → 422 otomatis fallback MLKit lokal dengan pesan yang tepat.
- [ ] Sheet BYOK aman di 320px + TextScaler 2.0.

## 13. Pengaturan & Data

- [ ] Ubah **Periode Gajian** ke 25/31 → label Beranda, laporan, dan batas periode ikut berubah.
- [ ] Buka **Pengingat Harian** → atur jam, toggle on/off, dan status izin tampil benar.
- [ ] Toggle **Peringatan Anggaran**, **Sembunyikan Saldo**, **Scan Struk Offline Saja**, dan widget tersimpan setelah restart.
- [ ] Buka **Status & Kuota AI** → kuota chat/scan tampil benar; tanpa BYOK tampil status default.
- [ ] Buka **Rencana Finansial** dari Pengaturan → wizard berjalan.
- [ ] Ekspor Data JSON/CSV → share sheet muncul dan file berisi data yang benar.
- [ ] Impor Data JSON valid → data dipulihkan; konfirmasi dan hasil sukses tampil.
- [ ] Impor Data JSON rusak/tidak valid → pesan gagal, data lama tidak berubah.
- [ ] Impor CSV valid dengan delimiter `;`, format `1.500,00`, dan BOM → data terbaca benar.
- [ ] Impor CSV header salah/file kosong → gagal aman, tidak ada penulisan parsial.
- [ ] **Laporan PDF** berhasil dibuat dan file bisa dibuka/dibagikan.
- [ ] **Kebijakan Privasi** membuka halaman atau menampilkan pesan ramah jika gagal.
- [ ] **Hapus Semua Data** meminta konfirmasi; batal tidak mengubah data; konfirmasi mereset aplikasi dengan bersih.
- [ ] Toggle notifikasi tidak rollback saat penjadwalan gagal.
- [ ] Scroll Pengaturan panjang aman di 320px + TextScaler 2.0.

## 14. Notifikasi & Pengingat

- [ ] Izin notifikasi diberikan → pengingat harian terjadwal.
- [ ] Izin notifikasi ditolak → status jujur tampil dan aplikasi tetap berfungsi.
- [ ] Notifikasi pengingat harian muncul di jam yang dipilih.
- [ ] Notifikasi peringatan anggaran muncul saat melewati batas, tidak berulang spam.
- [ ] Notifikasi langganan H-3 dan H-0 muncul sesuai jadwal.
- [ ] Ubah timezone/perangkat restart → penjadwalan tetap aman atau gagal dengan pesan, tanpa crash.
- [ ] Notifikasi yang sudah lewat waktunya tidak membuat aplikasi crash.

## 15. Home Widget Android

- [ ] Tambahkan widget ke home screen Android → widget muncul tanpa crash.
- [ ] Widget menampilkan saldo/arus periode dan maksimal 10 transaksi terakhir.
- [ ] Data widget terbarui setelah ada transaksi baru dan aplikasi dibuka.
- [ ] Header widget menampilkan ringkasan saldo + pengeluaran sesuai data.
- [ ] Tombol tambah dari widget membuka alur tambah transaksi yang benar.
- [ ] Tombol voice dari widget membuka deep link `expenseTracker://add?voice=true` dan alur voice siap.
- [ ] Widget tetap aman saat app mati/baru dibuka; tidak crash atau blank.
- [ ] RemoteViews tidak mencoba menampilkan kontrol yang tidak didukung.

## 16. Deep Link, Startup & Ketahanan

- [ ] Deep link `expenseTracker://add?voice=true` membuka layar tambah dengan mode voice.
- [ ] Deep link saat aplikasi tertutup membuka `MainScreen` lalu layar tujuan tanpa stack kosong.
- [ ] Tap widget saat onboarding/startup tidak membuat navigasi hilang atau black screen.
- [ ] Gagal inisialisasi Hive menampilkan `StartupErrorApp` dengan tombol **Coba Lagi**.
- [ ] Mode pesawat saat membuka aplikasi → fitur lokal tetap jalan; fitur AI menampilkan error ramah.
- [ ] Rotasi/ukuran layar berubah saat form terbuka → tidak overflow/crash.
- [ ] Back berulang dari layar scan, hasil, edit, laporan, AI, dan planner selalu mendarat di layar valid.

## 17. Chaos & Batas Data

- [ ] Transaksi tepat pukul `00:00:00` masuk periode yang benar.
- [ ] `periodStartDay = 31` di Februari tidak crash dan tanggal periode dihitung aman.
- [ ] Jam perangkat dimundurkan tidak membuat notifikasi/transaksi duplikat atau periode kacau.
- [ ] Nominal `0.1 + 0.2` dan pembulatan split tabungan konsisten tanpa selisih liar.
- [ ] Nominal 0/negatif ditolak pada semua form uang.
- [ ] Laporan tanpa transaksi dan target `targetAmount = 0` tidak menghasilkan pembagian nol.
- [ ] Impur CSV 10.000 baris tetap selesai tanpa freeze/OOM.
- [ ] Putuskan koneksi di tengah request AI/OCR → state kembali aman, tombol retry/stop berfungsi.
- [ ] Tutup paksa aplikasi di tengah simpan transaksi/tabungan → tidak ada saldo/ledger parsial.
- [ ] Double-tap simpan pada transaksi, tabungan, anggaran, dan langganan tidak membuat duplikat.

## 18. UI, Aksesibilitas & Privasi

- [ ] Semua layar utama diuji pada 320px + TextScaler 2.0: onboarding, Beranda, transaksi, scan, planner, AI, laporan, pengaturan, BYOK, langganan.
- [ ] Tidak ada teks terpotong, tombol keluar layar, atau overflow merah saat keyboard terbuka.
- [ ] Nominal memakai `tabular-nums` dan tetap sejajar saat angka berubah.
- [ ] Kontras teks/tombol memadai di kartu kaca terang dan gelap.
- [ ] Animasi/motion tidak menghalangi input; tidak ada layar tertahan di loading.
- [ ] Blur/glass tidak membuat perangkat low-end freeze atau boros baterai.
- [ ] Kunci API pribadi tidak muncul di log, screenshot share, atau file backup.
- [ ] Pesan error selalu ramah Bahasa Indonesia; tidak ada stack trace/exception mentah ke user.
- [ ] Semua data sensitif tetap disimpan lokal; tidak ada request jaringan di luar fitur AI yang diaktifkan.

## Kriteria Lulus

- [ ] Semua item wajib di bagian **Onboarding, Transaksi, Tabungan, Anggaran, Laporan, AI/OCR, Pengaturan, dan Chaos** lulus.
- [ ] Tidak ada black screen, crash, data ganda, saldo tidak konsisten, atau penulisan parsial.
- [ ] Tidak ada overflow pada 320px + TextScaler 2.0.
- [ ] Fitur AI menampilkan error yang jelas saat offline/kuota habis/gateway belum dikonfigurasi.
- [ ] Kunci BYOK tidak pernah bocor ke log atau Hive.
