# 🔄 Alur Fitur & Spesifikasi Fungsional per Role

Dokumen ini berisi rincian **apa saja yang bisa dilakukan oleh masing-masing aktor**, alur perubahan data/status di balik layar, serta **batasan teknis** yang wajib diperhatikan selama pengembangan.

## 1. Alur Autentikasi & Modul Bersama (`auth/` & `shared/`)

### A. Autentikasi (`login_screen.dart`, `register_screen.dart`, `verify_email_screen.dart`, `auth_wrapper.dart`)

* **Registrasi Mandiri:** Pengguna baru mendaftar menggunakan Email/Password (atau Google Sign-In) dengan mengisi Nama. Sistem otomatis menyimpan profil ke koleksi `users` dengan nilai default `role: UserRole.pelapor` dan mengirim email verifikasi.
* **Gerbang Verifikasi Email:** Akun Email/Password yang belum terverifikasi diarahkan ke `VerifyEmailScreen` hingga tautan verifikasi di email diklik.
* **Lupa Kata Sandi:** Di halaman Login tersedia dialog *reset password* melalui `AuthService.instance.sendPasswordResetEmail(...)`.
* **Auto-Routing Berbasis Role:** `AuthWrapper` memantau status login Firebase Auth, lalu membaca dokumen profil di koleksi `users` untuk mengarahkan pengguna ke:
  * `PelaporMainScreen` jika `user.isPelapor`
  * `AdminMainScreen` jika `user.isAdmin`
  * `TeknisiMainScreen` jika `user.isTeknisi`

### B. Detail Laporan (`detail_laporan_screen.dart`)

Satu halaman bersama untuk melihat detail tiket (`ReportModel`) secara *real-time*, berisi informasi aset, lokasi, deskripsi, foto kerusakan (`fotoSebelum` dengan *tap-to-zoom*), hasil perbaikan (`fotoSesudah` & `catatanTeknisi` saat status `resolved`), indikator SLA, tombol **Lihat Riwayat Aset**, dan timeline riwayat status.
* **Tombol Aksi Dinamis:** Bagian aksi di bagian bawah berubah menyesuaikan kombinasi `user.role` dan `report.status`.
* **Anti-Loop Navigasi:** Meneruskan `sourceReportId` ke `HistoryAssetScreen` dan menerima `fromAssetHistory` agar bolak-balik antara detail tiket dan riwayat aset tidak menumpuk halaman duplikat.

### C. Riwayat Aset / Ruangan (`history_aset_screen.dart`)

* Menampilkan detail fasilitas (`nama`, `kategori`, `gedung`, `ruangan`) dan daftar seluruh laporan kerusakan non-`rejected` pada `assetId` tersebut.
* **Pencegahan Laporan Ganda:** Jika masih ada tiket aktif, sistem menampilkan banner peringatan bahwa kerusakan sedang ditangani.
* **Fasilitas Belum Terdaftar (`assetId == null`):** Menampilkan penjelasan bahwa fasilitas belum masuk master inventaris, disertai tombol pintasan **Daftarkan sebagai Aset Baru** khusus untuk Admin yang mengarah ke `TambahAsetScreen`.

### D. Pemindai QR Lintas Role (`scan_qr_screen.dart`)

* Mendukung pemindaian kamera langsung maupun gambar dari galeri.
* Memvalidasi awalan (*prefix*) QR secara otomatis:
  * **`ASSET:<assetId>`:** Digunakan oleh Pelapor, Admin, dan Teknisi untuk membuka `HistoryAssetScreen`.
  * **`USER:<uid>`:** Digunakan khusus oleh Admin dari `KelolaTeknisiScreen` untuk aktivasi akun teknisi.

### E. Notifikasi Dalam Aplikasi (`notification_screen.dart`)

* Menampilkan daftar dokumen dari koleksi `notifications` milik `recipientId == currentUser.uid`, diurutkan dari yang terbaru, dilengkapi *badge unread* di `BottomNavbar` dan *foreground alert*.
* Saat item notifikasi ditekan, `isRead` diperbarui menjadi `true` dan pengguna langsung diarahkan ke `DetailLaporanScreen` sesuai `reportId`.

