# Rusunawa UBBG

Aplikasi Flutter untuk layanan hunian Rusunawa UBBG. Aplikasi terhubung ke backend Laravel lewat REST API.

Backend: https://github.com/Rusunawaku-Grup-B-PJBL/Rusunawa

## Konfigurasi alamat API

Alamat API diatur lewat `--dart-define` (lihat `lib/core/config.dart`). Urutan prioritasnya:

1. `API_BASE_URL`: URL API lengkap, mis. `http://192.168.1.10:8000/api`. Jika diisi, `API_HOST` dan `API_PORT` diabaikan.
2. Chrome/Web: host mengikuti host halaman (biasanya `localhost`), kecuali `API_HOST` diisi.
3. HP/emulator: memakai `API_HOST`. Jika kosong, aplikasi memakai IP bawaan di `config.dart` yang belum tentu cocok dengan jaringanmu, jadi selalu isi `API_HOST`.

`API_PORT` bawaannya `8000`.

## Menjalankan aplikasi

Jalankan backend Laravel terlebih dahulu:

```powershell
Set-Location C:\laragon\www\rusunawa_api
php artisan serve
```

### Chrome (lokal)

```powershell
flutter run -d chrome
```

Jika perlu menentukan host dan port sendiri:

```powershell
flutter run -d chrome --dart-define=API_HOST=127.0.0.1 --dart-define=API_PORT=8000
```

### Android Emulator

Emulator memakai alamat `10.0.2.2` untuk mengakses laptop:

```powershell
flutter run --dart-define=API_HOST=10.0.2.2
```

### HP fisik lewat Wi-Fi

Jalankan API agar menerima koneksi LAN, dan pastikan HP serta laptop berada di Wi-Fi yang sama:

```powershell
php artisan serve --host=0.0.0.0 --port=8000
```

Cek alamat IPv4 laptop dengan `ipconfig`, lalu:

```powershell
flutter run --dart-define=API_HOST=<IPv4-laptop>
```

Izinkan koneksi masuk ke port 8000 pada Windows Firewall jika diminta.

### HP fisik lewat USB (ADB reverse)

Untuk jaringan yang tidak mengizinkan koneksi langsung:

```powershell
adb reverse tcp:8000 tcp:8000
flutter run --dart-define=API_HOST=127.0.0.1
```

### Server online

```powershell
flutter run --dart-define=API_BASE_URL=https://alamat-server-anda/api
```

Catatan: HTTP dan akses cleartext hanya untuk pengujian lokal. Gunakan HTTPS sebelum aplikasi dirilis.

## Fitur saat ini

Aplikasi mencakup pendaftaran dan masuk, sesi tersimpan (token di `flutter_secure_storage`, auto-login), beranda, pengumuman yang dapat ditandai sudah dibaca dan dilihat kembali, daftar dan detail kamar, booking, riwayat booking, profil, laporan kerusakan, keluhan umum dengan status tindak lanjut, serah-terima dengan tanda tangan, dan chat penghuni-pengelola.

Daftar dan beranda menangani status loading, error dengan tombol Coba lagi, data kosong, sukses, dan refresh. Error validasi 422 dari server tampil per field pada form.

Chat memperbarui pesan otomatis setiap beberapa detik saat halaman terbuka. Admin masuk dengan akun ber-role `admin`: tab Beranda menampilkan ringkasan admin, tab Verifikasi menampilkan pengajuan booking penghuni (admin memeriksa bukti pembayaran lalu memverifikasi atau menolak), dan tab Pengelolaan menyediakan daftar chat dan keluhan penghuni.

## Migrasi backend

Sebelum menjalankan fitur tambahan, terapkan migrasi baru di backend tanpa menghapus data:

```powershell
Set-Location C:\laragon\www\rusunawa_api
php artisan migrate
```

## Pemeriksaan kode dan tes

```powershell
flutter analyze
flutter test
```

## Debugging

Panduan cepat mencari lapisan bug: [Debugging cheatsheet](docs/debugging_cheatsheet.md). Riwayat bug yang sudah diperbaiki ada di [debugging log](docs/debugging_log.md).
