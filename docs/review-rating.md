# Panduan memahami dan mendemokan Review & Rating

Keisha Janice Maulina Napitupulu — 2506551232.

## Cakupan versi sederhana

Ada dua layar: daftar review dan form tambah/edit. Fitur inti adalah membaca
review/rating, menambah review dari pesanan selesai, mengedit review sendiri,
dan menghapus dengan konfirmasi. Semua data berasal dari API Django.
Pada navigasi terbaru, buka Account/Akun → Review & Rating untuk masuk ke modul ini.
Backend website tetap memiliki fitur lamanya; Flutter berfokus pada CRUD inti.

Rancangan dua layar ada di [wireframe](review-wireframe.svg). Tampilan mobile
memakai warna, font, dan logo dari website GAIA.

## Tampilan GAIA

Tema bersama ada di `lib/core/theme/gaia_theme.dart`. Halaman Review memakai latar
krem, kartu putih, filter hijau zaitun, dan tombol tulis/simpan burgundy.
Form tetap bisa digulir ketika keyboard muncul.

| Bagian | Pilihan |
| --- | --- |
| Latar | Krem `#FBF9F2` |
| Warna utama | Hijau zaitun `#6B6F2D` |
| Aksen | Burgundy `#740F35` |
| Teks | `#252710`, teks pendamping `#70706E` |
| Font | Plus Jakarta Sans untuk isi, Cormorant Garamond untuk judul |
| Bentuk | Sudut kartu 16 px, tombol 12 px, input 8 px |

Logo dan font diambil dari aset website. Font disimpan di `assets/fonts`
beserta lisensinya, sehingga tidak perlu diunduh saat aplikasi dibuka.
Ikon Android memakai logo GAIA untuk versi lama maupun adaptive icon.
Perubahan mencakup tema, header/navigasi bersama, dan dua halaman Review.

## Hubungan empat file inti

| File | Tanggung jawab | Kalimat penjelasan saat demo |
| --- | --- | --- |
| `lib/features/review/domain/entities/review.dart` | Mengubah JSON menjadi `Review`, `ReviewOrder`, dan hasil per halaman. | Model membuat data API mudah dipakai oleh widget. |
| `lib/features/review/data/review_api.dart` | Mengirim HTTP GET/POST/PATCH/DELETE, token, JSON, dan menerjemahkan error. | Service memisahkan komunikasi server dari tampilan. |
| `lib/features/review/presentation/pages/review_page.dart` | Membaca review, memilih Semua review/Review saya, membuka form, menghapus, dan berpindah halaman. | Halaman memanggil service lalu menampilkan hasilnya. |
| `lib/features/review/presentation/pages/review_form.dart` | Memilih pesanan, memvalidasi rating/judul/komentar, dan mengirim tambah/edit. | Satu form dipakai dua mode; keberadaan review menentukan tambah atau edit. |

Urutan data saat membaca:

`ReviewPage → ReviewApi.fetchReviews → GET API Django → JSON → Review.fromJson → widget`

Urutan data saat menulis:

`Form.validate → ReviewApi.save → POST/PATCH → serializer Django → database → kembali dan muat ulang daftar`

Backend tetap menjadi pemeriksa akhir: token menentukan pengguna, pesanan
menentukan seller, dan hanya penulis boleh edit/hapus. Menyembunyikan tombol
di Flutter saja tidak cukup untuk menjaga hak akses.

## State dan operasi asinkron

- `UserScope`/`UserSession` yang sudah dibuat tim menyimpan identitas dan token.
  Modul Review tidak membuat sistem login atau penyimpanan token baru.
- `_future` menyimpan request daftar. `FutureBuilder` menampilkan indikator
  loading, pesan error dengan Coba lagi, atau daftar ketika request selesai.
- `setState` memperbarui pilihan tampilan, nomor halaman, dan status menyimpan.
  Setelah create/update/delete berhasil, daftar diambil ulang dari server.
- `await` menunggu API tanpa memblokir UI. Tombol simpan dinonaktifkan selama
  request; `try/catch/finally` menangani error dan memulihkan status tombol.
- `mounted` memastikan widget masih ada sebelum mengubah tampilannya setelah
  `await`. Pemeriksaan token menghindari pembaruan UI dari akun sebelumnya.
- Form memakai `ListView`, batas lebar 680 px, dan `SafeArea` agar dapat digulir
  saat keyboard muncul. Layout perlu diuji juga pada perangkat nyata.

## Pemetaan ketentuan PDF

