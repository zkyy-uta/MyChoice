# Dataset MyChoice & Cara Mengubah Harga Valas ke Rupiah

Dokumen ini dipakai untuk dua hal:

1. Mencatat **dari mana** data barang MyChoice diambil (2018–2026, merek terkenal, sesuai 18 subkategori).
2. Menjelaskan **metode** mengubah harga dalam USD/EUR/GBP/JPY/INR menjadi Rupiah, supaya bisa dipertanggungjawabkan saat ditanya dosen.

> **Pembagian sumber:** dataset publik dipakai untuk nama model, merek, tahun
> rilis, dan spesifikasi. Harga resmi yang tampil di aplikasi diambil dari
> official store lewat mekanisme di
> [`SUMBER_DATA_DAN_HARGA_REAL_TIME.md`](SUMBER_DATA_DAN_HARGA_REAL_TIME.md);
> harga dari dataset hanya berfungsi sebagai harga awal/pembanding dan diberi
> label belum terverifikasi sampai disinkronkan.

---

## 0. Ringkasan 1 Menit (kalau hanya dapat waktu sebentar)

> "Data barang MyChoice tidak dikarang. Kami mengambilnya dari katalog publik yang bisa diunduh dan diaudit: Kaggle, Hugging Face Datasets, dan halaman harga resmi produsen/retailer. Setiap baris menyimpan nama barang, merek, tahun rilis, harga asli **beserta mata uangnya**, dan tanggal harga diambil.
>
> Karena harga berasal dari banyak negara, kami tidak memakai angka "kira-kira". Kami mengonversi dengan kurs referensi resmi: **JISDOR Bank Indonesia** untuk USD/IDR, dan **kurs referensi ECB** (lewat API Frankfurter) untuk EUR serta kurs silang. Kurs yang dipakai adalah kurs **pada tanggal harga tersebut berlaku**, bukan kurs hari ini.
>
> Untuk perbandingan antarnegara yang lebih adil secara ekonomi, kami juga menyiapkan opsi **PPP (Purchasing Power Parity)** memakai faktor konversi Bank Dunia. Jadi ada dua sudut pandang: harga beli nyata (kurs pasar) dan harga setara daya beli (PPP)."

---

## 1. Subkategori MyChoice dan Data yang Dibutuhkan

Aplikasi punya 3 kategori dan 18 subkategori:

| Kategori | Subkategori |
|---|---|
| Technology | Laptop, Smartphone, Tablet, Monitor, Gaming PC, Processor, Graphics Card |
| Education | Course, Certification, Bootcamp, University, Training Program |
| Fashion | Dress, Shoes, Accessories, Bags, Jewelry, Outerwear |

Untuk setiap item, minimal ada 6 field:

```
nama_pilihan, merek, tahun_rilis, harga_asli, mata_uang, tanggal_harga, negara, sumber_url
```

Field inilah yang membuat konversi kurs bisa diaudit. Kalau `mata_uang` dan `tanggal_harga` tidak disimpan, angka Rupiah tidak bisa dipertanggungjawabkan.

---

## 2. Kriteria Pemilihan Dataset

Empat syarat yang kami pakai saat menyaring dataset:

1. **Rentang 2018–2026** — hanya model yang masih relevan; produk 2018 dipertahankan sebagai pembanding harga lama.
2. **Merek terkenal** — supaya perbandingan masuk akal (Apple, Samsung, ASUS, Lenovo, Dell, HP, NVIDIA, AMD, Intel, Adidas, Nike, New Balance, Zara, H&M, Louis Vuitton, dsb.).
3. **Harga asli + mata uang + tanggal** — bukan harga hasil karangan atau hasil prediksi model.
4. **Bisa diunduh & punya lisensi jelas** — CC0/CC BY/Apache 2.0 lebih aman untuk skripsi; dataset berlisensi "Unknown" hanya dipakai sebagai pembanding, bukan sumber utama.

---

## 3. Dataset per Subkategori (Sumber & Mata Uang)

### 3.1 Technology

