# Langganan Rutin Berbasis Konfirmasi & Pengingat Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mengubah fitur Langganan Rutin menjadi katalog langganan manual + kandidat otomatis yang dikonfirmasi, dengan frekuensi bulanan/tahunan dan pengingat H-3/H-0.

**Architecture:** Model `Subscription` baru di `lib/models/`; perhitungan tanggal dan deteksi kandidat di `SubscriptionService`; state di `SubscriptionProvider`; penjadwalan di `SubscriptionReminderService` yang memakai `NotificationService`. UI hanya presentasi dan memanggil provider.

**Tech Stack:** Flutter, Provider, Hive, `flutter_local_notifications`, `timezone`, `intl`.

**Spec:** `docs/superpowers/specs/2026-12-06-subscription-candidates-design.md`

## Global Constraints

- Frekuensi hanya `monthly` dan `yearly`.
- Pengingat H-3 dan H-0 pukul 09.00 waktu lokal.
- Kandidat: minimal 3 kemunculan di 3 bulan berbeda, interval 25–35 hari, toleransi 3 hari, nominal dalam ±35% median.
- Tanggal akhir bulan memakai clamp: 31 Jan → 28/29 Feb → 31 Mar.
- Data lama `isAutoDetected: true` menjadi kandidat; data manual lama tetap aktif.
- Migrasi record lama memakai `reminderEnabled: false` agar tidak mengirim notifikasi kejutan.
- UI aman di 320px + `TextScaler.linear(2.0)`.
- Warna/ukuran mengikuti `DESIGN.md`; angka memakai `tabular-nums`.
- Tidak ada penulisan parsial: gagal simpan harus rollback state memori.
- Jangan commit tanpa izin user. Jika disetujui, pesan commit Bahasa Indonesia Conventional Commits.
- Verifikasi akhir: `dart analyze` 0 error/0 warning dan `flutter test --reporter=compact` lulus.
- Setiap perubahan wajib punya Chaos Note minimal 2 skenario dengan bukti test.

## Review Focus

1. **Akhir bulan dan tahun kabisat** — 31 Jan, 28/29 Feb, dan 31 Mar harus menghasilkan urutan tanggal yang sama, bukan bergeser permanen ke tanggal 28.
2. **Gagal tulis Hive di tengah CRUD** — state memori dan data Hive tidak boleh berbeda setelah tambah/edit/hapus langganan.
3. **Izin notifikasi ditolak atau timezone gagal** — langganan tetap tersimpan dan tampil; pengingat tidak boleh membuat aplikasi crash atau layar kosong.
4. **Batal mencatat pengeluaran saat “Tandai sudah dibayar”** — `nextDueDate` dan `lastPaidAt` tidak boleh berubah.
5. **Kandidat palsu dari transaksi harian** — tiga transaksi dalam bulan yang sama tidak boleh muncul sebagai kandidat.

---

### Task 1: Model `Subscription` dan Matematika Tanggal

**Files:**
- Create: `lib/models/subscription.dart`
- Modify: `lib/services/subscription_service.dart`
- Test: `test/models/subscription_test.dart`
- Test: `test/services/subscription_service_test.dart`

**Interfaces:**
- Produces:
  - `enum SubscriptionFrequency { monthly, yearly }`
  - `enum SubscriptionSource { manual, detected }`
  - `class Subscription` dengan field `key`, `title`, `category`, `amount`, `frequency`, `nextDueDate`, `anchorDay`, `anchorMonth`, `reminderEnabled`, `isActive`, `isConfirmed`, `isIgnored`, `source`, `lastPaidAt`.
  - `Subscription.copyWith(...)`, `toMap()`, `factory Subscription.fromMap(Map<String, dynamic> map, {DateTime? now})`.
  - `SubscriptionService.normalizeKey(String title)`.
  - `SubscriptionService.addMonth(DateTime date, {required int anchorDay})`.
  - `SubscriptionService.addYear(DateTime date, {required int anchorMonth, required int anchorDay})`.
  - `SubscriptionService.advanceAfterPayment(Subscription sub, {DateTime? now})`.

- [ ] **Step 1: Tulis test tanggal yang gagal**

Buat `test/models/subscription_test.dart`:

```dart
test('31 Jan -> 28 Feb -> 31 Mar mempertahankan anchor 31', () {
  final jan = DateTime(2026, 1, 31);
  final feb = SubscriptionService.addMonth(jan, anchorDay: 31);
  final mar = SubscriptionService.addMonth(feb, anchorDay: 31);

  expect(feb, DateTime(2026, 2, 28));
  expect(mar, DateTime(2026, 3, 31));
});

test('tahun kabisat: 29 Feb -> 28 Feb -> 29 Feb', () {
  final leap = DateTime(2028, 2, 29);
  final next = SubscriptionService.addYear(
    leap,
    anchorMonth: 2,
    anchorDay: 29,
  );
  final nextLeap = SubscriptionService.addYear(
    DateTime(2029, 2, 28),
    anchorMonth: 2,
    anchorDay: 29,
  );

  expect(next, DateTime(2029, 2, 28));
  expect(nextLeap, DateTime(2030, 2, 28));
});
```

Tambahkan juga:

```dart
test('advanceAfterPayment melewati beberapa siklus yang sudah lewat', () {
  final sub = Subscription(
    key: 'netflix',
    title: 'Netflix',
    category: 'Hiburan',
    amount: 186000,
    frequency: SubscriptionFrequency.monthly,
    nextDueDate: DateTime(2026, 1, 10),
    anchorDay: 10,
    anchorMonth: 1,
  );

  final advanced = SubscriptionService.advanceAfterPayment(
    sub,
    now: DateTime(2026, 4, 5),
  );

  expect(advanced.nextDueDate, DateTime(2026, 4, 10));
});

test('fromMap membaca record lama tanpa field baru', () {
  final sub = Subscription.fromMap({
    'key': 'spotify',
    'title': 'Spotify',
    'category': 'Hiburan',
    'amount': 86900,
    'dayOfMonth': 20,
    'isAutoDetected': true,
    'isActive': true,
  }, now: DateTime(2026, 12, 6));

  expect(sub.frequency, SubscriptionFrequency.monthly);
  expect(sub.source, SubscriptionSource.detected);
  expect(sub.isConfirmed, isFalse);
  expect(sub.reminderEnabled, isFalse);
  expect(sub.anchorDay, 20);
  expect(sub.nextDueDate, DateTime(2026, 12, 20));
});
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `flutter test test/models/subscription_test.dart --reporter=compact`  
Expected: FAIL karena `Subscription`/`SubscriptionService.addMonth` belum ada.

- [ ] **Step 3: Implementasi model dan tanggal**

Buat `lib/models/subscription.dart` sesuai Interfaces. `fromMap` wajib:

- membaca `frequency`/`source` dari nama enum; nilai asing jatuh ke `monthly`/`manual`;
- memakai `dayOfMonth` bila `anchorDay` tidak ada;
- `isConfirmed` default `!isAutoDetected`;
- `isIgnored` default `false`;
- `reminderEnabled` default `false` bila field tidak ada;
- `nextDueDate` dari ISO string; jika kosong, hitung dari `dayOfMonth` dan `now` (clamp ke akhir bulan, lalu majukan bila sudah lewat).

Tambahkan method tanggal ke `SubscriptionService`:

```dart
static DateTime addMonth(DateTime date, {required int anchorDay}) {
  final nextMonth = date.month + 1;
  final year = date.year + (nextMonth - 1) ~/ 12;
  final month = (nextMonth - 1) % 12 + 1;
  final day = anchorDay.clamp(1, DateTime(year, month + 1, 0).day);
  return DateTime(year, month, day);
}

static DateTime addYear(
  DateTime date, {
  required int anchorMonth,
  required int anchorDay,
}) {
  final year = date.year + 1;
  final day = anchorDay.clamp(1, DateTime(year, anchorMonth + 1, 0).day);
  return DateTime(year, anchorMonth, day);
}
```

`advanceAfterPayment` **selalu memajukan satu siklus** dari `nextDueDate`, lalu mengulang selama hasilnya belum setelah `now`. Dengan begitu, membayar lebih awal tetap memindahkan tagihan ke siklus berikutnya.

- [ ] **Step 4: Jalankan test tanggal**

Run: `flutter test test/models/subscription_test.dart test/services/subscription_service_test.dart --reporter=compact`  
Expected: PASS untuk test baru; test lama yang masih memakai `SubscriptionInfo` boleh belum diubah pada task ini.

- [ ] **Step 5: Minta izin commit**

Jika user setuju:

```bash
git add lib/models/subscription.dart lib/services/subscription_service.dart test/models/subscription_test.dart test/services/subscription_service_test.dart
git commit -m "feat(subscription): tambah model dan perhitungan tanggal langganan"
```

---

### Task 2: Deteksi Kandidat yang Aman

**Files:**
- Modify: `lib/models/subscription.dart`
- Modify: `lib/services/subscription_service.dart`
- Test: `test/services/subscription_service_test.dart`

**Interfaces:**
- Consumes: `Subscription`, `SubscriptionService.addMonth`, `normalizeTitle`.
- Produces:
  - `class SubscriptionCandidate` dengan field `key`, `title`, `category`, `amount`, `suggestedDueDate`, `occurrences`, `lastSeen`, `hasAmountVariation`.
  - `SubscriptionCandidate.toSubscription() -> Subscription` dengan `source: detected`, `isConfirmed: true`, `frequency: monthly`, `reminderEnabled: true`.
  - `SubscriptionService.detectCandidates(List<Expense> expenses, List<Subscription> existing) -> List<SubscriptionCandidate>`.
  - `SubscriptionService.isKnownSubscription(String title, List<Subscription> subs) -> bool`.

- [ ] **Step 1: Tulis test deteksi yang gagal**

Ganti/pertahankan test lama di `test/services/subscription_service_test.dart` dan tambahkan:

```dart
test('3 transaksi di bulan berbeda menjadi kandidat', () {
  final expenses = [
    Expense(id: '1', title: 'Netflix', amount: 186000, date: DateTime(2026, 1, 10), category: 'Hiburan'),
    Expense(id: '2', title: 'Netflix', amount: 186000, date: DateTime(2026, 2, 10), category: 'Hiburan'),
    Expense(id: '3', title: 'Netflix', amount: 186000, date: DateTime(2026, 3, 10), category: 'Hiburan'),
  ];

  final result = SubscriptionService.detectCandidates(expenses, const []);

  expect(result, hasLength(1));
  expect(result.single.title, 'Netflix');
  expect(result.single.occurrences, 3);
});

