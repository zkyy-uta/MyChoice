# DOKUMEN STRATEGI & JENIS PENGUJIAN APLIKASI

> **Dokumen Referensi Jenis Pengujian dari Backend hingga Frontend (termasuk Mobile)**  
> Aplikasi: [Nama Aplikasi Anda]  
> Versi Dokumen: 1.0  
> Tanggal: [Tanggal Pembuatan]  
> Pemilik Dokumen: [Tim QA / Pengujian]  
> Status: Draft / Untuk Direview

---

## 1. PENDAHULUAN

Dokumen ini berisi daftar lengkap jenis pengujian yang perlu dilakukan pada aplikasi, mencakup seluruh lapisan:

1. **Backend** (API, database, server, logika bisnis)
2. **Frontend** (web / admin panel, jika ada)
3. **Mobile** (Android dan / atau iOS)
4. **End-to-End / System** (alur bisnis lengkap dari pengguna hingga server)

Tujuan dokumen ini adalah menjadi **checklist referensi** agar tidak ada lapisan atau jenis pengujian yang terlewat sebelum aplikasi dirilis ke produksi dan selama tahap operasi.

---

## 2. KONSEP TESTING PYRAMID

Pengujian disusun menurut piramida pengujian agar cepat, murah, dan stabil:

```
        /\
       /E2E\        <-- Sistem / End-to-End (skalar sedikit, lambat)
      /=====\
     /  API  \      <-- Integration / Contract (backend & mobile frontend)
    /=========\
   /   UNIT    \    <-- Unit testing (banyak, cepat)
  /=============\
```

| Tingkat | Cakupan | Kecepatan | Biaya | Contoh |
|---------|---------|-----------|-------|--------|
| **Unit** | Fungsi / kelas terkecil | Sangat cepat | Murah | Fungsi hitung diskon, validasi email |
| **Integration** | Antar modul / layanan | Cepat | Terjangkau | API berkomunikasi dengan database |
| **Contract / API** | Antar backend dan frontend | Cepat | Terjangkau | Respons API sesuai skema yang disepakati |
| **System / E2E** | Alur bisnis lengkap | Lambat | Mahal | User login → buat keputusan → lihat riwayat |

---

## 3. PENGUJIAN BACKEND (SERVER SIDE)

Berikut adalah daftar jenis pengujian yang perlu dilakukan pada backend.

### 3.1 Unit Testing (Backend)

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| BE-U-01 | Unit test fungsi utilitas | Memastikan fungsi kecil bekerja dengan benar | Fungsi format tanggal, hash password, validasi format email | Jest, PHPUnit, JUnit, GoTest, PyTest | |
| BE-U-02 | Unit test model / entity | Memastikan aturan data model berlaku | Validasi constraint field, nilai default, relasi model | Jest, PHPUnit, JUnit, GoTest, PyTest | |
| BE-U-03 | Unit test service / logic bisnis | Memastikan logika inti aplikasi benar | Perhitungan diskon, penentuan status keputusan, konversi mata uang | Jest, PHPUnit, JUnit, GoTest, PyTest | |

### 3.2 Integration Testing (Backend)

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| BE-I-01 | API ↔ Database | Memastikan query database berjalan dengan benar | Simpan data user, ambil data berdasarkan ID, update status | Postman, Newman, Insomnia, Supertest | |
| BE-I-02 | API ↔ API eksternal (Third-party) | Memastikan integrasi dengan layanan luar berfungsi | Payment gateway, SMS gateway, email service, login sosial media | Postman, WireMock, MockServer | |
| BE-I-03 | Antarmuka antar layanan (Microservice) | Jika backend dibagi beberapa service | Service user memanggil service keputusan, service notifikasi | Postman, Contract Test (Pact) | |
| BE-I-04 | Cache (Redis / Memcached) | Memastikan data tersimpan dan diambil dari cache dengan benar | Cache hasil pencarian, session token | Redis CLI, custom script | |

