# Soft Glassmorphism Fintech — Design System

Dokumen ini merupakan panduan *Design System* yang diekstraksi dan dikonversi dari gaya desain aplikasi dompet digital (*multi-currency wallet*) bergaya **Modern Soft Glassmorphism & Pastel Mesh**. Dokumen ini dapat digunakan sebagai acuan langsung oleh UI/UX Designer, Frontend/Mobile Developer, maupun sebagai *context prompt* untuk pengembangan antarmuka yang konsisten.

---

## 1. Filosofi & Karakter Desain

Gaya desain ini menggabungkan estetika minimalis khas finansial modern (*neobank*) dengan kedalaman visual yang lembut dan organik.

* **Luminous & Airy (Terang & Lega):** Tidak menggunakan latar belakang putih polos yang kaku, melainkan *pastel mesh gradient* yang halus agar antarmuka terasa hidup, tenang, dan premium.
* **Tactile Frosted Glass:** Elemen permukaan (kartu, tombol sekunder, *numpad*) menggunakan lapisan putih transparan (*glassmorphism*) dengan *blur* halus sehingga warna gradasi latar belakang tetap merembes secara elegan.
* **High-Contrast Charcoal Anchors:** Untuk menjaga keterbacaan dan hierarki aksi di atas permukaan pastel yang lembut, elemen aksi utama (*Primary CTA*, tombol aktif, *badge* kurs) menggunakan warna *Deep Charcoal* (`#222325`) yang solid dan tegas.
* **Squircle & Pill Geometry:** Hampir seluruh sudut komponen menggunakan *border-radius* yang sangat membulat (*squircle* `20px–24px` untuk kartu dan *full pill* `9999px` untuk tombol utama/filter) guna menciptakan kesan ramah dan sentuhan modern.

---

## 2. Sistem Warna (Color System)

### 2.1. Canvas Background (Pastel Mesh Gradient)
Latar belakang layar dibangun menggunakan komposisi beberapa titik warna pastel yang saling membaur secara lembut (*ambient mesh*).

| Token | Hex | Peran Visual |
| :--- | :--- | :--- |
| `--bg-canvas-base` | `#F4F5F8` | Warna dasar kanvas (*fallback*) |
| `--bg-mesh-blue` | `#DDE8F8` | Pendaran biru es (*top-right* & *bottom-right*) |
| `--bg-mesh-lilac` | `#EAE2F3` | Pendaran ungu pastel (*top-left* & *center-left*) |
| `--bg-mesh-mint` | `#E4F0E9` | Pendaran hijau *mint* lembut (*upper-center*) |
| `--bg-mesh-blush` | `#F5E9E6` | Pendaran krem/merah muda hangat (*mid-right*) |

### 2.2. Surface & Glass Tokens
Hierarki kedalaman dibedakan berdasarkan tingkat opasitas warna putih, bukan dengan bayangan gelap yang berat.

| Token | Nilai Warna | Kegunaan |
| :--- | :--- | :--- |
| `--surface-solid-active` | `#FFFFFF` (Opacity 95–100%) | Elemen terpilih (contoh: *pill* akun USD aktif, wadah ikon transaksi) |
| `--surface-glass-medium` | `rgba(255, 255, 255, 0.58)` | Kartu transaksi, kartu konversi, tombol aksi sekunder, *numpad keys* |
| `--surface-glass-subtle` | `rgba(255, 255, 255, 0.42)` | *Pill* mata uang non-aktif, tombol ikon *header*, wadah pasif |
| `--surface-dark-anchor` | `#222325` | Tombol utama (`Continue`, `Add`), tombol *swap*, *badge* kurs, *tab* aktif |
| `--surface-dark-pressed` | `#161719` | *Pressed/hover state* untuk elemen gelap |