test('tiga transaksi dalam bulan yang sama bukan kandidat', () {
  final expenses = [
    Expense(id: '1', title: 'Kopi', amount: 25000, date: DateTime(2026, 1, 5), category: 'Makanan'),
    Expense(id: '2', title: 'Kopi', amount: 25000, date: DateTime(2026, 1, 6), category: 'Makanan'),
    Expense(id: '3', title: 'Kopi', amount: 25000, date: DateTime(2026, 1, 7), category: 'Makanan'),
  ];

  expect(SubscriptionService.detectCandidates(expenses, const []), isEmpty);
});

test('akhir bulan tetap terdeteksi', () {
  final expenses = [
    Expense(id: '1', title: 'Hosting', amount: 150000, date: DateTime(2026, 1, 31), category: 'Lainnya'),
    Expense(id: '2', title: 'Hosting', amount: 150000, date: DateTime(2026, 2, 28), category: 'Lainnya'),
    Expense(id: '3', title: 'Hosting', amount: 150000, date: DateTime(2026, 3, 31), category: 'Lainnya'),
  ];

  expect(SubscriptionService.detectCandidates(expenses, const []), hasLength(1));
});

test('nominal di luar 35% median ditolak', () {
  final expenses = [
    Expense(id: '1', title: 'Makan Siang', amount: 15000, date: DateTime(2026, 1, 5), category: 'Makanan'),
    Expense(id: '2', title: 'Makan Siang', amount: 50000, date: DateTime(2026, 2, 5), category: 'Makanan'),
    Expense(id: '3', title: 'Makan Siang', amount: 200000, date: DateTime(2026, 3, 5), category: 'Makanan'),
  ];

  expect(SubscriptionService.detectCandidates(expenses, const []), isEmpty);
});

test('langganan yang sudah terkonfirmasi tidak menjadi kandidat', () {
  final expenses = [
    Expense(id: '1', title: 'Spotify', amount: 86900, date: DateTime(2026, 1, 20), category: 'Hiburan'),
    Expense(id: '2', title: 'Spotify', amount: 86900, date: DateTime(2026, 2, 20), category: 'Hiburan'),
    Expense(id: '3', title: 'Spotify', amount: 86900, date: DateTime(2026, 3, 20), category: 'Hiburan'),
  ];
  final existing = [
    Subscription(
      key: 'spotify',
      title: 'Spotify',
      category: 'Hiburan',
      amount: 86900,
      frequency: SubscriptionFrequency.monthly,
      nextDueDate: DateTime(2026, 4, 20),
      anchorDay: 20,
      anchorMonth: 1,
    ),
  ];

  expect(SubscriptionService.detectCandidates(expenses, existing), isEmpty);
});
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `flutter test test/services/subscription_service_test.dart --reporter=compact`  
Expected: FAIL karena `detectCandidates`/`SubscriptionCandidate` belum ada.

- [ ] **Step 3: Implementasi deteksi**

Implementasi `detectCandidates`:

- filter `type == 'expense'`, `category != 'Tabungan'`, `amount > 0`;
- kelompokkan judul identik dan similarity ≥ 0.85 dengan length-ratio pruning;
- buang grup < 3 kemunculan;
- wajib `Set<String>` bulan (`yyyy-MM`) berukuran ≥ 3;
- urutkan tanggal; untuk setiap pasangan berurutan, `expected = addMonth(previous, anchorDay: previous.day)` dan selisih absolut ≤ 3 hari;
- median nominal; tolak bila ada nominal di luar ±35% median;
- `hasAmountVariation = maxDeviation > 0.15`;
- `suggestedDueDate = addMonth(lastSeen, anchorDay: medianDay)`;
- lewati kandidat yang cocok dengan `existing` (termasuk `isIgnored`) memakai `isKnownSubscription`.

Pertahankan `isKnownSubscription` dengan aturan subset kata + similarity ≥ 0.8, tetapi ubah tipe parameter menjadi `List<Subscription>`.

- [ ] **Step 4: Jalankan test deteksi**

Run: `flutter test test/services/subscription_service_test.dart --reporter=compact`  
Expected: PASS.

- [ ] **Step 5: Minta izin commit**

```bash
git add lib/models/subscription.dart lib/services/subscription_service.dart test/services/subscription_service_test.dart
git commit -m "feat(subscription): deteksi kandidat langganan yang dikonfirmasi"
```

---

### Task 3: Notifikasi Satu Kali dan Penjadwal Langganan

**Files:**
- Modify: `lib/utils/notification_ids.dart`
- Modify: `lib/services/notification_service.dart`
- Create: `lib/services/subscription_reminder_service.dart`
- Test: `test/utils/notification_ids_test.dart`
- Test: `test/services/subscription_reminder_service_test.dart`

**Interfaces:**
- Produces:
  - `NotificationIds.subscriptionReminderBase = 3000`.
  - `NotificationIds.subscriptionReminderId(String key, {required bool onDueDate}) -> int`.
  - `NotificationIds.isSubscriptionReminderId(int id) -> bool`.
  - `NotificationService.scheduleOneShot({required int id, required String title, required String body, required DateTime dateTime}) -> Future<NotificationScheduleResult>`.
  - `NotificationService.cancelScheduledNotification(int id) -> Future<void>`.
  - `class SubscriptionReminderService` dengan constructor `({required HiveService hiveService, required ScheduleOneShot scheduleOneShot, required CancelScheduled cancelScheduled, DateTime Function()? clock})`.
  - `Future<void> SubscriptionReminderService.sync(List<Subscription> subscriptions)`.
  - `typedef ScheduleOneShot = Future<NotificationScheduleResult> Function({required int id, required String title, required String body, required DateTime dateTime});`
  - `typedef CancelScheduled = Future<void> Function(int id);`

