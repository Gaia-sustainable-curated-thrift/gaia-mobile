# Log penggunaan AI - Modul User / Authentication

**Danar Iqbal Abi Zaidan Suharso (2506534371)**

**Alat:** OpenAI ChatGPT (Codex)

Cuplikan ini diambil dari percakapan pengembangan GAIA Mobile. Kutipan di kolom prompt adalah bagian dari pesan asli. Kolom respons merangkum jawaban atau pekerjaan yang dilaporkan Codex dalam percakapan yang sama. Kredensial, data akun tes, dan obrolan di luar cakupan modul User dikeluarkan dari cuplikan.

| Tahap | Cuplikan prompt Danar | Respons dan hasil yang dilaporkan |
| --- | --- | --- |
| Kerangka awal | "gua pokoknya bagian modul User. coba lu ubah jadi mobile tapi kerangkanya aja sesuai perintah checkpoint 1." | Membantu menyiapkan halaman dan navigasi Flutter untuk modul User, dengan Gaia web sebagai acuan. |
| Koneksi backend | "api mobile sama web nya udah kehubung blm? kl blm tolong hubungin. push dan commit jg jangan lupa" | Menelusuri endpoint User di Django dan pekerjaan yang diperlukan supaya aplikasi dan web memakai data akun yang sama. Perubahan backend yang menyentuh produksi diajukan lewat PR dan deploy dilanjutkan setelah saya setujui. |
| Desain | "tolong bantu samain ama yg web dong, designnya konsisten dan rapiin pls biar ga ai slop. yg di web udah cakep bgt. termasuk section profile dll juga" | Gaia web dipakai sebagai acuan untuk merapikan layar autentikasi dan profil di Flutter. Saya memberi referensi visual dan menentukan arah desainnya. |
| Alur akun di Flutter | "jangan bergantung sm web" | Menindaklanjuti alur Google Sign-In, hapus akun yang tidak punya password, serta riwayat listing terjual agar bisa diakses di aplikasi. Sesi dan data akun tetap dilayani API Django. |
| Tes APK dan plugin | "kata temen gua pas nyoba gabisa login google "gabisa login dr google gt trs gabisa add ke bag sm open photos gt dh"" | Pemeriksaan APK lama menemukan registrasi plugin Android tidak ikut dibangun. APK v1.0.1 dibuat ulang dengan registrasi plugin Google Sign-In dan penyimpanan sesi yang sudah dicek. Pemeriksaan paket tidak membuktikan bahwa login Google berhasil pada perangkat. |
| Tombol Google di browser | "kenapa buttonya di hide anjir jangan di hide" | Menambahkan jalur web dengan tombol resmi Google Identity Services. Codex memeriksa bahwa konfigurasi backend tersedia, tetapi Google sempat mengembalikan `403` saat memuat tombol di localhost. |
| Daftar lewat Google | "bisain daftar pake google" | Menambahkan opsi Google di layar Masuk dan Daftar. Flutter meneruskan ID token Google ke Django. Tes backend mencakup pendaftaran Google baru dan masuk kembali dengan akun yang sudah terhubung. |
| Konfigurasi Android | "cara cek yg apk gmn" | Membandingkan package dan sidik jari sertifikat APK dengan data yang perlu dicocokkan di Google Cloud. Saya berkoordinasi dengan anggota yang punya akses ke project OAuth. |
| Verifikasi preview | "yg login google tadi udah oke blm?" | Preview dimuat ulang. Endpoint Gaia dan tombol resmi Google di browser mengembalikan HTTP `200`. Login lengkap dengan akun Google asli dan tes APK masih perlu dikonfirmasi. |
| Penggabungan perubahan | "aduh pusing, coba push semua perubahannya dlu dah termasuk yg google tadi" | Perubahan Google dipush di commit [`da91e1a`](https://github.com/Gaia-sustainable-curated-thrift/gaia-mobile/commit/da91e1a). Analyzer bersih dan 26 tes terfokus pada User, routing, dan arsitektur lulus. Permintaan pada tahap ini adalah push ke branch fitur. |

## Catatan verifikasi

- Pengujian otomatis memeriksa perilaku aplikasi dan API dengan data tes. Pemeriksaan preview juga memverifikasi bahwa tombol Google dan konfigurasi publiknya bisa dimuat.
- Login dengan akun Google asli dan perangkat Android tetap perlu tes langsung. Tes otomatis dan keberadaan plugin di APK belum mencakup pemilihan akun sampai sesi Gaia terbentuk.
- Saya menentukan lingkup modul, acuan desain, kapan perubahan siap dipush atau digabung, lalu berkoordinasi dengan pemilik project OAuth saat pengaturan Google Cloud dibutuhkan.
