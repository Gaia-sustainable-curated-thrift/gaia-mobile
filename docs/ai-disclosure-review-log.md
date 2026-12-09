# Log penggunaan AI - Modul Review & Rating

**Keisha Janice Maulina Napitupulu (2506551232)**

**Alat:** OpenAI ChatGPT (Codex)

Cuplikan ini merangkum percakapan selama pengembangan modul Review & Rating.
Kredensial, token, dan data login tidak dimasukkan.

| Tahap | Cuplikan prompt Keisha | Respons dan hasil yang dilaporkan Codex |
| --- | --- | --- |
| Implementasi CRUD | “habis ini gini gimana” sambil mengirim tampilan Review di VS Code | Membantu memeriksa halaman review, form, service API, validasi, dan alur tambah, ubah, serta hapus review. Saya menyesuaikan hasilnya dengan struktur kode kelompok. |
| Integrasi backend | Mengirim respons JSON review dan menanyakan nama seller serta pesanan yang bisa direview | Membantu membaca respons Django, menyesuaikan model/serializer mobile, dan memastikan reviewer serta seller berasal dari data backend. |
| Sesi dan navigasi | “coba cek ulang semua kodeku, commitku, merge pull requestku” | Membantu menemukan perubahan pada `UserSession` dan navigasi terbaru. Perbaikan sesi kedaluwarsa disesuaikan ke menu **Akun → Review & Rating**. |
| Pengujian | Mengirim hasil `flutter test` dan `flutter analyze` | Hasil akhir diverifikasi dengan menjalankan tes sendiri: 95 tes Flutter lulus dan analyzer tidak menemukan masalah. |
| Dokumentasi | “buat readme dulu” dan meminta deskripsi disederhanakan | Membantu merapikan bagian Review di README dan panduan demo. Saya memilih kalimat dan isi yang sesuai dengan pekerjaan yang benar-benar dilakukan. |
| Git dan rilis | Menanyakan langkah commit, PR, GitHub Actions, dan APK Release | Membantu menjelaskan status branch, PR, workflow build, signing, dan release. Saya tetap menjalankan commit, push, merge, tag, serta memeriksa hasil Actions secara manual. |

## Catatan verifikasi

- Tes otomatis memeriksa model, API client, validasi form, navigasi, dan kondisi
  sesi. Pengujian manual dilakukan di Flutter Web, PWS, dan emulator Android.
- AI tidak dapat memastikan login dengan akun pribadi tanpa saya melakukan login
  sendiri. Karena itu, saya tidak memberikan password atau token ke chat.
- Beberapa saran awal AI memakai struktur kode atau jumlah tes yang sudah lama.
  Saya memperbaikinya setelah membaca branch `main` terbaru dan menjalankan tes
  ulang.
- Saya menentukan cakupan modul, memilih perubahan yang masuk ke branch, meninjau
  diff, dan meminta review anggota lain sebelum merge.