- [ ] **Step 1: Tulis test ID dan penjadwalan yang gagal**

Buat `test/services/subscription_reminder_service_test.dart`:

```dart
test('menjadwalkan H-3 dan H-0 untuk langganan aktif', () async {
  final scheduled = <({int id, DateTime date})>[];
  final service = SubscriptionReminderService(
    hiveService: FakeHiveService(),
    scheduleOneShot: ({required id, required title, required body, required dateTime}) async {
      scheduled.add((id: id, date: dateTime));
      return NotificationScheduleResult.success;
    },
    cancelScheduled: (_) async {},
    clock: () => DateTime(2026, 12, 6, 10),
  );

  await service.sync([
    Subscription(
      key: 'netflix',
      title: 'Netflix',
      category: 'Hiburan',
      amount: 186000,
      frequency: SubscriptionFrequency.monthly,
      nextDueDate: DateTime(2026, 12, 10),
      anchorDay: 10,
      anchorMonth: 12,
    ),
  ]);

  expect(scheduled, hasLength(2));
  expect(scheduled.map((e) => e.date).toSet(), {
    DateTime(2026, 12, 7, 9),
    DateTime(2026, 12, 10, 9),
  });
});
```

Tambahkan:

```dart
test('ID lama dibatalkan sebelum jadwal baru disusun', () async {
  final hive = FakeHiveService();
  await hive.setSetting('subscription_reminder_ids', [3001, 3002]);
  final cancelled = <int>[];
  final service = SubscriptionReminderService(
    hiveService: hive,
    scheduleOneShot: ({required id, required title, required body, required dateTime}) async {
      return NotificationScheduleResult.success;
    },
    cancelScheduled: (id) async => cancelled.add(id),
    clock: () => DateTime(2026, 12, 6, 10),
  );

  await service.sync([
    Subscription(
      key: 'netflix',
      title: 'Netflix',
      category: 'Hiburan',
      amount: 186000,
      frequency: SubscriptionFrequency.monthly,
      nextDueDate: DateTime(2026, 12, 10),
      anchorDay: 10,
      anchorMonth: 12,
    ),
  ]);

  expect(cancelled, containsAll([3001, 3002]));
});

test('gagal menjadwalkan tidak menyimpan ID dan tidak melempar', () async {
  final hive = FakeHiveService();
  final service = SubscriptionReminderService(
    hiveService: hive,
    scheduleOneShot: ({required id, required title, required body, required dateTime}) async {
      return NotificationScheduleResult.error;
    },
    cancelScheduled: (_) async {},
    clock: () => DateTime(2026, 12, 6, 10),
  );

  await service.sync([
    Subscription(
      key: 'netflix',
      title: 'Netflix',
      category: 'Hiburan',
      amount: 186000,
      frequency: SubscriptionFrequency.monthly,
      nextDueDate: DateTime(2026, 12, 10),
      anchorDay: 10,
      anchorMonth: 12,
    ),
  ]);

  expect(hive.getSetting('subscription_reminder_ids', <int>[]), isEmpty);
});

test('langganan pause atau pengingat mati tidak dijadwalkan', () async {
  final scheduled = <int>[];
  final service = SubscriptionReminderService(
    hiveService: FakeHiveService(),
    scheduleOneShot: ({required id, required title, required body, required dateTime}) async {
      scheduled.add(id);
      return NotificationScheduleResult.success;
    },
    cancelScheduled: (_) async {},
    clock: () => DateTime(2026, 12, 6, 10),
  );

  await service.sync([
    Subscription(
      key: 'paused',
      title: 'Paused',
      category: 'Hiburan',
      amount: 10000,
      frequency: SubscriptionFrequency.monthly,
      nextDueDate: DateTime(2026, 12, 10),
      anchorDay: 10,
      anchorMonth: 12,
      isActive: false,
    ),
    Subscription(
      key: 'no-reminder',
      title: 'No Reminder',
      category: 'Hiburan',
      amount: 10000,
      frequency: SubscriptionFrequency.monthly,
      nextDueDate: DateTime(2026, 12, 10),
      anchorDay: 10,
      anchorMonth: 12,
      reminderEnabled: false,
    ),
  ]);

  expect(scheduled, isEmpty);
});
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `flutter test test/utils/notification_ids_test.dart test/services/subscription_reminder_service_test.dart --reporter=compact`  
Expected: FAIL karena API baru belum ada.

- [ ] **Step 3: Implementasi ID, `scheduleOneShot`, dan `sync`**

`NotificationIds`:

- FNV-1a 32-bit dari `key`;
- `slot = (hash % 500) * 2`;
- `subscriptionReminderId` = `3000 + slot + (onDueDate ? 1 : 0)`;
- `isSubscriptionReminderId` = `3000 <= id < 4000`.

`NotificationService`:

- tambah channel `subscription_reminder_channel` / `Pengingat Langganan`;
- `scheduleOneShot` memakai `zonedSchedule` tanpa `matchDateTimeComponents`, exact lalu fallback inexact;
- `cancelScheduledNotification` membatalkan ID apa adanya, tanpa normalisasi reminder.

`SubscriptionReminderService.sync`:

- baca daftar ID terjadwal dari Hive setting `subscription_reminder_ids`;
- batalkan semua ID lama;
- untuk setiap langganan `isActive && isConfirmed && reminderEnabled && !isIgnored`:
  - H-3 pukul 09.00 dan H-0 pukul 09.00;
  - lewati tanggal yang sudah lewat;
  - jadwalkan dan kumpulkan ID yang berhasil;
- simpan daftar ID baru ke Hive.

- [ ] **Step 4: Jalankan test penjadwalan**

Run: `flutter test test/utils/notification_ids_test.dart test/services/subscription_reminder_service_test.dart --reporter=compact`  
Expected: PASS.

- [ ] **Step 5: Minta izin commit**

```bash
git add lib/utils/notification_ids.dart lib/services/notification_service.dart lib/services/subscription_reminder_service.dart test/utils/notification_ids_test.dart test/services/subscription_reminder_service_test.dart
git commit -m "feat(notification): tambah pengingat langganan H-3 dan H-0"
```

---

### Task 4: `SubscriptionProvider` dan Pembersihan `ExpenseProvider`

**Files:**
- Create: `lib/providers/subscription_provider.dart`
- Modify: `lib/providers/expense_provider.dart`
- Modify: `lib/providers/settings_provider.dart`
- Modify: `lib/main.dart`
- Test: `test/providers/subscription_provider_test.dart`
- Test: `test/providers/settings_provider_widget_sync_test.dart`

**Interfaces:**
- Consumes: `SubscriptionService`, `SubscriptionReminderService`, `HiveService`, `Expense`.
- Produces:
  - `class SubscriptionProvider extends ChangeNotifier`
  - `List<Subscription> get subscriptions`
  - `List<Subscription> get activeSubscriptions`
  - `List<SubscriptionCandidate> get candidates`
  - `bool get hasActiveReminders`
  - `Future<void> load()`
  - `Future<void> add(Subscription sub)`
  - `Future<void> update(Subscription sub)`
  - `Future<void> delete(String key)`
  - `Future<void> setActive(String key, bool isActive)`
  - `Future<void> markPaid(String key, {DateTime? paidAt})`
  - `Future<void> refreshCandidates(List<Expense> expenses)`
  - `Future<void> ignoreCandidate(String key)`
  - `SettingsProvider` constructor tambahan `bool Function()? hasActiveSubscriptionReminder`.

- [ ] **Step 1: Tulis test provider yang gagal**

Buat `test/providers/subscription_provider_test.dart`:

```dart
test('gagal simpan mengembalikan daftar ke kondisi sebelumnya', () async {
  final hive = FakeHiveService();
  final provider = SubscriptionProvider(
    hiveService: hive,
    reminderService: _noopReminderService(hive),
  );
  await provider.load();

  hive.failAfterWrites = 0;

  await expectLater(
    provider.add(_subscription('netflix')),
    throwsA(isA<HiveError>()),
  );

  expect(provider.subscriptions, isEmpty);
});