### F. Profil Pengguna (`profile_screen.dart`)

* **Semua Role:** Melihat informasi akun (Nama, Email, Role), mengubah nama & foto profil, mengatur *switch* preferensi notifikasi, menampilkan **QR Profil** (`USER:<uid>`), bantuan, dan tombol **Logout**.

## 2. Alur Role: Pelapor (`screens/pelapor/`)

Aktor: Sivitas Akademika dan Pengunjung/Tamu Kampus.

1. **Beranda (`pelapor_home_screen.dart`):**
   * Menampilkan *AppBar* & *hero* *collapsible* seragam, tombol **Buat Laporan Baru**, ringkasan jumlah laporan pribadi (*Menunggu*, *Diproses*, *Selesai*), dan daftar **Pantau Laporan Aktif** dengan progress bar 5 segmen.
2. **Jalur 1 — Scan QR (`scan_qr_screen.dart`):**
   * Memindai stiker QR `ASSET:<assetId>` $\rightarrow$ membuka `HistoryAssetScreen` $\rightarrow$ menekan **Buat Laporan untuk Aset Ini** menuju `FormPengaduanScreen` dengan data aset terisi otomatis.
3. **Jalur 2 — Lapor Manual (`form_pengaduan_screen.dart`):**
   * Memilih **Gedung** $\rightarrow$ memilih **Aset** (termasuk filter ruangan & aset area umum tanpa ruangan `ruangan == ''`) atau memilih opsi **Fasilitas Lainnya / Tidak Terdaftar** (`assetId: null`).
4. **Pengisian & Pengiriman Laporan (`form_pengaduan_screen.dart`):**
   * Wajib melampirkan 1 foto bukti (`fotoSebelum`) dan deskripsi kerusakan. Tiket tersimpan dengan status `ReportStatus.reported` dan memicu notifikasi ke seluruh Admin.
5. **Riwayat & Tindak Lanjut (`history_laporan_screen.dart` & `detail_laporan_screen.dart`):**
   * Menggunakan `ReportCard` global dengan `showOperationalInfo: false` (menyembunyikan prioritas & SLA internal).
   * **Status `reported`:** Pelapor pemilik tiket masih dapat membatalkan/menghapus laporan.
   * **Status `rejected`:** Membaca alasan penolakan (`rejectionReason`) dari Admin.
   * **Status `resolved` (`isConfirmed == false`):** Pelapor pemilik tiket dapat menekan **Konfirmasi Selesai** atau **Belum Beres / Ajukan Ulang** (*re-open* kembali ke `assigned`).

## 3. Alur Role: Admin (`screens/admin/`)

Aktor: Pengelola Sarana & Prasarana Kampus.

1. **Dashboard Pantauan (`admin_dashboard_screen.dart`):**
   * Menampilkan *AppBar* & *hero* *collapsible*, pintasan **Kelola Teknisi** & **Kelola Aset**, ringkasan tiket (*Dilaporkan*, *Diproses*, *Selesai 30 hari*), peringatan **Overdue SLA**, dan **Aktivitas Terbaru**.
2. **Kelola Laporan (`kelola_laporan_screen.dart` & `detail_laporan_screen.dart`):**
   * Mendukung pencarian, **chip status 1-tap** dengan jumlah tiket (`Semua`, `Overdue`, 6 status, `Belum Terdaftar`), serta **modal filter** (Gedung, Ruangan *cascading* + `Tanpa Ruangan`, dan Prioritas).
   * **Aksi pada tiket `reported`:** Verifikasi & tentukan Prioritas (otomatis menghitung `deadlineAt`) dengan atau tanpa langsung menugaskan Teknisi (`assigned` / `verified`), atau Tolak Laporan dengan alasan wajib (`rejected`).
   * **Aksi pada tiket `verified` / `assigned` / `inProgress`:** Menugaskan atau mengalihkan teknisi.
   * **Aksi pada tiket `resolved` (`isConfirmed == false`):** Admin juga dapat melakukan konfirmasi selesai atau mengajukan ulang (*re-open*).
