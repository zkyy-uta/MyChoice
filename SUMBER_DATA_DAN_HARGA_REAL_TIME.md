# Sumber Dataset & Cara Kerja Harga Real-Time MyChoice

Dokumen ini menjawab dua pertanyaan:

1. **Dataset pilihan barang MyChoice didapat dari mana?**
2. **Bagaimana detail barang dan harga bisa "real-time" dari official store?**

Dokumen pendamping untuk konversi mata uang dan daftar dataset per subkategori:
[`DATASET_DAN_KONVERSI_MATA_UANG.md`](DATASET_DAN_KONVERSI_MATA_UANG.md).

---

## 0. Ringkasan untuk Dosen (1 menit)

> "Data barang MyChoice berasal dari tiga lapis sumber. **Pertama**, daftar kategori,
> subkategori, dan model barang dari katalog publik yang bisa diunduh
> (Kaggle/Hugging Face) serta halaman spesifikasi resmi produsen. **Kedua**, setiap
> barang disimpan bersama merek, tahun rilis, dan sumbernya, dan hanya produk
> bermerek rilis 2017/2018–2026 yang masuk daftar kurasi agar pilihan tidak
> membengkak. **Ketiga**, harga tidak diambil dari dataset statis, tetapi dari
> official store di marketplace (Shopee/Tokopedia) melalui mekanisme sinkronisasi
> `sync-catalog-prices`. Harga yang sudah dicek diberi label **Harga resmi** dan
> tanggal pengecekan; harga yang belum dicek tetap diberi label **Harga katalog
> awal** supaya aplikasi tidak mengklaim harga tebakan sebagai harga resmi."

---

## 1. Dari Mana Dataset Pilihan Barang Berasal?

### 1.1 Dataset awal (seed) di repositori

| Berkas | Isi | Dipakai untuk |
|---|---|---|
| `mychoice_app/assets/data/categories.json` | 3 kategori, 18 subkategori | Struktur kategori dan subkategori |
| `mychoice_app/assets/data/alternatives_catalog.json` | Nama barang + spesifikasi ringkas | Fallback ketika katalog database belum termuat |
| `mychoice_app/supabase/migrations/20261113000000_seed_subkategori_barang.sql` | Seed kategori/subkategori | Referensi awal database |
| `mychoice_app/supabase/migrations/20261113000002_insert_barang_pilihan_katalog.sql` | Seed model barang + spesifikasi + harga awal | Data awal `catalog_options` |
| `mychoice_app/supabase/migrations/20261127000000_catalog_price_sources.sql` | Kolom merek, tahun rilis, marketplace, official store, URL sumber, waktu cek harga | Menyimpan provenance harga |

### 1.2 Dataset publik untuk model dan spesifikasi

Dataset publik dipakai untuk **nama model, merek, dan spesifikasi**, bukan untuk
mengklaim harga resmi hari ini. Contoh sumber yang dipakai/dicek:

- **Global Laptop Dataset with CPU, GPU & Prices** (Kaggle) — model laptop dan
  spesifikasi; sebagian kolom harga adalah estimasi.
- **Mobile Phone Price & Specs Dataset** (Kaggle) — model smartphone; sebagian
  data sintetis, jadi hanya dipakai untuk nama model/atribut.
- **Net-a-Porter / Prada / Burberry / Saint Laurent Product Prices** (Hugging
  Face, koleksi `DBQ/*`) — model fashion dan rentang harga historis.
- **Halaman spesifikasi resmi produsen** — Apple, Samsung, ASUS, Lenovo, HP,
  Dell, Acer, MSI, Adidas, Nike, New Balance, dan lainnya. Ini sumber primer
  untuk spesifikasi teknis.

Daftar lengkap dataset per subkategori, tautan, lisensi, dan catatan kualitas
ada di `DATASET_DAN_KONVERSI_MATA_UANG.md` bagian 3.

### 1.3 Aturan kurasi katalog

Agar pilihan per subkategori tidak membengkak:

1. Hanya **produk bermerek** yang masuk daftar kurasi (bukan barang generik).
2. Rentang rilis **2017/2018–2026**; baris dengan `release_year` di luar rentang
   itu disembunyikan dari pilihan.