test('markPaid memajukan tanggal dan menyimpan lastPaidAt', () async {
  final hive = FakeHiveService();
  final provider = SubscriptionProvider(
    hiveService: hive,
    reminderService: _noopReminderService(hive),
    clock: () => DateTime(2026, 12, 6),
  );
  await provider.load();
  await provider.add(_subscription('netflix'));

  await provider.markPaid('netflix');

  final saved = provider.subscriptions.single;
  expect(saved.nextDueDate, DateTime(2027, 1, 10));
  expect(saved.lastPaidAt, DateTime(2026, 12, 6));
});
```

Tambahkan test:

- `add(candidate.toSubscription())` menghasilkan `source: detected`, `isConfirmed: true`, dan masuk daftar aktif.
- `ignoreCandidate` menyimpan `isIgnored: true` dan menghapus dari kandidat.
- `delete` memanggil `deleteSubscription` dan menghapus dari state.
- `setActive(false)` mengeluarkan dari `activeSubscriptions`.
- `load` memigrasikan record lama `isAutoDetected: true` menjadi `isConfirmed: false`.
- `hasActiveReminders` false untuk pause/pengingat mati.
- setiap mutasi memanggil `reminderService.sync` (gunakan fake yang mencatat panggilan).

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `flutter test test/providers/subscription_provider_test.dart --reporter=compact`  
Expected: FAIL karena `SubscriptionProvider` belum ada.

- [ ] **Step 3: Implementasi provider dan wiring**

`SubscriptionProvider`:

- `load()` membaca `getAllSubscriptions()`, memakai `Subscription.fromMap(..., now: _clock())`, lalu `reminderService.sync`.
- `add/update/delete/setActive/markPaid` menyimpan snapshot daftar; jika Hive melempar, kembalikan snapshot dan `rethrow`.
- `markPaid` memakai `SubscriptionService.advanceAfterPayment` dan `copyWith(lastPaidAt: paidAt ?? _clock())`.
- `refreshCandidates` memanggil `detectCandidates(expenses, _subscriptions)`.
- Setiap mutasi (`add`, `update`, `delete`, `setActive`, `markPaid`, `ignoreCandidate`) memanggil `reminderService.sync(_subscriptions)` setelah Hive berhasil.
- `ignoreCandidate` menyimpan record `isIgnored: true`, `isConfirmed: false`.

`ExpenseProvider`:

- hapus `_subscriptions`, getter `subscriptions`, `toggleSubscription`, `saveSubscriptionData`, `_detectSubscriptions`, dan pemanggilan deteksi di `loadExpenses`.
- pertahankan parameter `subscriptionKey`/`subscriptionData` di `saveExpensesWithAllocations` agar penulisan atomik tetap jalan.

`SettingsProvider`:

```dart
SettingsProvider({
  ...
  bool Function()? hasActiveSubscriptionReminder,
}) : _hasActiveSubscriptionReminder = hasActiveSubscriptionReminder ?? (() => false), ...;