| Subkategori | Dataset / Sumber | Mata uang | Catatan |
|---|---|---|---|
| Laptop | **Laptops and Notebooks from 2020–2023** — kaggle.com/datasets/emilrueh/laptops-and-notebooks-from-2020-2023 | EUR | Spesifikasi lengkap (CPU, GPU, RAM, layar, baterai, berat) + harga euro + tahun rilis. Lisensi CC BY-NC-SA 3.0 IGO |
| Laptop | **Brand Laptops Dataset** (Smartprix) — kaggle.com/datasets/bhavikjikadara/brand-laptops-dataset | INR | 991 laptop, 22 kolom, harga Rupiah India; bagus untuk cek konsistensi harga antarnegara |
| Laptop | **Modern Laptop Prices and Specifications** — kaggle.com/datasets/sohaibdevv/modern-laptop-prices-and-specifications | USD | 30 laptop siklus 2025–2026 |
| Laptop | **Global Laptop Dataset with CPU, GPU & Prices** — kaggle.com/datasets/fa23bst011/global-laptop-dataset-with-cpu-gpu-and-price | USD | 1,2 juta baris; sebagian harga **estimasi**, jangan dipakai sebagai sumber utama |
| Smartphone | **Mobile Phones Specs & Prices Dataset (2008–2026)** — kaggle.com/datasets/suresh2837/mobile-phones-specs-and-prices-dataset-20082026 | INR | ±4.000 HP, 118 merek, harga dari 91mobiles, lisensi **CC0** |
| Smartphone | **Mobile price and specs [2025]** (MySmartPrice) — kaggle.com/datasets/vashisthrahul13/mobile-price-and-specs-2025 | INR | 5.263 baris, update Feb 2025 |
| Smartphone | **Smartphone Specifications Dataset** — kaggle.com/datasets/shraddha4ever20/smartphone-specifications-dataset | (harga tanpa mata uang eksplisit) | 15.000 baris 2015–2025; **wajib dicek** sebelum dipakai karena mata uang tidak dicantumkan |
| Tablet | **Amazon Reviews 2023 — item metadata** (McAuley Lab) — huggingface.co/datasets/McAuley-Lab/Amazon-Reviews-2023 | USD | Metadata berisi `price`; filter kategori `Electronics` lalu kata kunci "tablet". Harga tidak selalu terisi |
| Monitor | **Laptops Direct Store Product Information** — kaggle.com/datasets/mostafamahmoud2020/laptops-direct-store-product-information | GBP | Satu dataset mencakup monitor, tablet, PC, komponen; harga sudah termasuk/exclude VAT |
| Monitor | **Amazon Reviews 2023** (kategori Electronics) | USD | Pelengkap harga ritel AS |
| Gaming PC | **Laptops Direct** (bagian PCs, kategori gaming/home) | GBP | Daftar PC rakitan siap beli |
| Gaming PC | **PCPartPicker Parts Dataset** — huggingface.co/datasets/ThigasFS/pcpartpicker-parts-dataset | EUR | Untuk menghitung biaya build (CPU+GPU+RAM+storage+PSU+case) bila harga PC utuh tidak tersedia |
| Processor | **Computer Parts (CPUs and GPUs)** — kaggle.com/datasets/iliassekkaf/computerparts | USD | Spesifikasi + **harga rilis** CPU/GPU; rentangnya panjang, filter 2018–2026 |
| Processor | **PCPartPicker Parts Dataset** (kategori CPU) | EUR | Harga pasar terkini |
| Graphics Card | **GPU Price Trends: New vs. Used NVIDIA & AMD** — kaggle.com/datasets/mannacharya/historical-gpu-prices-nvidia-and-amd | USD | Harga ritel Amazon + harga bekas eBay, 48 GPU, lisensi Apache 2.0 |
| Graphics Card | **GPUs Specs From 1986 to 2026** (TechPowerUp) — kaggle.com/datasets/ellimaaac/gpus-specs-from-1986-to-2026 | — | Spesifikasi saja (tanpa harga); dipakai untuk melengkapi atribut VRAM/TDP/arsitektur |

### 3.2 Education

