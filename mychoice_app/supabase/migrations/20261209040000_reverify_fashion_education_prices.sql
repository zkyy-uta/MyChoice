-- ============================================================
-- Verifikasi ulang harga Fashion & Education (9 Desember 2026)
-- ============================================================
-- Latar belakang:
--   Migration 20261209020000 mengisi harga dari halaman resmi pada
--   4 Desember 2026 (Fashion) dan 8 Desember 2026 (Education).
--   Migration ini membuka ulang SETIAP source_product_url pada
--   migration itu dan mencocokkan angkanya pada 9 Desember 2026.
--
-- Aturan yang dipakai:
--   1. Harga cocok dengan halaman  -> status tetap `verified`.
--   2. Harga beda / halaman tidak menampilkan harga / halaman tidak
--      bisa diakses -> status `unverified`, `price_checked_at` dikosongkan,
--      dan `price_note` menjelaskan hasil pengecekan.
--   Tidak ada angka baru yang dikarang. Harga lama tidak diubah untuk
--   item yang diturunkan statusnya; angka itu kembali menjadi harga
--   katalog awal, bukan klaim harga resmi.
--
-- Ringkasan hasil (21 item):
--   Tetap verified (12):
--     Nike Air Max, New Balance 574, Converse Chuck Taylor, Puma RS-X,
--     Mango Floral Dress, Eiger Adventure, AWS Solutions Architect,
--     Google Cloud Professional, Microsoft Azure AZ-900, Cisco CCNA,
--     O'Reilly Learning, Hacktiv8.
--   Turun ke unverified (9):
--     Adidas Ultraboost (HTTP 403), Uniqlo Linen Dress (harga tidak
--     tampil), Zara Midi Dress (HTTP 410), Uniqlo Ultra Light Down
--     (harga tidak tampil), CompTIA Security+ (harga tidak tampil),
--     PMI PMP (HTTP 403), Coursera Google Data Analytics (harga tidak
--     tampil di halaman program), Pluralsight (harga tidak tampil),
--     RevoU (harga berubah: halaman menampilkan Rp 15.999.000 early
--     bird, bukan Rp 14.999.000).
-- ============================================================

update public.catalog_options as c
set price_verification_status = 'unverified',
    price_checked_at = null,
    price_note = v.note
from (
  values
    (
      'Adidas Ultraboost',
      $note$Harga belum diverifikasi ulang: halaman adidas.co.id/ID8812 tidak dapat diakses saat pengecekan 9 Desember 2026 (HTTP 403, pemblokiran bot). Angka Rp 3.000.000 berasal dari pengecekan 4 Desember 2026 dan belum dikonfirmasi lagi.$note$
    ),
    (
      'Uniqlo Linen Dress',
      $note$Harga belum diverifikasi ulang: halaman produk E477618 di uniqlo.com/id tidak menampilkan harga saat dicek 9 Desember 2026 (harga dimuat lewat JavaScript / produk tidak dijual). Angka Rp 129.000 berasal dari pengecekan 4 Desember 2026.$note$
    ),
    (
      'Zara Midi Dress',
      $note$Harga belum diverifikasi ulang: halaman produk p02715977 di zara.com/id sudah tidak tersedia saat dicek 9 Desember 2026 (HTTP 410, produk dihapus). Angka Rp 1.599.000 tidak lagi bisa dicek.$note$
    ),
    (
      'Uniqlo Ultra Light Down',
      $note$Harga belum diverifikasi ulang: halaman produk E429454 di uniqlo.com/id tidak menampilkan harga saat dicek 9 Desember 2026. Angka Rp 399.000 berasal dari pengecekan 4 Desember 2026.$note$
    ),
    (
      'CompTIA Security+',
      $note$Harga belum diverifikasi ulang: halaman sertifikasi Security+ V8 di comptia.org hanya memuat detail ujian, tanpa harga voucher, saat dicek 9 Desember 2026. Angka US$404 berasal dari pengecekan 8 Desember 2026 dan tidak terlihat di halaman itu.$note$
    ),
    (
      'PMI PMP',
      $note$Harga belum diverifikasi ulang: halaman pmi.org/certifications/project-management-pmp tidak dapat diakses saat pengecekan 9 Desember 2026 (HTTP 403, pemblokiran bot). Angka US$405/US$655 belum dikonfirmasi lagi.$note$
    ),
    (
      'Coursera Google Data Analytics',
      $note$Harga belum diverifikasi ulang: halaman program Google Data Analytics tidak menampilkan harga (hanya "Enroll for free") saat dicek 9 Desember 2026. Halaman Coursera Plus menampilkan langganan kursus/program US$49-79 per bulan dan Coursera Plus US$59 per bulan. Angka Rp 784.000 (US$49) adalah batas bawah kisaran, bukan harga pasti program ini.$note$
    ),
    (
      'Pluralsight',
      $note$Harga belum diverifikasi ulang: halaman pricing Pluralsight tidak menampilkan nominal harga saat dicek 9 Desember 2026 (harga dimuat lewat JavaScript). Angka US$49/bulan dan US$449/tahun berasal dari pengecekan 8 Desember 2026.$note$
    ),
    (
      'RevoU',
      $note$Harga berubah: pada 9 Desember 2026 halaman revou.co/data-analytics menampilkan Full Stack Data Analytics 4 bulan seharga Rp 15.999.000 early bird (normal Rp 17.999.000), bukan Rp 14.999.000 seperti saat dicek 8 Desember 2026. Harga promo berubah, jadi status dikembalikan ke belum terverifikasi.$note$
    )
) as v(nama_pilihan, note)
where c.nama_pilihan = v.nama_pilihan
  and c.price_verification_status = 'verified';

-- Catatan: snapshot harga lama di catalog_price_snapshots tidak dihapus.
-- Snapshot adalah riwayat audit, bukan status harga saat ini.

do $$
declare
  v_verified integer;
  v_unverified integer;
begin
  select count(*) into v_verified
  from public.catalog_options as c
  join public.subcategories as sk on sk.id_sub_kategori = c.id_sub_kategori
  join public.categories as k on k.id_kategori = sk.id_kategori
  where k.nama_kategori in ('Fashion', 'Education')
    and c.price_verification_status = 'verified';

  select count(*) into v_unverified
  from public.catalog_options as c
  join public.subcategories as sk on sk.id_sub_kategori = c.id_sub_kategori
  join public.categories as k on k.id_kategori = sk.id_kategori
  where k.nama_kategori in ('Fashion', 'Education')
    and c.price_verification_status = 'unverified';

  raise notice 'Verifikasi ulang 9 Des 2026 selesai. Fashion/Education: % verified, % unverified.',
    v_verified, v_unverified;
end
$$;