3. **Kelola Aset & QR (`kelola_aset_screen.dart`, `tambah_aset_screen.dart`, `detail_aset_screen.dart`):**
   * **`KelolaAsetScreen`:** Pencarian, filter berjenjang (Gedung, Ruangan termasuk `Tanpa Ruangan`, Kategori), dan pintasan QR.
   * **`TambahAsetScreen`:** Input satuan maupun *batch* multi-item (`#`, batas total 500 unit per transaksi, penomoran lanjutan `Max + 1`, validasi unik *case-insensitive* per `(gedung, ruangan, nama)`). Gedung wajib diisi, Ruangan bersifat opsional (`''` untuk area umum).
   * **`DetailAsetScreen`:** Melihat detail aset, ubah/hapus aset, pratinjau stiker QR (payload `ASSET:<asset.id>`, label cetak menampilkan `asset.nama` & lokasi), serta tombol **Simpan QR** dan **Bagikan QR**.
4. **Kelola Teknisi (`kelola_teknisi_screen.dart`):**
   * Melihat daftar teknisi beserta jumlah tiket aktif (`assigned` + `inProgress`).
   * Aktivasi akun `pelapor` menjadi `teknisi` melalui **pencarian Email/Nama** maupun **Scan QR Profil (`USER:<uid>`)** dengan dialog konfirmasi identitas, serta opsi mengembalikan ke `pelapor` jika tiket aktifnya `0`.

## 4. Alur Role: Teknisi (`screens/teknisi/`)

Aktor: Petugas Perbaikan Lapangan.

1. **Beranda Teknisi (`teknisi_home_screen.dart`):**
   * Menampilkan *AppBar* & *hero* *collapsible* seragam, ringkasan jumlah tugas pribadi (*Baru Ditugaskan*, *Sedang Dikerjakan*, *Selesai*) yang terhubung langsung ke filter tab Tugas, serta daftar **Tugas Aktif** yang diurutkan otomatis berdasarkan batas SLA terdekat/paling mendesak.
2. **Daftar Tugas (`daftar_tugas_screen.dart`):**
   * Menampilkan seluruh laporan dengan `teknisiId == currentUser.uid`.
   * Mendukung pencarian real-time (aset, lokasi, deskripsi, atau nama pelapor) serta **chip status 1-tap** dengan jumlah tiket (`Semua`, `Overdue`, `Ditugaskan`, `Sedang Dikerjakan`, `Selesai`).
   * Mendukung **modal filter lanjutan** (tombol *tune*) untuk menyaring berdasarkan **Gedung**, **Ruangan** (*cascading* mengikuti gedung terpilih, termasuk opsi `Tanpa Ruangan` untuk area umum), dan **Prioritas** (`Tinggi`, `Sedang`, `Rendah`).
   * Mendukung pengurutan daftar berdasarkan **SLA Terdekat** maupun **SLA Terjauh**.
3. **Eksekusi Perbaikan (`detail_laporan_screen.dart` & `form_penyelesaian_screen.dart`):**
   * **Status `assigned`:** Teknisi menekan **Mulai Kerjakan** saat tiba di lokasi $\rightarrow$ status berubah menjadi `inProgress` dan notifikasi terkirim ke Pelapor.
   * **Status `inProgress`:** Teknisi menekan **Selesaikan Tugas** untuk membuka `FormPenyelesaianScreen`.
   * **Form Penyelesaian (`form_penyelesaian_screen.dart`):** Wajib mengunggah foto hasil perbaikan (`fotoSesudah`) dan mengisi catatan tindakan perbaikan (`catatanTeknisi` minimal 10 karakter). Saat disimpan, status menjadi `resolved`, `resolvedAt` dicatat, dan notifikasi terkirim ke Pelapor serta seluruh Admin.

## 5. Catatan Teknis Penting (Wajib Diperhatikan Tim)