3. Satu baris = satu model/varian utama. Varian warna/ukuran tidak dibuat baris
   terpisah.
4. Daftar kurasi dipakai sebagai urutan prioritas tampilan. Setelah label
   kurasi yang cocok, seluruh baris `catalog_options` pada subkategori itu tetap
   ditampilkan (deduplikasi berdasarkan id/nama). Ini mencegah model seperti
   `iPhone 15 Pro` atau `Samsung Galaxy S23` hilang hanya karena label
   kurasinya berbeda. Jumlahnya tetap kecil karena katalog seed hanya berisi
   model terpilih, bukan seluruh pasar.
5. Batas pilihan tetap mengikuti paket: **Basic maksimal 3**, **Premium maksimal
   10**.

Filter `release_year` hanya menyembunyikan baris yang tahun rilisnya terisi dan
di luar rentang 2017–2026. Saat ini hampir semua baris belum punya
`release_year`, jadi filter tahun **bukan** penyebab daftar pilihan pendek.

Contoh nyata: seed berisi **13 model smartphone** (Apple, Samsung, Google,
Xiaomi, Poco, OnePlus, Vivo, OPPO, Realme). Sebelum perbaikan hanya 6 yang
tampil karena nama kurasi tidak sama persis; tujuh sisanya (iPhone 15 Pro,
Galaxy S23, Pixel 8, Xiaomi 14 Pro, Find X7, Galaxy A55, Poco X6 Pro) kini ikut
tampil. Untuk menambah pilihan, tambahkan baris produk nyata ke
`catalog_options`/migration seed, bukan mengarang data.

Contoh pemetaan official store yang dipakai sebagai referensi sumber:

| Subkategori | Contoh merek | Contoh official store |
|---|---|---|
| Shoes | Adidas | `adidas Official Store` (Shopee) |
| Shoes | Nike | `Nike Official Store` (Shopee) |
| Bags | UNIQLO | `UNIQLO Official Store` (Shopee) |
| Smartphone | Samsung | `Samsung Official Store` (Shopee) |
| Smartphone | Apple | `iBox Official Store` (Tokopedia, reseller resmi Apple di Indonesia) |
| Laptop | ASUS | `ASUS Official Store` (Shopee) |
| Laptop | Lenovo | `Lenovo Official Store` (Shopee) |
| Monitor | Dell | `Dell Official Store` (Tokopedia) |

Nama official store bisa berbeda antar marketplace dan bisa berubah. Karena itu
nama toko disimpan **per baris** di `catalog_options.source_store_name`, bukan
di-hardcode di aplikasi.

---

## 2. Kenapa Harga Tidak Boleh Diambil dari Dataset Statis?

Harga di marketplace berubah karena:

- flash sale dan voucher toko,
- harga berbeda per varian (RAM/ukuran/warna),
- ongkos kirim dan promo pembayaran,
- stok habis lalu harga naik dari seller lain.

Dataset Kaggle biasanya berisi harga pada saat dataset dibuat (bahkan sebagian
berupa estimasi). Kalau harga dataset ditampilkan sebagai "harga resmi", aplikasi
akan memberi informasi yang menyesatkan. Karena itu:

- **Spesifikasi** boleh dari dataset/produsen, asal dicatat sumbernya.
- **Harga resmi** hanya boleh dari official store, dan harus punya
  `price_checked_at`.
- Selama `price_checked_at` kosong, aplikasi menampilkan label **"Harga katalog
  awal (belum diverifikasi)"**, bukan "harga resmi".

---

## 3. Arsitektur Harga Real-Time

### 3.0 Tiga tabel berawalan `catalog_` — beda fungsi, bukan duplikat

Saat membuka Supabase Table Editor, ada tiga tabel berawalan `catalog_`.
Ini bukan tiga versi tabel katalog. Masing-masing punya satu tugas.

| Tabel | Dipakai oleh | Isi | Perlu diisi manual? |
|---|---|---|---|
| `catalog_options` | **Aplikasi Flutter** (satu-satunya tabel katalog yang dibaca app) | Satu baris = satu barang: nama, spesifikasi, atribut, harga aktif, mata uang, sumber, tanggal cek, status verifikasi | Ya. Semua data barang ada di sini. |
| `catalog_official_stores` | Edge function `sync-catalog-prices` + migration | Daftar situs official store per merek (`brand`, `store_name`, `site_url`) sebagai acuan URL sumber | Tidak. Hanya tabel referensi. |
| `catalog_price_snapshots` | Edge function `sync-catalog-prices` + migration | Riwayat harga: satu baris setiap kali harga dicek/diubah | Tidak. Terisi otomatis saat sync. |

