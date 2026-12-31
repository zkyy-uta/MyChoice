# Checkpoint 05 - Data Opsi Edukasi Real Time dan Selaras Database

Tanggal: 30 Desember 2026

## Tujuan

1. Jumlah di kartu subkategori Education harus sama dengan opsi yang benar-benar tampil dari database.
2. Daftar opsi Education hanya berasal dari `catalog_options` (real time), tanpa daftar bawaan lama.
3. Data opsi dan kriteria Education memakai field yang benar-benar ada di database.

## Perubahan Aplikasi

- `CreateDecisionScreen`
  - Kartu subkategori mengambil nama subkategori dari `getOverview()` (database), dengan daftar bawaan hanya sebagai cadangan saat database gagal dimuat.
  - Untuk Education, `_availableOptions` hanya memakai baris `catalog_options`. Daftar kurasi dan `alternatives_catalog.json` tidak dipakai lagi, termasuk saat database kosong.
  - Setelah opsi dimuat, `_subcategoryCounts[subkategori]` diisi dari jumlah opsi yang tampil. Label "N program" selalu sama dengan daftar dari database.
  - Kriteria boolean (mis. Certificate) ikut tampil bila nilainya bisa dipetakan. Nilai katalog `VerifiedCert` dan `VerifiedCert, Specialization` dihitung benar (1).
  - Nama kriteria Education dipetakan ke kunci atribut katalog yang benar:
    - `Exam fee` -> `exam_fee`, lalu `price`
    - `Tuition fee` -> `tuition`, lalu `price`
    - `Study duration` -> `duration`
    - `Certificate availability` -> `certificate`
    - `Study program` -> `study_program`
  - Ringkasan kartu opsi Education menampilkan field database yang relevan: durasi, level/tipe, study program, field/cluster, lokasi, kurikulum/materials, format.
- `CatalogPresentation.educationDetailFields`
  - Course: Provider, Price, Duration, Level, Certificate, Learning method, Learning materials, Workload, Features.
  - Certification: Issuing organization, Type, Examination or program fee, Study duration, Examination method, Validity period, Description, Requirements.
  - Bootcamp: Provider, Price, Duration, Format, Curriculum, Projects, Learning method, Batch schedule.
  - University: Institution, Study program / major, Education level, Field, Cluster, Accreditation, Location, Tuition fees, Duration, Description.
  - Training Program: Organizer, Price, Duration, Type, Learning materials, Learning method, Certificate.
  - Subkategori Education baru dari database menampilkan semua atribut yang tersimpan.
- `ValueMappingEngine`
  - Nilai boolean sertifikat `VerifiedCert`, `Verified Cert`, dan `MicroMasters Credential` diakui sebagai tersedia (1).
- `ManageSubcategoryScreen` (admin)
  - Daftar opsi langsung menampilkan semua baris database (`_showAllOptions = true`), jadi chip "All · N" sama dengan jumlah opsi yang tampil.

## Data Database (sudah diterapkan 31 Desember 2026)

File: `supabase/migrations/20261231000000_align_education_criteria_with_data.sql`

Diterapkan ke proyek `mwthzxveegbjpiujolzb` lewat Supabase CLI (`db query --remote`). Kriteria `Price` memakai kunci `price`, sesuai kunci data katalog.

- Menghapus kriteria Education yang tidak punya data: `Language` (Course, Training Program), `Validity period`/`Level` (Certification), `Instruction set`/`Learning track` (Bootcamp), `Featured program`/`Institution type`/`Ranking` (University), `Certificate` (Training Program).
- Menyesuaikan kriteria yang tersisa ke atribut katalog.
- Menambah kriteria yang cocok dengan data: `Format` (Course, Certification), `Type` (Certification, Training Program), `Curriculum` (Bootcamp), `Study program`/`Level`/`Field`/`Cluster`/`Accreditation` (University), `Learning materials` (Training Program).
- Kriteria teks Education (`Format`, `Type`, `Level`, `Location`, `Materials`, `Curriculum`, `Study program`, `Field`, `Cluster`, `Accreditation`) diklasifikasikan kategorikal dan bisa memakai preferensi pengguna. Sebelumnya beberapa dianggap angka atau tersembunyi.
- Bila kriteria `Format` sudah ada di database, `Learning Method` tambahan tidak ditampilkan lagi agar tidak dobel.

Catatan data yang memang kosong di database (tidak diisi karangan, sesuai workbook v13):
- Price/Tuition/Exam fee kosong di sebagian besar baris Education.
- Duration kosong di banyak baris.
- Language tidak tersedia di data katalog Education.
- Accreditation hanya 1 baris University.

## Pengujian

- `test/education_options_realtime_test.dart`: 2 tes (jumlah mengikuti baris katalog dan subkategori dari database; database kosong tidak memakai opsi bawaan).
- `test/value_mapping_saw_test.dart`: tes tambahan untuk boolean `VerifiedCert` dan kriteria Certificate masuk SAW.
- `test/catalog_presentation_test.dart`: tes tambahan field detail Education (Certification dan University).
- `flutter analyze lib test`: hanya 5 warning lama.
- `test/value_mapping_saw_test.dart`: tes tambahan klasifikasi kriteria teks Education sebagai kategorikal dengan preferensi.
- Preview Create Decision setelah migration: Certification (Type, Study duration, Format, Exam fee), Bootcamp (Price, Format, Duration, Curriculum), University (Tuition fee, Study program, Location, Level, Field, Cluster, Accreditation), Training Program (Type, Price, Learning materials, Format, Duration).

## Belum Dicek

- Tampilan langsung di perangkat Android/iOS.