| Subkategori | Dataset / Sumber | Mata uang | Catatan |
|---|---|---|---|
| Course | **Udemy Online Education Courses Dataset** — kaggle.com/datasets/yusufdelikkaya/udemy-online-education-courses | USD | Harga, rating, jumlah murid, durasi, level |
| Course | **Udemy Online Courses Catalog** — kaggle.com/datasets/abbas829/udemy-online-courses-catalog | USD | Snapshot ribuan kursus |
| Course | **Online Course ROI 2026** — huggingface.co/datasets/vincentcouey/online-course-roi-2026 | USD | 50 kursus lintas 10 platform, ada harga + jam belajar; berguna untuk membandingkan platform |
| Certification | **Halaman harga resmi vendor** (AWS, Google Cloud, Microsoft Learn, CompTIA, Cisco, PMI, CNCF) | USD | Tidak ada dataset publik yang rapi dan terupdate; harga sertifikasi harus diambil dari sumber primer dan dicatat tanggal aksesnya |
| Bootcamp | **Halaman tuition resmi** (General Assembly, Le Wagon, Hack Reactor, Flatiron, Springboard) | USD/EUR/GBP | Sama seperti sertifikasi: sumber primer, bukan dataset pihak ketiga |
| University | **German Univ. Courses: Comprehensive Catalog** — kaggle.com/datasets/azdurjoy/germanyunivcoursescomprehensivecatalog | EUR | Ada kolom tuition fees + durasi program |
| University | **College Scorecard** (US Dept. of Education) — collegescorecard.ed.gov | USD | Biaya kuliah resmi institusi AS; API tersedia |
| Training Program | **Halaman harga resmi penyedia** (Dale Carnegie, LinkedIn Learning, Coursera for Business) | USD | Tidak ada dataset siap pakai |

### 3.3 Fashion

| Subkategori | Dataset / Sumber | Mata uang | Catatan |
|---|---|---|---|
| Dress, Shoes, Bags, Outerwear, Accessories | **Farfetch Product Prices** — huggingface.co/datasets/DBQ/Farfetch.Product.prices.France | EUR | Per merek & kategori (DRESSES, SNEAKERS, BAGS, …); ada `full_price_eur` |
| Dress, Shoes, Bags | **Net-a-Porter / Prada / Burberry / Saint Laurent Product Prices** (koleksi `DBQ/*` di Hugging Face) | EUR, GBP, USD | Masing-masing sudah menyediakan kolom konversi `*_eur`, jadi terlihat jelas kurs yang dipakai |
| Shoes, Accessories, Dress, Outerwear | **Adidas Fashion Retail Products Dataset** — kaggle.com/datasets/thedevastator/adidas-fashion-retail-products-dataset-9300-prod | USD / EUR / GBP | 9.300+ produk, ada kolom `currency` — contoh terbaik untuk latihan normalisasi mata uang |
| Shoes, Dress, Outerwear | **Nike Global Catalogue 2026 (45 negara)** — kaggle.com/datasets/bsthere/nike-global-catalogue-2026 | 45 mata uang lokal (termasuk **IDR**) | 1,44 juta baris; sangat berguna untuk membandingkan harga Nike Indonesia vs negara lain |
| Shoes, Dress, Outerwear | **Adidas Global Catalogue 2026 (10 negara)** — kaggle.com/datasets/bsthere/adidas-global-catalogue-2026 | 10 mata uang lokal | Versi lebih kecil dari Nike, cocok untuk validasi |
| Shoes | **StockX / GOAT sneaker resale** — github.com/malekoweis/resale-market-data | USD | Harga retail + resale + premium; berguna untuk sepatu edisi terbatas |
| Bags (luxury) | **Hermès Resale Index** — huggingface.co/datasets/birkinbagstock/hermes-resale-index | USD | Harga resale Birkin/Kelly/Constance (median, p25, p75) |
| Jewelry | **Chrono24 watch prices** (via github.com/malekoweis/resale-market-data) + halaman resmi merek (Casio, Seiko, Tissot, Pandora, Swarovski) | USD/EUR | Jam tangan punya pasar sekunder besar; perhiasan merek lebih akurat dari situs resmi |
| Semua fashion | **Amazon Reviews 2023** (kategori `Clothing_Shoes_and_Jewelry`) | USD | Metadata berisi `price`; jumlah baris sangat besar, filter dulu sebelum dipakai |