Aturan singkat:

1. Untuk melihat atau mengubah **barang dan harga**, buka `catalog_options`.
2. Untuk melihat **dari situs mana** sebuah merek diambil, buka
   `catalog_official_stores` (hanya 39 baris merek).
3. Untuk melihat **riwayat harga** (audit), buka `catalog_price_snapshots`.
4. Jangan menambah barang baru ke dua tabel pendukung itu.

```
Official store / Shopee Affiliate API / feed harga resmi
                    │
                    ▼
   Edge Function: sync-catalog-prices
   (validasi admin, ambil harga + nama toko + URL produk)
                    │
        ┌───────────┴────────────┐
        ▼                        ▼
catalog_options            catalog_price_snapshots
(harga aktif + sumber)     (riwayat tiap pengecekan)
        │
        ▼
Aplikasi Flutter (Create Decision → detail barang)
- badge "Harga resmi" / "Harga katalog awal"
- nama marketplace + official store
- tanggal terakhir dicek
- rekomendasi "Termurah" per subkategori
```

### 3.1 Tabel `catalog_options`

Kolom baru yang dipakai:

| Kolom | Arti |
|---|---|
| `brand` | Merek produk |
| `release_year` | Tahun rilis model (untuk kurasi 2017/2018–2026) |
| `source_marketplace` | `Shopee`, `Tokopedia`, atau `Official website` |
| `source_store_name` | Nama official store, mis. `adidas Official Store` |
| `source_product_url` | URL halaman produk di official store |
| `price_checked_at` | Waktu harga terakhir diambil dari sumber resmi |
| `harga` | Harga Rupiah yang ditampilkan |

### 3.2 Tabel `catalog_price_snapshots`

Setiap sinkronisasi menambah satu baris riwayat:

```sql
catalog_option_id, price_idr, marketplace, store_name, product_url, checked_at
```

Dengan begitu perubahan harga bisa diaudit: "harga Adidas Samba OG di adidas
Official Store pada 27 Nov 2026 adalah Rp X", dan seterusnya.

### 3.3 Edge function `sync-catalog-prices`

Lokasi: `mychoice_app/supabase/functions/sync-catalog-prices/index.ts`.

Dua mode:

1. **Manual oleh admin** — POST body berisi `items` hasil pengecekan official
   store. Cocok untuk demo atau koreksi.
2. **Terjadwal** — POST body kosong; function mengambil feed dari
   `CATALOG_PRICE_FEED_URL`. Cocok untuk cron/scheduler.

Format item:

```json
{
  "items": [
    {
      "nama_pilihan": "Adidas Samba OG",
      "subcategory": "Shoes",
      "price_idr": 1899000,
      "marketplace": "Shopee",
      "store_name": "adidas Official Store",
      "product_url": "https://shopee.co.id/...",
      "checked_at": "2026-11-27T10:00:00Z"
    }
  ]
}
```

Function akan:

1. memastikan pemanggil adalah admin aktif,
2. mencocokkan `catalog_option_id` atau `nama_pilihan` + `subcategory`,
3. memperbarui `harga`, `source_*`, dan `price_checked_at`,
4. menulis snapshot ke `catalog_price_snapshots`,
5. mengembalikan `{ updated, failed, results }`.

Di aplikasi, detail barang **diambil ulang setiap panel dibuka**, sehingga hasil
sync official store langsung terlihat tanpa menunggu. Tombol refresh tetap
tersedia untuk mengambil ulang saat panel sedang terbuka. Jadi yang ditampilkan
adalah snapshot terbaru dari `catalog_options`, bukan salinan lama di memori.

Harga **tidak pernah dikarang** di dalam function. Kalau item tidak ditemukan
atau data tidak valid, item tersebut dilewati dan dilaporkan gagal.

### 3.4 Dari mana feed harga resmi didapat?

**Shopee Affiliate Open API** (resmi):

