# 📐 Panduan Struktur Folder & Arsitektur Proyek

Dokumen ini menjadi acuan teknis bagi seluruh anggota tim dalam mengembangkan **Aplikasi Pengaduan Fasilitas Kampus (SnaFix)** berbasis Flutter + Firebase. Tujuannya agar struktur kode antar-anggota tetap rapi, konsisten, dan minim *merge conflict* selama kolaborasi Git.

## 1. Peta Lengkap Direktori `lib/`

Proyek ini menggunakan pola **Layer-First** yang dikombinasikan dengan pemisahan halaman berdasarkan *role* (`pelapor`, `admin`, `teknisi`) di dalam `screens/`. Seluruh file halaman di dalam `screens/` wajib menggunakan akhiran `_screen.dart`.

```text
lib/
├── main.dart                                 # Entry point aplikasi & inisialisasi Firebase
├── firebase_options.dart                     # Konfigurasi otomatis hasil flutterfire configure
├── constants/                                # Nilai tetap & tema aplikasi
│   ├── app_colors.dart                       # Palet warna primer, latar, & warna status tiket
│   └── app_constants.dart                    # Konstanta koleksi Firestore & daftar opsi default
├── models/                                   # Blueprint data Firestore + Enum statis
│   ├── user_model.dart                       # UserModel & enum UserRole
│   ├── asset_model.dart                      # AssetModel (Auto-ID Firestore, gedung wajib, ruangan opsional)
│   ├── report_model.dart                     # ReportModel, StatusHistoryItem, ReportStatus, & ReportPriority
│   └── notification_model.dart               # NotificationModel untuk notifikasi lintas role
├── services/                                 # Logika backend (Firebase Auth, Firestore, & kompresi foto)
│   ├── auth_service.dart                     # Login, Register, Google Sign-In, verifikasi email, & kelola role
│   ├── storage_service.dart                  # Ambil foto, kompres < 250 KB, & encode/decode Base64
│   ├── asset_service.dart                    # CRUD master aset, batch multi-item (#), & lookup QR
│   ├── report_service.dart                   # CRUD laporan, transisi status, hitung SLA, & pemicu notifikasi
│   └── notification_service.dart             # Stream notifikasi, hitung unread, tandai dibaca, & foreground alert
├── utils/                                    # Utilitas bantu pengembangan
│   └── firestore_seeder.dart                 # Seeder data contoh (aset, laporan 6 status, & notifikasi)
├── widgets/                                  # Komponen UI kecil yang dipakai berulang di banyak halaman
│   ├── bottom_navbar.dart                    # Navigasi bawah reusable lintas role dengan tombol aksi tengah
│   ├── home_profile_avatar.dart              # Avatar profil 42x42 reusable untuk AppBar beranda lintas role
│   ├── status_badge.dart                     # Label warna otomatis sesuai ReportStatus & ReportPriority
│   ├── report_card.dart                      # Kartu ringkasan laporan lintas role (mendukung showOperationalInfo)
│   └── resolution_action_bar.dart            # Tombol aksi konfirmasi selesai / ajukan ulang pada tiket resolved
└── screens/                                  # Seluruh halaman penuh aplikasi (Scaffold)
    ├── auth/                                 # Halaman sebelum masuk ke beranda role
    │   ├── auth_wrapper.dart                 # Auto-routing berbasis status login, verifikasi email, & UserRole
    │   ├── login_screen.dart                 # Login Email/Google & dialog lupa kata sandi
    │   ├── register_screen.dart              # Registrasi mandiri (default role: pelapor)
    │   └── verify_email_screen.dart          # Gerbang verifikasi email sebelum masuk aplikasi
    ├── shared/                               # Halaman yang dipakai bersama oleh >= 2 role
    │   ├── detail_laporan_screen.dart        # Detail tiket real-time + tombol aksi kondisional per role
    │   ├── history_aset_screen.dart          # Info aset & riwayat kerusakan (anti-loop dengan detail laporan)
    │   ├── scan_qr_screen.dart               # Pemindai QR lintas role (ASSET:<id> & USER:<uid>)
    │   ├── notification_screen.dart          # Daftar notifikasi real-time & navigasi ke detail laporan
    │   └── profile_screen.dart               # Profil, edit nama/foto, QR Profil, preferensi notif, & logout
    ├── pelapor/                              # Khusus Sivitas Akademika & Tamu Kampus
    │   ├── pelapor_main_screen.dart          # Shell utama dengan IndexedStack & BottomNavbar tab Pelapor
    │   ├── pelapor_home_screen.dart          # Beranda Pelapor (AppBar & hero collapsible, ringkasan, progres aktif)
    │   ├── form_pengaduan_screen.dart        # Form pengaduan (otomatis dari QR / manual + Fasilitas Lainnya)
    │   ├── history_laporan_screen.dart       # Riwayat laporan pribadi menggunakan ReportCard global
    │   └── widgets/
    │       └── pelapor_report_actions.dart   # Aksi khusus Pelapor di DetailLaporanScreen (Batal / Konfirmasi)
    ├── admin/                                # Khusus Pengelola Sarana & Prasarana
    │   ├── admin_main_screen.dart            # Shell utama dengan IndexedStack & BottomNavbar tab Admin
    │   ├── admin_dashboard_screen.dart       # Dashboard pantauan, ringkasan tiket, Overdue SLA, & aktivitas terbaru
    │   ├── kelola_laporan_screen.dart        # Daftar semua laporan + chip status 1-tap & modal filter lokasi/prioritas
    │   ├── kelola_aset_screen.dart           # Daftar master aset, filter berjenjang, & pintasan QR
    │   ├── tambah_aset_screen.dart           # Form tambah aset satuan maupun batch multi-item (#) per ruangan
    │   ├── detail_aset_screen.dart           # Detail aset, edit/hapus data, & simpan/bagikan stiker QR
    │   ├── kelola_teknisi_screen.dart        # Daftar teknisi, beban tiket aktif, & aktivasi via cari/Scan QR
    │   └── widgets/                          # Komponen khusus Admin (verifikasi sheet, action bar, ilustrasi)
    └── teknisi/                              # Khusus Petugas Perbaikan Lapangan
        ├── teknisi_main_screen.dart          # Shell utama dengan IndexedStack & BottomNavbar tab Teknisi
        ├── teknisi_home_screen.dart          # Ringkasan tugas aktif & daftar prioritas SLA terdekat
        ├── daftar_tugas_screen.dart          # Daftar tugas dengan chip status 1-tap, modal filter lokasi/prioritas, & urut SLA
        ├── form_penyelesaian_screen.dart     # Form upload foto sesudah perbaikan & catatan tindakan
        └── widgets/                          # Komponen khusus Teknisi (kartu ringkasan, ilustrasi, action bar)
```