### 2.3. Border & Divider Tokens
| Token | Nilai Warna | Kegunaan |
| :--- | :--- | :--- |
| `--border-glass` | `rgba(255, 255, 255, 0.70)` | Garis tepi halus pada permukaan *glass* untuk efek kilau tepi |
| `--border-outline-subtle` | `rgba(26, 27, 30, 0.12)` | Garis tepi *dropdown* mata uang (`USD v`) dan tombol outline (`View all`) |

### 2.4. Typography & Semantic Colors
| Token | Hex | Kegunaan |
| :--- | :--- | :--- |
| `--text-primary` | `#1A1B1E` | Judul layar, nominal saldo utama, angka input, label utama |
| `--text-secondary` | `#6E727A` | Sub-judul (`Balance`, `No commission`), waktu transaksi (`16:35 PM`) |
| `--text-inverse` | `#FFFFFF` | Teks dan ikon di atas `--surface-dark-anchor` |
| `--semantic-positive` | `#16A34A` | Transaksi masuk / penambahan saldo (`+ ¥1014.902`, `+ $100.00`) |
| `--semantic-negative` | `#D9383A` | Transaksi keluar / pengurangan saldo (`– $140.00`, `– ¥253.62`) |

---

## 3. Tipografi (Typography)

### 3.1. Font Family
Gunakan jenis huruf *Geometric/Neo-Grotesque Sans-Serif* yang bersih dengan keterbacaan angka tinggi:
* **Primary (iOS/Native):** `SF Pro Display` / `SF Pro Text`
* **Cross-Platform / Web:** `Inter`, `Plus Jakarta Sans`, atau `DM Sans`

> **Aturan Wajib Finansial:** Aktifkan fitur OpenType `font-variant-numeric: tabular-nums;` pada semua tampilan saldo, nominal transaksi, kurs, dan *numpad* agar lebar setiap digit seragam dan angka tidak bergeser saat berubah secara dinamis.

### 3.2. Type Scale

| Style Name | Size | Weight | Line Height | Letter Spacing | Contoh Penggunaan |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Hero Display** | `42px` | `500` (Medium) | `48px` (`1.14`) | `-0.03em` | Saldo utama (`$150.56`) |
| **Amount Input** | `30px` | `500` (Medium) | `36px` (`1.20`) | `-0.02em` | Input konversi (`140.00`, `1014.902`) |
| **Numpad Digit** | `26px` | `400` (Regular) | `32px` (`1.23`) | `0` | Angka tombol keypad (`1`–`9`, `0`) |
| **Section Title** | `18px` | `500` (Medium) | `24px` (`1.33`) | `-0.01em` | Judul seksi (`Transactions`) |
| **Screen Header** | `16px` | `500` (Medium) | `22px` (`1.37`) | `-0.01em` | Judul halaman (`My Wallet`, `Between Accounts`) |
| **Body Primary** | `15px` | `500` (Medium) | `20px` (`1.33`) | `0` | Nama transaksi (`Conversion`), tombol `Continue` |
| **Body Secondary** | `14px` | `500` (Medium) | `18px` (`1.28`) | `0` | Nominal akun (`$150.56`), nilai transaksi, dropdown |
| **Label / Action** | `13px` | `400–500` | `18px` (`1.38`) | `0` | Label tombol aksi (`Add`, `Send`), *badge* kurs |
| **Caption / Meta** | `12px` | `400` (Regular) | `16px` (`1.33`) | `0.01em` | `Balance`, `No commission`, jam (`16:35 PM`) |

---

## 4. Layout, Grid & Spasi (Spacing System)

Menggunakan kelipatan dasar **4px** (`4pt grid system`) untuk menjaga ritme visual yang lapang dan rapi di layar *mobile* (basis *viewport* `390px`–`430px`).

* **Horizontal Screen Padding:** `20px` (kiri & kanan).
* **Section Vertical Gap:** `24px` – `28px` antar blok utama (misal: Saldo ke Tombol Aksi, Tombol Aksi ke Transaksi).
* **Component Grid Gap:** `10px` – `12px` (jarak antar tombol aksi, antar kartu transaksi, dan antar tombol *numpad*).
* **Card Internal Padding:**
  * Kartu transaksi (kompak): `12px 16px`
  * Kartu konversi (luas): `20px`
  * Tombol *pill* mata uang: `8px 14px 8px 8px`

