# DOKUMEN OPERASI APLIKASI

> **Dokumen Checklist Operasi & Pengujian Secara Menyeluruh**  
> Aplikasi: [Nama Aplikasi Anda]  
> Versi Dokumen: 1.0  
> Tanggal: [Tanggal Pembuatan]  
> Status: Draft / Untuk Direview  
> Pemilik Dokumen: [Nama Tim / PIC Operasi]

---

## 1. PENDAHULUAN

Dokumen ini berisi daftar tugas operasional yang perlu dilakukan saat aplikasi memasuki tahap **Operations**. Tujuannya adalah memastikan aplikasi siap digunakan secara produksi, stabil, aman, dan dapat dipelihara.

Dokumen ini mencakup:
1. Daftar tugas operasional secara keseluruhan (satu persatu).
2. Pengujian endpoint.
3. Validasi response.
4. Pencatatan bug.
5. Regresi test awal.
6. Pengujian proses keputusan.
7. Onboarding.
8. User management.

> **Catatan:** Bagian-bagian yang diberi tanda `[...]` harus diisi/disesuaikan sesuai kebutuhan aplikasi Anda.

---

## 2. RUANG LINGKUP & TUJUAN

| No | Aspek | Tujuan Operasi |
|:--:|-------|----------------|
| 1 | Ketersediaan | Aplikasi dapat diakses oleh pengguna tanpa gangguan signifikan. |
| 2 | Keamanan | Data pengguna dan endpoint terlindungi dari akses tidak sah. |
| 3 | Kinerja | Respons endpoint dalam batas waktu yang dapat diterima. |
| 4 | Keandalan | Fitur berjalan sesuai spesifikasi, termasuk proses keputusan bisnis. |
| 5 | Pengguna | Proses onboarding dan manajemen pengguna berjalan lancar. |
| 6 | Pemeliharaan | Ada dokumentasi, pencatatan bug, dan regresi test untuk rilis ke depan. |

---

## 3. METODE PENILAIAN & PRIORITAS

| Prioritas | Keterangan | Contoh Aksi |
|-----------|------------|-------------|
| **P1 - Kritikal** | Harus selesai sebelum launch produksi. Jika gagal, aplikasi tidak dapat diakses atau data bocor. | Pengujian endpoint utama, autentikasi, backup database. |
| **P2 - Tinggi** | Harus selesai dalam 1-2 minggu setelah launch. | Validasi response lengkap, regresi test awal, onboarding user. |
| **P3 - Sedang** | Diselesaikan dalam 1 bulan setelah launch. | Dokumentasi SOP, monitoring lanjutan, optimisasi kinerja. |
| **P4 - Rendah** | Perbaikan bertahap / backlog. | UI minor, laporan tambahan. |

**Status tugas:** `Belum Mulai` | `Sedang Berjalan` | `Selesai` | `Ditolak / Tidak Relevan`

---

## 4. DAFTAR TUGAS OPERASI SECARA KESELURUHAN

Berikut adalah daftar tugas operasional yang perlu dilakukan, dibagi per kategori. Setiap tugas listed satu persatu.

### 4.1 Infrastruktur & Deployment

| ID | Tugas | Kategori | Prioritas | PIC | Status | Catatan |
|:--:|-------|----------|-----------|-----|--------|---------|
| OPS-01 | Konfigurasi server produksi (web server, app server, database) | Infrastruktur | P1 | DevOps | | |
| OPS-02 | Setup CI/CD pipeline (build, test, deploy otomatis) | Infrastruktur | P1 | DevOps | | |
| OPS-03 | Konfigurasi domain dan SSL/TLS (HTTPS) | Infrastruktur | P1 | DevOps | | |
| OPS-04 | Pengaturan environment variables (API key, DB URL, secret) | Keamanan | P1 | Backend | | |
| OPS-05 | Membuat staging environment yang mirror produksi | Infrastruktur | P2 | DevOps | | |
| OPS-06 | Dokumentasi proses deployment rollback | Operasi | P2 | DevOps | | |
| OPS-07 | Pengaturan rate limiting / throttling pada API | Keamanan | P2 | Backend | | |

### 4.2 Keamanan & Autentikasi