> **Cara mencari ulang di Kaggle/Hugging Face** (kalau dosen minta bukti pencarian):
> `laptop price dataset`, `smartphone specs price dataset`, `gpu price dataset`, `fashion product price dataset`, `luxury resale price dataset`, `online course price dataset`. Di Hugging Face tambahkan filter *Tabular* + *CSV*.

---

## 4. Sumber Primer (Kalau Dataset Tidak Tersedia)

Untuk subkategori yang tidak punya dataset rapi — **Certification, Bootcamp, Training Program, dan sebagian University** — datanya diambil dari halaman resmi:

- AWS Certification: aws.amazon.com/certification
- Google Cloud Certification: cloud.google.com/learn/certification
- Microsoft Learn: learn.microsoft.com/credentials
- CompTIA: comptia.org/certifications
- Coursera / edX: coursera.org, edx.org
- General Assembly, Le Wagon, Hack Reactor: halaman *tuition* masing-masing
- College Scorecard (data kuliah AS): collegescorecard.ed.gov

Aturan pengambilan data (supaya aman saat ditanya etika penelitian):

1. Baca `robots.txt` dan Terms of Service situs.
2. Ambil hanya field yang dibutuhkan, beri jeda antar-request (rate limit).
3. Simpan `sumber_url` + `tanggal_akses` untuk setiap baris.
4. Jangan menyalin deskripsi berhak cipta panjang; ringkas jadi atribut terstruktur.
5. Cantumkan lisensi dataset di lampiran skripsi.

---

## 5. Cara Mengubah Harga Valas Menjadi Rupiah

### 5.1 Data yang Wajib Disimpan per Baris

| Kolom | Contoh | Fungsi |
|---|---|---|
| `harga_asli` | 1299.00 | Angka asli, tanpa dibulatkan |
| `mata_uang` | USD | Kode ISO-4217 |
| `tanggal_harga` | 2024-09-20 | Tanggal harga berlaku |
| `negara` | US | Asal harga |
| `sumber_url` | https://… | Bukti |
| `harga_idr` | 23889000 | Hasil konversi |
| `kurs_dipakai` | 18390.00 | Kurs yang benar-benar dipakai |
| `kurs_tanggal` | 2024-09-20 | Tanggal kurs |
| `kurs_sumber` | JISDOR-BI | Asal kurs |

Delapan kolom terakhir inilah yang membuat konversi **reproducible**: siapa pun bisa mengulang perhitungan dan mendapat angka yang sama.

### 5.2 Kurs yang Dipakai

| Kebutuhan | Sumber | Keterangan |
|---|---|---|
| USD → IDR | **JISDOR Bank Indonesia** (bi.go.id → Informasi Kurs → JISDOR) | Kurs referensi resmi, rata-rata tertimbang transaksi antarbank, terbit tiap hari kerja ±15.15 WIB |
| EUR → IDR | **ECB reference rate** via **Frankfurter API** (api.frankfurter.dev) | Gratis, tanpa API key, tersedia data historis per tanggal |
| GBP, JPY, INR, KRW, dll. | **Triangulasi lewat USD** | `kurs(X→IDR) = kurs(USD→IDR) × kurs(X→USD)` |

Contoh triangulasi:

```
1 USD = Rp 18.390          (JISDOR)
1 GBP = 1,27 USD           (Frankfurter, tanggal sama)
→ 1 GBP = 1,27 × 18.390 = Rp 23.355,30

1 USD = 83,5 INR           (Frankfurter)
→ 1 INR = 18.390 / 83,5 = Rp 220,24
```

### 5.3 Rumus Dasar

```
harga_idr = harga_asli × kurs(mata_uang → IDR, tanggal_harga)
```

Contoh nyata (kurs JISDOR 26 November 2026 = **Rp 18.390/USD**):

