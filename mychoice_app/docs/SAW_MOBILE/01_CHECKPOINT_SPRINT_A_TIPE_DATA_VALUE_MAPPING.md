# Checkpoint 1 - Sprint A: Tipe Data Kriteria dan Value Mapping

Status: selesai. Test baru lulus (11 test).

---

## 1. Yang dikerjakan

1. Menambah 4 tipe data kriteria di entity `Criterion`:
   `numeric`, `categorical`, `rating`, `boolean`.
2. Menambah classifier tipe data dari nama dan `atribut_key` kriteria.
3. Menambah mesin value mapping yang mengubah nilai teks/boolean/rating menjadi
   angka.
4. Menyambungkan mesin value mapping ke `SawInputBuilder`, jadi hasil mapping
   langsung dipakai perhitungan SAW yang sudah ada.

## 2. Aturan tipe data

| Tipe | Contoh kriteria | Cara olah | Arah SAW |
|---|---|---|---|
| `numeric` | Price, RAM, Duration, Weight | Parser angka yang sudah ada | Cost/Benefit dari nama |
| `rating` | Comfort, Durability, Quality, Rating | Ambil angka 1-5 | Cost/Benefit dari nama |
| `boolean` | Certificate, ISA, Scholarship | Ya/True/Included/Available -> 1, Tidak/Not available -> 0 | Selalu Benefit |
| `categorical` | Learning Method, Material, Style, Format | Cocok dengan preferensi pengguna -> 5, lainnya -> 1 | Selalu Benefit |

Aturan penting:

- Skor hasil mapping adalah skor kecocokan. Karena skor lebih tinggi lebih
  baik, kriteria categorical dan boolean selalu dihitung sebagai **Benefit**.
  Online tidak otomatis Benefit dan Offline tidak otomatis Cost.
- Kriteria categorical **tanpa preferensi** tidak dipetakan. Kriteria itu
  dikeluarkan dari hitungan dan bobotnya dibagi ulang, bukan diberi nilai 0.
- Metode pembelajaran dinormalisasi dari teks katalog. Contoh:
  `Online live / online class` -> `Online`, `Jakarta, Offline classroom` ->
  `Offline`, `Online + On-campus` -> `Hybrid`.
- Material/Gaya dicocokkan sebagai teks (huruf kecil, tanpa tanda baca).
  Contoh: preferensi `Genuine Leather` membuat `Genuine Leather` = 5 dan
  `Canvas` = 1.

## 3. File yang ditambah atau diubah

| File | Perubahan |
|---|---|
| `lib/features/criteria_selection/domain/entities/criterion.dart` | Enum `CriterionDataType`, field `dataType` di `Criterion` (default `numeric`) |
| `lib/features/criteria_selection/domain/services/criterion_data_type_classifier.dart` | Baru. Menentukan tipe data dari nama dan `atribut_key` |
| `lib/features/decision_engine/domain/services/value_mapping_engine.dart` | Baru. Mapping rating, boolean, categorical, dan normalisasi metode pembelajaran |
| `lib/features/decision_engine/domain/services/saw_input_builder.dart` | Menerima `preferences`, `attributeKeys`, `criterionDataTypes`; memakai value mapping untuk categorical/boolean; memaksa Benefit untuk hasil mapping |
| `lib/features/katalog/presentation/catalog_presentation.dart` | Menambah `learningMethodFromText` (publik) untuk teks format/lokasi |
| `test/value_mapping_saw_test.dart` | Baru. 11 test untuk classifier, mapping, dan SAW |

## 4. Cara cek

```bash
cd mychoice_app
flutter test test/value_mapping_saw_test.dart
```

Hasil: `All tests passed!` (11 test).

Test mencakup:

- Klasifikasi 4 tipe data, termasuk nama Indonesia (`Sertifikat`).
- `Online` = 5, `Offline` = 1, `Hybrid` = 1 untuk preferensi Online.
- Normalisasi teks format katalog menjadi Online/Offline/Hybrid.
- Categorical tanpa preferensi tidak dipetakan.
- Material cocok/tepat dengan preferensi.
- Boolean `Yes`/`Included` = 1, `Not available` = 0.
- Rating `4.5` = 4.5, teks tanpa angka = null.
- Skenario dokumen (Harga 60%, Metode 40%, preferensi Online):
  Program A = 100.00, Program C = 57.98, Program B = 48.02.
- Ganti preferensi ke Offline: urutan berubah menjadi B, A, C.
- Categorical tanpa preferensi dikeluarkan, bobot Price menjadi 100.
- Boolean menjadi 1/0 dan ikut SAW.

## 5. Yang belum dikerjakan di checkpoint ini

- Input preferensi di layar (checkpoint 2).
- Penjelasan AI/prepared yang menyebut preferensi (checkpoint 3).
- Migration database (file SQL disiapkan terpisah, belum dijalankan).
