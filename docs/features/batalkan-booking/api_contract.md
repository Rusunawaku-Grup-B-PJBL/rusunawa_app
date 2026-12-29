# PATCH /api/bookings/{booking}/cancel
Header: Authorization: Bearer <token>, Accept: application/json
Body: tidak ada

| Status | Kondisi |
|---|---|
| 200 | Berhasil, status menjadi dibatalkan |
| 401 | Tanpa token |
| 404 | Booking tidak ada atau milik user lain |
| 422 | Status bukan aktif atau pembayaran terverifikasi |

ERD tidak berubah: enum status sudah memiliki nilai dibatalkan.