### 3.3 Contract / API Testing

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| BE-C-01 | Contract test request/response | Memastikan format request dan response sesuai spesifikasi yang disepakasi frontend/mobile | Field wajib, tipe data, status code, format tanggal ISO 8601 | Postman, Prism, Dredd, Swagger/OpenAPI Validator | |
| BE-C-02 | Versioning API | Memastikan perubahan API tidak merusak client lama | API v1 tetap berjalan saat v2 dirilis | Postman collection, OpenAPI diff | |

### 3.4 Database Testing

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| BE-D-01 | Integritas data | Memastikan data tidak rusak saat CREATE, UPDATE, DELETE | Foreign key constraint, unique constraint, not null | DB GUI (pgAdmin, MySQL Workbench), migration script | |
| BE-D-02 | Migrasi skema | Memastikan perubahan struktur database tidak gagal | Menambahkan kolom baru, mengubah tipe data, rollback migrasi | Flyway, Liquibase, ORM migration | |
| BE-D-03 | Backup & Restore | Memastikan backup dapat di-restor dengan benar | Restor database dari file backup ke environment staging | pg_dump, mysqldump, cloud backup | |
| BE-D-04 | Transaksi | Memastikan transasi ACID (Atomicity, Consistency, Isolation, Durability) | Transfer saldo, pembuatan pesanan dengan stok berkurang secara bersamaan | DB transaction test | |

### 3.5 Security Testing (Backend)

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| BE-S-01 | Autentikasi & otorisasi | Memastikan hanya user berhak yang bisa mengakses endpoint | Akses admin endpoint dengan token user biasa harus 403 | Postman, OWASP ZAP, Burp Suite | |
| BE-S-02 | Input validation | Mencegah injeksi berbahaya | SQL Injection, XSS, Command Injection pada input parameter | OWASP ZAP, Burp Suite, sqlmap | |
| BE-S-03 | Token management | Memastikan JWT / session aman | Token kadaluarsa tidak diterima, refresh token berfungsi | Postman, custom script | |
| BE-S-04 | Sensitive data exposure | Memastikan data sensitif tidak dikirim dalam response | Password, secret key, internal stack trace tidak muncul di response | OWASP ZAP, manual review | |
| BE-S-05 | Rate limiting | Mencegah brute force dan abuse API | Berlaku batas jumlah request per IP / user per menit | Postman, k6, custom script | |

### 3.6 Performance Testing (Backend)

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| BE-P-01 | Load testing | Memastikan API tahan beban pengguna normal | 100 user simultan mengakses `/api/users` | k6, JMeter, Gatling, Artillery | |
| BE-P-02 | Stress testing | Mengetahui titik patah sistem | Meningkatkan beban hingga server error | k6, JMeter | |
| BE-P-03 | Spike testing | Respons terhadap lonjakan tiba-tiba | Jumbolan request dalam hitungan detik | k6, JMeter | |
| BE-P-04 | Endurance testing | Stabilitas dalam waktu lama | API berjalan stabil selama 8-24 jam tanpa memory leak | k6, JMeter | |

---

## 4. PENGUJIAN FRONTEND (WEB / ADMIN PANEL)

Jika aplikasi memiliki antarmuka web (mis. dashboard admin, landing page, web app).

### 4.1 Unit Testing (Frontend)

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| FE-U-01 | Unit test komponen / fungsi | Memastikan fungsi kecil di frontend bekerja | Fungsi format mata uang, validasi form sederhana | Jest, Vitest, React Testing Library | |
| FE-U-02 | Unit test state management | Memastikan state (Redux, Vuex, Pinia, dll.) berubah dengan benar | Menambahkan item ke keranjang, login mengubah state auth | Jest, Vitest | |

### 4.2 Component / Widget Testing

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| FE-C-01 | Rendering komponen | Memastikan komponen tampil dengan benar | Tombol login muncul, form menampilkan error saat kosong | React Testing Library, Vue Test Utils, Cypress Component | |
| FE-C-02 | Interaksi pengguna | Memastikan tombol dan input merespon klik / ketik | Klik tombol submit memicu fungsi handler | React Testing Library, Cypress Component | |