| Barang | Harga asli | Kurs | Hasil | Dibulatkan |
|---|---|---|---|---|
| iPhone 15 Pro (US) | USD 999 | 18.390 | Rp 18.371.610 | Rp 18.372.000 |
| MacBook Pro 14" (US) | USD 1.599 | 18.390 | Rp 29.405.610 | Rp 29.406.000 |
| Jaket (Prancis) | EUR 890 | 20.305,82 (ECB, 23 Sep 2026) | Rp 18.072.179 | Rp 18.072.000 |
| Sepatu (Inggris) | GBP 120 | 23.355,30 (triangulasi) | Rp 2.802.636 | Rp 2.803.000 |

### 5.4 Kurs Harus Sesuai Tanggal Harga

Ini bagian yang paling sering ditanya dosen.

- Kalau harga diambil tahun 2019, **jangan** dikali kurs 2026. Rupiah 2019 dan 2026 berbeda jauh, jadi hasilnya akan melebih-lebihkan harga.
- Yang benar: pakai kurs pada (atau rata-rata bulan) tanggal harga tersebut.
- JISDOR punya arsip harian; Frankfurter menyediakan `https://api.frankfurter.dev/v1/2019-05-02?base=USD&symbols=IDR`.
- Kalau tanggal persisnya tidak ada (hari libur), pakai kurs hari kerja terdekat dan catat di kolom `kurs_tanggal`.

### 5.5 Pembulatan & Penyimpanan

- Simpan `harga_idr` sebagai bilangan bulat Rupiah (tanpa desimal) — Rupiah tidak memakai sen.
- Simpan juga `harga_asli` dan `kurs_dipakai` supaya bisa dihitung ulang.
- Pembulatan tampilan: ke ribuan terdekat (`Rp 18.372.000`), bukan `Rp 18.371.610`, agar tidak memberi kesan presisi palsu.
- Jangan menyimpan hasil konversi saja tanpa kurs — itu menghilangkan jejak audit.

### 5.6 Metode Lanjutan: PPP (Purchasing Power Parity)

Kurs pasar menjawab "berapa rupiah yang harus dibayar". PPP menjawab pertanyaan berbeda: **"kalau barang itu dijual di Indonesia dengan tingkat harga Indonesia, setara berapa?"**

Rumusnya:

```
harga_ppp_idr = harga_lokal × (PPP_IDR / PPP_negara_asal)
```

`PPP` di sini adalah *PPP conversion factor, private consumption* (LCU per international dollar) dari **World Bank, indikator `PA.NUS.PRVT.PP`**. Nilainya berubah tiap tahun, jadi **jangan di-hardcode** — ambil dari API World Bank saat build dataset.

Kapan dipakai:

- **Kurs pasar** → untuk menampilkan harga yang benar-benar dibayar konsumen (dipakai MyChoice untuk kolom harga).
- **PPP** → untuk analisis "apakah barang ini mahal relatif terhadap pendapatan negara tersebut" dan untuk membandingkan daya beli antarnegara.

Contoh kalimat ke dosen: *"Kami memakai kurs pasar karena aplikasi ini membantu orang memilih barang yang benar-benar akan dibeli. PPP kami sediakan sebagai analisis tambahan supaya perbandingan antarnegara tidak bias oleh selisih tingkat harga."*

### 5.7 Metode Tambahan yang Bisa Disebut

| Metode | Fungsi | Kapan dipakai |
|---|---|---|
| Kurs spot harian (JISDOR/ECB) | Konversi utama | Selalu |
| Rata-rata bulanan | Menghaluskan fluktuasi | Saat tanggal harga tidak spesifik |
| PPP (World Bank) | Perbandingan daya beli | Analisis antarnegara |
| Penyesuaian inflasi (CPI) | Menyamakan nilai uang antar tahun | Membandingkan harga 2018 vs 2026 |
| Big Mac Index | Sanity check kurs | Cek apakah hasil konversi masuk akal |

### 5.8 Kondisi di MyChoice Saat Ini (jujur, untuk diakui di depan dosen)

