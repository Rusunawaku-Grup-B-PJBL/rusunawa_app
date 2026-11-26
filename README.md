# Rusunawa UBBG

Aplikasi Flutter untuk layanan hunian Rusunawa UBBG.

## Menjalankan aplikasi

Pastikan proyek backend Laravel berjalan di port 8001 dan perangkat dapat mengakses alamat API. Untuk jaringan Wi-Fi pengembangan saat ini, alamat HP fisik sudah diarahkan ke `http://172.18.11.79:8001/api`.

Untuk HP fisik, jalankan API agar menerima koneksi LAN:

```powershell
Set-Location C:\laragon\www\rusunawa_api
php artisan serve --host=0.0.0.0 --port=8001
```

Pastikan HP dan laptop terhubung ke Wi-Fi yang sama. Jika alamat IPv4 laptop berubah, jalankan `ipconfig`, lalu gunakan alamat tersebut saat menjalankan Flutter:

flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api
```

Ganti `192.168.1.10` dengan IPv4 laptop Anda. Android Emulator harus memakai alamat `10.0.2.2`:

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
```

Izinkan koneksi masuk ke port 8000 pada Windows Firewall jika diminta.
HTTP dan akses cleartext pada Android hanya untuk pengujian lokal; gunakan HTTPS sebelum aplikasi dirilis.

Untuk perangkat fisik pada jaringan yang tidak mengizinkan koneksi langsung, gunakan kabel USB dan ADB reverse:

```powershell
adb reverse tcp:8000 tcp:8000
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api
```

## Fitur saat ini

Aplikasi mencakup pendaftaran dan masuk, sesi tersimpan, beranda, pengumuman yang dapat ditandai sudah dibaca dan dilihat kembali, daftar dan detail kamar, booking, riwayat booking, profil, laporan kerusakan, keluhan umum dengan status tindak lanjut, serah-terima dengan tanda tangan, dan chat penghuni-pengelola.

Sebelum menjalankan fitur tambahan, terapkan migrasi baru di backend Laragon tanpa menghapus data:

```powershell
Set-Location C:\laragon\www\rusunawa_api
php artisan migrate
```

Chat memperbarui pesan otomatis setiap beberapa detik saat halaman terbuka. Admin masuk dengan akun ber-role `admin`; tab Beranda menampilkan ringkasan admin dan tab Verifikasi menampilkan pengajuan booking penghuni. Admin dapat memeriksa bukti pembayaran lalu memverifikasi atau menolak pengajuan. Tab Pengelolaan menyediakan daftar chat dan keluhan penghuni.

Jalankan pemeriksaan kode dan tes:

```powershell
flutter analyze
flutter test
```
