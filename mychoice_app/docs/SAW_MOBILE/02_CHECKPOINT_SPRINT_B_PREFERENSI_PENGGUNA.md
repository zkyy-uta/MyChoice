# Checkpoint 2 - Sprint B: Preferensi Pengguna di Layar Keputusan

Status: selesai. Test widget baru lulus; test layar lama yang memakai
Create Decision tetap lulus.

---

## 1. Yang dikerjakan

Semua perubahan ada di `lib/screens/user/decision/create_decision_screen.dart`,
kecuali disebut lain.

1. **Kriteria Metode Pembelajaran untuk Education.**
   Subkategori `Course`, `Bootcamp`, dan `Training Program` mendapat pilihan
   tambahan `Learning Method`. Pilihan ini **tidak dicentang otomatis**, jadi
   prioritas default dan signature template tidak berubah.
   Nilainya diambil dari katalog:
   - baris `catalog_options`: lewat `CatalogPresentation.learningMethod` (dari
     `format`, `location`, dan `spesifikasi`).
   - opsi bawaan `alternatives_catalog.json`: lewat
     `CatalogPresentation.learningMethodFromText` (dari `Format`/`Location`).

2. **Kriteria categorical tetap tampil di daftar kriteria.**
   Dulu Material, Style, dan kriteria teks lain dibuang dari daftar karena
   tidak punya angka. Sekarang kriteria categorical yang punya teks pada opsi
   tetap ditampilkan. Contoh: Dress menampilkan Style dan Material, Shoes
   menampilkan Material.

3. **Kartu preferensi di bawah daftar kriteria.**
   Saat kriteria categorical dicentang, muncul kartu:
   - Pertanyaan: "Which learning method do you prioritize?" atau
     "Which <kriteria> do you prioritize?".
   - Pilihan radio: Online / Offline / Hybrid (dengan deskripsi singkat) atau
     nilai teks yang ada di katalog (mis. Genuine Leather, Canvas).
   - Teks aturan: "Matching choice scores 5, other choices score 1
     (higher is better)."
   - Pratinjau value mapping untuk opsi yang dipilih: opsi, nilai mentah, skor
     (5 atau 1). Ini sesuai gambar simulasi hasil value mapping di dokumen.

4. **Validasi sebelum hitung.**
   Tombol "Make a Decision" menampilkan pesan
   `Choose your preference for <kriteria> before calculating.` bila ada
   kriteria categorical tercentang yang belum punya preferensi. Tidak ada
   kriteria yang dihitung dengan skor 0.

5. **Preferensi masuk ke SAW.**
   `_buildSawInput` mengirim `preferences` dan `attributeKeys` ke
   `SawInputBuilder`. Perubahan preferensi langsung dipakai saat hitung ulang.

6. **Ringkasan review.**
   Dialog "Almost done!" menampilkan baris preferensi di bawah nama kriteria,
   mis. `Preference: Online`.

## 2. Alur pengguna

```
Pilih kategori -> subkategori -> opsi
  -> centang kriteria (mis. Price + Learning Method)
  -> pilih preferensi (Online / Offline / Hybrid)
  -> pratinjau skor mapping melihat nilai 5 dan 1
  -> atur bobot (total 100%)
  -> Make a Decision
  -> review menampilkan bobot + preferensi
  -> SAW memakai nilai hasil mapping
```

## 3. File yang diubah

| File | Perubahan |
|---|---|
| `lib/screens/user/decision/create_decision_screen.dart` | Preferensi, kartu preferensi + pratinjau, validasi, kirim ke SAW, ringkasan review |
| `test/preference_selection_ui_test.dart` | Baru. Test widget: pilih Learning Method -> kartu preferensi muncul -> pilih Online -> bobot pratinjau muncul |

## 4. Cara cek

```bash
cd mychoice_app
flutter test test/preference_selection_ui_test.dart
flutter test test/widget_test.dart test/catalog_presentation_test.dart \
  test/catalog_option_visibility_test.dart test/improvements_verification_test.dart \
  test/basic_daily_decision_limit_test.dart test/personal_alternative_test.dart \
  test/official_price_panel_test.dart test/result_back_autosave_test.dart \
  test/what_if_result_flow_test.dart test/comparison_screen_test.dart
```

Hasil: semua lulus (1 test baru + 45 test layar lama).

## 5. Catatan dan batasan

