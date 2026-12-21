# KebiasaanKu (Habit Tracker) Pelacak Rutinitas Harian — Soal F

Aplikasi mobile Flutter untuk membantu mahasiswa membangun kebiasaan belajar, olahraga, dan tidur teratur dengan pelacakan harian, perhitungan beruntun (*streak*), statistik mingguan, penyimpanan lokal *offline-first* (SQLite & `shared_preferences`), konsumsi REST API kutipan motivasi, serta integrasi Firebase (Authentication, Cloud Firestore, Security Rules, dan FCM).

---

## Anggota Kelompok & Pembagian Tugas

| No | Nama Lengkap | NIM | Pembagian Tugas |
|----|--------------|-----|-----------------|
| 1 | Muhammad Aqsha Ridwan | 241011089 | UI/Navigasi, State Management Provider, & Dokumentasi |
| 2 | Rhere Frendra Saputra | 241011072 | REST API, Penyimpanan Lokal SQLite & `shared_preferences`, Sync |
| 3 | Muhammad Fiqri Sinrang| 241011119 | Integrasi Firebase (Auth, Firestore, Rules, FCM), Testing & Build |

---

## Daftar Fitur Utama

1. **Autentikasi & Sesi Tetap Aktif (`AuthGate`)**
   - Masuk, daftar akun baru, reset kata sandi, dan keluar dengan Firebase Authentication (email & kata sandi) serta dukungan mode lokal saat offline.
2. **Manajemen Kebiasaan & Check-in Harian**
   - Tambah, edit, dan hapus kebiasaan (`nama`, `kategori`, `target per minggu`, `durasi`, dan `jam pengingat`).
   - Centang (*check-in*) harian dengan catatan singkat sesi dan pembatalan check-in.
   - Halaman detail kebiasaan (`HabitDetailPage`) dengan passing data object `HabitModel` antar halaman.
3. **Perhitungan Streak & Statistik Mingguan**
   - Menghitung *streak* beruntun nyata per kebiasaan dan keseluruhan dari riwayat log harian.
   - Grafik garis progres 7 hari terakhir (`DailyLineProgressChart`) dan persentase ketercapaian target mingguan.
4. **Kutipan Motivasi REST API (`FutureBuilder`)**
   - Mengambil kutipan acak (`GET`) dari DummyJSON dengan penanganan *loading*, *error*, *kosong*, dan *timeout*.
   - Mengirim kutipan favorit (`POST`) ke JSONPlaceholder.
   - Menyimpan kutipan terakhir pada `shared_preferences` untuk fallback saat offline.
5. **Penyimpanan Lokal Offline-First & Sinkronisasi**
   - Preferensi tema (mode gelap), pengingat harian, jam pengingat default, dan kutipan terakhir pada `shared_preferences`.
   - Data kebiasaan & riwayat centang pada SQLite (2 tabel dengan *parameterized query*) agar tetap tampil dan dapat diedit saat offline.
   - Mekanisme sinkronisasi otomatis & manual (`SyncService`) ke Cloud Firestore.
6. **Integrasi Firebase & FCM**
   - Firestore CRUD per pengguna (`users/{uid}/habits` dan `users/{uid}/habit_logs`) dengan pembacaan realtime (`StreamBuilder`).
   - `firestore.rules` untuk membatasi akses berdasarkan `request.auth.uid`.
   - Firebase Cloud Messaging (izin notifikasi, penyimpanan token FCM, dan penanganan notifikasi *foreground*, *background*, serta *terminated*).

---

## Struktur Folder Proyek

```text
lib/
  main.dart
  auth_gate.dart
  firebase_options.dart
  models/
    habit_model.dart
    habit_log_model.dart
    quote_model.dart
  state/
    app_settings_provider.dart
    auth_provider.dart
    habit_provider.dart
  services/
    api_service.dart
    auth_service.dart
    firebase_service.dart
    habit_service.dart
    quote_service.dart
    sync_service.dart
  storage/
    prefs_helper.dart
    sqlite_helper.dart
  pages/
    login_page.dart
    register_page.dart
    home_habit_page.dart
    habit_form_page.dart
    habit_detail_page.dart
    stats_streak_page.dart
    settings_page.dart
  widget/
    daily_line_progress_chart.dart
    strava_habit_card.dart
test/
  helpers/fake_services.dart
  unit/
  widget/
  widget_test.dart
integration_test/
  app_test.dart
tool/
  build_release.ps1
firestore.rules
```

