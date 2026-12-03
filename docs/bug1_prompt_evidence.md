# Bukti prompt Bug 1 (format konteks, masalah, investigasi, hipotesis, kode, permintaan)

Konteks: Aplikasi Flutter (Dio, ViewModel) terhubung ke backend Laravel REST API. Halaman Pilih kamar memfilter daftar kamar berdasarkan lantai.
Masalah: Filter Lantai 1 menampilkan "0 dari 6 kamar". Filter Semua menampilkan 6 kamar.
Investigasi: GET /api/rooms status 200. Respons memuat "floor": 1 untuk A-101 dan A-102, "floor": 2 untuk B-201 dan B-202. Console tidak menunjukkan error terkait rooms.
Hipotesis: Masalah ada di Room.fromJson. API mengirim floor dengan benar, tetapi nilai lantai gagal terbaca saat JSON diubah menjadi Room sehingga floor bernilai 0.
Kode terkait: floor: _asInt(json['lantai']), dan filter: case 'Lantai 1': return room.floor == 1;
Permintaan: Apakah hipotesis benar? Jelaskan root cause, perbaikan minimal, dan cara memverifikasinya.

## Jawaban AI
Hipotesis terkonfirmasi. API mengirim kunci floor, tetapi Room.fromJson membaca json['lantai']. Kunci itu tidak ada di respons, sehingga floor bernilai 0 dan filter room.floor == 1 tidak cocok dengan kamar mana pun. Perbaikan minimal: ganti 'lantai' menjadi 'floor'. Verifikasi: filter Lantai 1 menampilkan 2 kamar, Lantai 2 menampilkan 2 kamar.