- Preferensi disimpan di state layar selama satu alur keputusan. Belum
  disimpan ke draft atau riwayat, karena `decision_drafts` dan
  `decision_histories` belum punya kolom preferensi. Migration draft
  `20261230000000_criteria_data_type_and_value_mappings.sql` menyiapkan kolom
  `preference_value` untuk tahap berikutnya.
- Tampilan kartu preferensi belum dilihat di perangkat/emulator. Yang sudah
  dicek baru alur widget test dan analyzer.
- Material/Style di Fashion yang tercentang default sekarang meminta preferensi
  sebelum hitung. Pengguna bisa memilih preferensi atau menghapus centang.

## 6. Hasil cek visual (30 Des 2026)

Dicek pada aplikasi web preview (`lib/dev_preview_create_decision.dart`, data
Supabase asli) lewat Chrome headless, viewport 430 x 2160. Screenshot ada di
`docs/SAW_MOBILE/screenshots/`.

### Education - Training Program

Opsi: DATA VISUALIZATION WITH LOOKER DATA STUDIO dan AI Systems Reliability &
Security (keduanya Coursera, Online).

- Centang `Learning Method` -> kartu "Learning Method" muncul dengan pilihan
  Online, Offline, Hybrid beserta deskripsi masing-masing.
- Pilih `Offline`: label berubah "Your preference: Offline"; pratinjau mapping
  menunjukkan kedua opsi Online bernilai 1.
- Pilih `Online`: pratinjau mapping menunjukkan kedua opsi bernilai 5. Bobot
  Duration 50 / Learning Method 50, total 100%.
- `Make a Decision` -> dialog "Almost done!" menampilkan `Learning Method 50%`,
  baris `Preference: Online`, dan `Total: 100%`.
- Screenshot: `edu-1-preference-card.png`,
  `edu-2-mapping-preview-offline.png`, `edu-3-mapping-preview-online.png`,
  `edu-4-review-summary.png`.

### Fashion - Shoes

Opsi: ELVIS Shoes - Flat Heels - Black dan 3Second Men's Slip On Sandals
California HP-040224.

- Kriteria yang tampil: Price dan Material (Material tercentang default).
- Kartu Material menampilkan 4 pilihan material dari opsi terpilih dan teks
  aturan 5/1.
- Pilih `100% Cow Grain Leather; 100% Calf Grain Leather; Rubber`: subtitle
  berubah "Your preference: ..."; pratinjau menunjukkan ELVIS = 5 dan 3Second
  = 1. `Split evenly` -> Price 50 / Material 50, total 100%.
- `Make a Decision` -> dialog review menampilkan `Material 50%`, baris
  `Preference: 100% Cow Grain Leather; 100% Calf Grain Leather; Rubber`, dan
  `Total: 100%`.
- Validasi juga terlihat: tanpa preferensi, tombol `Make a Decision` memunculkan
  pesan "Choose your preference for Material before calculating."
- Screenshot: `fashion-1-page-loaded.png`,
  `fashion-2-material-preview.png`, `fashion-3-review-summary.png`.

### Bug yang ditemukan dan diperbaiki saat cek visual

1. Pilihan preferensi Learning Method sebelumnya hanya `Online` karena semua
   data katalog Online. `_preferenceValuesFor` sekarang selalu menawarkan
   Online, Offline, Hybrid.
2. Material (Fashion) tidak muncul sebagai kriteria karena disaring aturan
   deskriptif di `_baseCriteriaLabelsFor`. Ditambahkan
   `CriterionDataTypeClassifier.supportsPreference` (material, style/design,
   care instructions, learning method) dan dipakai di `_baseCriteriaLabelsFor`
   serta `_hasCategoricalText`. Ukuran, warna, gender, jenis tetap filter.
3. Baris pratinjau value mapping rusak (nama opsi terjepit vertikal dan
   overflow) saat nilai material panjang. Baris kini: nama opsi + skor di atas,
   nilai mentah material di baris bawah (wrap).

### Catatan temuan (belum diubah)

- Harga `Rp 0` (program gratis) dianggap tidak ada oleh parser harga, sehingga
  kriteria Price tidak muncul untuk DATA VISUALIZATION WITH LOOKER DATA STUDIO.
- Bobot default dari kriteria katalog yang namanya tidak ada di preset (mis.
  Material) membuat total awal 80%; pengguna perlu `Split evenly` atau ubah
  manual. Perilaku ini sudah ada sebelumnya.