---

## Endpoint REST API

| Operasi | Endpoint | Kegunaan |
|---------|----------|----------|
| `GET` | `https://dummyjson.com/quotes/random` | Mengambil kutipan motivasi acak di halaman utama |
| `POST` | `https://jsonplaceholder.typicode.com/posts` | Mengirim kutipan favorit pengguna |

---

## Struktur Data SQLite & Cloud Firestore

### 1. SQLite (`kebiasaanku.db`)
- **Tabel `habits`**: `id` (PK), `user_id`, `title`, `category`, `target_per_week`, `duration_minutes`, `reminder_time`, `is_synced`, `updated_at`, `is_deleted`.
- **Tabel `habit_logs`**: `id` (PK), `habit_id` (FK -> `habits.id`), `user_id`, `log_date` (`YYYY-MM-DD`), `is_completed`, `quick_note`, `is_synced`, `updated_at`.

### 2. Cloud Firestore
- `users/{uid}`: `{ displayName, email, reminderEnabled, defaultReminderTime, fcmToken, updatedAt }`
- `users/{uid}/habits/{habitId}`: `{ id, userId, title, category, targetPerWeek, durationMinutes, reminderTime, isSynced, updatedAt, isDeleted }`
- `users/{uid}/habit_logs/{logId}`: `{ id, habitId, userId, logDate, isCompleted, quickNote, isSynced, updatedAt }`

---

## Cara Menjalankan Aplikasi

1. Pasang dependensi:
   ```bash
   flutter pub get
   ```
2. *(Opsional untuk mengaktifkan Firebase Cloud)* Hubungkan proyek Firebase Anda:
   ```bash
   flutterfire configure
   ```
   Pastikan berkas `android/app/google-services.json` dan `lib/firebase_options.dart` telah terisi dari proyek Firebase Anda, lalu publikasikan `firestore.rules` ke Firebase Console.
3. Jalankan aplikasi di emulator/perangkat Android:
   ```bash
   flutter run
   ```
   > Catatan mode lokal: Jika Firebase belum dikonfigurasi, tersedia akun uji lokal `mahasiswa@kebiasaanku.id` / `123456` atau Anda dapat mendaftar akun baru langsung di halaman Daftar.

---

## Cara Menjalankan Pengujian & Build Release

- **Analisis statis:**
  ```bash
  flutter analyze
  ```
- **Unit test & Widget test:**
  ```bash
  flutter test
  ```
- **Integration test:**
  ```bash
  flutter test integration_test/app_test.dart
  ```
- **Build Release APK & AAB (setelah menyiapkan `android/key.properties` dan keystore di luar repository):**
  ```bash
  flutter build apk --release
  flutter build appbundle --release
  ```
## Kredit & Alat Bantu
- Pengembangan, *refaktor*, dan penyusunan draf dokumentasi dibantu menggunakan **Gemini** dan **Claude**.
- Seluruh kode, konfigurasi, pengujian (`flutter analyze`, `flutter test`), dan bukti *release* tetap diperiksa serta divalidasi oleh anggota tim.

## Catatan Rilis (`v1.0.0`)
- **Build & UI:** *release* APK/AAB siap diuji dengan isolasi *styling* kartu sapaan `HomeHabitPage` (border `#FF5500`) dan aset notifikasi siluet `ic_stat_kebiasaanku`.
- **Offline-First & Firebase:** penyimpanan lokal SQLite/`shared_preferences`, sinkronisasi ke Cloud Firestore, `firestore.rules`, serta FCM (*foreground*, *background*, *terminated*).
- **Lampiran:** tautan video demo (3–5 menit, *release build*) dan *screenshot* bukti uji dilampirkan pada laporan PDF.
