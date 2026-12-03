# Debugging Log

Metode: SOP 5 langkah (reproduksi, isolasi lapisan, hipotesis, verifikasi dengan AI, fix dan pelajaran).
Hipotesis ditulis sebelum bertanya ke AI dan sebelum fix diterapkan.

## Bug 1: Filter lantai menampilkan 0 kamar
- **Lapisan:** frontend (Flutter)
- **Jenis:** simulasi (bug sengaja dibuat pada Room.fromJson, commit "test: introduce simulated bug...")
- **Masalah (gejala):** Di tab Pilih kamar, filter Lantai 1 menampilkan "Menampilkan 0 dari 6 kamar" dan pesan "Kamar tidak ditemukan".
- **Langkah reproduksi:** Login, buka tab Pilih kamar, tekan filter Lantai 1.
- **Investigasi (bukti isolasi lapisan):** Network tab menunjukkan GET /api/rooms status 200, respons JSON memuat "floor": 1 untuk A-101 dan A-102. Backend dan database mengirim data benar, jadi gangguan ada di aplikasi. Filter Semua menampilkan 6 dari 6 kamar, tetapi setiap kartu kamar menampilkan Lt. 0 (bukti: docs/img/bug1-before-semua.png), sehingga nilai lantai terbaca 0 di aplikasi.
- **Hipotesis (ditulis sebelum bertanya ke AI):** Saya menduga masalahnya ada di Room.fromJson (frontend), bukan di backend atau database. Alasannya, respons GET /api/rooms berstatus 200 dan memuat "floor": 1 untuk A-101 dan A-102, jadi data dari API benar. Tetapi filter Lantai 1 menampilkan 0 dari 6 kamar, sedangkan filter Semua menampilkan 6. Kemungkinan nilai lantai gagal terbaca saat JSON diubah menjadi objek Room (misalnya kunci yang dibaca berbeda dari yang dikirim API), sehingga floor bernilai 0 dan tidak pernah cocok dengan room.floor == 1.
- **Catatan kejujuran:** Draf hipotesis ini dirumuskan dengan bantuan asisten AI berdasarkan bukti Network tab, sebelum meminta analisis kode dan solusi. Bug 1 adalah bug simulasi yang sengaja dibuat.
- **Hasil verifikasi AI (konfirmasi/bantah dan bukti):** AI mengonfirmasi hipotesis. Bukti: respons GET /api/rooms di Network tab memuat "floor": 1 untuk A-101 dan A-102 (API benar), sedangkan Room.fromJson membaca json["lantai"] yang tidak ada di respons, sehingga setiap kartu menampilkan Lt. 0. Setelah kunci dikembalikan ke floor, kartu menampilkan Lt. 1 dan filter Lantai 1 menampilkan 2 kamar (A-101 dan A-102). Prompt memakai format konteks, masalah, investigasi, hipotesis, kode, dan permintaan.
- **Root cause:** Room.fromJson membaca kunci JSON lantai, padahal API mengirim floor. Nilai tidak ditemukan sehingga floor bernilai 0 dan filter Lantai 1 tidak menemukan kamar.
- **Solusi:** Mengembalikan json["lantai"] menjadi json["floor"] pada Room.fromJson.
- **Commit fix:** `77c3fe3`
- **Pelajaran:** Jika data tidak tampil padahal API berstatus 200, cek dulu apakah nama kunci yang dibaca aplikasi sama dengan yang dikirim API sebelum menyalahkan backend.
- **Bukti:** before: docs/img/bug1-before.png, isolasi: docs/img/bug1-isolasi.png, after: docs/img/bug1-after.png, after (filter Semua): docs/img/bug1-after-semua.png

## Bug 2: Daftar kamar gagal dimuat dengan pesan relasi tidak ditemukan
- **Lapisan:** backend/API (Laravel, RoomController)
- **Jenis:** simulasi (bug sengaja dibuat di repo backend rusunawa_api, commit dddbf4e "test: introduce simulated bug in RoomController eager-load relation")
- **Masalah (gejala):** Beranda dan daftar kamar tidak memuat data. Layar menampilkan "Call to undefined relationship [fasilitas] on model [App\Models\Room]" dengan tombol Coba lagi.
- **Langkah reproduksi:** Jalankan backend (php artisan serve) dan aplikasi Flutter, login, lalu buka Beranda atau tab Pilih kamar.
- **Investigasi (bukti isolasi lapisan):** Network tab: request GET /api/rooms mengembalikan status 500 dan isi respons memuat pesan error tentang relasi fasilitas (docs/img/bug2-isolasi-network.png). Log backend storage/logs/laravel.log memuat RelationNotFoundException dengan model Room dan relasi fasilitas (docs/img/bug2-isolasi-log.png). Jadi error berasal dari backend, bukan dari parsing di aplikasi.
- **Hipotesis (ditulis sebelum bertanya ke AI):** Saya menduga masalahnya di RoomController@index (backend), bukan di aplikasi. Alasannya, pesan error dan log sama-sama menyebut relasi fasilitas tidak terdefinisi pada model Room, dan error muncul sebagai respons dari API. Kemungkinan query index() memanggil eager loading dengan nama relasi yang salah, sedangkan relasi di model memakai nama lain (misalnya facilities seperti pada show()). Catatan kejujuran: draf hipotesis ini dirumuskan dengan bantuan asisten AI berdasarkan bukti Network tab dan log, sebelum meminta analisis kode dan solusi. Bug 2 adalah bug simulasi yang sengaja dibuat.
- **Hasil verifikasi AI (konfirmasi/bantah dan bukti):** AI mengonfirmasi hipotesis. Bukti: pemeriksaan model Room dengan Select-String pada pola "function " menunjukkan model hanya mendefinisikan relasi facilities() (BelongsToMany), bookings(), dan damageReports(), tanpa fasilitas(). RoomController@index memanggil with('fasilitas'), nama relasi yang tidak ada. Setelah with('fasilitas') dihapus dari index(), Beranda memuat data dan tab Pilih kamar menampilkan kamar (docs/img/bug2-after.png).
- **Root cause:** Pada RoomController@index, query memakai eager loading with('fasilitas'). Relasi fasilitas tidak didefinisikan di model Room (yang ada facilities), sehingga Laravel melempar RelationNotFoundException dan API mengembalikan status 500.
- **Solusi:** Menghapus with('fasilitas') dari query index() sehingga kembali ke bentuk asli: Room::query()->orderBy('code')->get(). Perubahan hanya satu baris di RoomController.php.
- **Commit fix:** `46e53bb` (repo backend rusunawa_api)
- **Pelajaran:** Pesan error dan log sudah menyebut nama relasi dan model yang bermasalah, jadi isolasi lapisan lewat Network tab dan log backend langsung menunjuk lokasi bug. Nama relasi di eager loading harus sama persis dengan nama method di model; kesalahan nama baru muncul saat runtime.
- **Bukti:** before: docs/img/bug2-before.png, isolasi: docs/img/bug2-isolasi-network.png dan docs/img/bug2-isolasi-log.png, after: docs/img/bug2-after.png

