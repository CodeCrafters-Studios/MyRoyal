# Perjalanan Dinas — checklist sumber daya

Untuk tim mobile (Flutter) dan backend (Laravel). Asumsi tim: 1 developer mobile + 1 developer backend. Minggu dihitung dari M1 = Senin, 4 Januari 2027.
Desain: `docs/superpowers/specs/2026-12-14-business-trip-design.md` (API §11, serah terima tim §15). Rencana peta: `docs/superpowers/plans/2026-12-15-business-trip-maps.md`.

Kolom PIC: isi dengan nama. "Dibutuhkan paling lambat" adalah minggu terakhir item harus tersedia agar jadwal tidak bergeser.

## 1. Bersama (product owner / manajemen)

| Selesai | Item | Dibutuhkan paling lambat | PIC |
|---|---|---|---|
| [ ] | 1 developer Flutter ditetapkan (Android + iOS, GPS latar belakang) | M1 | |
| [ ] | 1 developer Laravel ditetapkan (API, queue, web admin HR) | M1 | |
| [ ] | Product owner ditunjuk untuk keputusan dan persetujuan tiap tahap | M1 | |
| [ ] | Kontak HR ditunjuk (tarif, alur persetujuan, pengujian, pengguna web admin) | M1 | |
| [ ] | Keputusan: siapa yang menyetujui lisensi pelacakan cadangan (~USD 500) bila uji GPS gagal | M3 | |
| [ ] | Keputusan: satu kali rilis di M28, atau Surat Tugas lebih dulu (~M12) | M4 | |
| [ ] | Project Google Cloud dengan akun billing dan kartu (pemilik ditunjuk) | M1 | |
| [ ] | Akses Google Play Console untuk developer mobile (akun sudah ada) | M1 | |
| [ ] | Akses Apple Developer / App Store Connect (akun sudah ada) | M25 | |
| [ ] | Akses project Firebase untuk notifikasi (sudah ada) | M4 | |
| [ ] | Mobil dinas dan pengemudi untuk uji GPS 2 jam dengan HP Samsung | M2 | |
| [ ] | Kelompok uji coba 10–15 karyawan: pengemudi mobil dan motor dinas, minimal satu pengguna HP Huawei | M24 | |

## 2. Masukan dari HR

| Selesai | Item | Dibutuhkan paling lambat | PIC |
|---|---|---|---|
| [ ] | Konfirmasi Tabel Perjalanan Dinas Rev-2 sebagai tabel tarif yang berlaku | M4 | |
| [ ] | Tingkat jabatan untuk setiap posisi (backend memetakan posisi → tingkat) | M4 | |
| [ ] | Alur persetujuan untuk setiap departemen | M4 | |
| [ ] | Alamat rumah karyawan (untuk asal "Rumah") | M6 | |
| [ ] | Tata letak PDF Surat Tugas (F-HGA-18) dan Laporan Biaya (F-HRD-08) | M6 | |
| [ ] | Konfirmasi batas pemeriksaan: batas wajar rute +20%, bensin +25%, odometer 15%, celah GPS 5 menit | M11 | |

## 3. Tim mobile (Flutter)

### Perangkat

| Selesai | Item | Dibutuhkan paling lambat |
|---|---|---|
| [ ] | Samsung SM-A336E untuk uji GPS (sudah ada) | M1 |
| [ ] | HP tanpa Google Play (Huawei), atau emulator Android tanpa Google APIs | M4 |
| [ ] | iPhone untuk uji lokasi latar belakang | M29 |
| [ ] | Satu HP Android kelas bawah (Android 10) untuk uji performa | M11 |

### Key dan akses store

