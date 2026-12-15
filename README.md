# Pelaporan Kerusakan Fasilitas Kampus

Proyek aplikasi mobile berbasis Flutter untuk pelaporan dan pemantauan perbaikan kerusakan fasilitas di lingkungan kampus (mendukung 3 *role*: **Pelapor**, **Admin**, dan **Teknisi**).

## Kelompok 1

| No. | Nama                      | NIM       |
| --- | ------------------------- | --------- |
| 1   | Agnes Olivia Ketaren      | 241402066 |
| 2   | Rahma Sarita Nasution     | 241402043 |
| 3   | Ahmad Arif Fatahillah     | 241402036 |
| 4   | Richard Lim               | 241402073 |
| 5   | Bryan Sullivan Nauli      | 241402108 |
| 6   | Rohaya Hasibuan           | 241402030 |

## Topik

Pelaporan Kerusakan Fasilitas Kampus

## Deskripsi

Aplikasi ini dirancang untuk membantu sivitas akademika melaporkan kerusakan fasilitas kampus (baik melalui pemindaian QR Code ruangan/aset maupun input manual) agar laporan dapat diverifikasi oleh Admin, ditugaskan kepada Teknisi sesuai target SLA, serta dipantau hingga selesai diperbaiki.

## Teknologi

* **Framework:** Flutter & Dart
* **Backend & Database:** Firebase Authentication (Email & Google Sign-In) & Cloud Firestore
* **Notifikasi:** Flutter Local Notifications (Real-time *in-app* & *foreground banner*)
* **Media & Utilitas:** Image Picker, Flutter Image Compress (Base64 Storage), Mobile Scanner, QR Flutter, Google Fonts

## 📚 Dokumentasi Teknis Tim

Sebelum mulai mengerjakan fitur atau melakukan *review*, seluruh anggota tim dapat merujuk ke dua panduan utama berikut:
* **[Struktur Folder & Aturan Kode (`FOLDER_STRUCTURE.md`)](./FOLDER_STRUCTURE.md)** — Peta direktori `lib/`, skema koleksi Firestore, standar prefix QR Code, serta konvensi penamaan dan Git.
* **[Detail Alur Fitur & Checklist Tim (`ROLE_WORKFLOWS.md`)](./ROLE_WORKFLOWS.md)** — Alur fungsional lintas *role*, siklus status tiket (`reported` hingga `resolved`), aturan SLA & *re-open*, serta *checklist* progres pengerjaan.

## 📁 Struktur Proyek (`lib/`)

Proyek ini menggunakan pola **Layer-First** dengan pemisahan halaman berdasarkan *role* pengguna di dalam folder `screens/`:

```text
lib/
├── main.dart               # Entry point aplikasi, inisialisasi Firebase & notifikasi lokal, & navigatorKey
├── constants/              # Palet warna & konstanta global aplikasi
├── models/                 # Blueprint objek data, enum, & konversi Firestore (User, Asset, Report, Notification)
├── services/               # Komunikasi backend (Auth, Storage Base64, Asset, Report, & Notification)
├── utils/                  # Utilitas bantu pengembangan & seeder data uji
├── widgets/                # Komponen UI reusable lintas role (BottomNavbar, HomeProfileAvatar, ReportCard, ResolutionActionBar, StatusBadge)
└── screens/                # Seluruh halaman penuh (Scaffold) & sub-widget per role
    ├── auth/               # Login, Register, Verifikasi Email, & AuthWrapper
    ├── shared/             # Scan QR Lintas Role, Detail Laporan, Riwayat Aset, Notifikasi, & Profil
    ├── pelapor/            # Beranda, Form Pengaduan (QR/Manual), Riwayat Laporan, & aksi Pelapor
    ├── admin/              # Dashboard Pantauan, Kelola Laporan, Kelola/Tambah/Detail Aset & QR, Kelola Teknisi, & aksi Admin
    └── teknisi/            # Beranda, Daftar Tugas, Form Penyelesaian, & aksi Teknisi
```