### 4.3 Integration Testing (Frontend)

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| FE-I-01 | Antar komponen | Memastikan komponen saling berkomunikasi | Form login terhubung dengan notifikasi error dari API | Cypress, Playwright, React Testing Library | |
| FE-I-02 | Frontend ↔ API (mock) | Memastikan frontend menangani response API dengan benar | Menampilkan data dari API, menampilkan pesan saat API error | MSW (Mock Service Worker), Cypress | |

### 4.4 End-to-End (E2E) - Web

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| FE-E2E-01 | Alur bisnis lengkap | Memastikan user dapat menyelesaikan tugas utama | Login → buat keputusan → export laporan → logout | Cypress, Playwright, Selenium | |

### 4.5 Cross-Browser & Responsive (Frontend Web)

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| FE-X-01 | Cross-browser | Aplikasi tampil dan berjalan sama di browser berbeda | Chrome, Firefox, Safari, Edge | BrowserStack, Sauce Labs, Playwright | |
| FE-X-02 | Responsive design | Tampilan menyesuaikan layar desktop, tablet, mobile web | Menu navigasi berubah menjadi hamburger di layar kecil | Browser DevTools, BrowserStack | |
| FE-X-03 | Aksesibilitas (a11y) | Aplikasi dapat digunakan oleh semua orang termasuk difabel | Kontras warna, navigasi keyboard, label ARIA | axe-core, Lighthouse, WAVE | |

---

## 5. PENGUJIAN MOBILE (Android & iOS)

Karena Anda menyebutkan aplikasi mobile, bagian ini sangat penting. Pengujian mobile lebih kompleks karena beragam perangkat, versi OS, dan perilaku perangkat lunak mobile.

### 5.1 Unit Testing (Mobile)

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| MB-U-01 | Unit test logika native / cross-platform | Memastikan fungsi inti mobile bekerja | Fungsi validasi input di mobile, konversi satuan | XCTest (iOS), Espresso Unit (Android), Jest (React Native/Flutter test) | |

### 5.2 Component / Widget Testing (Mobile)

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| MB-C-01 | Rendering layar mobile | Memastikan UI elemen muncul dengan benar di layar mobile | Tombol login, input field, daftar item | Flutter Test, React Native Testing Library, Jetpack Compose Test | |
| MB-C-02 | Navigasi antar layar | Memastikan perpindahan halaman berfungsi | Klik menu → pindah ke layar profil | Flutter Test, React Native Testing Library | |

### 5.3 Integration Testing (Mobile)

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| MB-I-01 | Mobile ↔ Backend API | Memastikan aplikasi mobile terhubung ke backend dengan benar | Login melalui mobile mengirim token dan menerima response | Postman (untuk mock), Detox, Appium, XCTest, Espresso | |
| MB-I-02 | Integrasi fitur native | Memastikan kamera, galeri, lokasi, notifikasi bekerja | Mengunggah foto profil, mengambil lokasi GPS | Detox, Appium, XCTest, Espresso | |