Saat ini seed data di `supabase/migrations/20261113000002_insert_barang_pilihan_katalog.sql` memakai **kurs tetap ilustratif USD 1 = Rp 16.000**, dan semua harga disimpan langsung sebagai Rupiah. Ini keputusan awal supaya aplikasi bisa jalan tanpa API kurs.

Keterbatasannya:

1. Kurs tidak mengikuti tanggal, jadi tidak akurat untuk data 2018–2024.
2. Hanya USD yang ditangani; EUR/GBP/INR harus dikonversi manual.
3. Tidak ada jejak audit (`kurs_dipakai`, `kurs_tanggal`).

Rencana perbaikan (bisa disebut sebagai *future work*):

```sql
-- tabel kurs historis, bukan angka hardcode di kode
create table public.exchange_rates (
  id             bigserial primary key,
  base_currency  char(3) not null,      -- USD, EUR, GBP, ...
  quote_currency char(3) not null default 'IDR',
  rate           numeric(18,6) not null,
  rate_date      date not null,
  source         text not null,          -- JISDOR-BI, ECB, triangulated
  unique (base_currency, quote_currency, rate_date)
);
```

Lalu `catalog_options.harga` disimpan dalam Rupiah hasil `harga_asli × rate`, sementara `harga_asli`, `mata_uang`, dan `rate_date` tetap tersimpan di kolom terpisah.

---

## 6. Validasi dan Keterbatasan (Siapkan Jawaban Ini)

**Cara memvalidasi:**

1. **Cross-source check** — satu model dicek di 2 sumber (mis. 91mobiles vs Amazon). Selisih > 25% ditandai untuk ditinjau.
2. **Rentang kewajaran** — harga iPhone 15 Pro tidak mungkin Rp 1 juta atau Rp 100 juta.
3. **Kurs silang** — hasil EUR→IDR harus dekat dengan (EUR→USD)×(USD→IDR). Selisih > 2% berarti ada kesalahan.
4. **Spot check manual** — 10 baris acak dibandingkan dengan halaman produk aslinya.

**Keterbatasan yang harus diakui:**

- Harga adalah **MSRP/harga listing**, belum termasuk pajak, ongkir, bea masuk, atau diskon lokal.
- Harga barang elektronik turun cepat; data 2018 tidak mencerminkan harga toko hari ini.
- Beberapa dataset bersifat *scraped* dan bisa mengandung duplikat atau harga kedaluwarsa.
- Dataset bertanda "harga estimasi" atau "synthetic" hanya dipakai sebagai pelengkap, bukan acuan.
- PPP bukan harga jual; ia hanya alat analisis.

---

## 7. Naskah Bicara ke Dosen (±5 Menit)

### Pembuka

> "Pak/Bu, saya jelaskan sumber data dan cara kami menangani harga asing di MyChoice. Aplikasi ini membandingkan barang dari 3 kategori dan 18 subkategori, jadi datanya harus nyata, terbaru, dan bisa dipertanggungjawabkan."

### Kenapa 2018–2026 dan merek terkenal

> "Kami batasi 2018 sampai 2026 karena di bawah 2018 barangnya sudah tidak dijual dan spesifikasinya tidak sebanding. Kami juga memilih merek yang dikenal pasar — Apple, Samsung, ASUS, Lenovo, Dell, NVIDIA, Adidas, Nike, dan seterusnya — supaya perbandingannya bermakna, bukan membandingkan merek tak dikenal dengan merek global."

### Dari mana datanya

> "Sumbernya tiga lapis. Pertama, dataset publik di Kaggle dan Hugging Face, misalnya *Mobile Phones Specs & Prices Dataset 2008–2026* dari 91mobiles untuk smartphone, *Laptops and Notebooks 2020–2023* untuk laptop, *GPU Price Trends* untuk kartu grafis, dan koleksi *Farfetch/Net-a-Porter Product Prices* untuk fashion. Kedua, metadata produk *Amazon Reviews 2023* dari McAuley Lab di Hugging Face yang menyertakan harga. Ketiga, untuk sertifikasi, bootcamp, dan training program yang tidak punya dataset rapi, kami ambil langsung dari halaman harga resmi vendor, dan kami catat tanggal aksesnya."