---

## 5. Bentuk, Radius & Efek Glassmorphism

### 5.1. Border Radius Tokens
| Token | Nilai | Penggunaan |
| :--- | :--- | :--- |
| `--radius-md` | `16px` | *Dropdown* pemilih mata uang di dalam kartu |
| `--radius-lg` | `20px` | Tombol *Quick Actions*, Kartu Transaksi, Tombol *Numpad* |
| `--radius-xl` | `24px` | Kartu Konversi Mata Uang (*Converter Cards*) |
| `--radius-full` | `9999px` | Tombol CTA (`Continue`), *Account Pills*, *Rate Badge*, Tombol Ikon Bulat, *View all* |

### 5.2. Resep Efek Glassmorphism & Elevasi
Desain ini **menghindari drop shadow hitam pekat**. Elevasi dihasilkan dari kontras opasitas dan efek buram latar belakang:

* **Standard Glass Card:**
  * `background: rgba(255, 255, 255, 0.58)`
  * `backdrop-filter: blur(20px)`
  * `border: 1px solid rgba(255, 255, 255, 0.7)`
  * `box-shadow: 0 4px 20px rgba(26, 27, 30, 0.03)`
* **Active Elevated Surface (Selected Pill / Floating Swap):**
  * `box-shadow: 0 8px 24px rgba(26, 27, 30, 0.08)`

---

## 6. Ikonografi & Aset Visual

* **Gaya Ikon:** Minimalis bergaya garis (*Outline/Stroke*) dengan ujung membulat (*rounded stroke caps & joins*). Rekomendasi pustaka ikon: **Lucide Icons**, **Phosphor (Regular/Light)**, atau **SF Symbols**.
* **Ketebalan Garis (*Stroke Width*):** `1.5px` hingga `1.75px`.
* **Ukuran Standar:** `20px` – `22px` di dalam tombol/kartu; `24px` pada *Bottom Navigation Bar*.
* **State Aktif:** Khusus pada *Bottom Navigation Bar*, ikon yang sedang aktif berubah dari *outline* menjadi *solid filled* berwarna putih di dalam lingkaran `--surface-dark-anchor`.
* **Avatar Mata Uang:** Menggunakan ikon bendera negara berbentuk lingkaran penuh (*circular crop*), ukuran `28px–32px` pada *wallet switcher* dan `24px` pada *dropdown*.

---

## 7. Spesifikasi Komponen UI (Component Anatomy)

### 7.1. Top App Bar
* **Tinggi:** `56px` (di bawah *status bar*).
* **Kiri & Kanan:** Tombol ikon berbentuk lingkaran penuh (`42px × 42px`), menggunakan `--surface-glass-subtle` dengan ikon `20px` (`--text-primary`).
* **Tengah:** Judul halaman (*Screen Header*) rata tengah. Jika memiliki sub-judul (seperti `No commission`), letakkan tepat di bawah judul utama dengan jarak `2px` menggunakan gaya *Caption*.

### 7.2. Horizontal Currency Switcher
* Deretan *pill* horizontal (`gap: 10px`) berisi bendera bulat, kode mata uang (`Caption`), dan nominal saldo (`Body Secondary`).
* **Active State:** Latar belakang `#FFFFFF` solid dengan sedikit *ambient shadow*.
* **Inactive State:** Latar belakang `--surface-glass-subtle`.
* **Add Wallet Button:** Lingkaran `48px × 48px` di ujung kanan dengan ikon `+`.