bool get hasActiveNotification =>
    budgetAlertsEnabled ||
    reminders.any((reminder) => reminder.isActive) ||
    _hasActiveSubscriptionReminder();
```

`main.dart`:

- buat `SubscriptionReminderService` dengan tear-off `NotificationService.scheduleOneShot` dan `NotificationService.cancelScheduledNotification`;
- daftarkan `SubscriptionProvider` sebelum `SettingsProvider`;
- `SettingsProvider` menerima `hasActiveSubscriptionReminder: () => ctx.read<SubscriptionProvider>().hasActiveReminders`;
- panggil `load()` saat provider dibuat.

- [ ] **Step 4: Jalankan test provider**

Run: `flutter test test/providers/subscription_provider_test.dart test/providers/settings_provider_widget_sync_test.dart --reporter=compact`  
Expected: PASS.

- [ ] **Step 5: Minta izin commit**

```bash
git add lib/providers/subscription_provider.dart lib/providers/expense_provider.dart lib/providers/settings_provider.dart lib/main.dart test/providers/subscription_provider_test.dart test/providers/settings_provider_widget_sync_test.dart
git commit -m "feat(subscription): pindahkan state langganan ke provider khusus"
```

---

### Task 5: UI Daftar, Form, dan Tinjau Kandidat

**Files:**
- Modify: `lib/features/settings/screens/subscription_screen.dart`
- Create: `lib/features/settings/widgets/subscription_form_sheet.dart`
- Create: `lib/features/settings/widgets/subscription_candidate_sheet.dart`
- Test: `test/widgets/subscription_screen_test.dart`
- Test: `test/widgets/subscription_form_sheet_test.dart`

**Interfaces:**
- Consumes: `SubscriptionProvider`, `Subscription`, `SubscriptionCandidate`, `ExpenseProvider.allExpenses`.
- Produces:
  - `SubscriptionFormSheet` dengan constructor `({Subscription? initial, required Future<void> Function(Subscription) onSubmit})`.
  - `SubscriptionCandidateSheet` dengan constructor `({required List<SubscriptionCandidate> candidates, required Future<void> Function(SubscriptionCandidate) onConfirm, required Future<void> Function(String key) onIgnore})`.
  - Key widget: `add_subscription_button`, `subscription_form_title`, `subscription_form_amount`, `subscription_form_frequency_monthly`, `subscription_form_frequency_yearly`, `subscription_form_date`, `subscription_form_reminder`, `subscription_candidate_confirm`, `subscription_candidate_ignore`, `subscription_mark_paid_<key>`.

- [ ] **Step 1: Tulis widget test yang gagal**

Buat `test/widgets/subscription_screen_test.dart`:

```dart
testWidgets('empty state menampilkan CTA tambah', (tester) async {
  await tester.pumpWidget(_buildApp(subscriptions: const []));
  await tester.pumpAndSettle();

  expect(find.text('Belum ada langganan'), findsOneWidget);
  expect(find.byKey(const Key('add_subscription_button')), findsOneWidget);
});

testWidgets('daftar menampilkan total dan tanggal berikutnya', (tester) async {
  await tester.pumpWidget(_buildApp(subscriptions: [
    Subscription(
      key: 'netflix',
      title: 'Netflix',
      category: 'Hiburan',
      amount: 186000,
      frequency: SubscriptionFrequency.monthly,
      nextDueDate: DateTime(2026, 12, 10),
      anchorDay: 10,
      anchorMonth: 12,
    ),
  ]));
  await tester.pumpAndSettle();

  expect(find.text('Netflix'), findsOneWidget);
  expect(find.textContaining('10'), findsOneWidget);
  expect(find.textContaining('186'), findsOneWidget);
});

testWidgets('total tahunan dihitung sebagai rata-rata per bulan', (tester) async {
  await tester.pumpWidget(_buildApp(subscriptions: [
    Subscription(
      key: 'bulanan',
      title: 'Bulanan',
      category: 'Hiburan',
      amount: 100000,
      frequency: SubscriptionFrequency.monthly,
      nextDueDate: DateTime(2026, 12, 10),
      anchorDay: 10,
      anchorMonth: 12,
    ),
    Subscription(
      key: 'tahunan',
      title: 'Tahunan',
      category: 'Lainnya',
      amount: 1200000,
      frequency: SubscriptionFrequency.yearly,
      nextDueDate: DateTime(2027, 1, 10),
      anchorDay: 10,
      anchorMonth: 1,
    ),
  ]));
  await tester.pumpAndSettle();

  expect(find.textContaining('200.000'), findsOneWidget);
});
```

Buat `test/widgets/subscription_form_sheet_test.dart`:

```dart
testWidgets('form menolak nominal kosong', (tester) async {
  await tester.pumpWidget(_buildForm());
  await tester.enterText(find.byKey(const Key('subscription_form_title')), 'Netflix');
  await tester.tap(find.text('Simpan'));
  await tester.pumpAndSettle();

  expect(find.text('Nominal harus lebih dari 0'), findsOneWidget);
});