- Endpoint GraphQL: `open-api.affiliate.shopee.co.id/graphql` (Indonesia).
- Query `productOfferV2` menyediakan `productName`, `price`, `priceMin`,
  `priceMax`, `shopName`, `shopId`, `shopType`, `productLink`, `offerLink`,
  `ratingStar`, dan `sales`.
- `shopType` dapat dipakai untuk memfilter **official store/mall**, sehingga
  hanya toko resmi yang masuk.
- Akses memerlukan akun Shopee Affiliate yang disetujui dan kredensial
  `App ID` + `Secret`. Tidak ada mode publik tanpa pendaftaran.
- Harga dari API adalah harga yang tampil di listing saat itu; voucher yang
  memerlukan klaim dan ongkir tidak termasuk.

**Tokopedia**:

- Tidak ada API produk publik terbuka untuk umum. Akses otomatis memerlukan
  kerja sama/affiliate resmi.
- Untuk saat ini, harga Tokopedia diverifikasi manual oleh admin lalu dikirim
  lewat mode `items` di function yang sama.

**Penting:** jangan melakukan scraping HTML Shopee/Tokopedia. Ini melanggar
ketentuan layanan, mudah rusak saat tampilan berubah, dan tidak bisa
dipertanggungjawabkan sebagai "sumber resmi" di skripsi.

### 3.5 Menjalankan sinkronisasi

Deploy function:

```bash
cd mychoice_app
supabase functions deploy sync-catalog-prices
```

Set secret (jangan disimpan di repo):

```bash
supabase secrets set CATALOG_PRICE_FEED_URL="https://..." CATALOG_PRICE_FEED_TOKEN="..."
```

Jadwalkan pemanggilan (mis. tiap 6 jam) lewat Supabase Cron/pg_cron, atau
panggil manual:

```bash
curl -X POST "https://<project>.supabase.co/functions/v1/sync-catalog-prices" \
  -H "Authorization: Bearer <access-token-admin>" \
  -H "Content-Type: application/json" \
  -d '{"items":[...]}'
```

### 3.6 Hasil uji alur sync (lokal)

Alur ini diuji pada 2 Desember 2026 memakai PostgreSQL dengan skema dari
`MyChoice_Supabase_Setup_Pilihan.txt` + seluruh migration, lalu fungsi asli
`sync-catalog-prices` dijalankan terhadap REST Supabase-compatible lokal.
Item uji: **Adidas Ultraboost** (Shoes).

| Tahap | Harga | Sumber | `price_checked_at` | Snapshot |
|---|---:|---|---|---:|
| Sebelum sync | Rp3.040.000 | referensi `adidas Official Store` | NULL | 0 |
| Sync by ID | Rp1.899.000 | Shopee · adidas Official Store | 2 Des 2026 10:00 UTC | 1 |
| Sync by nama + subkategori (jalur feed) | Rp1.899.000 | Shopee · adidas Official Store | 2 Des 2026 10:05 UTC | 2 |

Kedua panggilan mengembalikan HTTP 200 dengan `updated: 1, failed: 0`.
Widget test panel membuktikan tampilan berubah dari **Initial catalog price**
menjadi **Official price** setelah panel dibuka ulang (tanpa menekan refresh),
dengan harga `IDR 1.899.000`, sumber
`Shopee · adidas Official Store`, tanggal cek `2/12/2026`, badge **Lowest
price**, dan tanpa label `unverified`.

Catatan: uji ini memakai REST Supabase-compatible lokal dan admin simulasi,
bukan project Supabase remote. Yang diuji adalah fungsi, query database, RLS
service-role, serta pemetaan data ke panel Flutter.

---

## 4. Yang Tampil di Aplikasi

Saat item dicentang di **Options Compared**, panel detail menampilkan:

1. **Spesifikasi** dari `catalog_options.spesifikasi`.
2. **Atribut** dari `catalog_options.atribut`.
3. **Kartu sumber & harga**:
   - `Harga resmi` bila `price_checked_at` terisi;
   - `Harga katalog awal` bila belum;
   - nama marketplace + official store;
   - tanggal terakhir dicek;
   - tombol **Salin link sumber** bila `source_product_url` tersedia.
