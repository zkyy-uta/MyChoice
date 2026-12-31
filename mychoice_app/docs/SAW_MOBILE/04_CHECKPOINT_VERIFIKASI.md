# Checkpoint 4 - Verifikasi dan Ringkasan

Tanggal: 30 Desember 2026.

---

## 1. Yang dijalankan

### Analyzer

```bash
cd mychoice_app
flutter analyze lib test
```

Hasil: 5 warning, semuanya sudah ada sebelum perubahan ini dan bukan dari file
yang diubah:

- `premiumRoute` tidak dipakai (`lib/core/routes/app_routes.dart`).
- 4 warning `unawaited_return_in_try_block` di
  `lib/features/user_profile/data/repositories/supabase_user_profile_repository.dart`.

Tidak ada error dan tidak ada warning baru.

### Test fokus

```bash
flutter test test/value_mapping_saw_test.dart \
  test/decision_explanation_service_test.dart \
  test/template_signature_test.dart \
  test/preference_selection_ui_test.dart \
  test/saw_input_builder_test.dart \
  test/criterion_classifier_test.dart
```

Hasil: 38 test lulus.

```bash
flutter test test/widget_test.dart test/catalog_presentation_test.dart \
  test/catalog_option_visibility_test.dart test/improvements_verification_test.dart \
  test/basic_daily_decision_limit_test.dart test/personal_alternative_test.dart \
  test/official_price_panel_test.dart test/result_back_autosave_test.dart \
  test/what_if_result_flow_test.dart test/comparison_screen_test.dart
```

Hasil: 45 test lulus.

### Catatan baseline

Sebelum perubahan, seluruh `flutter test` dijalankan sekali: 202 lulus,
2 di-skip, 1 gagal di `test/mf04_mf08_integration_test.dart`
("onboarding opens the guest home screen"). Kegagalan itu sudah ada dan tidak
terkait SAW. Setelah perubahan, semua test yang menyentuh Create Decision, SAW,
penjelasan, dan hasil sudah dijalankan ulang dan lulus.

## 2. Kriteria keberhasilan dari dokumen requirement

| Pengujian | Hasil | Bukti |
|---|---|---|
| Memilih kriteria numerik | Tetap berjalan | `saw_input_builder_test`, `criterion_classifier_test` lulus |
| Memilih kriteria categorical | Muncul input preferensi | `preference_selection_ui_test` lulus |
| Mengubah preferensi | Nilai mapping diperbarui | `value_mapping_saw_test`: preferensi Online menghasilkan A, C, B; preferensi Offline menghasilkan B, A, C |
| Mengubah bobot | Total tetap 100% | Validasi lama tidak diubah; test lama lulus |
| Menghitung SAW | Memakai nilai numerik hasil mapping | `value_mapping_saw_test` (skor 100.00 / 57.98 / 48.02) |
| Data kosong | Tidak jadi 0 | Categorical tanpa preferensi dikeluarkan, bobot dibagi ulang |
| Penjelasan | Sesuai data dan hasil SAW + preferensi | `decision_explanation_service_test` lulus |
| Riwayat | Preferensi belum tersimpan | Belum dikerjakan, lihat bagian 4 |

## 3. Yang belum diverifikasi

- Tampilan di perangkat Android/iOS belum dicek; yang sudah dicek adalah web
  preview (Chrome headless, 430 x 2160) dengan data Supabase asli. Hasil dan
  screenshot ada di `02_CHECKPOINT_SPRINT_B_PREFERENSI_PENGGUNA.md` bagian 6.
- Layar hasil setelah `Start Calculation` belum dijalankan dari preview.
- Panggilan AI nyata ke provider belum dijalankan.
- Migration SQL belum dijalankan ke Supabase remote.
- Aplikasi belum di-build ulang (`flutter build`) di checkpoint ini.

## 4. Langkah berikutnya

1. Cek tampilan di perangkat Android/iOS dengan skenario yang sama seperti cek
   web (Education - Learning Method, Fashion - Material).
2. Jalankan migration draft
   `supabase/migrations/20261230000000_criteria_data_type_and_value_mappings.sql`
   setelah disetujui, lalu sambungkan `criteria.data_type` ke aplikasi.
3. Simpan preferensi ke draft dan riwayat (perlu kolom baru dan update
   repository draft/history).
4. Tambahkan pengaturan bobot mapping di luar 5/1 bila diperlukan.
5. Tambahkan dukungan perubahan preferensi di What-If.

## 5. Daftar dokumen checkpoint

- `00_ANALISIS_REQUIREMENT_SAW_MOBILE.md`
- `01_CHECKPOINT_SPRINT_A_TIPE_DATA_VALUE_MAPPING.md`
- `02_CHECKPOINT_SPRINT_B_PREFERENSI_PENGGUNA.md`
- `03_CHECKPOINT_SPRINT_C_INTEGRASI_SAW_AI.md`
- `04_CHECKPOINT_VERIFIKASI.md`