| Ketentuan | Bukti implementasi |
| --- | --- |
| API Django REST Framework | Serializer/viewset di app `reviews` repository backend Gaia. |
| Layout dan input Flutter | Card, ChoiceChip, DropdownButtonFormField, TextFormField, FilledButton, dan AlertDialog. |
| Event handling | Memilih tab/halaman, memilih pesanan/rating, submit, edit, hapus, retry, dan konfirmasi. |
| Request asinkron | Method `Future` dengan `async/await` di `ReviewApi`. |
| Parsing dan penampilan JSON | `fromJson` pada model; `FutureBuilder` dan kartu review pada halaman. |
| Integrasi aplikasi | Menu Account/Akun membuka Review & Rating, yang memakai `UserSession` bersama. |

## Pemetaan rubrik BRP dari screenshot

Persentase berikut adalah bobot komponen dalam penilaian individu mobile,
bukan persentase langsung nilai akhir mata kuliah. Ini pemetaan bukti,
bukan jaminan skor; dosen/asisten menilai implementasi dan penguasaan saat demo.

| Komponen individu | Bobot | Yang disiapkan |
| --- | --- | --- |
| Flutter Foundation, Widget and Layouting | 25% | Struktur dua layar, widget Material, batas lebar, form scrollable dan tes keyboard pada 320 px. |
| API Integration and Data Transaction (CRUD) | 20% | GET/POST/PATCH/DELETE, loading/error/success, token bersama, serta pemuatan ulang data. |
| Event Handling Implementation | 20% | Validasi wajib/rating/panjang input, konfirmasi hapus, feedback snackbar, dan tombol dinonaktifkan saat request. |
| Git Contribution & Code Ownership | 10% | Saya memakai branch sendiri dan memeriksa perubahan sebelum commit/push manual. |
| Live Coding with Asdos | 15% | Penjelasan alur empat file dan latihan perubahan kecil di bawah. |
| Group Presentation (Individual Performance) | 10% | Alur demo lengkap, penjelasan validasi, dan jawaban Q&A dengan pemahaman sendiri. |

Rubrik tingkat 4 juga menyebut kemampuan lanjutan seperti custom widget/animasi,
desain mobile-tablet, caching offline/optimistic UI atau optimasi query, serta
penguasaan live coding dan analisis tradeoff. Versi sederhana ini memprioritaskan
CRUD, UI yang stabil, dan penguasaan; tidak mengklaim seluruh deskriptor tingkat
4 terpenuhi. `Provider` tertulis sebagai contoh state management, bukan nama
package wajib; versi ini memakai `FutureBuilder`, `setState`, dan `UserSession`
berbasis ChangeNotifier yang sudah ada di kelompok.

Bagian kelompok (30% dari penilaian proyek mobile) mencakup arsitektur API dan
deployment 20%, fondasi/navigasi/integrasi Flutter 35%, kolaborasi Git 15%,
dokumentasi/AI disclosure 5%, dan presentasi/demo sistem 25%. Pencapaian bagian
kelompok bergantung pada integrasi seluruh tim, deployment dan APK.

## Endpoint yang perlu dikuasai

Base URL: `https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/reviews/`.

| Method | Path | Maksud |
| --- | --- | --- |
| GET | `?page=1` | Membaca review publik. |
| GET | `mine/?page=1` | Membaca review milik akun login. |
| GET | `eligible-orders/?page=1` | Pilihan pesanan selesai milik buyer yang belum direview. |
| POST | path kosong | Membuat review: order, rating, title, comment. |
| PATCH | `<id>/` | Mengubah rating, title, comment; pesanan dan penulis tidak diubah. |
| DELETE | `<id>/` | Menghapus review sendiri; respons sukses 204 tanpa body. |

Endpoint daftar mengembalikan `results` dan `next`. Tombol halaman penting
karena backend tidak mengirim semua data sekaligus. Flutter menggunakan nomor
halaman pada base URL sendiri, bukan mengikuti tautan ke host lain.

## Latihan demo dan live coding

1. Buka Account/Akun → Review & Rating sebagai guest; tunjukkan review dan rating
   tanpa tombol tulis/edit/hapus.
2. Login buyer melalui Akun. Pilih Tulis review dan coba submit kosong untuk
   memperlihatkan validasi input.
3. Pilih pesanan selesai, isi rating/judul/komentar, dan simpan. Jelaskan bahwa
   seller berasal dari pesanan dan reviewer dari token, bukan input pengguna.
4. Muat ulang review seller pada website dan tunjukkan data yang sama.
5. Buka Review saya, edit komentar, lalu cek perubahan pada website.
6. Hapus review: coba Batal dahulu, lalu konfirmasi dan tunjukkan daftar diperbarui.
7. Tunjukkan Coba lagi saat koneksi bermasalah; jelaskan loading dan pesan sukses.