| ID | Tugas | Kategori | Prioritas | PIC | Status | Catatan |
|:--:|-------|----------|-----------|-----|--------|---------|
| SEC-01 | Implementasi autentikasi (login / logout / register) | Keamanan | P1 | Backend | | |
| SEC-02 | Implementasi otorisasi berbasis role (RBAC) | Keamanan | P1 | Backend | | |
| SEC-03 | Hashing password (bcrypt / argon2 / serupa) | Keamanan | P1 | Backend | | |
| SEC-04 | Token management (JWT / session / refresh token) | Keamanan | P1 | Backend | | |
| SEC-05 | Validasi input dan sanitasi (mencegah SQL injection, XSS) | Keamanan | P1 | Backend | | |
| SEC-06 | Audit log untuk aksi kritis (create, update, delete, login) | Keamanan | P2 | Backend | | |
| SEC-07 | Penetration testing awal pada endpoint publik | Keamanan | P2 | QA / Security | | |

### 4.3 Monitoring & Observability

| ID | Tugas | Kategori | Prioritas | PIC | Status | Catatan |
|:--:|-------|----------|-----------|-----|--------|---------|
| MON-01 | Setup logging terpusat (error log, access log) | Monitoring | P1 | DevOps | | |
| MON-02 | Setup monitoring uptime / health check endpoint | Monitoring | P1 | DevOps | | |
| MON-03 | Alerting saat aplikasi down atau error rate tinggi | Monitoring | P1 | DevOps | | |
| MON-04 | Setup metrik kinerja (response time, throughput, error rate) | Monitoring | P2 | Backend | | |
| MON-05 | Dashboard monitoring untuk tim operasional | Monitoring | P3 | DevOps | | |

### 4.4 Backup & Disaster Recovery

| ID | Tugas | Kategori | Prioritas | PIC | Status | Catatan |
|:--:|-------|----------|-----------|-----|--------|---------|
| DR-01 | Jadwal backup database otomatis (harian / mingguan) | DR | P1 | DevOps | | |
| DR-02 | Uji coba restore backup dari file backup | DR | P1 | DevOps | | |
| DR-03 | Dokumentasi prosedur disaster recovery (RTO dan RPO) | DR | P2 | DevOps | | |
| DR-04 | Backup file statis / upload (gambar, dokumen, dll.) | DR | P2 | DevOps | | |

### 4.5 Dokumentasi & SOP

| ID | Tugas | Kategori | Prioritas | PIC | Status | Catatan |
|:--:|-------|----------|-----------|-----|--------|---------|
| DOC-01 | Dokumentasi API (Postman collection / Swagger / OpenAPI) | Dokumentasi | P1 | Backend | | |
| DOC-02 | SOP operasional harian (checklist pagi / sore) | Dokumentasi | P2 | Operasi | | |
| DOC-03 | Panduan troubleshooting umum (error code dan solusi) | Dokumentasi | P2 | Support | | |
| DOC-04 | Kontak escalasi (dev, infra, vendor, pihak ketiga) | Dokumentasi | P2 | Operasi | | |

### 4.6 Komunikasi & Support

| ID | Tugas | Kategori | Prioritas | PIC | Status | Catatan |
|:--:|-------|----------|-----------|-----|--------|---------|
| SUP-01 | Saluran laporan bug / fitur (issue tracker, email, form) | Support | P1 | QA / Support | | |
| SUP-02 | SLA waktu tanggapi laporan pengguna | Support | P2 | Support | | |
| SUP-03 | FAQ dan panduan pengguna (user guide) | Support | P3 | Produk | | |

---

## 5. PENGUJIAN ENDPOINT

Bagian ini berisi checklist pengujian setiap endpoint aplikasi. Isi daftar endpoint berikut sesuai dengan aplikasi Anda.

### 5.1 Daftar Endpoint yang Harus Diuji

