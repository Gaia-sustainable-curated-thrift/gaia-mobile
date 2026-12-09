# GAIA Mobile

Aplikasi Flutter untuk marketplace thrifting GAIA. Aplikasi mobile mengambil data dari situs Django GAIA melalui Django REST Framework.

## Anggota dan pembagian modul

| Anggota | NPM | Modul |
| --- | --- | --- |
| Danar Iqbal Abi Zaidan Suharso | 2506534371 | User / Authentication |
| Kayla Kirana Ali Trimardhany | 2506603854 | Product / Listing |
| I Gede Devadatta A.D. | 2506622481 | Chat / Messaging |
| Salma Maharani | 2506586532 | Transaksi |
| Keisha Janice Maulina Napitupulu | 2506551232 | Review & Rating |

## Deskripsi aplikasi dan aktor

GAIA Mobile membantu pengguna menemukan pakaian preloved dan menggunakan marketplace Gaia.

- **Guest:** melihat katalog dan detail produk.
- **Pengguna terdaftar:** mengelola akun/listing, wishlist, chat, transaksi, dan review sesuai hak akses.
- **Admin/staff:** mengelola data dan menangani verifikasi pesanan sesuai izin.

## Modul dan API

| Modul | Cakupan | Endpoint |
| --- | --- | --- |
| User / Authentication | Autentikasi, profil, wishlist, dan keamanan akun | `/api/accounts/`; lihat [integrasi User](#modul-user-integrasi-mobile-dan-web) |
| Product / Listing | Katalog dan detail produk | `GET /api/products/`, `GET /api/products/<id>/`; operasi tulis memerlukan autentikasi |
| Chat / Messaging | Inbox, ruang chat, foto, penawaran harga, chat seller dan Gaia Care | `/api/chat/`; lihat [modul Chat](#modul-chat--messaging) |
| Transaksi | Keranjang dan pesanan | Dalam pengembangan |
| Review & Rating | Daftar, tambah, edit, dan hapus review seller dengan rating 1-5 | `/api/reviews/`; lihat [modul Review](#modul-review--rating) |

Data Product berasal dari endpoint Django REST Framework, bukan katalog statis dalam aplikasi.

## Modul User: integrasi mobile dan web

Penanggung jawab: **Danar Iqbal Abi Zaidan Suharso (2506534371)**.
Flutter memakai endpoint DRF `/api/accounts/` pada backend Django Gaia. Akun, profil, dan wishlist menggunakan tabel yang sama dengan web: perubahan profil/favorit dari salah satu aplikasi terlihat di aplikasi lain setelah dimuat ulang.

Fitur terhubung:

- Registrasi dan login menggunakan email atau username; validasi mengikuti form Django web.
- Melihat dan mengedit profil, termasuk foto dari galeri (JPG, PNG, atau WebP hingga 2 MB). Email tetap hanya bisa dibaca.
- Membuka wishlist dari katalog atau Akun. Detail produk mengambil status favorit lewat ID produk. Wishlist memakai pagination 12 item, membuka detail lewat ID, dan mendukung undo.
- Bagian Aktivitas saya menampilkan jumlah listing, pesanan, dan favorit. Produk Saya menampilkan foto, harga, kondisi, status, dan jumlah listing per filter.
- Verifikasi email dan reset password selesai di Flutter. Masukkan kode enam digit dari email di aplikasi.
- Ganti password, logout dengan konfirmasi, serta hapus akun di aplikasi. Akun dengan password menggunakannya untuk konfirmasi. Akun Google tanpa password memasukkan kode dari email terverifikasi. Kedua cara memerlukan frasa `DELETE` dan persetujuan. Backend menolak penghapusan saat ada pesanan aktif.
- Error jaringan, validasi backend, loading, dan sesi dicabut ditampilkan pada UI. Halaman privat memerlukan login.

Tombol Google di Android memakai pemilih akun Google. Flutter mengirim ID token ke Django untuk memperoleh sesi Gaia. Login Google, kode hapus akun, dan daftar produk sendiri memerlukan API dari [Gaia PR #45](https://github.com/Gaia-sustainable-curated-thrift/Gaia/pull/45).

### Kontrak API User

Semua respons berupa JSON; operasi 204 tidak mempunyai body. Endpoint privat memakai header `Authorization: Token <token>`. Login/register mengembalikan `{token, user}`; `user` memuat `id`, `full_name`, `username`, `email`, `phone`, `city`, `country`, `avatar_url`, `email_verified`, dan `has_password`. Error validasi berbentuk `{field: [pesan]}` atau `{detail: pesan}`.

| Metode | Endpoint | Data / fungsi |
| --- | --- | --- |
| POST | `/api/accounts/register/` | `full_name`, `email`, `password1`, `password2`, `verification_delivery: code` |
| POST | `/api/accounts/login/` | `username` (email atau username), `password` |
| GET, POST | `/api/accounts/google/` | Ambil client ID publik atau tukar `id_token` Google dengan token dan profil Gaia |
| POST | `/api/accounts/logout/` | Mencabut sesi perangkat saat ini; 204 |
| GET, PATCH | `/api/accounts/me/` | Profil sendiri dan jumlah aktivitas. PATCH menerima nama, username, phone, city, country, dan foto opsional di field `avatar` melalui multipart. |
| DELETE | `/api/accounts/me/` | `password` atau `code`, `confirmation: DELETE`, `acknowledge: true`; 204 |
| POST | `/api/accounts/me/deletion-code/` | Kirim kode 6 digit ke email terverifikasi untuk akun tanpa password |
| GET | `/api/accounts/products/?status=sold&page=1` | Produk milik pengguna. Status opsional `available` atau `sold`; 12 per halaman |
| GET | `/api/accounts/wishlist/?page=1` | `{count, next, previous, results}`; 12 item per halaman |
| GET, POST | `/api/accounts/wishlist/products/<product_id>/` | Cek atau simpan favorit berdasarkan ID produk |
| DELETE | `/api/accounts/wishlist/<item_id>/` | Soft delete item sendiri; 204 |
| POST | `/api/accounts/wishlist/<item_id>/restore/` | Memulihkan item sendiri untuk undo |
| POST | `/api/accounts/verify/code/` | Mengirim kode verifikasi ke email akun |
| POST | `/api/accounts/verify/confirm/` | `code`; mengembalikan profil terverifikasi |
| POST | `/api/accounts/password/change/` | `old_password`, `new_password1`, `new_password2`; masuk ulang setelah berhasil |
| POST | `/api/accounts/password/reset/code/` | `email`; mengirim kode untuk akun yang bisa dipulihkan |
| POST | `/api/accounts/password/reset/confirm/` | `email`, `code`, `new_password1`, `new_password2` |

Android menyimpan token di penyimpanan terenkripsi berbasis Keystore dan iOS di Keychain. Saat aplikasi dibuka, token divalidasi ke API. Sesi baru berlaku 30 hari per perangkat, dan logout mencabut sesi perangkat saat ini. Perubahan dan reset password mencabut semua sesi mobile akun. Preview browser menyimpan token di memori selama aplikasi berjalan.

### Backend dan konfigurasi

API awal modul User sudah digabung melalui [Gaia PR #36](https://github.com/Gaia-sustainable-curated-thrift/Gaia/pull/36) dan [deploy PWS berhasil](https://github.com/Gaia-sustainable-curated-thrift/Gaia/actions/runs/44764616682) pada 20 November 2026. Endpoint User publik sudah merespons JSON; `/me/` dan `/wishlist/` menolak guest dengan 401, pemeriksaan token dummy mengembalikan 401 Invalid token (tabel token tersedia), dan katalog Product tetap merespons 200.

Deploy backend yang memuat migrasi `accounts.0010_mobile_sessions_and_email_codes` sebelum mendistribusikan versi Flutter ini. Jalankan `python manage.py migrate` dan pastikan SMTP produksi bisa mengirim kode. PWS menjalankan workflow deploy dari `main`.

Daftarkan OAuth client Android di proyek Google Cloud yang sama dengan client Gaia di Django. Gunakan application ID `com.example.gaia_mobile` dan SHA-1 sertifikat yang menandatangani APK (`gradlew signingReport` untuk build lokal). Client ID server dibaca Flutter dari endpoint Django. Untuk iOS, daftarkan bundle ID, set `GAIA_GOOGLE_IOS_REVERSED_CLIENT_ID` sebagai build setting Xcode, dan jalankan Flutter dengan `--dart-define=GAIA_GOOGLE_IOS_CLIENT_ID=<client-id>`. Preview web menggunakan login email/password.

Default User: `https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/accounts/`.
Default Product tetap `https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/products/`.
Kedua konfigurasi menggunakan URL lengkap dengan trailing slash:

```bash
flutter run --dart-define=GAIA_USER_API_BASE_URL=http://10.0.2.2:8000/api/accounts/ --dart-define=GAIA_API_BASE_URL=http://10.0.2.2:8000/api/products/
```

Untuk perangkat fisik gunakan alamat server yang dapat dijangkau perangkat. Android release memiliki permission INTERNET; URL HTTPS publik adalah default. HTTP lokal hanya untuk pengembangan, dan dapat memerlukan konfigurasi cleartext khusus debug di perangkat.

### Verifikasi

```bash
flutter analyze
flutter test --concurrency=1
# Backend lokal terisolasi harus sudah berjalan dan sudah migrate.
# Gunakan EMAIL_BACKEND=django.core.mail.backends.locmem.EmailBackend untuk smoke test.
dart run tool/user_api_smoke.dart http://127.0.0.1:8897/api/accounts/
```

Smoke test membuat akun sementara, menjalankan HTTP nyata dari Dart ke Django, memeriksa unggah foto, profil, wishlist, serta pencabutan token setelah logout, lalu menghapus akun sementara. Hanya host localhost/127.0.0.1 diizinkan oleh script.

Untuk verifikasi rilis, pasang APK yang akan dibagikan. Uji login Google, tutup dan buka aplikasi, lalu cek verifikasi email dan reset dari inbox dengan akun tes. Ubah profil di HP dan muat ulang PWS, lalu simpan produk dari web dan cek wishlist di HP.

## Modul Review & Rating

Penanggung jawab: **Keisha Janice Maulina Napitupulu (2506551232)**.
Modul ini digunakan untuk melihat dan memberikan review kepada seller.
Ada dua pilihan tampilan, yaitu Semua review dan Review saya. Setelah login,
buyer bisa memilih pesanan selesai untuk menulis review, lalu mengedit atau
menghapus review sendiri. Formnya berisi rating 1-5, judul, dan komentar.

Flutter menggunakan token dari `UserSession` yang sama dengan modul akun.
Halaman Review dibuka melalui menu Account/Akun, lalu Review & Rating.
Jika sesi mobile berakhir, sesi login dibersihkan dan pengguna diminta masuk
kembali. Penolakan edit/hapus karena bukan penulis tidak menghapus sesi login.
`ReviewApi` mengirim request secara asinkron. Respons JSON diubah menjadi model
`Review` dan `ReviewOrder`, lalu ditampilkan oleh widget. `FutureBuilder`
menangani loading, error, dan data, sedangkan `setState` memperbarui tampilan
setelah tambah, edit, atau hapus review. Backend menentukan reviewer dari akun
yang login dan seller dari pesanan. Data review di Flutter dan website
tersimpan di database Django yang sama.

### Integrasi dengan PWS

Backend sudah di-merge lewat [Gaia PR #40](https://github.com/Gaia-sustainable-curated-thrift/Gaia/pull/40)
dan berhasil di-deploy ke PWS. Endpointnya bisa dibuka di
[API Review PWS](https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/reviews/).
Kode Flutter juga sudah di-merge lewat [GAIA Mobile PR #10](https://github.com/Gaia-sustainable-curated-thrift/gaia-mobile/pull/10).

Pada 6 Desember 2026, saya mencoba tambah, lihat, edit, dan hapus review lewat
Flutter Web, baik dengan backend lokal maupun PWS. Review yang ditambah dan
diedit di Flutter muncul di website setelah halaman dimuat ulang. Saat review
dihapus dari Flutter, review tersebut juga hilang dari website. Pilihan pesanan
selesai berhasil dimuat setelah login. Untuk pengujian ini, status pesanan uji
diubah menjadi Completed melalui admin.

### Endpoint utama Review

Seluruh path menggunakan awalan `/api/reviews/`. Operasi tulis dan data pribadi
memerlukan header `Authorization: Token <token>` dari modul User.

| Metode | Path | Fungsi |
| --- | --- | --- |
| GET | `/api/reviews/?page=1` | Membaca review dan rating publik dengan pagination. |
| GET | `/api/reviews/mine/?page=1` | Membaca review yang ditulis akun login. |
| GET | `/api/reviews/eligible-orders/?page=1` | Memilih pesanan selesai milik buyer yang belum direview. |
| POST | `/api/reviews/` | Menambah review dengan `order`, `rating`, `title`, dan `comment`. |
| PATCH, DELETE | `/api/reviews/<id>/` | Mengedit atau menghapus review sendiri. |

### Pengujian dan cara menjalankan

Pada pemeriksaan sebelumnya, 108 tes modul `reviews` di backend lulus.
Pada 9 Desember 2026, seluruh 65 tes Flutter lulus, termasuk 19 tes khusus Review.
`flutter analyze --no-pub` tidak menemukan masalah. Tes backend dan browser di
GitHub Actions pada PR #40 juga berhasil. Tes Flutter mencakup validasi form,
error API, tombol edit/hapus sesuai akun, logout saat request berjalan, dan
tampilan form pada lebar 320 px saat keyboard muncul. Saya juga mencoba
menyimpan form kosong untuk memastikan pesan validasinya muncul. Tes tambahan
mencakup pesanan yang baru selesai setelah hasil kosong, retry pemuatan pesanan
berikutnya, dan kembali ke halaman pertama ketika halaman review tidak tersedia.

Pengujian manual dilakukan lewat Flutter Web. APK release juga sudah berhasil
dibangun dan dijalankan di emulator Android. 

Tema aplikasi dan halaman Review memakai warna, font, dan logo dari website
GAIA. Pengaturannya ada di
`lib/theme/gaia_theme.dart`.

Penjelasan alur kode dan langkah demo ada di
[panduan modul Review](docs/review-rating.md).

```bash
flutter test --no-pub --concurrency=1
flutter analyze --no-pub

# Preview Flutter Web memakai API PWS bawaan, dari folder gaia-mobile.
flutter run -d web-server --no-pub --web-hostname=127.0.0.1 --web-port=5173
```

Untuk menguji backend lokal pada port 8001 melalui browser, gunakan base URL
Review `http://127.0.0.1:8001/api/reviews/` dan User
`http://127.0.0.1:8001/api/accounts/` melalui `--dart-define` masing-masing
`GAIA_REVIEW_API_BASE_URL` dan `GAIA_USER_API_BASE_URL`. Pada emulator Android,
alamat komputer host menggunakan `10.0.2.2` dengan port backend yang sama.
Akun dan pesanan database lokal terpisah dari PWS.

**Penggunaan AI pada modul Review:** ChatGPT digunakan untuk membantu penulisan
dan penyederhanaan kode, tes otomatis, serta dokumentasi. Saya menguji alur review
secara manual di lingkungan lokal dan PWS.

## Modul Chat / Messaging

Penanggung jawab: **I Gede Devadatta A.D. (2506622481)**.
Chat menghubungkan buyer dengan seller untuk tanya jawab dan tawar-menawar, serta
user dengan Gaia Care untuk bantuan umum dan pertanyaan pesanan. Data chat di
Flutter dan website memakai tabel `Conversation` dan `Message` yang sama, jadi
pesan yang dikirim dari salah satu aplikasi muncul di aplikasi lain.

Fitur di Flutter:

- Inbox berisi daftar chat, pencarian (nama, produk, nomor pesanan), filter belum dibaca, dan badge jumlah pesan baru. Inbox diperbarui otomatis tiap 15 detik dan bisa ditarik untuk refresh.
- Tombol **Gaia Care** di inbox membuka chat bantuan.
- Tombol **Chat Seller** di detail produk membuka (atau melanjutkan) chat dengan seller produk tersebut.
- Ruang chat menampilkan kartu produk, pesan teks, foto, kartu produk, pesan sistem, dan status *Dibaca*. Pesan baru diambil tiap 4 detik.
- Kirim teks dan foto dari galeri (maksimal 5 MB).
- Buyer dapat mengajukan penawaran harga. Seller dapat menerima atau menolaknya, dan harga yang diterima dipakai saat checkout (sama seperti web).
- Error jaringan, sesi berakhir (token dicabut), dan halaman kosong ditampilkan di UI. Tanpa login, tab Chat menampilkan ajakan masuk dan tidak mengirim request.

Flutter memakai token dari `UserSession` modul User. `ChatApi` mengirim header
`Authorization: Token <token>`, lalu JSON diubah menjadi model `Conversation` dan
`ChatMessage`. Aturan chat (hanya peserta yang bisa membaca, buyer tidak bisa chat
listing sendiri, hanya buyer yang bisa menawar, hanya seller yang bisa menjawab
penawaran) dicek di backend lewat `chat/services.py` yang sama dengan web.

### Endpoint Chat

Semua path memakai awalan `/api/chat/` dan memerlukan login. User hanya dapat
mengakses chat yang diikutinya; chat orang lain mengembalikan 404.

| Metode | Path | Fungsi |
| --- | --- | --- |
| GET | `conversations/?q=&filter=unread` | Inbox, dengan pencarian dan filter belum dibaca. |
| GET | `conversations/<id>/` | Detail satu chat, termasuk `role` (buyer/seller) dan `can_offer`. |
| GET | `conversations/unread-count/` | Total pesan belum dibaca. |
| POST | `conversations/start/` | Buka chat: `{"product_id": id}` dengan seller, `{"order_id": id}` dengan Gaia Care tentang pesanan, atau `{}` untuk bantuan Gaia Care. |
| GET | `conversations/<id>/messages/?after=<id>` | Daftar pesan; pesan lawan bicara ditandai dibaca. |
| POST | `conversations/<id>/messages/` | Kirim pesan: `text` (`body`), `image` (multipart `image`), `offer` (`offer_price`), atau `product` (`product`). |
| POST | `conversations/<id>/offers/<message_id>/` | Seller menjawab penawaran dengan `{"action": "accept"}` atau `"decline"`. |

Default URL: `https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/chat/`. Untuk server lokal:

```bash
flutter run --dart-define=GAIA_CHAT_API_URL=http://10.0.2.2:8000/api/chat/
```

### Pengujian

Backend: `python manage.py test chat` (tes API ada di `chat/test_api.py`).
Flutter: `flutter test test/chat_test.dart` menguji inbox, kirim pesan dengan token,
penawaran buyer, jawaban seller, sesi berakhir, dan tombol Chat Seller untuk guest.

## Alur integrasi data

Flutter mengirim request HTTP ke endpoint DRF di situs Django Gaia. Viewset mengambil atau mengubah data model, serializer mengirim JSON, lalu Flutter mem-parsing JSON menjadi model `Product` untuk ditampilkan di katalog dan detail. Perubahan listing melalui API dibatasi untuk pengguna terautentikasi dan pemilik listing.

Endpoint bawaan: `https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/products/`. Untuk emulator Android dengan server Django lokal, jalankan:

```bash
flutter run --dart-define=GAIA_API_BASE_URL=http://10.0.2.2:8000/api/products/
```

Pada perangkat fisik, gunakan alamat IP komputer yang menjalankan Django.

## Desain

[Figma GAIA](https://www.figma.com/design/gTTsLkfL1qaaPdEomnRfKf/Gaia?node-id=1-4&t=S3z03qUIKvsz1lNL-1)

## Menjalankan

```bash
flutter pub get
flutter run
```

## APK

Tautan APK akan ditambahkan setelah rilis.

## AI Disclosure

OpenAI ChatGPT digunakan untuk membantu implementasi awal dan dokumentasi. Kode ditinjau serta diuji oleh pengembang; keputusan desain dan integrasi menjadi tanggung jawab tim.
