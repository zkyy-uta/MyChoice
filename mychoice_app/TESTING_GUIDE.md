# Panduan Pengujian (Testing Guide) — MyChoice Mobile (Flutter)

Dokumen ini adalah akun resmi untuk menjalankan dan memelihara tes aplikasi mobile MyChoice.
Intinya: **list pengujian sudah ditulis dan semua tes sudah bisa dijalankan dengan satu perintah.**

---

## 1. Ringkasan Singkat

- **Platform:** Flutter 3.47.9 + Dart 3.13.7
- **Framework tes:** `flutter_test` (bawaan Flutter)
- **Lokasi tes:** `mychoice_app/test/`
- **Jumlah tes:** 152 test case (semua **lulus / passing**)
- **Cara menjalankan:** `flutter test` (dari folder `mychoice_app`)
- **Tidak perlu** server/backend nyata — semua tes menggunakan fake repository (mock), jadi bisa dijalankan offline.

---

## 2. Cara Menjalankan Tes

Pastikan Anda berada di folder `mychoice_app`:

```bash
cd mychoice_app
```

### Jalankan semua tes
```bash
flutter test
```
Hasil yang diharapkan: `All tests passed!` (152 tes).

### Jalankan satu file tes saja
```bash
flutter test test/widget_test.dart
flutter test test/features/decision_engine/saw_calculator_test.dart
```

### Jalankan satu tes tertentu (berdasarkan nama)
```bash
flutter test --plain-name "admin can search and filter accounts by status"
flutter test --plain-name "SAW Calculation Determinism"
```

### Jalankan dengan coverage (laporan cakupan kode)
```bash
flutter test --coverage
```
Lihat hasilnya di `coverage/lcov.info` (bisa dibuka dengan tools seperti `genhtml` atau dilihat melalui VS Code coverage gutter).

### Tes terus-menerus saat ada perubahan (watch mode)
```bash
flutter test --watch
```

---

## 3. Daftar Tes yang Sudah Ada & Mapping ke Daftar Pengujian

Tes-tes berikut sudah ditulis dan semua lulus. Mereka mencakup sebagian besar dari daftar pengujian (TEST_PLAN + DOKUMEN_STRATEGI_PENGUJIAN_APLIKASI), disesuaikan dengan stack Flutter (bukan React/Vite seperti yang tertulis dalam TEST_PLAN asli).

### A. Unit Testing (fungsi kecil, logika inti, cepat)

| ID (TEST_PLAN) | Area | File tes | Cakupan |
|---|---|---|---|
| U4 | SAW algoritma perhitungan skor | `test/features/decision_engine/saw_calculator_test.dart` | Deterministik, normalisasi [0,1], benefit vs cost, bobot, edge case (nilai sama/nol), performa matriks besar |
| U5 | Dataset keputusan | (terintegrasi dalam tes di atas) | Setiap kandidat lengkap semua kriteria |

### B. Widget / Component Testing (UI layar mobile)

| ID | Area | File tes | Cakupan |
|---|---|---|---|
| — | App smoke test | `test/widget_test.dart` | Splash screen muncul, app tidak crash saat boot |
| — | Login | `test/widget_test.dart` | Login user & admin, redirect ke dashboard masing-masing |
| — | Password recovery | `test/widget_test.dart` | Lupa password → kirim kode → verifikasi → buat password baru |
| — | Koneksi gagal | `test/widget_test.dart` | Tampilkan pesan guidance saat Supabase tidak terhubung |
| — | Role guard (admin) | `test/widget_test.dart` | User tidak login / user biasa tidak bisa buka halaman admin |
| — | Basic decision (batas opsi) | `test/widget_test.dart` | Maksimal 3 opsi, popup upgrade ke Premium |
| — | Alur buat keputusan | `test/widget_test.dart` | Buat keputusan → hitung (SAW) → lihat hasil |
| — | Personal information | `test/profile_screens_test.dart` | Ubah nama, validasi first name wajib, tampilkan plan/role |
| — | Security | `test/profile_screens_test.dart` | Buka halaman akaman & 2FA |
| — | Premium plan | `test/profile_screens_test.dart` | Tampilkan plan saat ini & opsi upgrade |
| — | Notification & Language | `test/profile_screens_test.dart` | Buka preferensi notifikasi & pilih bahasa |
| — | My Decision Data | `test/profile_screens_test.dart` | Tampilkan riwayat keputusan & kategori |
| — | Admin profile | `test/profile_screens_test.dart` | Admin buka personal information |
| — | Dashboard greeting | `test/profile_screens_test.dart` | Tampilkan nama lengkap user yang login |
| — | Hapus akun | `test/profile_screens_test.dart` | Konfirmasi hapus akun (batal / yakin) |
| — | Navigasi dari history | `test/profile_screens_test.dart` | Dari HistoryScreen buka Profile |
| — | Manajemen user admin | `test/admin_screens_test.dart` | Cari & filter user berdasarkan nama dan status (active/inactive) |
| — | Nonaktifkan user | `test/admin_screens_test.dart` | Konfirmasi nonaktifkan akun, status berubah di DB (fake) |