Latihan perubahan kecil yang bisa dilakukan sendiri:

- Ubah label tombol Simpan review dan jelaskan bahwa itu perubahan widget.
- Tambahkan validasi komentar minimal 10 karakter pada `validator` form.
- Tambahkan jumlah review di halaman menggunakan `result.items.length`.
- Tunjukkan perbedaan POST saat `id == null` dan PATCH ketika `id` tersedia.

Jawaban Q&A yang perlu dipahami:

- **Mengapa token?** Backend harus mengetahui siapa yang membuat atau mengubah data.
- **Mengapa JSON diubah menjadi model?** Agar widget mengakses properti yang jelas
  seperti `review.rating`, bukan membaca key JSON berulang kali.
- **Mengapa validasi dua tempat?** Flutter membantu pengguna; backend tetap menolak
  request tidak sah jika klien dimodifikasi.
- **Mengapa muat ulang setelah simpan?** Agar UI menampilkan data terbaru dari database.
- **Mengapa tidak memakai state library tambahan?** Dua layar ini cukup memakai
  state lokal dan FutureBuilder, sambil menggunakan sesi bersama yang sudah ada.

## Verifikasi dan langkah sebelum pengumpulan

```bash
flutter analyze --no-pub
flutter test --no-pub --concurrency=1
```

Tes Flutter menggunakan respons API uji. Backend memakai database pengujian
terpisah. Pemeriksaan backend sebelumnya meluluskan 108 tes modul reviews.
Pada 9 Desember 2026, seluruh 65 tes Flutter lulus, termasuk 19 tes khusus Review,
dan analyzer Flutter tidak menemukan masalah.

Penanganan sesi mengikuti pesan backend mobile yang baru. Jika server menyatakan
sesi berakhir, token dan akun dibersihkan melalui `UserSession`, lalu daftar
review publik dimuat kembali. Error izin edit/hapus tidak dianggap logout.

Tes pemulihan data mencakup Coba lagi setelah daftar pesanan kosong, retry
halaman pesanan berikutnya tanpa menghapus pilihan, serta kembali ke halaman
pertama jika halaman review sudah tidak tersedia.

## Hasil pengujian integrasi

Pada 6 Desember 2026:

- [Backend PR #40](https://github.com/Gaia-sustainable-curated-thrift/Gaia/pull/40)
  sudah digabung; CI backend/browser dan workflow deployment setelah merge berhasil.
- [Flutter PR #10](https://github.com/Gaia-sustainable-curated-thrift/gaia-mobile/pull/10)
  sudah digabung.
- Saya menguji CRUD melalui Flutter Web dengan backend lokal dan PWS.
  Review yang dibuat dan diedit terlihat pada API serta halaman review seller
  website PWS; review uji yang dihapus melalui Flutter hilang dari website.
- Token akun PWS berhasil dipakai untuk mengambil pilihan pesanan selesai.
  Request tanpa login dan token tidak valid juga diperiksa secara read-only:
  keduanya ditolak oleh endpoint yang bersangkutan.
- Validasi form kosong diuji manual pada lingkungan lokal. Pengujian otomatis
  mencakup form pada 320 px dengan keyboard, error server, dan pergantian sesi.

Status `completed` pada pesanan uji disiapkan melalui admin sebagai simulasi;
ini tidak membuktikan proses pembayaran eksternal. Pada 7 Desember 2026, APK
release juga berhasil dibangun dan dijalankan di emulator Android dengan logo
dan tema GAIA. APK akhir kelompok tetap perlu diuji setelah semua modul terintegrasi.

## Langkah yang masih perlu diselesaikan

- Tinjau perubahan lokal, lalu stage/commit/push manual per bagian yang selesai.
- Untuk sesi demo berikutnya, siapkan buyer/seller/pesanan `completed` khusus uji
  dari alur transaksi tim atau admin. Jangan memaksakan status pesanan nyata.
- Uji CRUD aplikasi Android dan kesamaan data website pada emulator/perangkat.
- Setelah semua modul terintegrasi, uji aplikasi bersama tim, buat APK akhir,
  unggah ke GitHub Releases dan Bitrise, lalu isi tautan APK di README sesuai PDF.
- Pelajari alur kode dan coba latihan perubahan kecil sebelum demo.

ChatGPT digunakan untuk membantu penulisan dan penyederhanaan kode, tes otomatis,
serta dokumentasi. Saya menguji alur review secara manual di lingkungan lokal
dan PWS.
