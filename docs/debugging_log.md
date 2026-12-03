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

## Bug 2: [judul singkat]
- **Lapisan:**
- **Jenis:**
- **Masalah (gejala):**
- **Langkah reproduksi:**
- **Investigasi (bukti isolasi lapisan):**
- **Hipotesis (ditulis sebelum bertanya ke AI):**
- **Hasil verifikasi AI (konfirmasi/bantah dan bukti):**
- **Root cause:**
- **Solusi:**
- **Commit fix:**
- **Pelajaran:**
- **Bukti:** before: `docs/img/bug2-before.png`, after: `docs/img/bug2-after.png`

## Bug 3: [judul singkat]
- **Lapisan:**
- **Jenis:**
- **Masalah (gejala):**
- **Langkah reproduksi:**
- **Investigasi (bukti isolasi lapisan):**
- **Hipotesis (ditulis sebelum bertanya ke AI):**
- **Hasil verifikasi AI (konfirmasi/bantah dan bukti):**
- **Root cause:**
- **Solusi:**
- **Commit fix:**
- **Pelajaran:**
- **Bukti:** before: `docs/img/bug3-before.png`, after: `docs/img/bug3-after.png`