| No | Method | Endpoint | Deskripsi | Auth Req? | Status Code Sukses | Status Pengujian | Catatan |
|:--:|:------:|----------|-----------|-----------|:------------------:|:----------------:|---------|
| 1 | `POST` | `/api/auth/login` | Autentikasi pengguna | Tidak | `200` | | |
| 2 | `POST` | `/api/auth/register` | Pendaftaran pengguna baru | Tidak | `201` | | |
| 3 | `GET` | `/api/users/me` | Profil pengguna yang login | Ya | `200` | | |
| 4 | `PUT` | `/api/users/me` | Update profil sendiri | Ya | `200` | | |
| 5 | `GET` | `/api/users` | List semua pengguna | Ya (Admin) | `200` | | |
| 6 | `GET` | `/api/users/{id}` | Detail pengguna by ID | Ya (Admin) | `200` | | |
| 7 | `PUT` | `/api/users/{id}` | Update pengguna by ID | Ya (Admin) | `200` | | |
| 8 | `DELETE` | `/api/users/{id}` | Nonaktifkan / hapus pengguna | Ya (Admin) | `204` | | |
| 9 | `POST` | `/api/decision` | Proses keputusan bisnis | Ya | `200` | | |
| 10 | `GET` | `/api/decision/{id}` | Hasil keputusan | Ya | `200` | | |
| ... | ... | ... | ... | ... | ... | ... | |

> Tambahkan baris di atas sesuai jumlah endpoint aplikasi Anda.

### 5.2 Skema Pengujian per Endpoint

Untuk setiap endpoint, lakukan pengujian berikut:

| Uji | Deskripsi | Hasil Harapan | Status |
|-----|-----------|---------------|--------|
| Positif | Request dengan data valid dan autentikasi benar | `200 OK` / `201 Created`, data sesuai | |
| Negatif - Auth | Request tanpa token / token kadaluarsa | `401 Unauthorized` | |
| Negatif - Akses | User tanpa role yang cukup mengakses endpoint admin | `403 Forbidden` | |
| Negatif - Validasi | Request dengan body / parameter invalid | `400 Bad Request` dengan pesan error | |
| Negatif - Not Found | Request ID yang tidak ada di database | `404 Not Found` | |
| Server Error | Simulasi kegagalan database / server | `500 Internal Server Error` (ditetangani graceful) | |
| Batas Waktu | Respons harus lebih cepat dari threshold (mis. < 2 detik) | < threshold | |

---

## 6. VALIDASI RESPONSE

Setiap response dari endpoint harus divalidasi berdasarkan kriteria berikut.

### 6.1 Format Response Standar

```json
{
  "success": true,
  "data": { ... },
  "message": "Operasi berhasil",
  "timestamp": "2026-11-30T08:00:00Z",
  "request_id": "abc-123-xyz"
}
```

Untuk error:
```json
{
  "success": false,
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Email sudah terdaftar",
    "details": { "email": ["Email telah digunakan"] }
  },
  "timestamp": "..."
}
```

### 6.2 Checklist Validasi Response

| No | Aspek Validasi | Kriteria | Status | Catatan |
|:--:|----------------|----------|--------|---------|
| V-01 | Status Code | Sesuai dengan hasil yang diharapkan (200, 201, 204, 400, 401, 403, 404, 500) | | |
| V-02 | Header `Content-Type` | `application/json` | | |
| V-03 | Body JSON | Valid JSON, dapat di-parse | | |
| V-04 | Field `success` | Boolean, benar untuk sukses / salah untuk error | | |
| V-05 | Field `data` | Tersedia untuk response sukses, sesuai skema | | |
| V-06 | Field `error` | Tersedia untuk response gagal, dengan `code` dan `message` | | |
| V-07 | Waktu Respons | < 2000 ms (sesuaikan SLA aplikasi) | | |
| V-08 | Header Keamanan | Tidak menampilkan informasi sensitif (stack trace, versi server terlalu detail) | | |
| V-09 | Pesan Error | Bahasa yang mudah dimengerti pengguna, tidak bocor struktur internal | | |
| V-10 | Konsistensi | Format response sama untuk semua endpoint | | |

---

## 7. PENCATATAN BUG

Pengujian operasional akan menghasilkan laporan bug. Gunakan template dan workflow berikut.

### 7.1 Template Laporan Bug

