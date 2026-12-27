# AI dan SAW: Cara Kerja dan Implementasi

Dokumen ini menjelaskan:

1. Perhitungan SAW yang dipakai aplikasi.
2. Perbaikan kriteria cost/benefit, termasuk kriteria yang ditambah sendiri
   oleh pengguna.
3. Penjelasan hasil yang dibuat otomatis, tanpa tombol AI.
4. Cara kerja AI, template database, dan penghematan token.
5. Implementasi sebelumnya yang tetap dipakai.
6. Hasil verifikasi dan batasan yang masih ada.

Terakhir diperbarui: 12 Desember 2026.

---

## 1. Ringkasan

- Skor keputusan dihitung dengan **Simple Additive Weighting (SAW)** memakai
  normalisasi linear max-min.
- Pengguna **tidak perlu memilih Benefit atau Cost**. Aplikasi menentukan arah
  kriteria dari nama kriteria, lalu menampilkan hasilnya dengan bahasa
  sederhana: **Higher is better** atau **Lower is better**.
- Penjelasan hasil **tidak memakai tombol**. Penjelasan disiapkan otomatis
  setelah hasil SAW siap.
- Sebelum memanggil AI, aplikasi mencari **template teks di database** yang
  cocok dengan set prioritas pengguna. Bila cocok, template dipakai dan AI
  tidak dipanggil.
- Bila tidak ada template, AI dipanggil otomatis. Bila AI tidak dikonfigurasi
  atau gagal, penjelasan **prepared** dari angka SAW tetap tampil.
- Tidak ada angka yang dikarang. AI hanya menjelaskan angka SAW yang sudah
  dihitung.

---

## 2. Perhitungan SAW

### 2.1 Sumber nilai

Nilai setiap opsi diambil dari:

- spesifikasi opsi yang dipilih pengguna,
- atribut katalog di Supabase,
- harga katalog, bila kriteria bernama Price/Harga.

Nilai teks diubah menjadi angka hanya bila ada aturan yang jelas, misalnya:

- `Rp 10.000.000` → `10000000`
- `16GB` → `16`
- `512GB` → `512`
- `1.4 kg` → `1.4`
- `60Wh` → `60`
- `1920 x 1080` → jumlah piksel

Kriteria teks yang tidak punya aturan konversi (misalnya Processor, GPU, Panel,
Material) tidak dipakai dalam hitungan.

### 2.2 Normalisasi

Untuk setiap kriteria yang punya angka di **semua** opsi:

- Benefit: `normalized = nilai / nilai maksimum`
- Cost: `normalized = nilai minimum / nilai`

Nilai normalisasi dibatasi 0–1 dan dibulatkan 3 desimal. Kontribusi tiap
kriteria dihitung:

```
weighted = normalized × (bobot / 100)
```

Skor akhir:

```
skor = jumlah semua weighted × 100   (skala 0–100)
```

Contoh:

| Kriteria | Option 1 | Option 2 | Tipe | Normalized Option 1 | Normalized Option 2 |
|---|---:|---:|---|---:|---:|
| Price | 10.000.000 | 12.000.000 | Cost | 1.000 | 0.833 |
| RAM | 16 | 8 | Benefit | 1.000 | 0.500 |

### 2.3 Kriteria yang tidak dihitung

Bila sebuah kriteria tidak punya angka untuk semua opsi:

- kriteria dikeluarkan dari matriks,
- bobot kriteria yang tersisa dinormalisasi ulang agar totalnya 100,
- kriteria tetap ditampilkan di hasil dengan keterangan **Not scored**.

Contoh: Processor dipilih dengan bobot 20, tetapi tidak punya angka. Bobot
lima kriteria lain dibagi ulang dari total 80 menjadi total 100.

Kriteria yang hanya berisi label juga tidak dihitung. Tidak ada arah
“lebih baik” untuk label seperti itu. Aturannya ada di
`CriterionAnalysisPolicy` (`lib/features/decision_engine/domain/services/`):

