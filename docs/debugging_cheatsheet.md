# Debugging Cheatsheet Rusunawa

SOP 5 langkah: (1) reproduksi, (2) isolasi lapisan, (3) tulis hipotesis, (4) verifikasi dengan kode atau AI, (5) fix lalu catat di `debugging_log.md`. Telusuri dari luar ke dalam: Flutter, Network tab, log Laravel, database.

| Gejala | Lapisan | Cek pertama | Cek kedua |
|---|---|---|---|
| Data kosong atau bernilai 0, padahal API berstatus 200 | Frontend (Flutter) | Network tab: samakan nama kunci JSON dengan yang dibaca `fromJson` | Cetak hasil parsing dan periksa tipe data (mis. `_asInt`) |
| Layar error, API berstatus 500 | Backend/API (Laravel) | Baca `storage/logs/laravel.log`, cari nama exception | Cocokkan nama relasi atau query di controller dengan nama method di model |
| API 200 tetapi angka atau isi keliru | Database | Cek isi tabel langsung lewat `php artisan tinker` | Bandingkan dengan seeder dan migrasi |
| Request gagal total, tidak ada respons | Integrasi | Pastikan `php artisan serve` jalan dan `API_BASE_URL`/`API_HOST`/`API_PORT` benar | Emulator memakai `10.0.2.2`, HP fisik memakai IP laptop dan firewall port 8000 diizinkan |
| 401 setelah login atau saat auto-login | Auth/token | Network tab: apakah header `Authorization` terkirim | Periksa token tersimpan di `flutter_secure_storage` dan tercatat di tabel `personal_access_tokens` |

## Perintah cek cepat

- Isi tabel rooms: `php artisan tinker --execute="echo App\Models\Room::get(['code','deposit'])->toJson();"`
- Error terakhir: `Select-String storage\logs\laravel.log -Pattern "Exception" | Select-Object -Last 1`
- Status migrasi: `php artisan migrate:status` (jangan pakai `migrate:fresh`, data pengguna ikut terhapus)
- Cari kunci JSON di kode Flutter: `Get-ChildItem lib -Recurse -Filter *.dart | Select-String -Pattern "json\["`

## Contoh dari proyek ini

- Bug 1 (frontend): `Room.fromJson` membaca kunci `lantai`, padahal API mengirim `floor`, sehingga filter Lantai 1 menampilkan 0 kamar.
- Bug 2 (backend): `with('fasilitas')` memakai relasi yang tidak ada, yang ada `facilities`, sehingga API berstatus 500.
- Bug 3 (database): deposit B-202 di tabel rooms bernilai 750, bukan 750000, sehingga layar menampilkan Rp750.

## Salah kaprah yang sering terjadi

- Status 200 tidak berarti isi respons benar. Periksa nilainya, bukan hanya statusnya.
- Pesan error di layar belum tentu menunjuk lapisan yang rusak. Konfirmasi lewat log atau database.
- Mengubah kode sebelum lapisan terbukti sering memindahkan bug, bukan memperbaikinya.

## Aturan singkat

- Tulis hipotesis sebelum mengubah kode atau bertanya ke AI.
- Migrasi yang sudah dijalankan jangan diedit. Perbaiki dengan migrasi baru.
- Jangan sertakan header `Authorization` di screenshot, isinya token login.

## Kapan bertanya ke AI

Tanyakan ke AI setelah hipotesis tertulis, bukan sebelumnya. Susun prompt dengan urutan: konteks, masalah, investigasi (bukti Network tab, log, atau database), hipotesis, kode terkait, lalu permintaan. Minta AI mengonfirmasi atau membantah hipotesis beserta buktinya, lalu cocokkan jawabannya dengan kode dan log sendiri sebelum menerapkan fix.