| Field | Isian |
|-------|-------|
| **ID Bug** | [BUG-001] |
| **Judul** | [Ringkas, mis. Login gagal saat email menggunakan huruf besar] |
| **Deskripsi** | [Detail singkat tentang masalah] |
| **Langkah Reproduksi** | 1. ... 2. ... 3. ... |
| **Hasil Harapan** | [Apa yang seharusnya terjadi] |
| **Hasil Aktual** | [Apa yang sebenarnya terjadi] |
| **Lokasi / Endpoint** | [Mis. `POST /api/auth/login`] |
| **Severity** | [Kritikal / Tinggi / Sedang / Rendah] |
| **Prioritas** | [P1 / P2 / P3 / P4] |
| **Environment** | [Staging / Produksi / Lokal] |
| **Pelapor** | [Nama] |
| **Tanggal Ditemukan** | [Tanggal] |
| **Status** | [Open / In Progress / Fixed / Verified / Closed / Reopened] |
| **PIC Perbaikan** | [Nama developer] |
| **Versi Fix** | [Versi aplikasi] |
| **Lampiran** | [Screenshot, log, video] |

### 7.2 Klasifikasi Severity

| Level | Definisi | Contoh |
|-------|----------|--------|
| **Kritikal** | Aplikasi tidak bisa diakses, data bocor, atau fitur utama total rusak | Tidak bisa login, database rusak |
| **Tinggi** | Fitur utama berfungsi namun dengan gangguan besar | Endpoint penting error 500 secara intermiten |
| **Sedang** | Fitur sekunder rusak, ada workaround | Export PDF gagal, tapi data bisa dilihat |
| **Rendah** | Kosmetik / typo / pengurangan kinerja ringan | Warna tombol tidak sesuai, teks typo |

### 7.3 Workflow Pencatatan Bug

1. **Ditemukan** → Tester mencatat bug ke issue tracker (Jira, Trello, GitHub Issues, dll.).
2. **Direview** → Tim menentukan severity dan prioritas.
3. **Diperbaiki** → Developer mengerjakan dan mengirim fix.
4. **Diverifikasi** → Tester menguji ulang apakah bug sudah hilang.
5. **Ditutup** → Bug ditandai `Closed` jika sudah terverifikasi.
6. **Dibuka Kembali** → Jika bug masih muncul setelah fix, status kembali `Open`.

---

## 8. REGRESI TEST AWAL

Regresi test dilakukan untuk memastikan fitur yang sudah berfungsi masih berfungsi setelah perubahan atau sebelum rilis produksi.

### 8.1 Scope Regresi Test Awal

| Modul | Fitur yang Diuji | Test Case ID | Hasil | Catatan |
|-------|------------------|--------------|-------|---------|
| Autentikasi | Login, logout, register | REG-01, REG-02 | | |
| User Management | CRUD user, ubah role | REG-03, REG-04 | | |
| Proses Keputusan | Buat keputusan, lihat riwayat | REG-05, REG-06 | | |
| Onboarding | Pendaftaran awal, verifikasi email | REG-07, REG-08 | | |
| Keamanan | Akses tanpa token, akses role salah | REG-09, REG-10 | | |
| Integritas Data | Simpan, update, hapus data | REG-11, REG-12 | | |

### 8.2 Checklist Pelaksanaan Regresi

- [ ] Semua endpoint kritis diuji ulang.
- [ ] Tidak ada bug baru yang muncul (zero new critical bugs).
- [ ] Bug yang sudah diperbaiki sebelumnya tidak muncul kembali.
- [ ] Waktu respons tetap dalam batas wajar.
- [ ] Hasil regresi test dicatat dan ditandatangani oleh QA.

### 8.3 Kriteria Kelulusan Regresi Awal

- Semua test case P1 dan P2 lulus.
- Tidak ada bug severity Kritikal yang terbuka.
- Tim operasional menyetujui rilis ke produksi.

---

## 9. PENGUJIAN PROSES KEPUTUSAN

Jika aplikasi Anda memiliki fitur pengambilan keputusan (approval, workflow, rule engine, scoring, dll.), uji proses berikut.

### 9.1 Skema Pengujian Proses Keputusan

| No | Skenario | Input | Aturan / Rule | Output yang Diharapkan | Status | Catatan |
|:--:|----------|-------|---------------|------------------------|--------|---------|
| 1 | Approval otomatis | Nilai <= 100 | Auto approve | Status = `Disetujui` | | |
| 2 | Approval manual | Nilai > 100 dan < 1000 | Butuh manajer | Status = `Menunggu Persetujuan` | | |
| 3 | Ditolak | Nilai >= 1000 | Butuh direksi | Status = `Menunggu Direksi` | | |
| 4 | Role tidak berhak | User staff mengakses approval | Hanya manajer+ | `403 Forbidden` | | |
| 5 | Edge case | Nilai = 0 | Validasi minimum | Error `Nilai tidak valid` | | |