4. **Badge `Termurah`** untuk item dengan harga terendah di subkategori itu.
   Kalau bukan yang termurah, panel menyebut item termurah beserta harganya.
5. **Badge `Rilis <tahun>`** bila `release_year` tersedia.

Contoh tampilan:

```
Harga resmi                         [Termurah]
Rp 1.899.000
Sumber: Shopee · adidas Official Store
Terakhir dicek: 27/11/2026
[Salin link sumber]
```

Kalau belum disinkronkan:

```
Harga katalog awal
Rp 1.850.000
Sumber referensi: Shopee · adidas Official Store
(harga belum dicek ke official store)
```

---

## 5. Batas Simpan Riwayat Keputusan

| Paket | Batas simpan |
|---|---|
| Basic | 7 hari |
| Premium | 30 hari |
| Admin | 30 hari |

Aturan ini diterapkan di server lewat fungsi
`get_user_decision_histories()`: riwayat yang lebih tua dari batas paket
dihapus saat daftar dimuat, lalu hanya riwayat yang masih berlaku yang
dikembalikan. Aplikasi juga menampilkan keterangan batas retensi di halaman
Decision History.

---

## 6. Naskah Singkat Menjelaskan ke Dosen (±3 menit)

> "Untuk detail barang, kami memisahkan dua hal: **spesifikasi** dan **harga**.
> Spesifikasi diambil dari halaman resmi produsen dan dataset publik yang
> lisensinya jelas, misalnya Kaggle untuk model laptop dan Hugging Face untuk
> produk fashion. Nama model, merek, dan tahun rilis disimpan di database,
> lalu daftar pilihan dikurasi hanya untuk produk bermerek rilis 2017/2018–2026.
>
> Harga tidak kami ambil dari dataset statis karena cepat kedaluwarsa. Harga
> diambil dari official store di Shopee/Tokopedia. Untuk Shopee kami memakai
> Shopee Affiliate Open API yang resmi; field-nya menyediakan nama toko, harga,
> dan link produk. Untuk Tokopedia, karena tidak ada API publik, harga
> diverifikasi manual oleh admin.
>
> Hasil pengecekan disimpan di tabel `catalog_options` beserta nama official
> store dan tanggal pengecekan. Setiap perubahan juga dicatat di
> `catalog_price_snapshots`. Aplikasi hanya memberi label **Harga resmi** kalau
> tanggal pengecekan ada; kalau belum, labelnya **Harga katalog awal**, jadi
> kami tidak mengklaim harga tebakan sebagai harga resmi.
>
> Di layar keputusan, sistem juga menyorot harga termurah per subkategori,
> menampilkan nama toko resmi, dan menyediakan link sumber yang bisa disalin."

---

## 7. Tanya-Jawab

**T: Apakah harga benar-benar real-time?**
J: Harga diambil dari sumber resmi secara berkala (mis. tiap 6 jam) atau saat
admin menjalankan sync. Aplikasi menampilkan `price_checked_at`, jadi
kesegaran harga transparan. "Real-time" di sini berarti **mengikuti sumber
resmi**, bukan hardcode di aplikasi.

**T: Berarti harganya dibaca satu per satu dari banyak official store?**
J: Ya, untuk data awal memang begitu. Tim membuka halaman produk di situs
resmi merek, lalu mencatat harga, nama toko, URL produk, dan tanggal cek ke
`catalog_options`. Ini bukan scraping otomatis dan bukan dataset siap pakai.
Yang otomatis hanya sinkronisasi berikutnya lewat `sync-catalog-prices`.
Karena itu setiap baris menyimpan URL dan tanggal, supaya angka bisa dicek
ulang oleh siapa pun. Item yang halaman resminya tidak menampilkan harga tetap
ditandai `unverified`, bukan diisi angka kira-kira.

**T: Kenapa tidak scrape Shopee saja?**
J: Scraping melanggar ToS, rawan diblokir, dan hasilnya tidak stabil. Untuk
tugas akademik, sumber resmi (Affiliate API) lebih dapat dipertanggungjawabkan.

**T: Kalau tidak punya akses API Shopee?**
J: Gunakan mode manual `items`: admin mengecek official store, lalu mengirim
harga + nama toko + URL produk ke function. Mekanisme database dan tampilan
tetap sama; yang berbeda hanya cara memperoleh angkanya.