| Kriteria | Alasan tidak dihitung |
|---|---|
| Level (Beginner, Advanced) | Menandakan tingkat kesulitan, bukan mutu. |
| Type, Material, Color, Style, Fit, Size, Origin, Location | Pilihan selera, bukan nilai yang bisa diperingkat. |
| Language, Format, Certificate, Featured program | Deskripsi saja. |
| Learning track, Instruction set, Socket, Panel type | Kompatibilitas, bukan mutu. |
| Ranking | Skala di katalog campur (“#1 Indonesia”, “Top 10 Indonesia”). |

Kriteria seperti itu tidak muncul di daftar kriteria layar Create Decision,
jadi bobotnya tidak mengganggu hitungan.

Kriteria yang punya arah tetapi tidak punya angka di `catalog_options` juga
tidak muncul. Contoh: `Screen size` di Monitor, karena baris Monitor tidak
punya nilai `size`. Pengecekannya memakai `SawInputBuilder.parseCriterionValue`
untuk setiap opsi subkategori. Bila satu opsi saja punya angka, kriteria tetap
ditampilkan. Saat dihitung, kriteria yang angkanya tidak lengkap untuk opsi
terpilih tetap dikeluarkan dan diberi keterangan **Not scored** (lihat 2.3).

### 2.4 Backend dan fallback lokal

- Hitungan lokal dilakukan lebih dulu dengan `SAWCalculator`.
- Aplikasi lalu mencoba edge function `calculate-saw` dengan batas waktu
  4 detik.
- Bila backend belum siap atau gagal, hasil lokal dipakai. Rumusnya sama.
- Popup proses memakai durasi minimum 4 detik, sehingga total alur normal
  tetap di bawah 7 detik.

### 2.5 What-If

What-If memakai matriks dan kriteria yang sama dengan keputusan asli. Yang
berubah hanya bobot prioritas. Hasil simulasi tetap memakai rumus SAW yang
sama, bukan skor tampilan lama.

---

## 3. Kriteria Benefit/Cost Otomatis

### 3.1 Masalah

Dulu pengguna harus memilih **Benefit** atau **Cost** saat menambah kriteria
sendiri. Sebagian besar pengguna tidak memahami istilah itu. Pilihan yang salah
membuat hasil SAW terbalik: harga yang lebih murah bisa dianggap lebih buruk.

### 3.2 Solusi

Aplikasi sekarang menentukan arah kriteria dari nama kriteria. Pengguna tidak
lagi melihat pilihan Benefit/Cost.

Urutan aturan `CriterionClassifier`:

1. **Frasa khusus** diperiksa lebih dulu, dari yang paling panjang.
   Contoh: `weight capacity` → benefit, walaupun mengandung kata `weight`.
2. **Kata biaya** → cost.
   Contoh: `price`, `harga`, `cost`, `biaya`, `fee`, `weight`, `berat`, `tdp`,
   `distance`, `jarak`, `duration`, `durasi`, `risk`, `risiko`, `noise`.
3. **Kata manfaat** → benefit.
   Contoh: `ram`, `storage`, `battery`, `baterai`, `speed`, `quality`,
   `kualitas`, `rating`, `warranty`, `garansi`, `safety`, `keamanan`.
4. Bila tidak ada yang cocok → **benefit** sebagai default. UI menandainya
   sebagai default, bukan menyembunyikannya.

Nama Indonesia dan Inggris sama-sama dikenali.

### 3.3 Tampilan

- Form tambah kriteria menampilkan hasil langsung saat pengguna mengetik:
  `Monthly Fee · Lower is better. A lower value gives a better score.`
- Daftar kriteria menampilkan **Higher is better** atau **Lower is better**,
  bukan huruf B/C.
- Chip saran memakai panah ↑/↓ dan tooltip yang sama.
- Pengguna tetap bisa mengganti nama kriteria. Aplikasi akan mengklasifikasi
  ulang dari nama baru.

### 3.4 Kriteria yang sudah disarankan

Kriteria bawaan tetap punya tipe dari data sumber. Tipe itu harus konsisten
dengan classifier:

- Price, Weight, TDP, Distance, Preparation Time → cost.
- RAM, Storage, Battery, Camera, Rating, Quality, Safety → benefit.

`SawInputBuilder` memakai `CriterionClassifier` untuk semua kriteria, sehingga
kriteria baru dan kriteria lama mengikuti aturan yang sama. Parameter opsional
`criterionTypes` tersedia bila suatu saat tipe perlu dikirim eksplisit dari
data sumber.

### 3.5 Batasan

Nama yang sangat umum dan ambigu, misalnya `Duration`, dipetakan ke cost
(waktu lebih pendek lebih baik). Bila nama kriteria tidak mengandung kata kunci
apa pun, aplikasi memakai benefit dan menampilkan label default. Ini adalah
pilihan yang terlihat, bukan nilai tersembunyi.

---

## 4. Penjelasan Hasil: Template, AI, Prepared

### 4.1 Tidak ada tombol

Penjelasan adalah bagian dari hasil, bukan aksi terpisah. Karena itu tombol
**Generate AI Explanation** dan tab Prepared/AI dihapus.

Alur:

```
Hasil SAW siap
      │
      ▼
Buat signature prioritas
      │
      ▼
Cari template di database ── cocok ──► pakai teks template (0 token)
      │
      tidak cocok
      ▼
AI dikonfigurasi? ── ya ──► panggil AI otomatis ──► tampilkan teks AI
      │
      tidak / gagal
      ▼
Teks prepared dari angka SAW (0 token)
```

Penjelasan mulai disiapkan saat layar **Decision Results** terbuka, bukan saat
pengguna membuka Detailed Analysis. Hasilnya disimpan di cache proses, jadi
membuka ulang layar tidak memanggil AI lagi.

### 4.2 Signature prioritas

Template dicocokkan dengan:

```
subcategory + priority_signature
```

`priority_signature` berisi:

- prioritas yang diisi pengguna sendiri (persen, 0–100),
- nama kriteria memakai id yang sama dengan `SawInputBuilder.criterionId`
  (huruf kecil, spasi menjadi `_`),
- diurutkan menurut nama kriteria.

Contoh set prioritas default Laptop:

```
Price 25, RAM 20, Storage 20, Processor 20, Battery 10, Weight 5
```

Signature:

```
battery=10|price=25|processor=20|ram=20|storage=20|weight=5
```

Signature memakai prioritas pengguna, **bukan** bobot hasil normalisasi.
Alasannya: bila satu kriteria tidak punya angka (mis. Processor), kriteria itu
keluar dari hitungan dan bobotnya dibagi ulang. Bila signature memakai bobot
hasil normalisasi, setiap variasi data akan mengubah signature dan template
tidak pernah cocok. Dengan prioritas pengguna, template tetap cocok selama
pengguna tidak mengubah prioritas. Teks template tetap akurat karena angkanya
diisi dari hasil SAW lewat placeholder.

Nama opsi tidak masuk signature. Dengan begitu satu template bisa dipakai
untuk opsi yang berbeda, selama set prioritasnya sama. Angka opsi diisi ke
placeholder saat runtime.

### 4.3 Placeholder template

Template **tidak boleh** berisi angka tetap atau cerita yang dikarang. Teks
hanya boleh memakai placeholder berikut:

| Placeholder | Isi |
|---|---|
| `{{top}}` | nama opsi peringkat 1 |
| `{{top_score}}` | skor SAW peringkat 1 (0–100) |
| `{{runner_up}}` | nama peringkat 2 |
| `{{runner_up_score}}` | skor peringkat 2 |
| `{{summary}}` | ringkasan prepared dari angka SAW |
| `{{head_to_head}}` | perbandingan peringkat 1 dan 2 |
| `{{key_insight}}` | kriteria penentu |
| `{{excluded_note}}` | daftar kriteria Not scored |
| `{{other_option}}` | opsi lain pertama |
| `{{other_score}}` | skornya |
| `{{other_gap}}` | selisih skornya |
| `{{other_criterion}}` | kriteria dengan selisih terbesar |
| `{{other_criterion_gap}}` | besar selisih kriteria itu |

Bila template memakai placeholder yang tidak dikenal, template dianggap tidak
valid dan aplikasi lanjut ke AI/prepared. Dengan cara ini teks template tidak
bisa berbeda dari angka hasil hitung.

### 4.4 Tabel database

Migration, dua file:

- `supabase/migrations/20261212000000_decision_explanation_templates.sql`
  membuat tabel, index, dan RLS.
- `supabase/migrations/20261213000000_seed_decision_explanation_templates.sql`
  mengisi 18 baris template.

File pertama sudah pernah dijalankan ke database remote. Supabase mencatat
setiap versi migration yang sudah jalan dan tidak menjalankannya lagi. Karena
itu, perubahan isi template harus lewat file migration baru, bukan dengan
mengubah file lama.

Tabel:

```sql
create table public.decision_explanation_templates (
  id bigint generated by default as identity primary key,
  subcategory text not null,
  priority_signature text not null,
  explanation text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
```

Aturan akses:

- `authenticated`: hanya `select`.
- `service_role`: boleh menulis.
- Tidak ada data pribadi di tabel ini.

Template awal yang disediakan migration: **satu template untuk setiap
subkategori di ketiga kategori**, memakai set prioritas default aplikasi.

| Kategori | Subkategori |
|---|---|
| Technology | Laptop, Smartphone, Tablet, Monitor, Gaming PC, Processor, Graphics Card |
| Education | Course, Certification, Bootcamp, University, Training Program |
| Fashion | Dress, Shoes, Accessories, Bags, Jewelry, Outerwear |

Jumlahnya 18 baris. Signature tiap baris dihitung dari
`SubcategoryDefaults.prioritiesBySubcategory`, jadi
subkategori yang prioritas defaultnya dipakai akan memakai template tanpa
memanggil AI.

Menambah template baru (lewat SQL/service role):

```sql
insert into public.decision_explanation_templates (
  subcategory,
  priority_signature,
  explanation
)
values (
  'laptop',
  'battery=10|price=25|processor=20|ram=20|storage=20|weight=5',
  '{{summary}} {{head_to_head}} {{key_insight}}'
)
on conflict do nothing;
```

Catatan: signature harus sama persis. Bila pengguna mengubah satu prioritas,
template tidak cocok dan AI akan dipakai. Ini disengaja supaya teks template
tidak menjelaskan prioritas yang berbeda.

### 4.5 Cache

`DecisionExplanationService` menyimpan hasil di cache proses dengan kunci:

```
subcategory | signature | nama + skor semua opsi
```

Tujuan:

- membuka ulang hasil yang sama tidak memanggil AI lagi,
- hasil What-If tidak memakai teks hasil asli,
- hasil dengan opsi berbeda tidak memakai teks yang salah.

Cache hilang saat aplikasi ditutup. Tidak ada tulisan AI ke database.

### 4.6 Cara tester melihat apakah AI dipakai

Ada dua cara untuk memastikan penjelasan dibuat oleh template, AI, atau teks
prepared dari angka SAW. Layar Detailed Analysis tidak menampilkan label sumber
apa pun, supaya tampilan pengguna tetap bersih.

1. **Log konsol** dari `DecisionExplanationService` (terlihat di `flutter run`):

   ```
   [explanation] no saved template. subcategory=Laptop signature=battery=10|price=25|processor=20|ram=20|storage=20|weight=5 ai=on
   [explanation] generated by AI. signature=battery=10|price=25|...
   ```

   Baris pertama selalu muncul saat template tidak ditemukan. Baris kedua hanya
   muncul bila AI berhasil. Jadi:
   - hanya baris pertama, tanpa baris kedua → teks prepared,
   - tanpa baris pertama sama sekali → template database dipakai.

2. **Sisi server AI.** Jalankan server tiruan seperti di §8.4, atau buka
   dashboard provider. Bila tidak ada permintaan yang masuk, teks tidak berasal
   dari AI.

Untuk uji cepat kedua jalur:

- **Jalur template:** buka keputusan dengan prioritas default subkategori yang
  sudah ada di tabel (mis. Laptop 25/20/20/20/10/5). Konsol tidak menampilkan
  `[explanation] no saved template`, dan tidak ada permintaan ke server AI.
- **Jalur AI:** ubah satu prioritas (mis. Price 30) atau pilih kriteria lain,
  sehingga signature tidak cocok. Konsol menampilkan
  `[explanation] generated by AI`, dan server AI menerima satu permintaan.

---

## 5. Cara Kerja AI

### 5.1 Konfigurasi dan keamanan API key

Aplikasi **tidak** menyimpan API key provider dan **tidak** memanggil provider
AI secara langsung. Semua panggilan AI lewat Supabase Edge Function
`ai-proxy`:

```
Aplikasi Flutter ──(token login pengguna)──► Supabase Edge Function ai-proxy
                                                     │
                                                     │ API key dari secret server
                                                     ▼
                                              Provider AI (SumoPad)
```

API key (`AI_API_KEY`) dan base URL provider (`AI_API_BASE_URL`) hanya ada di
server sebagai secret Supabase. Aplikasi hanya tahu URL publik proxy
`https://<project-ref>.supabase.co/functions/v1/ai-proxy`, yang tidak rahasia.

Jangan pernah mengirim `AI_API_KEY` lewat `--dart-define`,
`--dart-define-from-file`, atau menaruhnya di kode aplikasi. Nilai yang masuk
ke build aplikasi bisa diambil pengguna dengan membongkar aplikasi. File
`.env.example` sekarang hanya berisi petunjuk, bukan key.

**Langkah setup server (dilakukan developer, sekali):**

```bash
# 1. Rotasi key lama bila pernah terlihat orang lain, lalu set secret baru:
supabase secrets set \
  --project-ref mwthzxveegbjpiujolzb \
  AI_API_KEY=sk-xxxx \
  AI_API_BASE_URL=https://ai.sumopod.com/v1 \
  AI_MODEL=deepseek-v4-flash

# 2. Deploy function:
supabase functions deploy ai-proxy --project-ref mwthzxveegbjpiujolzb

# 3. (Opsional, ada di migration) batas harian per pengguna:
supabase db push --remote=mwthzxveegbjpiujolzb
```

Dengan `config.toml` (`[functions.ai-proxy] verify_jwt = false`), function
memeriksa sendiri token login pengguna lewat Supabase Auth. Tamu dan sesi
anonim ditolak (HTTP 401). Batas pemakaian: 10 permintaan per menit per
pengguna dan 40 per hari per pengguna (ubah lewat secret `AI_DAILY_LIMIT`).
Bila migration `20261223000000_ai_usage_rate_limit.sql` belum diterapkan,
batas harian memakai memori function sebagai cadangan.

Prompt, nama model, `temperature`, dan `max_tokens` dibuat di server. Aplikasi
hanya mengirim data terstruktur (`task: suggest` atau `task: explain`), jadi
function tidak bisa dipakai sebagai gerbang chat bebas. Pesan error provider
tidak diteruskan ke pengguna.

Menjalankan aplikasi tidak butuh flag AI lagi:

```bash
flutter run
```

Tanpa sesi login, AI Suggestion meminta pengguna masuk, dan penjelasan SAW
memakai template/prepared. Aplikasi tetap berjalan.

#### Contoh: Sumopod

Base URL Sumopod adalah `https://ai.sumopod.com/v1`, **bukan**
`https://api-services.sumopod.com`. Nilai ini disimpan di secret server
`AI_API_BASE_URL`, bukan di aplikasi.

### 5.2 Isi permintaan

`AiAnalysisService` mengirim ke proxy:

- `task: explain`,
- kategori, subkategori, nama opsi teratas, dan bahasa (`indonesian`),
- daftar baris hasil SAW (nilai mentah, normalized, bobot, kontribusi poin).

Server lalu membangun pesan sistem dan pesan pengguna berikut:

> Why is Option A recommended, and why were the other options not recommended?

Aturan di prompt:

- pakai hanya angka yang diberikan,
- jangan mengarang spesifikasi atau harga,
- jelaskan kriteria terkuat pemenang dan di mana opsi lain kehilangan poin,
- maksimal 4 paragraf,
- sebutkan bahwa ini penjelasan hasil SAW, bukan hitungan baru.

Batas waktu permintaan 30 detik. Bila gagal, teks prepared dipakai dan
alasannya dicatat di log konsol, bukan di layar.

### 5.3 Mengapa token lebih hemat

- Template dicek lebih dulu. Bila cocok, tidak ada panggilan AI.
- AI hanya dipanggil sekali per hasil (cache proses).
- Tidak ada tombol yang bisa ditekan berulang kali.
- Kriteria yang tidak punya angka tidak dikirim sebagai nilai palsu.
- Prompt dibatasi 700 token keluaran.

Template adalah cara utama menghemat token. AI adalah cadangan untuk set
prioritas yang belum punya template.

---

## 6. Implementasi Sebelumnya yang Tetap Dipakai

Perubahan pada dokumen ini tidak menghapus pekerjaan sebelumnya:

- **Edge function `calculate-saw`** menerima matriks, bobot, dan tipe kriteria,
  lalu mengembalikan ranking, normalisasi, dan kontribusi. Function ini belum
  di-deploy pada project saat dokumen ini ditulis. Aplikasi memakai fallback
  lokal dengan rumus yang sama.
- **Loading hasil** menunggu perhitungan SAW siap. Tombol Decision Results baru
  aktif setelah hasil tersedia.
- **Result Screen** menampilkan skor 0–100 dari hasil SAW, bukan angka karangan.
- **Comparison Screen** memakai data SAW dan tabelnya responsif.
- **Detailed Analysis** memakai breakdown SAW dan penjelasan prepared yang
  dihitung dari angka, bukan template prosa di database.
- **What-If** memakai matriks asli dan bobot baru, lalu menampilkan ranking
  hasil simulasi.
- **Verifikasi harga** hanya memberi status `verified` untuk domain official
  store merek.

Yang berubah pada iterasi ini:

1. Pilihan Benefit/Cost dihapus dari UI dan diganti classifier otomatis.
2. Tombol/tab AI dihapus; penjelasan dibuat otomatis setelah hasil SAW.
3. Template database dicek lebih dulu untuk menghemat token.
4. Penjelasan hasil bisa berubah otomatis di Detailed Analysis saat template/AI
   selesai, tanpa memanggil ulang AI.

---

## 7. File Implementasi

| File | Peran |
|---|---|
| `lib/features/decision_engine/domain/services/saw_input_builder.dart` | Membangun matriks, parsing angka, normalisasi bobot, memakai classifier |
| `lib/features/criteria_selection/domain/services/criterion_classifier.dart` | Aturan otomatis cost/benefit dari nama kriteria |
| `lib/features/criteria_selection/domain/entities/criterion.dart` | Entity kriteria + label arah |
| `lib/features/criteria_selection/presentation/providers/criteria_provider.dart` | Menambah kriteria custom dengan tipe otomatis |
| `lib/screens/user/decision/criteria_selection_screen.dart` | Form kriteria tanpa pilihan Benefit/Cost |
| `lib/screens/user/decision/create_decision_screen.dart` | Menampilkan arah kriteria dan preview saat menambah kriteria |
| `lib/features/decision_engine/data/services/decision_explanation_service.dart` | Urutan template → AI → prepared, signature, cache |
| `lib/features/decision_engine/data/services/ai_analysis_service.dart` | Panggilan HTTP ke proxy AI Supabase |
| `lib/features/decision_engine/domain/entities/decision_explanation.dart` | Entity penjelasan + sumber + status |
| `lib/features/decision_engine/domain/repositories/decision_explanation_template_repository.dart` | Interface pencarian template |
| `lib/features/decision_engine/data/repositories/supabase_decision_explanation_template_repository.dart` | Query tabel template |
| `lib/screens/user/decision/result_screen.dart` | Menyiapkan penjelasan otomatis setelah hasil tampil |
| `lib/screens/user/decision/detail_analysis_screen.dart` | Menampilkan penjelasan tanpa tombol AI |
| `lib/app.dart` | Provider repository template |
| `lib/core/config/ai_config.dart` | URL proxy AI dan token sesi pengguna; tanpa API key |
| `lib/core/config/supabase_config.dart` | URL dan publishable key Supabase (bukan rahasia) |
| `supabase/functions/ai-proxy/index.ts` | Edge function proxy AI: verifikasi login, batas pemakaian, prompt, API key di server |
| `supabase/migrations/20261223000000_ai_usage_rate_limit.sql` | Tabel kuota harian AI + RPC (belum diterapkan ke remote) |
| `test/ai_security_test.dart` | Memindai kode aplikasi: tanpa API key, URL provider, atau endpoint chat langsung |
| `test/ai_security_build_test.dart` | Memindai hasil build Flutter: tanpa key, URL provider, atau endpoint chat langsung |
| `supabase/functions/ai-proxy/index_test.ts` | Uji HTTP function lokal: 401 tanpa token, tolak token salah/anonim, key hanya di server |
| `supabase/migrations/20261212000000_decision_explanation_templates.sql` | Tabel template + RLS |
| `supabase/migrations/20261213000000_seed_decision_explanation_templates.sql` | 18 baris template, satu per subkategori |
| `test/criterion_classifier_test.dart` | Test classifier + tipe di matriks SAW |
| `test/decision_explanation_service_test.dart` | Test template menang, AI otomatis, fallback prepared |
| `lib/features/criteria_selection/domain/services/subcategory_defaults.dart` | Kriteria dan prioritas default tiap subkategori, satu sumber untuk layar dan test |
| `test/template_signature_test.dart` | Membaca migration dan memastikan 18 signature sama dengan prioritas default |
| `test/ai_analysis_live_test.dart` | Test HTTP sungguhan ke provider/mock; di-skip tanpa `--dart-define` |

---

## 8. Cara Menjalankan

### 8.1 Migration template

Migration belum diterapkan ke database remote saat dokumen ini ditulis.
Jalankan dari root project:

```bash
npm run migrate -- --yes
```

Perintah ini mengubah database. Jalankan hanya setelah disetujui.

### 8.2 Aplikasi dengan AI

Setelah secret dan edge function `ai-proxy` di-deploy (lihat 5.1), jalankan
aplikasi seperti biasa tanpa flag AI:

```bash
cd mychoice_app
flutter run
```

Pengguna harus login untuk memakai fitur AI. Tamu tetap bisa memakai
template/prepared.

### 8.3 Tanpa AI

```bash
flutter run
```

Alur tetap berjalan. Penjelasan memakai template (bila migration sudah
diterapkan) atau prepared.

### 8.4 Verifikasi jalur AI tanpa kunci provider

Bila belum ada kunci provider, jalur AI bisa diuji dengan server mock yang
kompatibel dengan OpenAI. Server ini hanya untuk uji lokal.

1. Buat server mock di folder sementara, bukan di dalam project:

   ```js
   // server.js
   const http = require('http');
   const fs = require('fs');
   const capture = process.env.MOCK_AI_CAPTURE || '';
   const port = Number(process.env.MOCK_AI_PORT || 8799);

   http.createServer((req, res) => {
     let raw = '';
     req.on('data', (c) => (raw += c));
     req.on('end', () => {
       if (capture) {
         fs.writeFileSync(capture, JSON.stringify({
           method: req.method,
           path: req.url,
           authorization: req.headers['authorization'] || '',
           body: JSON.parse(raw),
         }, null, 2));
       }
       res.writeHead(200, { 'Content-Type': 'application/json' });
       res.end(JSON.stringify({
         choices: [{ message: { role: 'assistant',
           content: 'Mock AI answer that explains the SAW result.' } }],
       }));
     });
   }).listen(port, '127.0.0.1', () => console.log('ready'));
   ```

2. Jalankan server:

   ```bash
   MOCK_AI_CAPTURE="$TEMP/mychoice_mock_ai/capture.json" node server.js
   ```

3. Jalankan test AI dengan `--dart-define` (ganti path capture sesuai OS):

   ```bash
   cd mychoice_app
   flutter test test/ai_analysis_live_test.dart \
     --dart-define=AI_PROXY_URL=http://127.0.0.1:8799/ai-proxy \
     --dart-define=AI_ACCESS_TOKEN=test-token
   ```

4. Periksa `capture.json` untuk melihat request yang benar-benar dikirim.

Test ini di-skip bila `--dart-define` tidak ada, jadi `flutter test` biasa
tetap lulus.

---

## 9. Verifikasi

### 9.1 Analisis kode

`flutter analyze lib test` selesai dengan satu warning lama (exit code 1
karena warning ini; tidak ada error baru):

```
warning - The declaration 'premiumRoute' isn't referenced
lib/core/routes/app_routes.dart:43:17
```

Tidak ada error baru dari perubahan ini.

### 9.2 Test

`flutter test` lulus **174 test**, 2 test di-skip (test AI live, lihat 9.4).

`test/template_signature_test.dart` membaca migration template dan gagal bila
salah satu dari 18 signature tidak sama dengan prioritas default di
`SubcategoryDefaults`. Jadi bila prioritas default diubah tanpa memperbarui
migration, test langsung memberi tahu, bukan template diam-diam tidak pernah
cocok.
Test baru mencakup:

- Price, Weight, TDP, Distance, Tuition Cost → cost.
- Battery, RAM, Quality, Warranty → benefit.
- `Weight Capacity` → benefit, `Response Time` → cost.
- Nama Indonesia: Harga, Berat, Kualitas, Daya Tahan Baterai.
- Kriteria tak dikenal → benefit dengan label default.
- `SawInputBuilder` memakai tipe otomatis dan mengecualikan Processor tanpa
  angka.
- Template database dipakai dan AI **tidak** dipanggil.
- Tanpa template, AI dipanggil otomatis.
- AI gagal → prepared dipakai.
- Signature prioritas stabil.

### 9.3 Build

`flutter build web` berhasil.

### 9.4 Verifikasi jalur AI setelah proxy

Pengujian keamanan yang tersedia:

1. **Kode aplikasi** — `flutter test test/ai_security_test.dart`:
   - tidak ada `AI_API_KEY`, `AI_API_BASE_URL`, `AI_MODEL`, host provider,
     `chat/completions`, atau pola key `sk-...` di kode Dart aplikasi,
   - aplikasi hanya membaca `AI_PROXY_URL` dari environment build,
   - service AI hanya mengirim request ke `_proxyUrl`,
   - `.env.example` tidak berisi key/URL provider.
2. **Build aplikasi** — test memindai isi `build/web` dan gagal bila ada key,
   URL provider, atau endpoint chat langsung. Untuk membuktikan nilai
   `--dart-define` tidak ikut masuk build, build dengan canary lalu pindai:

   ```bash
   flutter build web \
     --dart-define=AI_API_KEY=sk-CANARY1234567890abcdef \
     --dart-define=AI_API_BASE_URL=https://ai.sumopod.com/v1 \
     --dart-define=AI_MODEL=canary-model
   AI_BUILD_CANARY=sk-CANARY1234567890abcdef flutter test test/ai_security_build_test.dart
   ```

   Hasil di mesin ini: build berhasil dan scan lulus. Build Android/iOS belum
   diuji dengan canary; scan kode sumber berlaku untuk semua platform.
3. **Endpoint proxy** — `npx deno test --allow-net --allow-env --allow-run supabase/functions/ai-proxy/index_test.ts`:
   test menjalankan `index.ts` sungguhan di port lokal dengan mock Supabase
   Auth/RPC dan mock provider. Hasil: 7 langkah lulus, mencakup:
   - POST tanpa `Authorization` → 401, provider dan Supabase Auth tidak dipanggil,
   - token non-Bearer/kosong → 401,
   - token Supabase tidak valid → 401, provider tidak dipanggil,
   - sesi anonim → 401, provider tidak dipanggil,
   - task tak dikenal → 400, provider tidak dipanggil,
   - request valid → 200; provider menerima key server, model/prompt dari
     server; field `model`, `max_tokens`, `messages` dari client diabaikan;
     respons tidak berisi key atau URL provider,
   - task `explain` dengan `indonesian: true` meminta jawaban bahasa Indonesia.

Yang **belum** diverifikasi di mesin ini:

- deploy edge function `ai-proxy` dan secret Supabase (butuh akses project),
- provider AI nyata lewat proxy,
- migration kuota AI di database remote,
- tampilan visual layar di perangkat/emulator.

---

## 10. Batasan dan Langkah Berikutnya

1. Terapkan migration template agar jalur "template tanpa token" aktif di
   database remote.
2. Deploy edge function `calculate-saw` bila ingin hitungan backend dipakai.
3. Set secret `AI_API_KEY` di Supabase (jangan di aplikasi), deploy `ai-proxy`, lalu uji provider nyata.
4. Cek tampilan di perangkat: form kriteria, label arah, dan Detailed Analysis.
5. Tambah template untuk set prioritas yang sering dipakai. Setiap template
   menghemat satu panggilan AI.
6. Bila nama kriteria baru sering tidak dikenali, tambahkan kata kunci ke
   `CriterionClassifier`. Jangan menambah angka atau teks yang dikarang.