### 9.2 Checklist Pengujian

- [ ] Semua cabang decision tree / rule telah diuji.
- [ ] Boundary value (batas atas dan bawah) diuji.
- [ ] Akses berdasarkan role diuji (user yang tidak berhak tidak bisa memutuskan).
- [ ] Audit log mencatat siapa yang membuat keputusan dan kapan.
- [ ] Notifikasi terkirim ke pihak yang berwenang setelah keputusan dibuat.

---

## 10. ONBOARDING

Onboarding mencakup proses pertama kali pengguna (dan admin) menggunakan aplikasi.

### 10.1 User Onboarding (Pengguna Akhir)

| No | Langkah Onboarding | Deskripsi | Status | Catatan |
|:--:|--------------------|-----------|--------|---------|
| ON-01 | Pendaftaran akun baru | User mengisi nama, email, password | | |
| ON-02 | Verifikasi email | Email verifikasi dikirim dan diklik | | |
| ON-03 | Login pertama | User login dengan kredensial baru | | |
| ON-04 | Setup profil awal | Lengkapi data profil (telepon, alamat, dll.) | | |
| ON-05 | Panduan awal (tour) | Tampilan panduan fitur utama saat login pertama | | |
| ON-06 | Aksi pertama berhasil | User dapat melakukan aksi inti aplikasi | | |

### 10.2 Admin Onboarding

| No | Langkah | Deskripsi | Status | Catatan |
|:--:|---------|-----------|--------|---------|
| ON-10 | Buat akun admin pertama | Register atau seed admin awal | | |
| ON-11 | Konfigurasi role & permission | Tentukan siapa yang bisa mengelola user dan data | | |
| ON-12 | Import data awal (jika ada) | Migrasi data dari sistem lama | | |
| ON-13 | Setup notifikasi | Konfigurasi email / notifikasi internal | | |
| ON-14 | Uji coba end-to-end | Admin menguji seluruh alur pengguna | | |

### 10.3 Kriteria Kelulusan Onboarding

- Pengguna baru dapat register, verifikasi, dan login tanpa bantuan.
- Admin dapat mengelola pengguna dan mengonfigurasi aplikasi.
- Dokumentasi panduan onboarding tersedia untuk pengguna baru.

---

## 11. USER MANAGEMEN (PENGELOLAAN PENGGUNA)

User management mencakup seluruh siklus kehidupan pengguna dalam aplikasi.

### 11.1 Fitur User Management yang Harus Diuji

| No | Fitur | Deskripsi | Metode / Endpoint | Status | Catatan |
|:--:|-------|-----------|-------------------|--------|---------|
| UM-01 | Create User | Admin menambahkan pengguna baru | `POST /api/users` | | |
| UM-02 | Read User | Melihat daftar dan detail pengguna | `GET /api/users`, `GET /api/users/{id}` | | |
| UM-03 | Update User | Mengubah data profil / role | `PUT /api/users/{id}` | | |
| UM-04 | Deactivate / Delete | Menonaktifkan atau menghapus pengguna | `DELETE /api/users/{id}` | | |
| UM-05 | Ubah Role | Ganti role pengguna (user / admin / editor) | `PUT /api/users/{id}/role` | | |
| UM-06 | Reset Password | Admin atau user mereset password | `POST /api/auth/forgot-password` | | |
| UM-07 | Ganti Password | User mengganti password sendiri | `PUT /api/auth/change-password` | | |
| UM-08 | Aktifasi / Nonaktifasi Akun | Mengaktifkan atau menonaktifkan akses akun | `PATCH /api/users/{id}/status` | | |
| UM-09 | Audit Log | Melihat siapa mengubah data kapan | `GET /api/audit-logs` | | |
| UM-10 | Pencarian & Filter | Mencari pengguna berdasarkan nama / email / role | `GET /api/users?search=...` | | |

### 11.2 Model Role & Permission (Contoh)