## 2. Tanggung Jawab Tiap Folder

### `constants/`
Menyimpan nilai tetap agar tidak tersebar (*hardcoded*) di banyak file UI.
* **`app_colors.dart`:** Warna primer, warna latar, warna teks, dan warna status tiket.
* **`app_constants.dart`:** Konstanta nama koleksi Firestore, daftar kategori aset default, dan teks konstan aplikasi.

### `models/`
Berfungsi sebagai penerjemah antara dokumen mentah Cloud Firestore (`Map<String, dynamic>`) dan objek Dart, sekaligus menyimpan definisi *enum* statis (`UserRole`, `ReportStatus`, `ReportPriority`).
* Setiap model wajib memiliki `factory Model.fromFirestore(DocumentSnapshot doc)` dan `Map<String, dynamic> toMap()`.
* **Dilarang** mengakses `doc.data()['nama_field']` langsung di dalam `screens/`.

### `services/`
Satu-satunya lapisan yang boleh memanggil `FirebaseFirestore`, `FirebaseAuth`, atau utilitas pemrosesan gambar.
* File di `screens/` cukup memanggil *singleton instance* dari `services/` (misalnya `ReportService.instance.streamReportsByPelapor(uid)`) dan menerima data yang sudah berbentuk `Model` atau `List<Model>`.

### `widgets/`
Berisi komponen UI tanpa `Scaffold` yang digunakan di lebih dari satu halaman—seperti `ReportCard`, `StatusBadge`, `BottomNavbar`, `HomeProfileAvatar`, dan `ResolutionActionBar`.