| Selesai | Item | Dibutuhkan paling lambat |
|---|---|---|
| [ ] | Key Maps Android dikunci ke `com.myroyal` dan `com.myroyal.dev`, SHA-1 debug dan rilis; API: Maps SDK Android/iOS, Map Tiles | M4 |
| [ ] | Key Maps iOS (dikunci ke bundle id); belum dipasang di aplikasi | M4 |
| [ ] | Kunci rilis (signing key) dan SHA-1-nya tersedia untuk developer | M4 |
| [ ] | Cek: sesi tile yang dibuat dengan server key bisa dipakai dengan app key (rencana, Task 7 langkah 1) | M4 |
| [ ] | Form deklarasi lokasi latar belakang Google Play dan video demo | M25 |
| [ ] | Catatan review App Store dan video demo untuk lokasi latar belakang | M30 |

### Pekerjaan

| Selesai | Item | Tahap |
|---|---|---|
| [ ] | Uji GPS: berkendara 2 jam, layar terkunci, aplikasi ditutup dari daftar terbaru, HP restart; kriteria lolos di desain §4 | 0 |
| [ ] | Widget peta: Google Maps, tile Google di HP tanpa Google Play, tampilan cadangan | 1 |
| [ ] | Repository remote menggantikan data contoh, sesuai API yang disepakati | 1 |
| [ ] | Notifikasi untuk persetujuan dan pengingat | 1 |
| [ ] | Pelacak GPS dengan foreground service Android dan layar izin | 2 |
| [ ] | Penyimpanan offline dan unggah titik GPS; lanjut setelah aplikasi ditutup paksa/HP restart | 2 |
| [ ] | Kunjungan dan ringkasan perjalanan dengan data asli | 2 |
| [ ] | Form biaya dengan pindai struk dan pengenalan teks | 3 |
| [ ] | Pelacakan latar belakang di iOS | 4 |

### Kualitas

| Selesai | Item |
|---|---|
| [ ] | Unit test dan widget test untuk tiap tahap |
| [ ] | Checklist perangkat: layar terkunci, aplikasi ditutup dari daftar terbaru, restart, mode pesawat, izin lokasi "hanya saat aplikasi digunakan", lokasi perkiraan |
| [ ] | Cek HP Huawei / tanpa Google Play di layar 03, 05, 06 |

## 4. Tim backend (Laravel)

### Infrastruktur

| Selesai | Item | Dibutuhkan paling lambat |
|---|---|---|
| [ ] | Queue worker berjalan (driver database atau Redis) untuk menghitung kilometer | M11 |
| [ ] | Scheduler (cron) berjalan untuk menutup perjalanan tanpa titik GPS selama 24 jam | M11 |
| [ ] | Penyimpanan file dengan backup untuk struk dan PDF | M4 |
| [ ] | Ruang database untuk titik GPS (sekitar 100 MB per bulan) | M11 |
| [ ] | Library pembuat PDF dipilih dan dipasang | M4 |

### Google Maps Platform

| Selesai | Item | Dibutuhkan paling lambat |
|---|---|---|
| [ ] | Server key dikunci ke alamat IP backend | M1 |
| [ ] | API aktif: Routes, Places, Geocoding, Map Tiles | M1 |
| [ ] | Kuota harian per API dan peringatan anggaran USD 1 | M1 |

### Pekerjaan

| Selesai | Item | Tahap |
|---|---|---|
| [ ] | Kesepakatan API dengan tim mobile untuk tiap tahap (desain §11) dan koleksi Postman | tiap tahap |
| [ ] | Trip, estimasi rute (dengan cache dan cadangan garis lurus), persetujuan, PDF | 1 |
| [ ] | Endpoint cari lokasi dan sesi tile peta (desain §15.4) | 1 |
| [ ] | Web admin HR: pengajuan dan konfirmasi | 1 |
| [ ] | Perjalanan dan titik GPS: unggah idempoten, batch yang datang tidak berurutan | 2 |
| [ ] | Job pengolahan GPS: saring, celah, km resmi, penanda | 2 |
| [ ] | Laporan biaya, pemeriksaan (batas di konfigurasi), persetujuan laporan | 3 |
| [ ] | Web admin HR: penyelesaian, koreksi, tabel tarif | 3 |
| [ ] | Rate limit untuk estimasi dan cari lokasi (30 per menit per pengguna) | 1 |
| [ ] | Notifikasi (FCM) untuk perubahan status | 1 |
