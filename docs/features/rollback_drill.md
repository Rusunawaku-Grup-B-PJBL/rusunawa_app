# Latihan Rollback Git

Video: https://drive.google.com/drive/folders/192yzWPdMPt6bwCyiigRNbP8WlYpCJYmd?usp=drive_link
Branch latihan: drill/rollback

## Ringkasan
| Skenario | Perintah | Hasil |
|---|---|---|
| Belum commit | git restore <file> | Perubahan dibuang |
| Commit belum push | git reset --soft HEAD~1 | Commit batal, perubahan tetap staged |
| Commit sudah push | git revert <hash> lalu git push | Dibatalkan lewat commit baru |