1. **Kompresi Foto & Batas 1 MB Dokumen Firestore:** Setiap foto dikompres di `StorageService` (< 250 KB per foto) dan disimpan sebagai string Base64 di Firestore.
2. **Rumus Perhitungan SLA (`deadlineAt`):**
   * `tinggi`: `+ 24 jam`, `sedang`: `+ 72 jam` (3 hari), `rendah`: `+ 168 jam` (7 hari).
   * Tiket dianggap *Overdue* jika `report.isOverdue == true`.
3. **Denormalisasi Data pada `reports`:** Simpan `assetNama`, `assetLokasi`, `pelaporNama`, dan `teknisiNama` langsung di dokumen laporan.
4. **Gunakan Enum dari File Model:** Gunakan `UserRole`, `ReportStatus`, dan `ReportPriority` beserta `.label` (jangan *hardcode* string).
5. **ID Dokumen Firestore & Prefix QR:**
   * `users` memakai `uid` Firebase Auth (`.doc(uid).set(...)`).
   * `assets` memakai Auto-ID Firestore (`.doc()` / `.add(...)`) dengan `gedung` wajib dan `ruangan` opsional (`''` jika kosong).
   * Prefix `ASSET:` dan `USER:` hanya dipasang pada string QR Code, tidak disimpan di Firestore.

## 6. Checklist Pengerjaan Tim (Paralel & Anti-Blocking)

### Tahap 0 — Fondasi & Kontrak Data
* [x] Buat `constants/app_colors.dart` & `constants/app_constants.dart`
* [x] Buat `models/user_model.dart`, `asset_model.dart`, `report_model.dart`, `notification_model.dart`
* [x] Siapkan `utils/firestore_seeder.dart` untuk data sampel awal

### Jalur A — Layanan Backend (`services/`)
* [x] `services/auth_service.dart`
* [x] `services/storage_service.dart`
* [x] `services/asset_service.dart`
* [x] `services/notification_service.dart`
* [x] `services/report_service.dart`

### Jalur B — Komponen UI Reusable (`widgets/`)
* [x] `widgets/bottom_navbar.dart`
* [x] `widgets/home_profile_avatar.dart`
* [x] `widgets/status_badge.dart`
* [x] `widgets/report_card.dart`
* [x] `widgets/resolution_action_bar.dart`

### Jalur C — Modul Autentikasi & Lintas Role (`screens/auth/` & `screens/shared/`)
* [x] `screens/auth/login_screen.dart`, `register_screen.dart`, `verify_email_screen.dart`, & `auth_wrapper.dart`
* [x] `screens/shared/detail_laporan_screen.dart`
* [x] `screens/shared/history_aset_screen.dart`
* [x] `screens/shared/scan_qr_screen.dart`
* [x] `screens/shared/notification_screen.dart`
* [x] `screens/shared/profile_screen.dart`

### Jalur D — Modul Pelapor (`screens/pelapor/`)
* [x] `screens/pelapor/pelapor_home_screen.dart`
* [x] `screens/pelapor/form_pengaduan_screen.dart`
* [x] `screens/pelapor/history_laporan_screen.dart`
* [ ] Pembersihan *stream* ke `initState()`, sinkronisasi filter klik kartu ringkasan, & *anti-loop* `Riwayat Aset` $\leftrightarrow$ `Form Pengaduan`

### Jalur E — Modul Admin (`screens/admin/`)
* [x] `screens/admin/admin_dashboard_screen.dart`
* [x] `screens/admin/kelola_laporan_screen.dart`
* [x] `screens/admin/kelola_aset_screen.dart`, `tambah_aset_screen.dart`, & `detail_aset_screen.dart`
* [x] `screens/admin/kelola_teknisi_screen.dart`

### Jalur F — Modul Teknisi (`screens/teknisi/`)
* [x] `screens/teknisi/teknisi_home_screen.dart` (Ringkasan tugas pribadi, AppBar & hero collapsible seragam, serta daftar urut batas SLA terdekat)
* [x] `screens/teknisi/daftar_tugas_screen.dart` (Daftar tugas teknisi + chip status 1-tap, modal filter gedung/ruangan/prioritas, & urut SLA)
* [x] `screens/teknisi/form_penyelesaian_screen.dart` (Form unggah foto sesudah perbaikan & catatan tindakan)