| Role | Can View Users | Can Edit Users | Can Delete Users | Can Manage Decisions | Can View Audit Log |
|------|:--------------:|:--------------:|:----------------:|:--------------------:|:------------------:|
| Super Admin | ✅ | ✅ | ✅ | ✅ | ✅ |
| Admin | ✅ | ✅ | ✅ | ✅ | ✅ |
| Manager | ✅ | ✅ | ❌ | ✅ | ❌ |
| Staff / User | ✅ (sendiri saja) | ✅ (sendiri saja) | ❌ | ❌ | ❌ |

> Sesuaikan dengan aplikasi Anda.

### 11.3 Checklist Keamanan User Management

- [ ] Tidak ada user yang bisa mengakses data user lain tanpa izin.
- [ ] Password tidak pernah dikirim dalam bentuk plain text dalam response.
- [ ] Aksi delete / deactivate membutuhkan konfirmasi.
- [ ] Setiap perubahan user tercatat dalam audit log.
- [ ] Sesi user otomatis kadaluarsa setelah waktu yang ditentukan.

---

## 12. JADWAL PELAKSANAAN (Contoh)

| Minggu | Aktivitas Utama | Output | PIC |
|--------|-----------------|--------|-----|
| Minggu 1 | Infrastruktur, deployment, autentikasi | Server siap, login berjalan | DevOps, Backend |
| Minggu 2 | Pengujian endpoint & validasi response | Laporan pengujian endpoint | QA, Backend |
| Minggu 3 | Pencatatan bug & regresi test awal | Log bug, laporan regresi | QA |
| Minggu 4 | Pengujian proses keputusan & user management | Dokumen keputusan, fitur user siap | Backend, Produk |
| Minggu 5 | Onboarding & dokumentasi SOP | Panduan pengguna, SOP operasional | Produk, Operasi |
| Minggu 6 | Review akhir & sign-off launch | Dokumen operasional disetujui | Tim Pimpinan |

---

## 13. MATRIKS RACI (Contoh)

| Tugas | Pengembang | QA / Tester | DevOps | Produk | Operasi |
|-------|:----------:|:-----------:|:------:|:------:|:-------:|
| Pengujian Endpoint | A | R | C | I | I |
| Validasi Response | A | R | C | I | I |
| Pencatatan Bug | C | R | I | I | I |
| Regresi Test Awal | C | R | I | I | I |
| Pengujian Proses Keputusan | R | A | C | I | I |
| Onboarding | R | C | C | A | I |
| User Management | R | C | C | A | I |
| Monitoring & Backup | C | I | R | I | A |

Keterangan: **R** = Responsible (melakukan), **A** = Accountable (bertanggung jawab akhir), **C** = Consulted (konsultasi), **I** = Informed (diinformasikan).

---

## 14. KRITERIA KELUARAN & SIGN-OFF

Sebelum aplikasi dianggap siap operasi, pastikan semua berikut terpenuhi:

- [ ] Semua tugas prioritas P1 selesai dan diuji.
- [ ] Pengujian endpoint kritis selesai dengan nol bug kritikal terbuka.
- [ ] Validasi response dilakukan untuk semua endpoint publik.
- [ ] Semua bug tercatat dan memiliki status (open / fixed / closed).
- [ ] Regresi test awal lulus.
- [ ] Pengujian proses keputusan selesai dan sesuai aturan bisnis.
- [ ] Alur onboarding pengguna dan admin berjalan lancar.
- [ ] User management (CRUD, role, audit log) berfungsi dengan benar.
- [ ] Monitoring dan backup aktif.
- [ ] Dokumentasi operasional dan SOP tersedia.

### Sign-Off

| Peran | Nama | Tanda Tanda / Tanggal |
|-------|------|----------------------|
| Pengembang Utama | | |
| QA Lead | | |
| DevOps / Infra | | |
| Produk | | |
| Operasi | | |
| Pimpinan / Klien | | |

---

## 15. LAMPIRAN / TEMPLATE

- Lampiran A: Koleksi Postman / file OpenAPI (`.json` / `.yaml`)
- Lampiran B: Template laporan bug (file terpisah)
- Lampiran C: SOP operasional harian
- Lampiran D: Kontak escalasi

---

*Dokumen ini adalah dokidan hidup (living document). Harap diperbarui setiap kali ada perubahan fitur, infrastruktur, atau proses operasional.*