### `screens/`
Berisi tampilan halaman penuh (`Scaffold`). Dikelompokkan berdasarkan aktor pengguna agar setiap anggota tim bisa fokus mengerjakan foldernya masing-masing tanpa saling menimpa file.
* **Pola Shell `*MainScreen` & `IndexedStack`:** Setiap role memiliki satu halaman induk (`PelaporMainScreen`, `AdminMainScreen`, `TeknisiMainScreen`) yang memegang `Scaffold`, `BottomNavbar`, dan `IndexedStack`. Keempat halaman tab utama tidak memasang `bottomNavigationBar` sendiri agar navbar tetap diam saat berpindah tab.
* **Penyeragaman AppBar & Hero Beranda:** Ketiga beranda (`AdminDashboardScreen`, `PelaporHomeScreen`, `TeknisiHomeScreen`) memakai `CustomScrollView` + `SliverAppBar(pinned: true)` berisi logo SnaFix di kiri dan `HomeProfileAvatar` di kanan, diikuti area *hero* yang ikut tergulung saat di-*scroll*.
* **Pemindai QR Lintas Role (`screens/shared/scan_qr_screen.dart`):** Satu halaman kamera bersama yang mendukung mode `ASSET:<id>` maupun `USER:<uid>`.
* **Pemisahan Modul Aset Admin (`screens/admin/`):** Dipecah menjadi `KelolaAsetScreen`, `TambahAsetScreen`, dan `DetailAsetScreen` agar kode tetap ringkas.

### Aturan Penempatan Pop-up (`Dialog` & `BottomSheet`)
Tim *frontend* tidak perlu membuat folder `lib/modals/` terpisah. Gunakan aturan berikut:
1. **Konfirmasi sederhana (tanpa form):** Tulis langsung sebagai *private method* (misal `_showConfirmDialog()`) di dalam file `*_screen.dart` pemanggilnya.
2. **Pop-up/BottomSheet ber-form khusus satu role:** Buat file terpisah di dalam folder `screens/<role>/widgets/` atau `screens/<role>/` dengan akhiran `_dialog.dart` atau `_sheet.dart`.
3. **Pop-up umum lintas role:** Simpan di `lib/widgets/`.

## 3. Skema Koleksi Cloud Firestore

* **`users/{uid}`** (`doc.id` = UID Firebase Auth):
  * `nama` (String), `email` (String), `role` (`'pelapor' | 'admin' | 'teknisi'`), `photoBase64` (String?), `photoUrl` (String?), `notificationsEnabled` (bool), `createdAt` (Timestamp).
* **`assets/{autoId}`** (`doc.id` = Auto-ID Firestore):
  * `nama` (String), `kategori` (String), `gedung` (String, wajib), `ruangan` (String, opsional — `''` jika area umum), `createdAt` (Timestamp).
* **`reports/{autoId}`** (`doc.id` = Auto-ID Firestore):
  * `assetId` (String?, `null` jika Fasilitas Lainnya), `assetNama` (String), `assetLokasi` (String), `pelaporId` (String), `pelaporNama` (String), `teknisiId` (String?), `teknisiNama` (String?), `deskripsi` (String), `fotoSebelum` (String Base64), `fotoSesudah` (String? Base64), `catatanTeknisi` (String?), `status` (String dari `ReportStatus.value`), `prioritas` (String? dari `ReportPriority.value`), `deadlineAt` (Timestamp?), `rejectionReason` (String?), `isConfirmed` (bool), `createdAt` (Timestamp), `resolvedAt` (Timestamp?), `riwayatStatus` (List of Map).
* **`notifications/{autoId}`** (`doc.id` = Auto-ID Firestore):
  * `recipientId` (String), `reportId` (String), `title` (String), `message` (String), `isRead` (bool), `createdAt` (Timestamp).

## 4. Konvensi Kolaborasi Git

* **Prefix Branch:** `feature/<nama-fitur>`, `fix/<nama-bug>`, `refactor/<nama-refaktor>`, `chore/<pemeliharaan>`, `docs/<dokumentasi>`.
* **Prefix Commit (*Conventional Commits*):** `feat:`, `fix:`, `refactor:`, `chore:`, `docs:`.
* **Aturan Merge:** Selalu buat branch baru dari `main` terbaru, jalankan `flutter analyze` sebelum *commit*, dan gabungkan ke `main` melalui Pull Request.