### 5.4 Mobile-Specific Testing (Khusus Aplikasi Mobile)

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| MB-M-01 | Perangkat & versi OS | Memastikan aplikasi berjalan di berbagai versi Android/iOS | Android 10, 11, 12, 13, 14; iOS 16, 17, 18 | Firebase Test Lab, BrowserStack, device fisik | |
| MB-M-02 | Ukuran layar & resolusi | Memastikan UI tidak pecah di layar kecil/besar | iPhone SE vs iPhone Pro Max, SamsungGalaxy vs Xiaomi | Firebase Test Lab, emulator | |
| MB-M-03 | Orientasi layar | Memastikan aplikasi berfungsi di portrait dan landscape | Putar layar saat mengisi form, data tidak hilang | Emulator, device fisik | |
| MB-M-04 | Jaringan / konektivitas | Memastikan perilaku saat tidak ada internet atau jaringan lemah | Mode offline, retry otomatis, pesan "Tidak ada koneksi" | Network Link Conditioner, Firebase Test Lab | |
| MB-M-05 | Siklus hidup aplikasi | Memastikan aplikasi menangani background/foreground dengan benar | Kembali dari layar kunci, notifikasi muncul saat di background, kill app | Detox, Appium, device fisik | |
| MB-M-06 | Push notification | Memastikan notifikasi terkirim dan dapat dibuka | Notifikasi baru muncul, klik notifikasi membuka layar tertentu | Firebase Console, OneSignal, device fisik | |
| MB-M-07 | Biometrik & keamanan perangkat | Memastikan fitur fingerprint / Face ID bekerja | Login dengan sidik jari, unlock aplikasi dengan Face ID | Local Authentication (iOS), BiometricPrompt (Android) | |
| MB-M-08 | Izin aplikasi (permissions) | Memastikan aplikasi meminta dan menangani izin dengan benar | Izin kamera, lokasi, kontak, penyimpanan | Setting aplikasi, device fisik | |
| MB-M-09 | Instalasi & pembaruan | Memastikan instalasi baru dan update dari versi lama lancar | Install dari Play Store / App Store, update tanpa data hilang | Google Play Console, App Store Connect, TestFlight | |
| MB-M-10 | Baterai & performa | Memastikan aplikasi tidak boros baterai atau memori | Penggunaan memori stabil, tidak ada crash berulang | Android Studio Profiler, Xcode Instruments | |

### 5.5 End-to-End (E2E) - Mobile

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| MB-E2E-01 | Alur bisnis lengkap mobile | Memastikan user dapat menyelesaikan tugas utama dari mobile | Register → verifikasi email → login → buat keputusan → lihat riwayat → logout | Detox, Appium, Maestro, XCTest, Espresso | |
| MB-E2E-02 | Alur kritis bisnis | Pengujian skenario utama yang menghasilkan pendapatan / nilai bisnis | Pembuatan keputusan penting, persetujuan transaksi | Detox, Appium | |

---

## 6. PENGUJIAN SISTEM / END-TO-END (CROSS-STACK)

Pengujian yang melibatkan seluruh alur dari frontend/mobile hingga backend dan database.

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| SYS-01 | E2E alur pengguna lengkap | Memastikan seluruh alur bisnis berjalan dari awal hingga akhir | Pendaftaran → verifikasi → login → aksi utama → histori → logout | Cypress, Playwright, Detox, Appium | |
| SYS-02 | E2E alur admin | Memastikan admin dapat mengelola aplikasi sepenuhnya | Login admin → kelola user → set role → lihat log audit → export data | Cypress, Playwright | |
| SYS-03 | Uji integritas data lintas lapisan | Memastikan data yang diinput mobile tersimpan dengan benar di backend dan tampil di frontend/web | Input data di mobile → muncul di admin web | Cypress, Playwright, Detox, API test | |
| SYS-04 | Uji kompatibilitas lintas platform | Memastikan data sama antara pengguna mobile dan web | User mengupdate profil di mobile, perubahan muncul di web | Detox, Cypress | |
| SYS-05 | Uji pemulihan kegagalan (failover) | Memastikan sistem pulih saat salah satu layanan mati | Server database mati, aplikasi menampilkan pesan yang tepat | Chaos testing (simulasi), manual | |

---

## 7. PENGUJIAN NON-FUNGSIONAL

Pengujian yang tidak terkait fungsi secara langsung, namun terkait kualitas, keamanan, dan kinerja.