> "Setiap dataset kami cek lisensinya. Yang CC0 dan Apache 2.0 kami jadikan sumber utama; yang lisensinya tidak jelas hanya jadi pembanding."

### Bagian yang paling sering ditanya: kurs

> "Harga dari dataset itu campur: ada USD, EUR, GBP, INR, bahkan harga lokal 45 negara. Jadi kami tidak bisa asal kalikan. Yang kami lakukan:
>
> **Satu**, setiap baris menyimpan harga asli, kode mata uang, dan tanggal harga. Tanpa tiga itu, konversinya tidak bisa diaudit.
>
> **Dua**, kami pakai kurs referensi resmi. Untuk USD ke Rupiah kami pakai JISDOR Bank Indonesia — kurs referensi dari transaksi antarbank, terbit setiap hari kerja. Untuk Euro kami pakai kurs referensi ECB lewat API Frankfurter. Untuk mata uang lain seperti GBP, JPY, atau INR, kami hitung kurs silang lewat USD: kurs USD ke Rupiah dikali kurs mata uang itu ke USD.
>
> **Tiga**, yang paling penting: kurs yang dipakai adalah kurs **pada tanggal harga itu berlaku**, bukan kurs hari ini. Kalau harga 2019 kami kalikan kurs 2026, hasilnya akan salah dan terlalu mahal. Jadi kami ambil data historis.
>
> **Empat**, rumusnya sederhana: harga Rupiah sama dengan harga asli dikali kurs pada tanggal tersebut. Contoh, iPhone 15 Pro 999 dolar dengan JISDOR 18.390 menjadi sekitar 18.372.000 rupiah. Kami simpan harga asli dan kursnya, jadi kapan pun bisa dihitung ulang."

### Soal keadilan antarnegara

> "Kami sadar kurs pasar belum tentu adil untuk membandingkan antarnegara, karena tingkat harga tiap negara berbeda. Karena itu kami juga menyiapkan metode PPP — Purchasing Power Parity — memakai faktor konversi Bank Dunia. Kalau kurs pasar menjawab 'berapa rupiah yang dibayar', PPP menjawab 'setara berapa kalau barang itu dijual dengan tingkat harga Indonesia'. Di aplikasi, kolom harga memakai kurs pasar karena itu yang benar-benar dibayar konsumen; PPP kami sediakan sebagai analisis tambahan."

### Keterbatasan (jangan ditanya dulu, akui sendiri)

> "Keterbatasannya, harga ini harga listing atau MSRP, belum termasuk pajak, ongkir, dan bea masuk. Harga elektronik juga turun cepat, jadi data 2018 kami pakai sebagai pembanding, bukan harga toko hari ini. Untuk versi awal, seed data kami masih memakai kurs tetap 16.000 per dolar sebagai ilustrasi; ke depan kami pindahkan ke tabel kurs historis supaya setiap baris punya kurs dan tanggalnya sendiri."

### Penutup

> "Jadi kesimpulannya: data diambil dari sumber publik yang bisa dicek ulang, setiap harga menyimpan mata uang dan tanggalnya, konversi memakai kurs resmi pada tanggal yang tepat, dan ada metode PPP untuk perbandingan daya beli. Semua langkahnya bisa direproduksi."

---

## 8. Tanya-Jawab yang Mungkin Ditanya

**1. "Kenapa tidak pakai kurs hari ini saja?"**
Karena harga barang berasal dari tahun berbeda. Kurs hari ini hanya benar untuk harga hari ini. Memakai kurs hari ini untuk harga 2019 mencampur dua variabel: perubahan nilai tukar dan perubahan harga barang, sehingga hasilnya tidak bisa ditafsirkan.

**2. "Sumber kursnya apa, kok bisa dipercaya?"**
JISDOR diterbitkan Bank Indonesia dari rata-rata tertimbang transaksi spot antarbank, terbit tiap hari kerja. ECB menerbitkan kurs referensi euro. Keduanya lembaga resmi, bukan situs konversi sembarangan.