**T: Apa itu "Termurah"?**
J: Harga terendah di antara pilihan pada subkategori yang sama, setelah
memprioritaskan harga yang sudah terverifikasi. Kalau belum ada harga
terverifikasi, labelnya tetap ditampilkan sebagai harga katalog awal.

**T: Apakah harga sudah termasuk ongkir/voucher?**
J: Tidak. Yang dicatat adalah harga tampil produk di official store, sebelum
voucher yang perlu diklaim dan sebelum ongkir.

**T: Dari mana tahun rilis diketahui?**
J: Dari halaman resmi produsen dan dataset model. Kolom `release_year` dipakai
untuk menyaring produk di luar rentang 2017/2018–2026.

**T: Bagaimana kalau official store berganti nama?**
J: Nama toko disimpan per baris. Sync berikutnya akan menimpa
`source_store_name` dengan nama terbaru dari feed.

---

## 8. Berkas yang Terlibat

| Berkas | Peran |
|---|---|
| `mychoice_app/supabase/migrations/20261127000000_catalog_price_sources.sql` | Kolom sumber harga, tabel snapshot, index |
| `mychoice_app/supabase/migrations/20261127010000_decision_history_retention.sql` | Retensi 7/30 hari |
| `mychoice_app/supabase/functions/sync-catalog-prices/index.ts` | Sinkronisasi harga resmi |
| `mychoice_app/lib/features/katalog/domain/entities/katalog_item.dart` | Field sumber & harga |
| `mychoice_app/lib/features/katalog/data/repositories/supabase_katalog_repository.dart` | Query kolom baru |
| `mychoice_app/lib/screens/user/decision/create_decision_screen.dart` | Panel detail, sumber, termurah, input prioritas |
| `mychoice_app/lib/screens/user/history/history_screen.dart` | Keterangan retensi riwayat |
| `mychoice_app/lib/screens/admin/users/user_management_screen.dart` | Akun admin read-only |
| `mychoice_app/lib/screens/admin/dashboard/admin_dashboard_screen.dart` | Statistik + filter tahun |
| `mychoice_app/test/official_price_panel_test.dart` | Uji panel harga official + sumber + tanggal cek |

---

## 9. Apakah AI Dipakai untuk Detail Barang Katalog?

Tidak, dan sebaiknya tidak untuk alur normal. AI berbayar per token, sedangkan
detail barang bisa diverifikasi langsung dari halaman official store/situs
resmi. Pemakaian AI untuk semua item katalog akan memakan biaya token besar
tanpa jaminan angka yang lebih benar, karena model bahasa juga bisa salah
membaca harga.

Yang dipakai sekarang:

1. **Atribut dan harga per item diisi dari halaman resmi** lewat migration
   `20261209020000_official_details_fashion_education.sql`. Hanya harga yang
   benar-benar tampil di halaman resmi yang diberi status `verified`.
2. **Item yang halaman resminya tidak menampilkan harga** tetap `unverified`
   dengan catatan alasan (mis. Coursera hanya menampilkan kisaran, Dicoding
   tidak mencantumkan harga).
3. **Tombol refresh di panel detail** memuat ulang baris katalog dari Supabase,
   jadi setelah migration dijalankan dan halaman dibuka ulang, detail dan harga
   baru langsung terlihat.

Bila nanti AI tetap diperlukan (mis. memeriksa ratusan judul baru), kunci
disimpan di build lokal, bukan di kode:

```
flutter run \
  --dart-define=AI_API_BASE_URL=<base url> \
  --dart-define=AI_API_KEY=<api key> \
  --dart-define=AI_MODEL=<nama model>
```

`lib/core/config/ai_config.dart` membaca nilai itu dan hanya aktif bila base URL
dan kunci diisi. Tidak ada permintaan AI yang dikirim saat aplikasi dipakai
normal, sehingga kuota token tidak terpakai.

---

## 10. Bagaimana Data Diisi (Jawaban Jujur untuk Dosen)

Bagian ini penting supaya penjelasan tidak terdengar seperti klaim berlebihan.

**Yang benar tentang data kami:**