| ID | Jenis Pengujian | Tujuan | Contoh Kasus Pengujian | Tools yang Disarankan | Status |
|:--:|-----------------|--------|------------------------|-----------------------|--------|
| NF-01 | Performance (muat, stres, lonjakan) | Memastikan aplikasi responsif di berbagai beban | Waktu respons API < 2 detik, layar mobile buka < 3 detik | k6, JMeter, Firebase Test Lab | |
| NF-02 | Keamanan (penetration test) | Mencari celah keamanan aplikasi | Uji coba SQL injection, XSS, token hijacking, akses tidak sah | OWASP ZAP, Burp Suite, MobSF (mobile) | |
| NF-03 | Kompatibilitas | Memastikan aplikasi berjalan di berbagai environment | Berbagai versi OS, browser, ukuran layar | BrowserStack, Firebase Test Lab | |
| NF-04 | Lokalisasi (i18n / L10n) | Memastikan aplikasi mendukung bahasa dan format lokal | Bahasa Indonesia, format rupiah, format tanggal DD/MM/YYYY | Manual, lingkungan pengujian multibahasa | |
| NF-05 | Aksesibilitas (a11y) | Memastikan aplikasi dapat digunakan oleh semua pengguna | Kontras warna, layar pembaca, navigasi tanpa sentuhan | axe-core, TalkBack (Android), VoiceOver (iOS) | |
| NF-06 | Keandalan / Recovery | Memastikan aplikasi pulih setelah crash atau error | Aplikasi restart setelah crash, data tidak hilang | Manual, chaos testing | |
| NF-07 | Instalasi & uninstallasi | Memastikan aplikasi dapat dipasang dan dihapus dengan bersih | Install baru, uninstall menghapus cache dan data | Google Play Console, App Store Connect | |

---

## 8. MATRIKS JENIS PENGUJIAN BERDASARKAN LAPISAN

Berikut adalah ringkasan cepat untuk mengetahui jenis pengujian apa saja yang perlu dilakukan di setiap lapisan.

| Jenis Pengujian | Backend | Frontend Web | Mobile | E2E / Sistem | Catatan |
|-----------------|:-------:|:------------:|:------:|:------------:|---------|
| Unit Testing | ✅ | ✅ | ✅ | ❌ | Terkecil, paling banyak |
| Integration Testing | ✅ | ✅ | ✅ | ❌ | Antar modul |
| Contract / API Testing | ✅ | ✅ | ✅ | ❌ | Spesifikasi request/response |
| Database Testing | ✅ | ❌ | ❌ | ❌ | Khusus backend |
| Security Testing | ✅ | ✅ | ✅ | ✅ | Semua lapisan |
| Performance Testing | ✅ | ✅ | ✅ | ✅ | Beban, stres, respons |
| Component / Widget Testing | ❌ | ✅ | ✅ | ❌ | UI terpecah |
| Cross-Browser / Responsive | ❌ | ✅ | ⚠️ (mobile web) | ❌ | Hanya web |
| Mobile-Specific (OS, notifikasi, izin, biometrik) | ❌ | ❌ | ✅ | ❌ | Khusus mobile |
| End-to-End / System | ⚠️ (bagian API) | ✅ | ✅ | ✅ | Alur bisnis lengkap |
| Non-Fungsional (lokalisasi, aksesibilitas, kompatibilitas) | ⚠️ | ✅ | ✅ | ✅ | Kualitas umum |

Keterangan: ✅ = Relevan, ⚠️ = Sebagian, ❌ = Tidak relevan

---

## 9. TOOLS & ENVIRONMENT YANG DISARANKAN

