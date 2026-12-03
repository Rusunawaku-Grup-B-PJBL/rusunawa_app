# Eksperimen Prompt AI: Prompt Buruk vs Prompt Baik

**Bug yang dipilih:** Bug 1 (frontend Flutter, filter Lantai 1 menampilkan 0 dari 6 kamar). Alasannya, bug ini punya gejala jelas dan bukti isolasi lengkap di `debugging_log.md`.

**Kondisi eksperimen:** AI yang sama (Claude), model Claude Sonnet 5.5 (akun gratis). Kedua prompt dikirim di chat baru yang terpisah pada akun yang sama, tanggal 3 Desember 2026: prompt baik pukul 18.01 dan prompt buruk pukul 18.06 (waktu laptop). Pengaturan "Buat memori dari chat" pada akun itu nonaktif. Prompt baik dikirim ulang agar sesi setara dengan prompt buruk. Jawaban di `bug1_prompt_evidence.md` berasal dari sesi sebelumnya dan tidak dipakai di sini. Pada jawaban baik, label bahasa "dart" yang terbawa saat menyalin dihapus, selebihnya isi jawaban tidak diubah.

## Prompt buruk

```
Filter lantai di aplikasi saya tidak jalan, kok bisa ya? Tolong benerin.
```

### Jawaban AI (prompt buruk)

Saya belum bisa melihat kodenya, jadi belum bisa menebak penyebab pastinya. Tidak ada file atau potongan kode yang terlampir di pesan ini, mungkin belum ter-upload.
Supaya bisa langsung saya benerin, tolong kirim:

1. Kode yang relevan: komponen/fungsi filter lantai, plus bagian yang menampilkan daftar hasilnya (tempel langsung di chat atau upload filenya).
2. Gejalanya: apa yang terjadi saat filter dipilih? Daftar tidak berubah sama sekali, kosong, error, atau hasilnya salah?
3. Konteks singkat: bahasa/framework yang dipakai (React, Vue, Flutter, PHP, dll.) dan, kalau ada, pesan error dari console.

Sambil menunggu, penyebab yang paling sering untuk kasus filter seperti ini:

* Tipe data tidak cocok: nilai lantai dari dropdown berupa string (`"2"`), sedangkan data aslinya angka (`2`), jadi perbandingan `===` selalu salah.
* State tidak ter-update: filter diubah tapi daftar yang ditampilkan masih memakai data asli, bukan hasil filter. Atau state dimutasi langsung sehingga UI tidak re-render.
* Event handler tidak terhubung: `onChange` salah nama, atau tidak memanggil fungsi filter.
* Nama field berbeda: misalnya data memakai `floor` tapi filter membaca `lantai` atau `level`.
* Filter menimpa data asli: setelah sekali difilter, data awal hilang sehingga pilihan berikutnya tidak menemukan apa-apa.
* Nilai default/"Semua" tidak ditangani, jadi hasilnya kosong saat tidak ada lantai yang dipilih.

Kirim kodenya, nanti saya cek dan perbaiki langsung.

## Prompt baik

```
Konteks: Aplikasi Flutter (Dio, ViewModel) terhubung ke backend Laravel REST API. Halaman Pilih kamar memfilter daftar kamar berdasarkan lantai.
Masalah: Filter Lantai 1 menampilkan "0 dari 6 kamar". Filter Semua menampilkan 6 kamar.
Investigasi: GET /api/rooms status 200. Respons memuat "floor": 1 untuk A-101 dan A-102, "floor": 2 untuk B-201 dan B-202. Console tidak menunjukkan error terkait rooms.
Hipotesis: Masalah ada di Room.fromJson. API mengirim floor dengan benar, tetapi nilai lantai gagal terbaca saat JSON diubah menjadi Room sehingga floor bernilai 0.
Kode terkait: floor: _asInt(json['lantai']), dan filter: case 'Lantai 1': return room.floor == 1;
Permintaan: Apakah hipotesis benar? Jelaskan root cause, perbaikan minimal, dan cara memverifikasinya.
```

### Jawaban AI (prompt baik)

Hipotesis Anda benar, dan bukti dari kode yang Anda tempelkan sudah cukup untuk memastikannya.
Root cause
Respons API memakai key `"floor"`, sedangkan `Room.fromJson` membaca key `json['lantai']`. Key `lantai` tidak ada di JSON, jadi `json['lantai']` bernilai `null`. Helper `_asInt(null)` kemungkinan besar mengembalikan fallback `0` (itu sebabnya tidak ada exception dan tidak ada error di console). Akibatnya semua `Room` punya `floor == 0`:

* Filter Semua: tidak ada pengecekan lantai, jadi 6 kamar tampil.
* Filter Lantai 1: `room.floor == 1` selalu `false`, jadi hasilnya 0 dari 6.

Ini juga menjelaskan mengapa error tidak muncul: parsing "berhasil", hanya salah nilai. Satu catatan: saya belum melihat isi `_asInt`, jadi bagian "fallback 0" adalah inferensi. Tetapi gejalanya (0 cocok, tanpa error) konsisten dengan itu.
Perbaikan minimal
Ganti key yang dibaca agar sama dengan yang dikirim API:

```dart
floor: _asInt(json['floor']),
```

Jika Anda perlu menoleransi kedua nama key (misalnya backend sedang transisi), bisa:

```dart
floor: _asInt(json['floor'] ?? json['lantai']),
```

Tetapi kalau kontrak API memang `floor`, cukup versi pertama; jangan menambah fallback yang tidak diperlukan.
Cara memverifikasi

1. Cek langsung di fromJson (paling cepat), tambahkan sementara:

```dart
debugPrint('raw floor=${json['floor']}, lantai=${json['lantai']}');
```

Sebelum perbaikan Anda akan melihat `floor=1, lantai=null`.
2. Unit test yang mengunci perilaku ini:

```dart
test('Room.fromJson membaca floor', () {
  final room = Room.fromJson({
    'id': 1,
    'room_number': 'A-101', // sesuaikan dengan field model Anda
    'floor': 1,
  });
  expect(room.floor, 1);
});
```

Test ini harus gagal sebelum perbaikan dan lulus sesudahnya. Sesuaikan field lain dengan konstruktor `Room` Anda.
3. Uji di aplikasi: Lantai 1 harus menampilkan 2 dari 6 (A-101, A-102), Lantai 2 menampilkan B-201 dan B-202, dan Semua tetap 6.

Hal yang perlu diperiksa sekalian

* Cek key lain di `fromJson` (nomor kamar, harga, status, dll.) terhadap respons API. Kalau satu key salah nama, besar kemungkinan yang lain juga, dan fallback diam-diam seperti ini menyembunyikannya.
* Pertimbangkan membuat `_asInt` gagal lebih keras (mis. `assert` atau log di mode debug) ketika nilainya `null` pada field wajib, supaya salah key terdeteksi lebih cepat di masa depan.

## Refleksi

Prompt buruk hanya berisi keluhan umum, sehingga AI tidak punya bahan untuk mendiagnosis. Jawabannya meminta kode, gejala, dan framework, lalu menawarkan enam penyebab umum seperti tipe data tidak cocok, state tidak ter-update, dan nama field berbeda. Salah satu tebakan itu, nama field berbeda (misalnya floor dan lantai), kebetulan sesuai bug kami. Namun tebakan itu hanya satu dari enam kemungkinan tanpa bukti, jadi kami tetap harus menyelidikinya sendiri.

Prompt baik memuat konteks, gejala, bukti isolasi lapisan (status 200 dan isi JSON), hipotesis, serta potongan kode. Hasilnya, AI langsung menunjuk root cause: aplikasi membaca kunci lantai padahal API mengirim floor. AI juga memberi perbaikan satu baris dan tiga cara verifikasi. AI mengakui bahwa isi _asInt belum ia lihat, sehingga dugaan nilai cadangan 0 hanya inferensi. Kejujuran itu membantu kami tahu bagian mana yang masih harus dicek sendiri. Ia juga menyarankan memeriksa kunci JSON lain di fromJson dan membuat _asInt lebih ketat, dua hal yang belum kami lakukan dan layak dicatat sebagai tindak lanjut.

Pelajaran utama: kualitas jawaban AI mengikuti kualitas bukti yang kami berikan. Investigasi dan hipotesis yang ditulis lebih dulu bukan formalitas. Keduanya mempersempit ruang tebakan dari banyak kemungkinan menjadi satu yang bisa diuji. Prompt baik juga membuat kami bisa memeriksa jawaban AI terhadap bukti sendiri, bukan sekadar mempercayainya. Keterbatasannya, eksperimen ini hanya satu bug dan satu kali percobaan per prompt, jadi hasilnya belum tentu berlaku umum.