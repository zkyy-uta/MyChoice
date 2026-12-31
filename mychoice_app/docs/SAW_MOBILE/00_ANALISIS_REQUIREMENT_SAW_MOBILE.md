# Analisis Requirement: Perhitungan SAW di Mobile MyChoice

Dokumen ini adalah checkpoint 0. Isinya analisis kondisi aplikasi sekarang
terhadap dokumen teknis implementasi SAW dan gambar contoh tampilan. Setelah
ini, pekerjaan dibagi ke beberapa checkpoint dan tiap checkpoint punya dokumen
sendiri.

Tanggal: 30 Desember 2026.

---

## 1. Kondisi aplikasi sekarang

Alur keputusan di mobile (`lib/screens/user/decision/create_decision_screen.dart`):

```
Kategori -> Subkategori -> Opsi -> Kriteria + bobot -> SAW -> Hasil + penjelasan
```

Yang sudah berjalan:

| Bagian | Kondisi sekarang |
|---|---|
| Sumber data | `catalog_options` (Supabase) + `alternatives_catalog.json` (cadangan) |
| Kriteria | Tabel `criteria` (`nama_kriteria`, `atribut_key`, `jenis_kriteria`, `satuan`) |
| Tipe kriteria | Semua dianggap angka. Teks diubah ke angka dengan parser `SawInputBuilder._parseValue` |
| Benefit/Cost | Otomatis dari nama kriteria (`CriterionClassifier`) |
| Kriteria teks | Dikeluarkan dari hitungan (`CriterionAnalysisPolicy`): Material, Style, Format, Certificate, Bahasa, dll. |
| Preferensi pengguna | Belum ada |
| Value mapping | Belum ada |
| Normalisasi | Benefit: `nilai / max`, Cost: `min / nilai`, skor akhir 0-100 |
| Data kosong | Kriteria yang tidak punya angka untuk semua opsi dikeluarkan, bobot dibagi ulang |
| Penjelasan AI | Template database -> AI (opsional) -> teks prepared dari angka SAW |
| Penyimpanan keputusan | `decision_histories` menyimpan `priorities` (nama kriteria -> bobot) |

## 2. Celah terhadap dokumen requirement

| Requirement | Kondisi sekarang | Celah |
|---|---|---|
| Empat tipe data kriteria (numeric, categorical, rating, boolean) | Semua dianggap numeric | Belum ada konsep tipe data |
| Value mapping + preferensi pengguna | Tidak ada | Kriteria teks seperti Metode Pembelajaran dan Material dibuang, bukan dinilai kecocokannya |
| Input preferensi untuk kriteria categorical | Tidak ada | Pengguna tidak bisa memilih Online/Offline/Hybrid atau Material |
| Mapping berubah saat preferensi berubah | Tidak ada | Tidak ada preferensi yang bisa diubah |
| Bobot tetap 100% | Sudah ada | Tidak berubah |
| Data kosong tidak jadi 0 | Sudah ada | Dipertahankan |
| Kriteria categorical hasil mapping = Benefit | Tidak ada | Perlu aturan tetap: skor kecocokan selalu Benefit |
| Penjelasan AI menyebut pengaruh preferensi | Belum ada | Perlu konteks preferensi di prompt dan teks prepared |
| Tabel `criteria` punya `data_type`, `criteria_value_mappings`, `decision_criteria` | Belum ada | Perlu migration bertahap (file SQL disiapkan, belum dijalankan) |

## 3. Keputusan desain untuk mobile

1. **Data type ditentukan aplikasi, bukan pengguna.**
   Nama dan `atribut_key` kriteria dipakai untuk menentukan tipe:
   - `numeric`: harga, RAM, durasi, berat, dan angka lain.
   - `rating`: kenyamanan, ketahanan, kualitas, kepuasan (skala 1-5).
   - `boolean`: sertifikat, ISA, beasiswa (Ya/Tidak -> 1/0).
   - `categorical`: metode pembelajaran, material, gaya, jenis, format
     (teks -> skor kecocokan lewat preferensi pengguna).

2. **Value mapping mengikuti preferensi pengguna.**
   - Pilihan yang cocok dengan preferensi mendapat skor 5.
   - Pilihan lain mendapat skor 1.
   - Skor kecocokan selalu **Benefit** (makin cocok makin baik). Online tidak
     otomatis Benefit dan Offline tidak otomatis Cost.
   - Tanpa preferensi, kriteria categorical tidak dihitung (tidak diberi 0),
     sama seperti perilaku lama untuk kriteria teks.

3. **Tidak mengubah struktur data yang sudah berjalan.**
   Mobile memakai inferensi tipe dari nama/atribut, jadi fitur tetap jalan
   sebelum migration database dijalankan. Migration SQL disiapkan sebagai file
   terpisah dan belum dieksekusi ke Supabase remote.

4. **Kriteria categorical yang sudah ada tetap aman.**
   Material dan Style di Fashion yang dulu dikeluarkan sekarang bisa dipilih
   preferensinya. Bila dipilih tanpa preferensi, aplikasi meminta preferensi
   dulu sebelum hitung. Test lama tanpa preferensi tetap lulus.

5. **AI tetap hanya menjelaskan.**
   Semua angka mapping dan SAW dihitung sistem. AI hanya menerima angka itu
   ditambah daftar preferensi untuk dijelaskan.

## 4. Rencana bertahap (checkpoint)

| Checkpoint | Isi | Dokumen |
|---|---|---|
| 0 | Analisis ini | `00_ANALISIS_REQUIREMENT_SAW_MOBILE.md` |
| 1 | Tipe data kriteria + mesin value mapping + integrasi ke `SawInputBuilder` + test | `01_CHECKPOINT_SPRINT_A_TIPE_DATA_VALUE_MAPPING.md` |
| 2 | Input preferensi di layar Create Decision + validasi + ringkasan review | `02_CHECKPOINT_SPRINT_B_PREFERENSI_PENGGUNA.md` |
| 3 | Penjelasan hasil (prepared + prompt AI) memakai preferensi | `03_CHECKPOINT_SPRINT_C_INTEGRASI_SAW_AI.md` |
| 4 | Verifikasi (analyze + test) dan batasan | `04_CHECKPOINT_VERIFIKASI.md` |

Di luar cakupan checkpoint ini (dicatat sebagai langkah berikutnya):

- Menjalankan migration `criteria.data_type` dan `criteria_value_mappings` ke
  Supabase remote.
- Menyimpan preferensi ke draft dan riwayat keputusan (perlu kolom baru).
- Rate/weight mapping di luar skor 5/1 (misalnya skala 1-5 per kategori).
- Perubahan preferensi di layar What-If.
