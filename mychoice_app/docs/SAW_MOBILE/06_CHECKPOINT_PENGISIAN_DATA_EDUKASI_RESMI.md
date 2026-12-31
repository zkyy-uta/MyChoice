# Checkpoint 06 - Pengisian Data Education dari Sumber Resmi

Tanggal: 31 Desember 2026

## Yang Diisi ke Database

Migration: `supabase/migrations/20261231100000_fill_education_duration_language_official.sql` (sudah diterapkan ke proyek `mwthzxveegbjpiujolzb`).

- **Bahasa**: 147 opsi
  - Course 49 (35 Coursera + 14 Dicoding)
  - Certification 49 (Coursera)
  - Training Program 49 (Coursera)
- **Durasi**: 102 opsi
  - Certification 49
  - Training Program 49
  - Course 4 (opsi Coursera yang sebelumnya belum punya durasi)

Sumber resmi:
- Halaman program Coursera (teks "Taught in ..." dan durasi resmi halaman, mis. "4 months at 10 hours a week" atau JSON-LD `timeRequired`).
- Halaman akademi Dicoding (JSON-LD `inLanguage: id`).
- URL sumber tiap baris ditulis sebagai komentar di migration.

Hanya atribut yang kosong yang diisi. Tidak ada nilai asumsi.

## Yang Belum Bisa Diisi dari Sumber Resmi

- **Harga**: halaman Coursera tidak mencantumkan harga tetap per program (model langganan). Harga Bootcamp dari direktori SwitchUp bukan sumber resmi penyedia. Biaya kuliah University umumnya tidak per prodi di PDDikti.
- **Akreditasi University**: dataset Kemdiktisaintek 2025 hanya punya `stat_prodi` (status aktif, semua A), bukan peringkat akreditasi. PDDikti menampilkan halaman detail lewat render klien, jadi belum bisa diverifikasi massal.
- **Bahasa & durasi Bootcamp/University**: tidak tersedia di data resmi yang bisa diverifikasi.

Status setelah pengisian:
- Course: durasi 42/50, bahasa 49/50, harga 14/50.
- Certification: durasi 50/50, bahasa 49/50, harga 1/50.
- Bootcamp: durasi 4/50, bahasa 0/50, harga 6/50.
- University: durasi 1/50, bahasa 0/50, harga 2/50, akreditasi 1/50.
- Training Program: durasi 50/50, bahasa 49/50, harga 1/50.
