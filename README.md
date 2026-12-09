# GAIA Mobile

**GAIA Mobile** adalah aplikasi Flutter untuk **GAIA**, marketplace thrifting pakaian preloved. Pengguna dapat menelusuri katalog, mencari dan menyaring produk, menyimpan favorit, mengobrol dengan seller, memasukkan barang ke bag, melakukan checkout, memberi review, dan menjual pakaiannya sendiri. Semua data diambil dan diubah lewat **Django REST Framework** pada situs web GAIA (PWS) dari Proyek Tengah Semester, jadi web dan mobile memakai database yang sama.

| Informasi | Keterangan |
| --- | --- |
| **Aplikasi web (deployed, PWS)** | https://danar-iqbal-gaia.pws.cs.ui.ac.id |
| **Desain (Figma)** | [GAIA di Figma](https://www.figma.com/design/gTTsLkfL1qaaPdEomnRfKf/Gaia?node-id=1-4&t=iqtO4rdqrZvjgzCn-1) |
| **Repositori web / backend** | [Gaia](https://github.com/Gaia-sustainable-curated-thrift/Gaia) |
| **Repositori mobile** | [gaia-mobile](https://github.com/Gaia-sustainable-curated-thrift/gaia-mobile) |
| **APK** | [Unduh APK v1.0.1](https://github.com/Gaia-sustainable-curated-thrift/gaia-mobile/releases/download/v1.0.1/app-release.apk) |
| **Video demo** | [Tonton demo GAIA Mobile di YouTube](https://youtu.be/KKXWBSfDbn8) |

## Daftar Isi

- [Anggota dan pembagian modul](#anggota-dan-pembagian-modul)
- [Peran / aktor pengguna](#peran--aktor-pengguna)
- [Modul yang diimplementasikan](#modul-yang-diimplementasikan)
- [Tampilan aplikasi](#tampilan-aplikasi)
- [Alur integrasi data mobile dan web](#alur-integrasi-data-mobile-dan-web)
- [Sumber data (dataset)](#sumber-data-dataset)
- [Cara menjalankan](#cara-menjalankan)
- [Struktur proyek](#struktur-proyek)
- [Detail modul](#modul-product--listing): [Product](#modul-product--listing), [User](#modul-user-integrasi-mobile-dan-web), [Review](#modul-review--rating), [Chat](#modul-chat--messaging), [Transaksi](#modul-transaksi)
- [Alur kerja Git](#alur-kerja-git)
- [Desain](#desain)
- [APK](#apk)
- [AI Disclosure](#ai-disclosure)

## Anggota dan pembagian modul

| Anggota | NPM | Modul |
| --- | --- | --- |
| Danar Iqbal Abi Zaidan Suharso | 2506534371 | User / Authentication |
| Kayla Kirana Ali Trimardhany | 2506603854 | Product / Listing |
| I Gede Devadatta A.D. | 2506622481 | Chat / Messaging |
| Salma Maharani | 2506586532 | Transaksi |
| Keisha Janice Maulina Napitupulu | 2506551232 | Review & Rating |

## Peran / aktor pengguna

| Peran | Yang dapat dilakukan di aplikasi mobile |
| --- | --- |
| **Guest** | Melihat katalog, mencari dan menyaring produk, membuka detail produk, dan memakai shopping bag (disimpan di perangkat). Untuk wishlist, chat, checkout, review, dan listing, guest diminta login. |
| **Registered user** (buyer dan seller) | Semua yang bisa dilakukan guest, ditambah: mengelola profil, menyimpan wishlist, mengobrol dan menawar harga, checkout, memberi review seller, serta membuat, mengubah, dan menghapus listing sendiri. Bag tamu otomatis digabung ke bag akun saat login. |
| **Admin / staff** | Tidak memakai aplikasi mobile. Mengelola data lewat Django admin di web dan memverifikasi pembayaran serta pengiriman lewat Manage Orders. |

Pembatasan akses dicek di backend, bukan hanya di UI: misalnya hanya pemilik yang boleh mengubah atau menghapus listing, dan buyer tidak bisa membeli atau mengobrol dengan listing miliknya sendiri.

## Modul yang diimplementasikan

| Modul | Penanggung jawab | Cakupan | Endpoint utama |
| --- | --- | --- | --- |
| Product / Listing | Kayla | Katalog, pencarian dan filter, detail produk, shopping bag, buat/ubah/hapus listing | `/api/products/`, `/api/product-categories/`, `/api/bag/` ([detail](#modul-product--listing)) |
| User / Authentication | Danar | Registrasi, login (termasuk Google), profil, wishlist, keamanan akun | `/api/accounts/` ([detail](#modul-user-integrasi-mobile-dan-web)) |
| Chat / Messaging | Devadatta | Inbox, ruang chat, foto, penawaran harga, chat seller dan Gaia Care | `/api/chat/` ([detail](#modul-chat--messaging)) |
| Transaksi | Salma | Checkout dari bag dan daftar pesanan | `/api/transactions/` ([detail](#modul-transaksi)) |
| Review & Rating | Keisha | Daftar, tambah, ubah, dan hapus review seller dengan rating 1-5 | `/api/reviews/` ([detail](#modul-review--rating)) |

Seluruh data berasal dari endpoint Django REST Framework, bukan katalog statis di dalam aplikasi.

## Tampilan aplikasi

| Beranda | Kategori Women / Men |
| :---: | :---: |
| ![Beranda](docs/screenshots/product-home.jpg) | ![Kategori](docs/screenshots/product-categories.jpg) |

| Pencarian dengan filter | Detail produk |
| :---: | :---: |
| ![Filter pencarian](docs/screenshots/product-search-filters.jpg) | ![Detail produk](docs/screenshots/product-detail.jpg) |

| Add to bag (toast dan tombol "In bag") | Shopping bag |
| :---: | :---: |
| ![Add to bag](docs/screenshots/product-add-to-bag.jpg) | ![Shopping bag](docs/screenshots/product-bag.jpg) |

| Form listing, langkah 1 (Photos) | Form listing, langkah 2 (Details) |
| :---: | :---: |
| ![Listing foto](docs/screenshots/product-listing-photos.jpg) | ![Listing detail](docs/screenshots/product-listing-details.jpg) |


## Alur integrasi data mobile dan web

Aplikasi mobile **tidak punya database sendiri untuk data utama**. Flutter berbicara dengan situs web GAIA di PWS lewat web service Django REST Framework (DRF), sehingga perubahan di mobile langsung terlihat di web dan sebaliknya.

```mermaid
flowchart LR
    subgraph Mobile["Flutter (gaia-mobile)"]
        UI["Halaman (widget)"] --> CTRL["Controller / Service"]
        CTRL --> REPO["Repository / API client (package http)"]
    end
    REPO -- "HTTPS + JSON<br/>Authorization: Token ..." --> DRF
    subgraph Web["Django (Gaia, PWS)"]
        DRF["Viewset / APIView DRF"] --> SER["Serializer"]
        SER --> ORM["Django ORM"]
        ORM --> DB[("Database<br/>SQLite lokal / PostgreSQL produksi")]
    end
    WEB["Situs web (HTML + HTMX)"] --> ORM
```

Langkah umumnya:

1. Pengguna melakukan aksi di layar, misalnya menekan **Add to bag**.
2. Widget memanggil controller atau service (di sini `BagService`), yang memanggil API client (`package:http`). Request membawa header `Authorization: Token <token>` bila pengguna sudah login.
3. Django menerima request di endpoint DRF. Permission dan throttle dicek, serializer memvalidasi data, lalu ORM membaca atau menulis tabel yang **sama dengan yang dipakai situs web**.
4. Django membalas JSON. Flutter mem-parsing JSON menjadi model Dart (`Product`, `Conversation`, `Review`, dan lainnya) lalu memperbarui layar.
5. Kegagalan (jaringan putus, 401, 400 dengan pesan validasi) ditangkap dan ditampilkan sebagai pesan di UI.

Contoh alur lengkap, **Add to bag**:

```mermaid
sequenceDiagram
    participant U as Pengguna
    participant F as Flutter (BagToggleButton)
    participant S as BagService
    participant D as Django (POST /api/bag/)
    participant DB as Database
    U->>F: tekan "Add to bag"
    F->>S: add(produk)
    S-->>F: tombol langsung jadi "In bag" (optimistic)
    S->>D: product_id = 7, header Token
    D->>DB: simpan BasketItem (unik per user dan produk)
    D-->>S: 201 Created
    Note over S,F: Kalau server menolak (400/404/jaringan),<br/>tombol dikembalikan dan pesan error ditampilkan
```

Alur yang sama dipakai modul lain (wishlist, chat, checkout, review); perbedaannya hanya endpoint dan modelnya. Detail kontrak API tiap modul ada di bagian modul masing-masing.

## Sumber data (dataset)

GAIA **tidak memakai dataset publik atau API katalog eksternal**. Data berasal dari listing yang dibuat pengguna di web maupun mobile, ditambah fixture demo untuk pengembangan:

- **Katalog dasar dan thrift:** command `seed_products` dan `seed_thrift_catalog` pada backend menambahkan produk contoh dan 10 kategori (Women/Men dengan Tops, Bottoms, Shoes, Bags).
- **Katalog demo 100 produk:** `seed_demo_products` membuat 100 listing sintetis bernomor dengan ilustrasi proyek.
- **Akun, order, dan review:** akun dibuat lewat registrasi atau login Google; `seed_account_demo` dan `seed_reviews` hanya menambah data demo untuk uji tampilan.

Data demo bukan barang, pembayaran, transaksi, atau review nyata. Penjelasan lengkap ada di bagian [Sumber Data pada README backend](https://github.com/Gaia-sustainable-curated-thrift/Gaia#sumber-data-dataset).

## Cara menjalankan

### Prasyarat

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (diuji dengan Flutter 3.47, Dart SDK `^3.13`). Cek dengan `flutter --version` dan `flutter doctor`.
- Salah satu target: Chrome (paling mudah), emulator Android (Android Studio), atau HP Android.
- (Opsional, untuk backend lokal) Python 3 dan repositori [Gaia](https://github.com/Gaia-sustainable-curated-thrift/Gaia).

### 1. Ambil kode dan pasang dependensi

```bash
git clone https://github.com/Gaia-sustainable-curated-thrift/gaia-mobile.git
cd gaia-mobile
flutter pub get
```

### 2. Jalankan aplikasi (memakai backend PWS bawaan)

Tanpa konfigurasi apa pun, aplikasi memakai API di `https://danar-iqbal-gaia.pws.cs.ui.ac.id`.

```bash
# Browser (paling cepat untuk mencoba)
flutter run -d chrome

# Emulator atau HP yang tersambung
flutter devices
flutter run -d <id-perangkat>
```

### 3. Menjalankan dengan backend lokal (opsional)

Jalankan backend dari repositori Gaia (ringkasnya; detail ada di README-nya):

```bash
cd ../Gaia
python3 -m venv env && source env/bin/activate
pip install -r requirements-dev.txt
cp -n .env.example .env
python manage.py migrate
python manage.py seed_demo_products --username <username-akun-demo>   # opsional, data demo
python manage.py runserver
```

Lalu arahkan Flutter ke server lokal dengan `--dart-define`. **Emulator Android** memakai `10.0.2.2` untuk menjangkau komputer host; Chrome dan simulator iOS memakai `localhost`.

```bash
flutter run \
  --dart-define=GAIA_API_BASE_URL=http://10.0.2.2:8000/api/products/ \
  --dart-define=GAIA_BAG_API_BASE_URL=http://10.0.2.2:8000/api/bag/ \
  --dart-define=GAIA_USER_API_BASE_URL=http://10.0.2.2:8000/api/accounts/
```

| Variabel `--dart-define` | Dipakai untuk | Bawaan |
| --- | --- | --- |
| `GAIA_API_BASE_URL` | Product (`/api/products/`) | PWS |
| `GAIA_BAG_API_BASE_URL` | Shopping bag (`/api/bag/`) | PWS |
| `GAIA_USER_API_BASE_URL` | User (`/api/accounts/`) | PWS |
| `GAIA_CHAT_API_URL` | Chat (`/api/chat/`) | PWS |
| `GAIA_REVIEW_API_BASE_URL` | Review (`/api/reviews/`) | PWS |
| `GAIA_TRANSACTION_API_BASE_URL` | Transaksi (`/api/transactions/`) | PWS |

Semua URL memakai alamat lengkap dengan `/` di akhir. Untuk HP fisik, gunakan alamat IP komputer yang menjalankan Django (bukan `localhost`), dan pastikan keduanya satu jaringan. HTTP lokal hanya untuk pengembangan; build rilis memakai HTTPS PWS.

### 4. Analisis dan pengujian

```bash
flutter analyze
flutter test
```

Backend: `python manage.py test` pada repositori Gaia (tes API Product ada di `products/test_api.py`).

### 5. Membangun APK

```bash
flutter build apk --release
# hasil: build/app/outputs/flutter-apk/app-release.apk
```

### Mengatasi masalah umum

| Gejala | Penyebab dan solusi |
| --- | --- |
| Daftar produk kosong atau "Produk belum bisa dimuat" | Backend tidak terjangkau. Cek URL `--dart-define`, pastikan server jalan, dan di emulator Android pakai `10.0.2.2`. |
| Data tidak berubah setelah deploy backend | Pastikan deploy dari `main` berhasil (PWS), lalu muat ulang aplikasi. |
| Filter atau pencarian terasa tidak memakai server | Server lama mengabaikan parameter baru dan aplikasi menyaring ulang secara lokal, jadi hasilnya tetap benar. Deploy backend terbaru untuk efek penuh. |
| `flutter pub get` gagal | Perbarui Flutter (`flutter upgrade`) dan pastikan Dart SDK memenuhi `^3.13`. |

## Struktur proyek

Proyek memakai **clean architecture berbasis fitur**: tiap modul punya tiga lapisan, dan kode yang dipakai bersama ada di `core/`.

```text
lib/
  main.dart                       # titik masuk, tab navigasi, BagScope dan UserScope
  app_router.dart                 # tabel rute go_router: semua halaman terdaftar di sini
  core/
    design_system/                # warna, tipografi, tombol, kartu, animasi, format harga
    routing/                      # GaiaRoutes: alamat semua halaman
    theme/                        # GaiaTheme (alias warna design system)
  features/
    product/   bag/   user/   chat/   review/   transaction/
      domain/                     # entitas, interface repository, dan use case (tanpa Flutter UI, tanpa HTTP)
      data/                       # API client, cache, penyimpanan sesi
      presentation/               # halaman, widget, dan state (ChangeNotifier)
test/                             # tes mengikuti struktur lib/ (features/<modul>/, app/)
docs/                             # dokumentasi tambahan dan cuplikan layar
```

Aturan arah dependensi (presentation dan data bergantung pada domain, bukan sebaliknya):

```mermaid
flowchart LR
    P["presentation<br/>(halaman, widget, state)"] --> D["domain<br/>(entitas, interface repository)"]
    DA["data<br/>(API client, cache)"] --> D
    P -. memakai .-> DA
    P --> C["core<br/>(design system, tema)"]
    DA --> C
```

- `domain` tidak boleh mengimpor `data`, `presentation`, widget Flutter, atau paket infrastruktur.
- `data` tidak boleh mengimpor `presentation`.
- `core` tidak boleh mengimpor fitur mana pun.

Aturan ini dijaga oleh tes otomatis `test/architecture_test.dart`: kalau ada import yang melanggar, `flutter test` gagal dan menyebut file serta aturan yang dilanggar. Tes yang sama juga memastikan domain tidak memakai paket infrastruktur (`http`, penyimpanan perangkat, `image_picker`) dan entitas semua fitur tidak kembali memuat `fromJson`.

Yang sudah dipisahkan dengan benar (semua modul):

- **Entitas murni.** `Product` dan `ProductCategory` hanya berisi data. Membaca JSON adalah tugas `ProductMapper` di `data/`. Foto unggahan diwakili tipe domain `ListingPhoto`, jadi domain tidak bergantung pada `image_picker`.
- **Bag dipisah tiga.** `BagRepository` (kontrak, di `domain/`), `ApiBagRepository` (HTTP dan penyimpanan bag tamu, di `data/`), dan `BagService` (state UI saja, di `presentation/state/`).
- **Lapisan use case.** `GetCatalog`, `SearchProducts`, `CreateListing`, `AddToBag`, dan lainnya ada di `domain/usecases/`. Halaman dan state memanggil use case, bukan repository langsung.
- **Chat, Review, dan Transaksi** mengikuti pola yang sama: entitas murni, `*Mapper` di `data/`, interface `*Repository` di `domain/` (diimplementasikan `ChatApi`, `ReviewApi`, `TransactionApi`), dan use case (`GetConversations`, `SendOffer`, `GetReviews`, `SaveReview`, `GetTransactions`, ...). Halaman hanya mengenal interface, jadi API palsu bisa dipasang di tes. Wishlist di modul User memakai `WishlistMapper`.

Kompromi yang masih ada (jujur, supaya bisa dijelaskan):

- Modul **User** (login, profil, wishlist) belum punya interface repository dan use case: `UserApi` dan `UserSession` dipanggil langsung oleh halaman akun. Hanya pembacaan JSON wishlist yang sudah dipindah ke `WishlistMapper`.
- Pengecualian error (`ChatApiException`, `ReviewApiException`) masih didefinisikan di `data/` dan ditangkap langsung oleh halaman.
- `UserSession` (di `features/user/data`) dipakai fitur lain untuk token login, sehingga ada ketergantungan lintas fitur ke autentikasi.
- `BagService` membuat `ApiBagRepository` sebagai bawaan bila tidak diberi repository, jadi lapisan presentation mengenal implementasi data. Itu titik perakitan sederhana (tanpa dependency injection).

### Routing (go_router)

Perpindahan antarhalaman memakai paket **go_router**. Semua rute terdaftar di satu tempat, `lib/app_router.dart`; alamatnya ada di `core/routing/gaia_routes.dart`.

| Alamat | Halaman | Data lewat `extra` |
| --- | --- | --- |
| `/` | Beranda bertab (Home, Chat, Jual, Transaksi, Akun) | - |
| `/product/:id` | Detail produk | produk dan repository |
| `/search` | Hasil pencarian | kata kunci, aksi bag |
| `/collection` | Koleksi produk | judul, departemen, kategori |
| `/listing` | Form jual / ubah listing | produk (kalau mengubah) |
| `/chat/:id` | Ruang chat | percakapan dan token |
| `/login`, `/register` | Masuk dan daftar | `true` kalau harus kembali ke halaman sebelumnya |
| `/reviews/form` | Form review | review (kalau mengubah) |

- Halaman memanggil `context.push(GaiaRoutes.xxx, extra: ...)` dan menunggu hasilnya (misalnya `true` kalau produk diedit), jadi halaman tidak lagi saling mengimpor.
- Semua rute memakai transisi slide yang sama (`gaiaTransitionPage`). Rute yang butuh data dan dibuka tanpa data (misalnya web dimuat ulang) kembali ke beranda.
- Dialog, bottom sheet bag, dan sub-halaman kecil di dalam satu modul tetap memakai `Navigator`, yang berjalan berdampingan dengan go_router.
- Dites di `test/app_router_test.dart`.

Satu tema bersama dipakai seluruh modul: palet warna ada di `GaiaColors` (`core/design_system/`) dan `GaiaTheme` hanya memakai nama-nama alias dari warna yang sama, jadi Product, Chat, dan Review selalu seragam.

## Modul Product / Listing

Penanggung jawab: **Kayla Kirana Ali Trimardhany (2506603854)**.

Modul ini mengurus semua yang berkaitan dengan barang: menelusuri katalog, mencari dan menyaring, melihat detail, menaruh ke bag, dan menjual barang sendiri.

### Fitur

- **Katalog:** beranda dengan banner, kategori Women/Men (Top, Bottoms, Bags, Shoes), bagian "Picked For You" (6 produk terbaru), halaman koleksi per departemen dengan tab kategori, dan tombol Home yang menggulung ke atas bila ditekan saat sudah di Home.
- **Pencarian dan filter:** pencarian dikerjakan **server** (judul, deskripsi, tag, kategori) dengan debounce 300 ms. Filter harga, gender, kategori, dan kondisi juga dikirim ke server sehingga HP hanya mengunduh produk yang cocok.
- **Detail produk:** foto, harga, kondisi, rating seller, jumlah penyimpan wishlist, tombol chat seller, dan rekomendasi "Also see" (6 produk). Di tablet foto dan info tampil berdampingan.
- **Shopping bag:** tombol **Add to bag / In bag** yang bekerja dua arah: tekan sekali untuk menambah, tekan lagi untuk mengeluarkan (dengan toast dan Undo). Tampilan berubah **seketika** (optimistic UI) dan dikembalikan bila server menolak. Badge jumlah barang di ikon bag. Bag tamu disimpan di perangkat dan digabung ke akun saat login. Setiap listing hanya satu barang, jadi tidak ada jumlah.
- **Listing (CRUD):** buat listing lewat form 3 langkah (Photos, Details, Review) dengan validasi per langkah, urutan foto bisa diatur dengan drag, serta ubah dan hapus listing milik sendiri. Peringatan muncul bila pengguna meninggalkan form yang belum disimpan.
- **Offline dan performa:** katalog, detail produk, dan kategori disimpan di perangkat dan dipakai bila jaringan gagal. Home dan "Also see" hanya meminta satu halaman kecil dari server, tidak seluruh katalog.
- **UI dan animasi:** transisi halaman geser, kapsul tab yang bergeser, badge dan tombol dengan umpan balik sentuhan, filter yang membuka halus, serta tata letak yang menyesuaikan HP dan tablet.

### Endpoint yang dipakai

| Metode | Endpoint | Fungsi |
| --- | --- | --- |
| GET | `/api/products/` | Daftar produk tersedia. Mendukung parameter di bawah. |
| GET | `/api/products/<id>/` | Detail produk, termasuk `seller_average_rating`, `seller_review_count`, `wishlist_count`. |
| POST | `/api/products/` | Buat listing (multipart dengan foto, atau JSON). Perlu token. |
| PATCH | `/api/products/<id>/` | Ubah listing sendiri. |
| DELETE | `/api/products/<id>/` | Hapus (soft delete) listing sendiri; 204. |
| GET | `/api/product-categories/` | Daftar sub-kategori beserta departemennya. |
| GET, POST, DELETE | `/api/bag/` | Isi bag akun, tambah produk, keluarkan produk. Perlu token. |
| POST | `/api/bag/merge/` | Gabungkan bag tamu ke bag akun setelah login. |

Parameter `GET /api/products/` (semuanya opsional):

| Parameter | Fungsi |
| --- | --- |
| `search` | Cari di judul, deskripsi, style tags, kategori |
| `category` | ID kategori |
| `department` | `women` atau `men` |
| `condition` | `excellent`, `good`, `signs_of_wear` (boleh beberapa, dipisah koma) |
| `min_price`, `max_price` | Rentang harga (rupiah) |
| `ordering` | `price`, `-price`, `created_at`, `-created_at` |
| `page`, `page_size` | Pagination (maks. 50 per halaman). Tanpa dua parameter ini respons berupa list lengkap, jadi web dan versi lama tidak rusak. |

Parameter yang salah (misalnya `min_price=abc`) dijawab `400` dengan pesan per field. Backend membatasi laju permintaan Product (300 per menit untuk tamu, 600 untuk akun login) dan menjawab kesalahan tak terduga sebagai JSON, bukan halaman HTML.

Contoh respons satu produk (nilai hanya contoh):

```json
{
  "id": 7,
  "title": "Burberry Trench Coat",
  "slug": "burberry-trench-coat",
  "price": 300000,
  "category": 3,
  "category_name": "Tops",
  "department": "Women",
  "condition": "good",
  "seller_name": "seller",
  "image_url": "https://.../media/products/...jpg",
  "created_at": "2026-12-01T09:30:00Z"
}
```

### Arsitektur modul Product

Modul ini dipisah menjadi lapisan supaya tiap bagian mudah dijelaskan dan diuji:

```mermaid
flowchart TD
    Page["Halaman (presentation/pages)"] --> Ctrl["ProductCatalogController<br/>(ChangeNotifier: loading / ready / error)"]
    Page --> Bag["BagService + BagScope<br/>(ChangeNotifier + InheritedNotifier)"]
    Ctrl --> UC["Use case produk<br/>(GetCatalog, SearchProducts, CreateListing, ...)"]
    Bag --> BUC["Use case bag<br/>(LoadBag, AddToBag, RemoveFromBag)"]
    UC --> Repo["ProductRepository<br/>(interface, domain)"]
    BUC --> BRepo["BagRepository<br/>(interface, domain)"]
    Repo --> Api["ProductApi + ProductMapper<br/>(HTTP + cache offline)"]
    BRepo --> BApi["ApiBagRepository<br/>(HTTP + bag tamu di perangkat)"]
    Api --> Backend[("Django REST API")]
    BApi --> Backend
```

| Lapisan | File (di `lib/features/product/` kecuali disebut lain) | Tugas |
| --- | --- | --- |
| Presentation: halaman | `presentation/pages/` : `product_home_page`, `product_collection_page`, `product_search_page`, `product_page`, `product_listing_page` | Menampilkan data dan menerima aksi pengguna |
| Presentation: widget | `presentation/widgets/` : `product_detail_sections`, `listing_form_parts`, `product_catalog_view`, `save_product_button`, `gaia_price_condition_filter`, `price_range_fields`, `no_results` | Potongan UI yang dipakai halaman |
| Presentation: state | `presentation/state/product_catalog_controller.dart`; bag di `features/bag/presentation/state/bag_service.dart` | Mengelola status loading, sukses, dan error; menyimpan isi bag |
| Domain: use case | `domain/usecases/` : `catalog_usecases`, `listing_usecases`; bag di `features/bag/domain/usecases/bag_usecases.dart` | Satu kemampuan = satu kelas kecil, dipanggil halaman dan state |
| Domain: kontrak dan entitas | `domain/repositories/product_repository.dart`, `domain/entities/` : `product`, `product_category`, `listing_photo`; bag di `features/bag/domain/repositories/bag_repository.dart` | Interface yang dipakai UI (tanpa tahu soal HTTP) dan entitas data murni |
| Data | `data/product_api.dart`, `data/product_mapper.dart`; bag di `features/bag/data/api_bag_repository.dart` | Implementasi HTTP, pagination, cache offline, dan penerjemah JSON |
| Core (bersama) | `lib/core/design_system/` : `gaia_design.dart` (pintu masuk yang mengekspor `gaia_tokens`, `gaia_buttons`, `gaia_feedback`, `gaia_navigation`, `gaia_layout`, `gaia_cards`), `gaia_motion`, `gaia_format` | Komponen UI bersama, animasi, format harga |

Keputusan desain utama:

- **State management dengan `ChangeNotifier`.** `ProductCatalogController` menyimpan status daftar (loading, ready, error) dan memberi tahu UI lewat `ListenableBuilder`. Bila dua pemuatan berjalan berurutan, hanya hasil yang terbaru dipakai. `BagService` dibagikan ke seluruh app lewat `BagScope` (`InheritedNotifier`).
- **UI bergantung pada interface, bukan HTTP.** Halaman memakai `ProductRepository`; `ProductApi` hanyalah satu implementasinya. Tes memakai repository dalam memori tanpa jaringan sama sekali.
- **Optimistic UI.** Tombol bag dan wishlist berubah seketika dan dikembalikan bila server menolak, supaya aplikasi terasa responsif.
- **Cache dibuang setelah perubahan.** Setelah membuat, mengubah, atau menghapus listing, cache katalog dan detail dihapus agar tidak menampilkan data basi.
- **Filter dikerjakan server, dicek ulang di klien.** Server lama mengabaikan parameter baru, jadi klien tetap menyaring hasilnya supaya selalu benar.

### Konfigurasi

Lihat tabel `--dart-define` di [Cara menjalankan](#cara-menjalankan). Modul ini memakai `GAIA_API_BASE_URL` dan `GAIA_BAG_API_BASE_URL`.

### Pengujian modul Product

```bash
flutter test test/features/product test/features/bag
```

Tes mencakup: toggle bag (tambah, keluarkan, ditolak server), bag tidak menambah dua kali, swipe hapus dengan Undo, form listing 3 langkah dan keyboard, search dan filter yang dikirim ke server, cache offline, pagination DRF, controller (loading/ready/error), repository dalam memori, serta tata letak tablet. Aturan arsitektur dijaga oleh `test/architecture_test.dart`.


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
`lib/core/theme/gaia_theme.dart`.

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

Modul ini menghubungkan buyer dengan seller untuk tanya jawab dan tawar-menawar harga, serta menghubungkan pengguna dengan **Gaia Care** untuk bantuan umum dan pertanyaan pesanan. Data chat di Flutter dan website memakai tabel `Conversation` dan `Message` yang sama, jadi pesan yang dikirim dari aplikasi muncul di website, begitu juga sebaliknya.

### Fitur

- **Inbox:** daftar percakapan dengan avatar, nama lawan bicara, produk atau nomor pesanan, potongan pesan terakhir, dan waktu. Ada pencarian (nama, produk, nomor pesanan), filter **Semua / Belum dibaca**, serta badge jumlah pesan baru. Inbox diperbarui otomatis tiap 15 detik dan bisa ditarik untuk refresh.
- **Memulai chat:** tombol **Chat Seller** di detail produk, tombol **Gaia Care** di inbox, dan tombol **Tanya Gaia Care** di detail pesanan. Chat yang sudah ada dipakai lagi, bukan dibuat ganda.
- **Ruang chat:** kartu produk di bagian atas, pesan teks, foto, kartu produk, pesan sistem, dan status *Dibaca*. Pesan baru diambil tiap 4 detik sehingga balasan dari web ikut muncul.
- **Kirim pesan:** teks (maksimal 2000 karakter) dan foto dari galeri (maksimal 5 MB).
- **Penawaran harga:** buyer mengajukan harga lewat dialog. Seller menjawab dengan **Terima** atau **Tolak**. Harga yang diterima otomatis dipakai saat checkout, sama seperti di web.
- **Keadaan khusus:** tanpa login, tab Chat menampilkan ajakan masuk dan tidak mengirim request. Error jaringan, chat kosong, listing yang sudah tidak dijual, dan sesi berakhir (token dicabut) ditampilkan di UI; sesi berakhir juga membersihkan login.

### Endpoint yang dipakai

Semua path memakai awalan `/api/chat/` dan memerlukan header `Authorization: Token <token>` dari modul User. Pengguna hanya dapat mengakses chat yang diikutinya; chat orang lain dijawab `404`.

| Metode | Endpoint | Fungsi |
| --- | --- | --- |
| GET | `/api/chat/conversations/` | Inbox. Parameter opsional `q` (pencarian) dan `filter=unread`. |
| GET | `/api/chat/conversations/<id>/` | Detail satu chat, termasuk `role` (`buyer`/`seller`), `can_offer`, dan `order_number`. |
| GET | `/api/chat/conversations/unread-count/` | Total pesan belum dibaca. |
| POST | `/api/chat/conversations/start/` | Buka chat: `{"product_id": id}` dengan seller, `{"order_id": id}` dengan Gaia Care tentang pesanan, atau `{}` untuk bantuan Gaia Care. |
| GET | `/api/chat/conversations/<id>/messages/` | Daftar pesan (opsional `?after=<id>`). Pesan lawan bicara ditandai dibaca. |
| POST | `/api/chat/conversations/<id>/messages/` | Kirim pesan `text` (`body`), `image` (multipart `image`), `offer` (`offer_price`), atau `product` (`product`). |
| POST | `/api/chat/conversations/<id>/offers/<message_id>/` | Seller menjawab penawaran dengan `{"action": "accept"}` atau `{"action": "decline"}`. |

Contoh respons satu baris inbox (nilai hanya contoh):

```json
{
  "id": 5,
  "kind": "product",
  "title": "Studio Terra",
  "initials": "ST",
  "preview": "Halo, masih ada kok",
  "last_at": "2026-12-08T10:00:00+07:00",
  "unread": 1,
  "role": "buyer",
  "can_offer": true,
  "order_number": null,
  "product": {"id": 3, "title": "The Everyday Tote", "price": 289000, "image": "https://.../media/products/...jpg"}
}
```

Aturan chat (hanya peserta yang bisa membaca, buyer tidak bisa chat listing sendiri, hanya buyer yang bisa menawar, hanya seller yang bisa menjawab penawaran) dicek di backend lewat `chat/services.py`, file yang sama dengan yang dipakai halaman web. Kode API ada di repositori Gaia: `chat/serializers.py`, `chat/api_views.py`, dan `chat/api_urls.py` ([Gaia PR #44](https://github.com/Gaia-sustainable-curated-thrift/Gaia/pull/44)).

### Arsitektur modul Chat

```mermaid
flowchart TD
    Page["Halaman (presentation/pages)<br/>ChatPage, ChatRoomPage, ChatStartButton"] --> UC["Use case chat<br/>(GetConversations, GetMessages, SendTextMessage,<br/>SendOffer, SendImage, RespondToOffer, StartConversation)"]
    Page --> Session["UserSession / UserScope<br/>(token login dari modul User)"]
    UC --> Repo["ChatRepository<br/>(interface, domain)"]
    Repo --> Api["ChatApi + ChatMapper<br/>(HTTP + JSON ke entitas)"]
    Api --> Backend[("Django REST API /api/chat/")]
```

| Lapisan | File (di `lib/features/chat/`) | Tugas |
| --- | --- | --- |
| Presentation: halaman | `presentation/pages/chat_page.dart` (inbox), `presentation/pages/chat_room_page.dart` (ruang chat, dialog penawaran, `MessageBubble`, `ChatStartButton`) | Menampilkan chat, menerima aksi pengguna, polling pesan baru |
| Domain: use case | `domain/usecases/chat_usecases.dart` | Satu kemampuan = satu kelas kecil yang dipanggil halaman |
| Domain: kontrak dan entitas | `domain/repositories/chat_repository.dart`, `domain/entities/chat.dart` (`Conversation`, `ChatMessage`, `ChatProduct`) | Interface yang dipakai UI tanpa tahu soal HTTP, dan entitas data murni |
| Data | `data/chat_api.dart`, `data/chat_mapper.dart` | Request HTTP dengan token, penanganan error, dan penerjemah JSON |

Keputusan desain utama:

- **Polling, bukan WebSocket.** Backend web memakai polling, jadi aplikasi mengikuti cara yang sama: ruang chat mengambil pesan tiap 4 detik dan inbox tiap 15 detik. Timer dihentikan saat halaman ditutup.
- **Aturan bisnis di satu tempat.** API mobile memanggil `chat/services.py` yang sama dengan web, sehingga aturan offer, hak akses, dan Gaia Care tidak ditulis dua kali.
- **Peran ditentukan server.** Field `role` dan `can_offer` dari server menentukan tombol yang muncul (ajukan penawaran untuk buyer, Terima/Tolak untuk seller), bukan tebakan di klien.
- **Sesi berakhir ditangani terpusat.** Jawaban `401` mengubah `ChatApiException.sessionExpired` menjadi `true`, lalu halaman membersihkan `UserSession` dan pengguna diminta masuk lagi.
- **Daftar pesan dari bawah.** `ListView` dibalik (`reverse: true`) supaya pesan terbaru selalu terlihat tanpa harus menggulung manual.

### Konfigurasi

Lihat tabel `--dart-define` di [Cara menjalankan](#cara-menjalankan). Modul ini memakai `GAIA_CHAT_API_URL` (bawaan `https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/chat/`). Untuk backend lokal di emulator Android:

```bash
flutter run --dart-define=GAIA_CHAT_API_URL=http://10.0.2.2:8000/api/chat/
```

Akun **Gaia Care** dibuat otomatis oleh backend dengan username `gaiacare` (staff). Agar ada yang bisa membalas chat bantuan, admin perlu mengatur password akun tersebut lewat Django admin.

### Pengujian modul Chat

```bash
# Flutter
flutter test test/features/chat

# Backend (di repositori Gaia)
python manage.py test chat
```

Tes Flutter (6 tes) memakai backend tiruan di memori lewat `MockClient`, sehingga lapisan HTTP ikut diuji. Cakupannya: tamu melihat ajakan masuk tanpa request, inbox membuka chat dan mengirim pesan dengan header token, buyer mengajukan penawaran, seller menerima penawaran, token kedaluwarsa membersihkan sesi, dan tombol Chat Seller meminta tamu untuk masuk.

Tes backend (13 tes di `chat/test_api.py`) mencakup: tamu ditolak, inbox hanya berisi chat milik sendiri, pencarian dan filter belum dibaca, pesan ditandai dibaca, kirim teks dan foto, validasi penawaran, jawaban seller atas penawaran, chat pesanan hanya untuk pemilik pesanan, `unread-count`, serta login dengan token.

Pengujian manual dilakukan lewat Flutter Web dengan backend PWS: memulai chat dari detail produk, mengirim teks dan foto, mengajukan penawaran, lalu memeriksa bahwa pesan dan status penawaran yang sama muncul di halaman chat website.

## Modul Transaksi

Penanggung jawab: **Salma Maharani (2506586532)**.

Modul ini menangani checkout dari shopping bag dan daftar pesanan, memakai endpoint `/api/transactions/` (default `https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/transactions/`, dapat diganti dengan `GAIA_TRANSACTION_API_BASE_URL`). Kode Flutter ada di `lib/features/transaction/presentation/pages/transaction_page.dart`, `lib/features/transaction/data/transaction_api.dart`, dan `lib/features/transaction/domain/entities/transaction.dart`; checkout berkelompok dari bag ada di `lib/features/bag/presentation/pages/shopping_bag_page.dart`.

## Alur kerja Git

Ketentuan kerja tim pada repositori ini:

- **Branch per fitur atau perbaikan**, dengan nama yang menjelaskan isinya, misalnya `feat/product-mobile`, `feat/chat-mobile`, `fix/review-retry-pagination`. Tidak ada yang bekerja langsung di `main`.
- **Commit kecil dan deskriptif** dengan awalan jenis perubahan (`feat:`, `fix:`, `refactor:`, `test:`, `docs:`), misalnya `feat(product): add search and filters on the server`.
- **Pull Request ke `main`**, ditinjau anggota lain sebelum di-merge. `main` harus selalu bisa dibangun dan lulus tes.
- **Sebelum membuat PR**, gabungkan `main` terbaru ke branch (`git merge origin/main`), selesaikan konflik, lalu jalankan `flutter analyze` dan `flutter test`.
- Backend dan mobile dikerjakan di dua repositori. Perubahan API di Gaia di-merge dan di-deploy ke PWS (dari `main`) lebih dulu, baru dipakai Flutter.

## Desain

[GAIA di Figma](https://www.figma.com/design/gTTsLkfL1qaaPdEomnRfKf/Gaia?node-id=1-4&t=iqtO4rdqrZvjgzCn-1)

## APK

[Unduh APK v1.0.1](https://github.com/Gaia-sustainable-curated-thrift/gaia-mobile/releases/download/v1.0.1/app-release.apk) dari GitHub Releases.

Untuk membangun sendiri, lihat [Membangun APK](#5-membangun-apk).

## AI Disclosure


OpenAI ChatGPT digunakan untuk membantu implementasi awal dan dokumentasi. Kode ditinjau serta diuji oleh pengembang; keputusan desain dan integrasi menjadi tanggung jawab tim. Catatan penggunaan AI khusus modul Review ada di bagian [Modul Review & Rating](#modul-review--rating).

### Danar Iqbal Abi Zaidan Suharso - Modul User / Authentication

| Pertanyaan | Catatan modul User |
| --- | --- |
| Alat AI yang digunakan | OpenAI ChatGPT (Codex). |
| Strategi prompt | Saya memberi konteks repo Gaia web dan mobile, membatasi pekerjaan ke modul User, lalu memakai tangkapan layar dan laporan error untuk memperjelas revisi. Saya minta hasil diperiksa lewat tes dan preview sebelum dipush. |
| Tujuan penggunaan | Membantu implementasi awal Flutter dan integrasi Django REST Framework untuk autentikasi, profil, wishlist, dan keamanan akun. Codex juga membantu menelusuri masalah sesi, registrasi plugin APK, dan konfigurasi Google Sign-In. |
| Keterbatasan AI yang ditemui | Preview browser dan tes otomatis hanya mencakup sebagian alur. Tombol Google bisa dimuat setelah pengaturan origin diperbaiki, sementara keberhasilan login dengan akun asli dan APK Android masih perlu dibuktikan di perangkat. |
| Perbaikan dan keputusan manual | Saya menetapkan cakupan, memberi referensi desain Gaia web, melaporkan alur yang masih bermasalah, dan berkoordinasi dengan pemilik konfigurasi OAuth. Saya juga menentukan perubahan mana yang boleh dipush, digabung, atau ditahan untuk diuji dulu. |

### Kayla Kirana Ali Trimardhany - Modul Product / Listing

| Pertanyaan | Catatan modul Product |
| --- | --- |
| Alat AI yang digunakan | Claude Code (Anthropic), dipakai langsung di repo `gaia-mobile` dan sebagian backend `Gaia`. |
| Strategi prompt | Saya memberi konteks repo dan rubrik penilaian. Revisi saya sampaikan lewat tangkapan layar Figma dan aplikasi, kalau bingung bagaimana yang harus dilakukan, serta pesan error dari CI dan APK. Perubahan dikerjakan bertahap per bagian, lalu saya cek dengan `flutter analyze`, `flutter test`, dan uji manual di browser sebelum saya commit. |
| Tujuan penggunaan | Membantu merapikan arsitektur Product dan Bag menjadi clean architecture (entitas murni, mapper, repository, use case), menambah animasi dan transisi halaman, memasang go_router, menambah filter, pencarian, dan pagination di API Product Django (rate limit dan error JSON), menulis tes, serta menyusun README dan dokumentasi. Untuk modul teman (Chat, Review, Transaksi, User), AI hanya dipakai memindahkan file, memisahkan mapper dan use case, dan memperbarui import, tanpa mengubah logika bisnis, dengan sepengetahuan tim. |
| Keterbatasan AI yang ditemui | AI hanya bisa menguji lewat tes otomatis dan Flutter Web di browser. Alur di APK Android tidak bisa dicoba AI karena tidak ada Android SDK di komputer. |
| Perbaikan dan keputusan manual | Saya yang menentukan cakupan, lalu memperluas ke seluruh aplikasi, memberi referensi desain Figma, menulis kode basicnya serta perubahan yang masih mungkin, membaca ulang hasilnya, dan menjalankan commit, push, serta PR. |

### I Gede Devadatta A.D. - Modul Chat / Messaging

| Pertanyaan | Catatan modul Chat |
| --- | --- |
| Alat AI yang digunakan | Claude Code (Anthropic), dipakai langsung di repo `gaia-mobile` dan backend `Gaia`. |
| Strategi prompt | Saya memberi konteks repo web dan mobile, ketentuan checkpoint, serta modul Chat versi website sebagai acuan. Pekerjaan dibatasi ke modul Chat, lalu revisi saya sampaikan lewat tangkapan layar dan pesan error. Hasilnya saya cek dengan `flutter analyze`, `flutter test`, tes Django, dan uji manual di browser sebelum di-commit. |
| Tujuan penggunaan | Membantu proses pembuatan dan perancangan desain fitur Chat: merancang endpoint DRF `/api/chat/` dari logika chat web yang sudah ada, merancang alur dan tampilan inbox serta ruang chat (penawaran harga, kirim foto, Gaia Care), menyambungkan token login modul User, menulis tes, serta menyusun dokumentasi README. |
| Keterbatasan AI yang ditemui | AI hanya bisa menguji lewat tes otomatis dan Flutter Web di browser, karena tidak ada emulator Android di komputer. Alur dengan dua akun (buyer dan seller) serta balasan Gaia Care tetap perlu dicoba manual. |
| Perbaikan dan keputusan manual | Saya yang menentukan cakupan dan fitur yang dibawa dari web, mencoba alur chat di aplikasi dan website, memutuskan perubahan mana yang di-commit, serta membuat dan me-merge PR. |

[Cuplikan log percakapan modul User](docs/ai-disclosure-user-log.md)

### Bukti visual penggunaan AI umum proyek

- [Analisis requirement CI dan release](docs/screenshots/ai/04-ci-requirement-analysis.png)
- [Panduan build APK](docs/screenshots/ai/03-build-apk-guidance.png)
- [Checklist publikasi APK](docs/screenshots/ai/02-release-checklist.png)
- [Panduan link GitHub Release](docs/screenshots/ai/01-release-guidance.png)
- [Pembahasan akses Django Admin](docs/screenshots/ai/06-backend-admin-login.png)

### Keisha Janice Maulina Napitupulu - Modul Review & Rating

| Pertanyaan | Catatan modul Review |
| --- | --- |
| Alat AI yang digunakan | OpenAI ChatGPT (Codex). |
| Strategi prompt | Saya memberi konteks kode Flutter, respons API, hasil tes, dan screenshot error. Saya meminta bantuan tetap dibatasi pada modul Review dan meminta hasil dicek ulang setelah integrasi `main` terbaru. |
| Tujuan penggunaan | Membantu implementasi CRUD review, integrasi API Django, validasi form, penanganan sesi, pengujian, dokumentasi, dan pemeriksaan workflow release APK. |
| Keterbatasan AI yang ditemui | AI tidak mengetahui perubahan repository terbaru secara otomatis dan tidak bisa menguji login dengan akun pribadi. Beberapa saran awal perlu disesuaikan setelah melihat struktur branch dan hasil Actions yang sebenarnya. |
| Perbaikan dan keputusan manual | Saya menyesuaikan kode dengan backend terbaru, menjalankan 95 tes dan analyzer, menguji alur secara manual, meninjau diff, serta menentukan commit, PR, merge, tag, dan release yang dipakai. |

[Cuplikan log percakapan modul Review](docs/ai-disclosure-review-log.md)

### Salma Maharani - Modul Transaksi

| Pertanyaan | Catatan modul Transaksi |
| --- | --- |
| Alat AI yang digunakan | OpenAI ChatGPT (GPT-6), digunakan untuk membantu proses pengembangan kode pada repository `gaia-mobile` dan backend `Gaia`. |
| Strategi prompt | Saya memberikan konteks struktur repository Flutter dan Django, pembagian tanggung jawab modul Transaksi, serta kode yang sedang dikerjakan. Saya meminta bantuan secara bertahap, mulai dari memahami struktur kode, implementasi fitur, integrasi API, hingga debugging dan pengujian. |
| Tujuan penggunaan | Membantu pengembangan modul Transaksi, meliputi integrasi checkout dengan shopping bag, checkout beberapa barang sekaligus, pengambilan dan penampilan daftar pesanan, autentikasi menggunakan token dari modul User, serta integrasi dengan Django REST Framework.|
| Keterbatasan AI yang ditemui | AI tidak otomatis mengetahui kondisi terbaru repository dan backend. Beberapa solusi yang diberikan perlu disesuaikan kembali karena terdapat perbedaan antara struktur kode, kontrak API, autentikasi, dan implementasi aktual. Hasil dari AI juga tidak selalu langsung sesuai dengan desain aplikasi dan alur transaksi yang dibutuhkan. |
| Perbaikan dan keputusan manual | Saya memeriksa dan menyesuaikan kode yang dihasilkan AI dengan struktur proyek serta kebutuhan modul Transaksi. Saya melakukan debugging berdasarkan hasil terminal dan pengujian, menjalankan `flutter analyze`, `flutter test`, serta pengujian backend. Saya juga memeriksa integrasi checkout, autentikasi, dan tampilan daftar pesanan. Keputusan akhir mengenai perubahan kode dan integrasi modul tetap saya tentukan sendiri. |