| Lapisan | Tools yang Disarankan | Catatan |
|---------|----------------------|---------|
| **Backend Unit / Integration** | Jest, PHPUnit, JUnit, GoTest, PyTest, Postman, Newman, Supertest | Pilih sesuai bahasa pemrograman backend |
| **Contract / API** | Postman, Prism, Dredd, Swagger/OpenAPI Validator, Pact | Untuk validasi skema API |
| **Database** | pgAdmin, MySQL Workbench, Flyway, Liquibase, DB migration tools | |
| **Frontend Web Unit / Component** | Jest, Vitest, React Testing Library, Vue Test Utils, Cypress Component | |
| **Frontend Web E2E / Cross-browser** | Cypress, Playwright, Selenium, BrowserStack, Sauce Labs | |
| **Mobile Unit / Component** | XCTest (iOS), Espresso (Android), Flutter Test, React Native Testing Library | |
| **Mobile E2E / Integration** | Detox, Appium, Maestro, Firebase Test Lab, BrowserStack | |
| **Performance** | k6, JMeter, Gatling, Artillery, Android Studio Profiler, Xcode Instruments | |
| **Security** | OWASP ZAP, Burp Suite, MobSF (mobile static analysis), sqlmap | |
| **Test Management** | TestRail, Zephyr, qTest, atau cukup dengan spreadsheet / issue tracker (Jira, Trello, GitHub Issues) | |

---

## 10. KRITERIA MASUK (ENTRY) & KELUAR (EXIT) PER TINGKAT

### 10.1 Unit Testing
- **Entry:** Kode selesai ditulis, environment pengujian siap, dependensi di-mock jika perlu.
- **Exit:** Semua test case unit lulus, code coverage minimal 80% (atau sesuai target tim), tidak ada bug kritikal terbuka.

### 10.2 Integration / Contract Testing
- **Entry:** Unit test lulus, dokumentasi API tersedia, environment staging siap.
- **Exit:** Semua skema request/response valid, integrasi database dan API eksternal berfungsi.

### 10.3 System / E2E Testing
- **Entry:** Integration test lulus, build aplikasi stabil, data uji tersedia.
- **Exit:** Semua skenario bisnis utama lulus, tidak ada bug kritikal/tinggi terbuka, sign-off QA.

### 10.4 User Acceptance Testing (UAT)
- **Entry:** System test lulus, aplikasi di-deploy ke environment UAT/staging, pengguna siap menguji.
- **Exit:** Pengguna / pemilik produk menyetujui, kriteria penerimaan terpenuhi.

---

## 11. CONTOH CHECKLIST PENGUJIAN SEBELUM RILIS (Release Checklist)

- [ ] Unit testing backend: semua fungsi utama lulus
- [ ] Unit testing frontend/mobile: semua komponen utama lulus
- [ ] Integration testing: API ↔ database, API ↔ layanan eksternal berfungsi
- [ ] Contract testing: respons API sesuai OpenAPI / dokumentasi
- [ ] Security testing: autentikasi, otorisasi, input validation lulus
- [ ] Performance testing: waktu respons dalam batas SLA
- [ ] Mobile-specific: berjalan di versi OS target, notifikasi, izin, biometrik
- [ ] E2E / System: alur bisnis utama dari mobile hingga backend lulus
- [ ] Regresi test: fitur lama tidak rusak setelah perubahan baru
- [ ] Bug critical/tinggi: nol terbuka (atau memiliki rencana penanganan)
- [ ] Dokumentasi pengujian: laporan uji lengkap tersedia

---

## 12. SIGN-OFF PENGUJIAN

| Peran | Nama | Tanda / Tanggal | Keterangan |
|-------|------|-----------------|------------|
| QA Lead | | | Menyatakan semua pengujian selesai |
| Pengembang Backend | | | Memastikan backend stabil |
| Pengembang Frontend / Mobile | | | Memastikan antarmuka stabil |
| DevOps / Infra | | | Memastikan environment siap |
| Produk / Pemilik Aplikasi | | | Setuju dengan hasil pengujian |

---

## 13. LAMPIRAN

- Lampiran A: Koleksi Postman / OpenAPI spec (`.json` / `.yaml`)
- Lampiran B: Template laporan bug
- Lampiran C: Daftar perangkat uji mobile (merk, model, versi OS)
- Lampiran D: Hasil uji performa (laporan k6 / JMeter)

---

*Dokumen ini adalah dokumen hidup (living document). Perbarui setiap kali ada tambahan fitur, perubahan arsitektur, atau platform baru yang didukung (mis. mulai mendukung Huawei / HarmonyOS, tablet, atau web baru).*