### 7.3. Quick Action Grid
* Tata letak: **4 kolom sama lebar** (`grid-template-columns: repeat(4, 1fr)`), `gap: 10px`.
* Bentuk: Kotak *squircle* (`height: 76px`, `border-radius: 20px`), tata letak vertikal terpusat (ikon di atas, label di bawah dengan jarak `6px`).
* **Primary Action (`Add`):** Menggunakan `--surface-dark-anchor` dengan teks & ikon putih.
* **Secondary Actions (`Send`, `Convert`, `More`):** Menggunakan `--surface-glass-medium` dengan teks & ikon `--text-primary`.

### 7.4. Transaction List Card
* Wadah: `--surface-glass-medium`, `border-radius: 20px`, `padding: 12px 16px`, *flexbox horizontal* (`align-items: center`).
* **Kiri:** Lingkaran putih solid (`42px × 42px`) berisi ikon jenis transaksi (`18px`).
* **Tengah:** Nama transaksi (`Body Primary`) dan waktu (`Caption`, `--text-secondary`) dengan jarak vertikal `2px`.
* **Kanan:** Nominal rata kanan (`tabular-nums`). Untuk transaksi konversi, tampilkan nominal masuk (`--semantic-positive`, awalan `+`) di baris atas dan nominal keluar (`--semantic-negative`, awalan `–`) di baris bawah.

### 7.5. Currency Converter Stack & Swap Button
* **Exchange Rate Pill:** Terletak di atas kartu konversi, bentuk *full pill*, latar `--surface-dark-anchor`, teks putih `12px–13px`, `padding: 6px 14px`.
* **Dual Input Cards:** Dua kartu besar (`border-radius: 24px`, `--surface-glass-medium`, `padding: 20px`) disusun vertikal dengan jarak rapat (`gap: 8px`).
  * Sisi kiri: Nominal besar (`Amount Input`) dan informasi sisa saldo (`Caption`).
  * Sisi kanan: *Selector pill* (`border-radius: 16px`, `border: 1px solid var(--border-outline-subtle)`, `padding: 8px 12px`) berisi bendera, kode mata uang, dan ikon *chevron down*.
* **Overlapping Swap Button:** Tombol lingkaran `44px × 44px` berwarna `--surface-dark-anchor` dengan ikon panah tukar putih, diposisikan secara absolut tepat di tengah pertemuan antara kartu atas dan kartu bawah.

### 7.6. Custom Glass Numpad
* Tata letak: Grid 3 kolom × 4 baris (`gap: 10px`).
* **Tombol Angka (`1–9`, `0`):** Tinggi `56px–60px`, `border-radius: 20px`, latar `--surface-glass-medium`, teks `Numpad Digit` terpusat.
* **Tombol Utilitas (`.` dan `Backspace`):** Tanpa latar belakang kartu (*transparent*) agar tampilan keypad tetap ringan dan tidak terasa penuh.

### 7.7. Buttons
* **Primary CTA (`Continue`):** Lebar penuh (`width: 100%`), tinggi `56px`, `border-radius: 9999px`, latar `--surface-dark-anchor`, teks putih `15px Medium`.
* **Secondary Ghost Pill (`View all`):** Tinggi `30px`, `padding: 0 14px`, `border-radius: 9999px`, latar transparan, `border: 1px solid var(--border-outline-subtle)`, teks `12px–13px`.

### 7.8. Bottom Navigation Bar
* Tata letak: 4 item terdistribusi merata di bagian bawah layar (`height: 64px` + *bottom safe area*). Tidak perlu wadah bar kotak yang kaku; biarkan ikon mengambang bersih di atas kanvas *mesh gradient*.
* **Active Item:** Lingkaran `48px × 48px` berwarna `--surface-dark-anchor` dengan ikon *filled* putih.
* **Inactive Item:** Ikon *outline* (`22px–24px`) berwarna `--text-primary` tanpa latar belakang.

---

## 8. Implementasi Teknis (CSS Design Tokens)

Berikut adalah potongan kode CSS Variables dan kelas utilitas yang siap disalin ke proyek web/hybrid (atau dikonversi ke Tailwind CSS / Flutter / React Native):