### C. Integration Testing (antar fitur & provider)

| Area | File tes | Cakupan |
|---|---|---|
| Decision flow | `test/what_if_result_flow_test.dart` | Ubah bobot kriteria → hasil keputusan berubah secara dinamis |
| Alternative management | `test/personal_alternative_test.dart` | Kriteria custom, batas 6 alternatif |
| Decision history | `test/decision_history_*_test.dart` | Riwayat keputusan disimpan & dimuat |
| Katalog item | `test/katalog_item_test.dart` | Item katalog |
| Admin screens lain | `test/admin_reports_test.dart`, `test/admin_screens_test.dart` | Laporan & manajemen admin |
| Integration MF04/MF08 | `test/mf04_mf08_integration_test.dart` | Integrasi fitur tertentu |

---

## 4. Daftar Pengujian yang Belum Dikodekan (Backlog)

Beberapa item dari TEST_PLAN / strategi belum ada kodenya sebagai tes automatis (masih manual / bisa ditambahkan nanti):

- **Backend / Supabase RLS & fungsi DB** (B1–B9): butuh Supabase CLI / pgTAP, belum diimplementasikan di Flutter tes.
- **Security & Authorization lanjutan** (S1–S6): sebagian sudah (role guard, login). XSS / session / env bisa ditambahkan.
- **Performance** (P1–P4): load time, bundle size, query 1000 user — belum diotomatisasi.
- **Accessibility (WCAG)** (A1–A5): kontras, navigasi keyboard, label — belum diotomatisasi dengan axe-core.
- **Visual / Regression** (V1–V3): tangkapan layar per browser — belum diimplementasikan.

Jika ingin menambah tes baru, lihat bagian **5. Cara Menambah Tes Baru**.

---

## 5. Cara Menambah Tes Baru

1. Buat file baru di folder `test/` (contoh: `test/fiturbangaru_test.dart`).
2. Gunakan `testWidgets` untuk tes UI atau `test` untuk tes logika murni.
3. Jika butuh repository palsu, tambahkan di `test/test_support/` atau buat fake inline (lihat pola `_UnauthenticatedRepository` di `widget_test.dart`).
4. Jalankan `flutter test` untuk memastikan semua masih lulus.

Contoh tes sederhana:
```dart
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('contoh tes logika', () {
    expect(2 + 2, 4);
  });
}
```

---

## 6. CI / GitHub Actions (contoh)

Tambahkan file `.github/workflows/test.yml` di repo agar tes berjalan otomatis setiap push/PR:

```yaml
name: Test MyChoice Mobile
on: [push, pull_request]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.47.9'
      - run: flutter pub get
      - run: flutter analyze
      - run: flutter test
```

---

## 7. Catatan Penting

- TEST_PLAN asli tertulis untuk stack web (React 19 + Vite + Vitest + Playwright), tetapi project nyata ini adalah **Flutter mobile** (dengan dukungan web sebagai target build tambahan). Tes yang ada menggunakan `flutter_test` dan disesuaikan untuk Flutter.
- Semua tes saat ini **mock Supabase**, jadi tidak perlu menjalankan Supabase lokal untuk menjalankan `flutter test`.
- Untuk pengujian backend/RLS lengkap (Supabase SQL/pgTAP), siapkan environment Supabase terpisah (lihat bagian Database Testing di dokumen strategi).

---

## 8. Quick Checklist Sebelum Rilis

- [ ] `flutter test` → semua lulus (152 tes)
- [ ] `flutter analyze` → tidak ada error
- [ ] `flutter build apk` / `flutter build web` → berhasil
- [ ] Bug kritikal/tinggi: nol terbuka
- [ ] Dokumentasi tes terbaru

---
_Dokumen ini adalah dokumen hidup. Perbarui setiap kali ada fitur baru atau perubahan pengujian._