## Bug 3: Deposit kamar B-202 tampil jauh lebih kecil dari seharusnya
- **Lapisan:** database (data tabel rooms, diakses lewat Laravel)
- **Jenis:** simulasi (bug sengaja dibuat di repo backend rusunawa_api lewat migrasi data, commit cf69590 "test: introduce simulated bug in rooms deposit data")
- **Masalah (gejala):** Di layar Detail kamar B-202, deposit tampil Rp750, jauh lebih kecil dari kamar lain yang bernilai ratusan ribu rupiah. Tidak ada pesan error di aplikasi (docs/img/bug3-before.png).
- **Langkah reproduksi:** Jalankan backend (php artisan serve) dan aplikasi Flutter, login, buka tab Pilih kamar, lalu pilih B-202 dan lihat kartu Deposit kamar di layar Detail kamar.
- **Investigasi (bukti isolasi lapisan):** Network tab: GET /api/rooms berstatus 200 tanpa error (docs/img/bug3-isolasi-network.png), jadi request ke backend berhasil. Pengecekan langsung ke database lewat php artisan tinker menunjukkan deposit B-202 bernilai 750 di tabel rooms, sementara kamar lain bernilai 450000 sampai 600000 (docs/img/bug3-isolasi-db.png). RoomResource meneruskan kolom deposit tanpa transformasi dan Room.fromJson membaca json["deposit"] apa adanya, sehingga angka yang salah sudah ada di database sebelum sampai ke API dan aplikasi.
- **Hipotesis (ditulis sebelum bertanya ke AI):** Saya menduga masalahnya ada di data tabel rooms (database), bukan di aplikasi dan bukan di logika backend. Alasannya, API berstatus sukses tanpa error, tampilan di layar sama dengan nilai di database, dan cek langsung ke database menunjukkan deposit B-202 sudah salah. Kemungkinan nilai deposit kamar B-202 terubah atau salah isi di tabel rooms, misalnya lewat migrasi atau seeder yang salah. Catatan kejujuran: draf hipotesis ini dirumuskan dengan bantuan asisten AI berdasarkan bukti Network tab dan database, sebelum meminta analisis kode dan solusi. Bug 3 adalah bug simulasi yang sengaja dibuat.
- **Hasil verifikasi AI (konfirmasi/bantah dan bukti):** AI mengonfirmasi hipotesis. Bukti: seeder RoomSeeder menulis deposit B-202 sebesar 750000, sedangkan migrasi 2026_12_03_000001_simulate_wrong_room_deposit mengubahnya menjadi 750 pada up(). Jadi seeder benar dan data di database yang salah. Setelah migrasi fix mengembalikan nilai ke 750000, tinker menampilkan 750000 dan layar Detail kamar menampilkan Rp750.000 (docs/img/bug3-after.png).
- **Root cause:** Nilai kolom deposit kamar B-202 di tabel rooms terubah menjadi 750 oleh migrasi data yang salah. API dan aplikasi hanya meneruskan nilai itu tanpa transformasi, sehingga layar menampilkan angka yang keliru.
- **Solusi:** Menambah migrasi baru 2026_12_03_000002_fix_room_b202_deposit yang mengembalikan deposit B-202 ke 750000. Migrasi bug tidak diedit karena sudah pernah dijalankan.
- **Commit fix:** `234cb61` (repo backend rusunawa_api)
- **Pelajaran:** Jika API berstatus 200 tetapi angkanya keliru, cek langsung isi database sebelum menyalahkan aplikasi atau logika backend. Perubahan data yang sudah berjalan diperbaiki dengan migrasi baru, bukan dengan mengedit migrasi lama.
- **Bukti:** before: docs/img/bug3-before.png, isolasi: docs/img/bug3-isolasi-network.png dan docs/img/bug3-isolasi-db.png, after: docs/img/bug3-after.png