```css
:root {
  /* Canvas & Mesh Colors */
  --bg-canvas-base: #F4F5F8;
  --bg-mesh-blue: #DDE8F8;
  --bg-mesh-lilac: #EAE2F3;
  --bg-mesh-mint: #E4F0E9;
  --bg-mesh-blush: #F5E9E6;

  /* Surfaces */
  --surface-solid-active: #FFFFFF;
  --surface-glass-medium: rgba(255, 255, 255, 0.58);
  --surface-glass-subtle: rgba(255, 255, 255, 0.42);
  --surface-dark-anchor: #222325;
  --surface-dark-pressed: #161719;

  /* Borders */
  --border-glass: rgba(255, 255, 255, 0.72);
  --border-outline-subtle: rgba(26, 27, 30, 0.14);

  /* Text & Semantics */
  --text-primary: #1A1B1E;
  --text-secondary: #6E727A;
  --text-inverse: #FFFFFF;
  --semantic-positive: #16A34A;
  --semantic-negative: #D9383A;

  /* Radii */
  --radius-md: 16px;
  --radius-lg: 20px;
  --radius-xl: 24px;
  --radius-full: 9999px;

  /* Typography */
  --font-sans: 'Inter', -apple-system, BlinkMacSystemFont, 'SF Pro Display', sans-serif;
}

/* Latar Belakang Pastel Mesh Gradient */
.app-mesh-canvas {
  background-color: var(--bg-canvas-base);
  background-image:
    radial-gradient(circle at 12% 18%, var(--bg-mesh-lilac) 0%, transparent 48%),
    radial-gradient(circle at 88% 15%, var(--bg-mesh-blue) 0%, transparent 45%),
    radial-gradient(circle at 30% 45%, var(--bg-mesh-mint) 0%, transparent 50%),
    radial-gradient(circle at 85% 58%, var(--bg-mesh-blush) 0%, transparent 48%),
    radial-gradient(circle at 75% 92%, var(--bg-mesh-blue) 0%, transparent 50%);
  min-height: 100vh;
  font-family: var(--font-sans);
  color: var(--text-primary);
}

/* Utilitas Permukaan Glassmorphism */
.glass-card {
  background: var(--surface-glass-medium);
  backdrop-filter: blur(20px);
  -webkit-backdrop-filter: blur(20px);
  border: 1px solid var(--border-glass);
  border-radius: var(--radius-lg);
  box-shadow: 0 4px 20px rgba(26, 27, 30, 0.03);
}

/* Utilitas Angka Finansial */
.numeric-tabular {
  font-variant-numeric: tabular-nums;
  letter-spacing: -0.02em;
}
```

---

## 9. Panduan Konsistensi (Do's & Don'ts)

### ✅ Do's (Lakukan)
* **Jaga saturasi latar tetap rendah:** Pastikan warna *mesh gradient* selalu berada di rentang pastel terang agar teks gelap tetap memenuhi rasio kontras aksesibilitas (WCAG AA/AAA).
* **Batasi warna aksen gelap (`#222325`):** Gunakan hanya untuk 1 aksi terpenting per area (misal: hanya tombol `Add` di baris aksi cepat, dan hanya tombol `Continue` di layar konversi) agar fokus pengguna langsung terarah.
* **Gunakan `tabular-nums` secara konsisten:** Terutama pada daftar transaksi dan layar kalkulator/konversi.

### ❌ Don'ts (Hindari)
* **Jangan gunakan *drop shadow* gelap/tebal:** Efek bayangan berat akan merusak nuansa ringan (*airy*) dari gaya *soft glassmorphism*.
* **Jangan mencampur sudut tajam:** Hindari `border-radius` di bawah `12px` pada kartu atau tombol utama agar bahasa visual *squircle/pill* tetap utuh.
* **Jangan menumpuk terlalu banyak warna cerah:** Selain bendera mata uang dan indikator hijau/merah untuk status transaksi, seluruh antarmuka harus tetap monokromatik (putih transparan, abu-abu, dan *charcoal*).