1. **Daftar barang dikurasi manual.** Tim memilih model yang masuk katalog,
lalu menulis nama, merek, spesifikasi, dan atributnya. Tidak ada satu dataset
publik yang langsung berisi seluruh katalog MyChoice.
2. **Harga diisi manual, satu halaman produk setiap kali.** Angka diambil dari
halaman resmi merek, bukan dari API harga otomatis pada tahap awal.
3. **Setiap baris menyimpan bukti sumber:** `source_product_url`,
`source_store_name`, `price_checked_at`, dan `price_note` (varian yang dipakai).
4. **Hanya item yang harganya terlihat di halaman resmi** yang diberi status
`verified`. Item lain tetap `unverified` dengan alasan, misalnya halaman hanya
menampilkan kisaran harga atau produk tidak dijual langsung.
5. **Dataset publik** (Kaggle, Hugging Face) dipakai untuk nama model dan
spesifikasi, bukan untuk mengklaim harga resmi.

**Kalimat yang aman dipakai:**

> "Katalog dan harganya kami susun sendiri dengan kurasi manual. Harga kami
> baca satu per satu dari halaman official store merek pada tanggal tertentu,
> lalu kami simpan URL, nama toko, tanggal cek, dan status verifikasinya.
> Sistem tidak mengklaim harga otomatis. Item yang belum dicek tetap diberi
> label 'Initial catalog price'."

**Kalimat yang sebaiknya dihindari:** "harga diambil otomatis real-time dari
semua official store". Itu belum benar untuk data awal. Yang benar: harga
diambil manual, lalu sinkronisasi berikutnya bisa otomatis lewat edge function.

### 10.1 Hasil cek ulang 9 Desember 2026 (21 URL)

Semua `source_product_url` dari migration `20261209020000` dibuka ulang pada
9 Desember 2026. Hasilnya dicatat di migration
`20261209040000_reverify_fashion_education_prices.sql`.

Catatan `price_note` untuk Fashion/Education diganti ke bahasa Inggris oleh
`20261209050000_english_price_notes_fashion_education.sql` (hanya teks catatan;
harga dan status tidak berubah). Jalankan migration ini paling akhir.

| Item | Harga di migration | Hasil cek ulang | Status |
|---|---|---|---|
| Nike Air Max | Rp 2.389.000 | Cocok | verified |
| Adidas Ultraboost | Rp 3.000.000 | Halaman HTTP 403 | unverified |
| New Balance 574 | Rp 1.799.000 | Cocok | verified |
| Converse Chuck Taylor | Rp 859.000 | Cocok | verified |
| Puma RS-X | Rp 679.600 | Cocok (diskon 60%, stok habis) | verified |
| Uniqlo Linen Dress | Rp 129.000 | Harga tidak tampil | unverified |
| Zara Midi Dress | Rp 1.599.000 | Halaman HTTP 410 (produk dihapus) | unverified |
| Mango Floral Dress | Rp 1.199.000 | Cocok (dari Rp 1.699.000) | verified |
| Uniqlo Ultra Light Down | Rp 399.000 | Harga tidak tampil | unverified |
| Eiger Adventure | Rp 447.300 | Cocok (dari Rp 639.000) | verified |
| AWS Solutions Architect | US$150 | Cocok | verified |
| Google Cloud Professional | US$200 | Cocok | verified |
| Microsoft AZ-900 | US$99 | Cocok | verified |
| CompTIA Security+ | US$404 | Harga tidak tampil | unverified |
| Cisco CCNA | US$300 | Cocok | verified |
| PMI PMP | US$405 | Halaman HTTP 403 | unverified |
| Coursera Google DA | US$49/bln | Harga tidak tampil (kisaran US$49-79) | unverified |
| Pluralsight | US$49/bln | Harga tidak tampil | unverified |
| O'Reilly Learning | US$499/thn | Cocok | verified |
| Hacktiv8 | Rp 43.000.000 | Cocok (early bird Rp 43 juta, normal Rp 45 juta) | verified |
| RevoU | Rp 14.999.000 | Berubah: Rp 15.999.000 early bird, normal Rp 17.999.000 | unverified |

Sisa 12 item tetap `verified`. Sembilan item turun ke `unverified` dengan
alasan di `price_note`. Angka lamanya tidak diubah, hanya tidak lagi diklaim
sebagai harga resmi.