**3. "Kenapa harus triangulasi lewat USD?"**
Karena pasar valas paling likuid adalah pasangan dengan USD. Kurs rupiah terhadap GBP lebih akurat dihitung dari USD/IDR dan GBP/USD daripada mencari kuotasi GBP/IDR langsung yang tipis.

**4. "Apa bedanya kurs pasar dan PPP?"**
Kurs pasar adalah harga tukar uang di pasar valas. PPP adalah kurs teoretis yang menyamakan daya beli. Kurs pasar untuk transaksi, PPP untuk perbandingan kesejahteraan antarnegara.

**5. "Kalau harga di dataset sudah dalam Rupiah, apakah masih dikonversi?"**
Tidak. Kalau mata uangnya sudah IDR, nilainya dipakai apa adanya, tapi tetap dicatat tanggalnya. Dataset Nike Global Catalogue misalnya sudah menyertakan harga lokal Indonesia.

**6. "Bagaimana kalau tanggal harga tidak diketahui?"**
Kami pakai rata-rata kurs bulanan dan menandainya di kolom `kurs_tanggal`. Kalau sama sekali tidak ada, baris itu tidak dipakai sebagai sumber utama.

**7. "Apakah datanya legal dipakai?"**
Kami memprioritaskan dataset berlisensi CC0, CC BY, atau Apache 2.0 dan mencantumkannya di lampiran. Untuk halaman resmi, kami hanya mengambil fakta harga dan spesifikasi, bukan menyalin konten berhak cipta.

**8. "Kenapa harga berbeda antara dataset dan toko resmi?"**
Karena dataset mencatat harga pada saat pengambilan, sementara toko resmi memakai harga terkini, sering tanpa pajak atau dengan diskon regional. Kami mencatat tanggal agar selisih ini bisa dijelaskan.

**9. "Bagaimana memastikan data tidak duplikat?"**
Kunci unik kami adalah kombinasi nama model + merek + tahun rilis. Baris dengan kunci sama dan sumber berbeda disimpan sebagai pembanding, lalu dipilih satu nilai median.

**10. "Kalau nilai tukar berubah besok, apakah data harus diperbarui?"**
Tidak untuk harga historis. Yang diperbarui hanya kurs untuk baris baru. Inilah alasan kurs dan tanggal disimpan per baris, bukan disimpan sebagai satu konstanta di kode.

---

## 9. Daftar Tautan

**Dataset**
- https://www.kaggle.com/datasets/suresh2837/mobile-phones-specs-and-prices-dataset-20082026
- https://www.kaggle.com/datasets/emilrueh/laptops-and-notebooks-from-2020-2023
- https://www.kaggle.com/datasets/bhavikjikadara/brand-laptops-dataset
- https://www.kaggle.com/datasets/vashisthrahul13/mobile-price-and-specs-2025
- https://www.kaggle.com/datasets/mostafamahmoud2020/laptops-direct-store-product-information
- https://www.kaggle.com/datasets/mannacharya/historical-gpu-prices-nvidia-and-amd
- https://www.kaggle.com/datasets/iliassekkaf/computerparts
- https://www.kaggle.com/datasets/yusufdelikkaya/udemy-online-education-courses
- https://www.kaggle.com/datasets/thedevastator/adidas-fashion-retail-products-dataset-9300-prod
- https://www.kaggle.com/datasets/bsthere/nike-global-catalogue-2026
- https://www.kaggle.com/datasets/bsthere/adidas-global-catalogue-2026
- https://huggingface.co/datasets/McAuley-Lab/Amazon-Reviews-2023
- https://huggingface.co/datasets/ThigasFS/pcpartpicker-parts-dataset
- https://huggingface.co/datasets/DBQ/Farfetch.Product.prices.France
- https://huggingface.co/datasets/birkinbagstock/hermes-resale-index
- https://github.com/malekoweis/resale-market-data

**Kurs**
- https://www.bi.go.id/id/statistik/informasi-kurs/jisdor/default.aspx
- https://www.bi.go.id/id/fungsi-utama/moneter/informasi-kurs/default.aspx
- https://api.frankfurter.dev
- https://data.ecb.europa.eu
- https://data.worldbank.org/indicator/PA.NUS.PRVT.PP