testWidgets('form aman di 320px dan TextScaler 2.0', (tester) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(_buildForm(textScaler: 2.0));
  await tester.pumpAndSettle();

  expect(tester.takeException(), isNull);
});
```

Tambahkan di `subscription_screen_test.dart`:

```dart
testWidgets('daftar dan kandidat aman di 320px + TextScaler 2.0', (tester) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(_buildApp(
    subscriptions: [_subscription('netflix')],
    candidates: [_candidate('spotify')],
    textScaler: 2.0,
  ));
  await tester.pumpAndSettle();

  expect(tester.takeException(), isNull);
});
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `flutter test test/widgets/subscription_screen_test.dart test/widgets/subscription_form_sheet_test.dart --reporter=compact`  
Expected: FAIL karena widget/key baru belum ada.

- [ ] **Step 3: Implementasi UI**

`SubscriptionScreen`:

- `initState`/post-frame memanggil `context.read<SubscriptionProvider>().refreshCandidates(context.read<ExpenseProvider>().allExpenses)`.
- Hero "Komitmen Rutin": angka besar rata-rata per bulan, caption `Bulanan Rp X · Tahunan Rp Y`.
- Tombol `add_subscription_button` membuka `SubscriptionFormSheet`.
- Kartu kandidat jika `candidates.isNotEmpty`; tombol membuka `SubscriptionCandidateSheet`.
- Item daftar: judul, nominal + `/bulan`/`/tahun`, tanggal, badge status, menu Edit/Pause/Hapus.
- Empty state dengan CTA.

`SubscriptionFormSheet`:

- field nama, nominal, kategori, frekuensi pill, tanggal, toggle pengingat;
- validasi nama/nominal;
- `Navigator.pop` setelah `onSubmit` sukses;
- memakai `AppGlassSheet`, `GlassCard`, warna `AppTheme`.

`SubscriptionCandidateSheet`:

- daftar kandidat dengan info kemunculan dan peringatan nominal bervariasi;
- tombol **Konfirmasi** memanggil `onConfirm`, yang di `SubscriptionScreen` membuka `SubscriptionFormSheet(initial: candidate.toSubscription())`; submit memanggil `provider.add(...)` lalu `refreshCandidates`;
- tombol **Abaikan** memanggil `provider.ignoreCandidate(key)` dan menutup sheet bila kosong.

- [ ] **Step 4: Jalankan widget test**

Run: `flutter test test/widgets/subscription_screen_test.dart test/widgets/subscription_form_sheet_test.dart --reporter=compact`  
Expected: PASS.

- [ ] **Step 5: Minta izin commit**

```bash
git add lib/features/settings/screens/subscription_screen.dart lib/features/settings/widgets/subscription_form_sheet.dart lib/features/settings/widgets/subscription_candidate_sheet.dart test/widgets/subscription_screen_test.dart test/widgets/subscription_form_sheet_test.dart
git commit -m "feat(subscription): tambah UI daftar, form, dan tinjau kandidat"
```

---

### Task 6: Integrasi `AddExpenseScreen` dan Tandai Dibayar

**Files:**
- Modify: `lib/features/transaction/screens/add_expense_screen.dart`
- Modify: `lib/features/settings/screens/subscription_screen.dart`
- Create: `lib/features/settings/widgets/subscription_payment_dialog.dart`
- Test: `test/widgets/transaction_screen_test.dart`
- Test: `test/widgets/subscription_screen_test.dart`

**Interfaces:**
- Consumes: `SubscriptionProvider`, `SubscriptionService.normalizeKey`, `SubscriptionService.addMonth`.
- Produces:
  - `AddExpenseScreen` mengembalikan `true` lewat `Navigator.pop(context, true)` setelah simpan berhasil.
  - `showSubscriptionPaymentDialog(BuildContext) -> Future<bool?>`; `true` = catat pengeluaran, `false` = tidak.
  - `SubscriptionScreen` memakai alur: dialog → `AddExpenseScreen` prefill → `markPaid`.

- [ ] **Step 1: Tulis test integrasi yang gagal**

Di `test/widgets/transaction_screen_test.dart`, tambahkan:

```dart
testWidgets('simpan transaksi mengembalikan true', (tester) async {
  // ... setup provider dan form yang sudah ada ...
  await tester.tap(find.text('Simpan Pengeluaran'));
  await tester.pumpAndSettle();

  expect(navigatorResult, isTrue);
});
```

Di `test/widgets/subscription_screen_test.dart`, tambahkan:

```dart
testWidgets('batal mencatat pengeluaran tidak mengubah tanggal', (tester) async {
  final provider = _fakeProviderWithSubscription();
  await tester.pumpWidget(_buildApp(provider: provider));
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('subscription_mark_paid_netflix')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Batal'));
  await tester.pumpAndSettle();

  expect(provider.subscriptions.single.nextDueDate, DateTime(2026, 12, 10));
});
```

Tambahkan juga test bahwa dialog dengan checkbox dicentang membuka `AddExpenseScreen` dan setelah simpan memanggil `markPaid`.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `flutter test test/widgets/transaction_screen_test.dart test/widgets/subscription_screen_test.dart --reporter=compact`  
Expected: FAIL karena `Navigator.pop` belum mengembalikan `true` dan dialog belum ada.

- [ ] **Step 3: Implementasi integrasi**

`AddExpenseScreen`:

- ganti `expenseProvider.subscriptions` dengan `context.read<SubscriptionProvider>().subscriptions` dan gunakan `SubscriptionService.isKnownSubscription` untuk auto-check toggle;
- setelah `_performSave` sukses, `Navigator.pop(context, true)`;
- saat toggle aktif, bentuk `Subscription` baru:
  - `key = SubscriptionService.normalizeKey(title)`;
  - `frequency = monthly`;
  - `lastPaidAt = _selectedDate`;
  - `nextDueDate = SubscriptionService.addMonth(_selectedDate, anchorDay: _selectedDate.day)`;
  - `anchorDay = _selectedDate.day`, `anchorMonth = _selectedDate.month`;
  - `isConfirmed = true`, `source = manual`, `reminderEnabled = true`;
- kirim `subscriptionData = sub.toMap()` dan `subscriptionKey = sub.key` ke `saveExpensesWithAllocations`;
- setelah simpan, panggil `subscriptionProvider.load()`.

`SubscriptionScreen`:

- tombol **Tandai sudah dibayar** memanggil `showSubscriptionPaymentDialog`;
- jika `true`, buka `AddExpenseScreen` dengan `preFilledNote`, `preFilledAmount`, `preSelectedCategory`, `preFilledDate`;
- jika hasil `AddExpenseScreen == true`, panggil `provider.markPaid(key)`;
- jika `false`, hanya `provider.markPaid(key)`;
- jika dialog dibatalkan, tidak ada perubahan.

- [ ] **Step 4: Jalankan test integrasi**

Run: `flutter test test/widgets/transaction_screen_test.dart test/widgets/subscription_screen_test.dart --reporter=compact`  
Expected: PASS.

- [ ] **Step 5: Minta izin commit**

```bash
git add lib/features/transaction/screens/add_expense_screen.dart lib/features/settings/screens/subscription_screen.dart lib/features/settings/widgets/subscription_payment_dialog.dart test/widgets/transaction_screen_test.dart test/widgets/subscription_screen_test.dart
git commit -m "feat(subscription): integrasikan pencatatan pembayaran dan toggle transaksi"
```

---

### Task 7: Pengaturan, Dokumentasi, dan Verifikasi Akhir

**Files:**
- Modify: `lib/features/settings/screens/settings_screen.dart`
- Modify: `.agents/rules/project-context.md`
- Modify: `progress/progress.md`
- Test: `test/widgets/ai_placement_and_settings_controls_test.dart`
- Test: `test/providers/settings_provider_widget_sync_test.dart`

**Interfaces:**
- Consumes: `SubscriptionProvider.activeSubscriptions`, `SettingsProvider.hasActiveNotification`.
- Produces: tidak ada API baru; hanya wiring dan dokumentasi.

- [ ] **Step 1: Tulis test pengaturan yang gagal**

Tambahkan di test pengaturan:

```dart
testWidgets('jumlah langganan aktif berasal dari SubscriptionProvider', (tester) async {
  await tester.pumpWidget(_buildSettingsApp(activeSubscriptions: 2));
  await tester.pumpAndSettle();

  expect(find.textContaining('2 aktif'), findsOneWidget);
});
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `flutter test test/widgets/ai_placement_and_settings_controls_test.dart test/providers/settings_provider_widget_sync_test.dart --reporter=compact`  
Expected: FAIL karena `SettingsScreen` masih memakai `ExpenseProvider.subscriptions`.

- [ ] **Step 3: Implementasi wiring dan dokumentasi**

- `SettingsScreen`: hitung langganan aktif dari `SubscriptionProvider.activeSubscriptions`.
- `SettingsProvider.hasActiveNotification` sudah mencakup callback langganan dari Task 4; pastikan test lama tetap lulus.
- Perbarui `.agents/rules/project-context.md`:
  - model `subscription.dart`;
  - provider `subscription_provider.dart`;
  - service `subscription_reminder_service.dart`;
  - UI form/candidate/payment;
  - namespace notifikasi `3000..3999`.
- Perbarui `progress/progress.md` dengan ringkasan, hasil test, dan Chaos Note.

- [ ] **Step 4: Jalankan verifikasi penuh**

Run: `dart analyze`  
Expected: 0 error, 0 warning.

Run: `flutter test --reporter=compact`  
Expected: seluruh test lulus.

- [ ] **Step 5: Minta izin commit**

```bash
git add lib/features/settings/screens/settings_screen.dart .agents/rules/project-context.md progress/progress.md test/widgets/ai_placement_and_settings_controls_test.dart test/providers/settings_provider_widget_sync_test.dart
git commit -m "feat(subscription): sambungkan pengaturan dan dokumentasi langganan"
```

---

## Self-Review Checklist

- [ ] Setiap requirement spec punya task: model/tanggal (Task 1), kandidat (Task 2), notifikasi (Task 3), provider (Task 4), UI (Task 5), integrasi transaksi (Task 6), pengaturan/dokumentasi (Task 7).
- [ ] Nama API konsisten: `detectCandidates`, `refreshCandidates`, `markPaid`, `hasActiveReminders`, `scheduleOneShot`, `cancelScheduledNotification`.
- [ ] Test Review Focus ada di task yang memiliki kode: akhir bulan (Task 1), rollback (Task 4), izin notifikasi (Task 3), batal bayar (Task 6), kandidat palsu (Task 2).
- [ ] Tidak ada langkah “handle edge cases” tanpa nama test/nilai konkret.
