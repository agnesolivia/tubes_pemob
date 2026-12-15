# 🔄 Alur Fitur & Spesifikasi Fungsional per Role

Dokumen ini berisi rincian **apa saja yang bisa dilakukan oleh masing-masing aktor**, alur perubahan data/status di balik layar, serta **batasan teknis** yang wajib diperhatikan selama pengembangan. Desain tampilan (warna, layout, animasi, dan komponen visual) sepenuhnya dibebaskan kepada tim *frontend*.

## 1. Alur Autentikasi & Modul Bersama (`auth/` & `shared/`)

### A. Autentikasi (`login_screen.dart`, `register_screen.dart`, `email_verification_screen.dart`, `auth_wrapper.dart`)

* **Registrasi Mandiri & Verifikasi Email:**
  * Pengguna baru yang mendaftar via **Email/Password** mengisi Nama, Email, dan Password. Sistem otomatis menyimpan profil ke koleksi `users` dengan nilai default `role: UserRole.pelapor` sekaligus mengirim email verifikasi (`sendEmailVerification()`).
  * Pengguna yang masuk via **Google Sign-In** otomatis terverifikasi emailnya dan langsung masuk ke beranda tanpa melalui halaman verifikasi.
* **Lupa Kata Sandi (`login_screen.dart`):**
  * Tersedia tombol **"Lupa Kata Sandi?"** yang memunculkan *pop-up dialog* input email untuk mengirimkan tautan reset password resmi dari Firebase Auth (`sendPasswordResetEmail()`).
* **Auto-Routing Berbasis Verifikasi & Role (`auth_wrapper.dart`):**
  * Memantau status login Firebase Auth. Jika akun menggunakan Email/Password dan `emailVerified == false`, arahkan pengguna ke `EmailVerificationScreen` (berisi tombol cek ulang status verifikasi, kirim ulang email, dan logout).
  * Jika email sudah terverifikasi, sistem membaca dokumen profil di koleksi `users`, mengaktifkan listener notifikasi *foreground* (`NotificationService.instance.startForegroundListener`) sesuai `uid` dan `role` aktif (serta menghentikannya saat logout, belum verifikasi, atau `dispose`), lalu mengarahkan pengguna secara otomatis ke halaman induk (`*MainScreen`) sesuai role-nya:
    * `PelaporMainScreen` jika `user.isPelapor`
    * `AdminMainScreen` jika `user.isAdmin`
    * `TeknisiMainScreen` jika `user.isTeknisi`
* **Catatan Akun Admin & Teknisi:** Tidak ada opsi memilih role saat registrasi mandiri. Akun `admin` pertama diatur manual di Firebase Console, sedangkan akun `teknisi` (petugas internal kampus) diaktifkan oleh Admin melalui menu kelola teknisi.

### B. Pemindai QR Code Lintas Role (`scan_qr_screen.dart`)

Satu halaman kamera pemindai bersama (`screens/shared/scan_qr_screen.dart`) yang digunakan oleh ketiga role dengan parameter mode pemindaian:

* **Mode Aset (`ASSET:<assetId>` — Pelapor, Admin, & Teknisi):** Memastikan teks QR diawali `ASSET:` (jika berawalan `USER:` atau format lain, tampilkan pesan error yang sesuai), melepas prefix `ASSET:` untuk mendapatkan Auto-ID dokumen aset, mencocokkan ke koleksi `assets`, lalu membuka `HistoryAssetScreen` (Pelapor lanjut membuat laporan, Admin melihat detail/riwayat aset, dan Teknisi melihat riwayat servis serta tiket aktif pada fasilitas tersebut).
* **Mode Pengguna (`USER:<uid>` — Khusus Admin dari `KelolaTeknisiScreen`):** Memastikan teks QR diawali `USER:`, melepas prefix untuk mendapatkan `uid` kandidat, mengambil data `UserModel`, lalu menampilkan dialog konfirmasi pengangkatan role menjadi `teknisi`.

### C. Detail Laporan (`detail_laporan_screen.dart` & Modular Action Widgets)

Satu halaman bersama untuk melihat detail tiket (`ReportModel`), berisi informasi aset, lokasi, deskripsi, foto kerusakan (`fotoSebelum`), foto hasil perbaikan (`fotoSesudah` & `catatanTeknisi` hanya tampil saat `status == ReportStatus.resolved` agar bukti lama tidak muncul ketika tiket di-*reopen* — kedua foto mendukung *tap-to-zoom* layar penuh), indikator SLA, lencana status konfirmasi (`isConfirmed`), dan timeline riwayat perubahan status (`riwayatStatus`).

* **Pemisahan Komponen Aksi per Role (Modular UI):** Agar `detail_laporan_screen.dart` tetap ringkas dan tidak menimbulkan *merge conflict*, halaman utama hanya merender isi laporan yang seragam untuk semua role, sedangkan *sticky bottom action bar* beserta modal/dialog-nya dipisahkan ke folder masing-masing role:
  * **Pelapor:** `screens/pelapor/widgets/pelapor_report_actions.dart` (tombol & dialog **Batalkan Laporan** untuk status `reported`, serta `ResolutionActionBar` untuk status `resolved`).
  * **Admin:** `screens/admin/widgets/admin_report_actions.dart` (terhubung ke `ReportService` & `AuthService`: dialog **Tolak**, *modal bottom sheet* **Verifikasi & Tetapkan SLA**, *modal bottom sheet* **Tugaskan / Alihkan Teknisi**, serta `ResolutionActionBar`).
  * **Teknisi:** `screens/teknisi/widgets/teknisi_report_actions.dart` (terhubung ke `ReportService`, `StorageService`, & `FormPenyelesaianScreen`: tombol **Mulai Kerjakan**, tombol **Selesaikan Tugas**, dan penanda status selesai).
  * **Komponen Bersama:** `widgets/resolution_action_bar.dart` (terhubung ke `ReportService`) digunakan oleh Pelapor dan Admin untuk aksi **Konfirmasi Selesai** & **Belum Beres**.
* **Aturan Konfirmasi Selesai & Sanggahan (*Re-open*) pada Status `resolved`:**
  * **Hak Akses Aksi:** Tombol tindak lanjut pada tiket berstatus `ReportStatus.resolved` (ketika `isConfirmed == false`) hanya ditampilkan kepada **Pelapor pembuat laporan** (`report.pelaporId == currentUser.uid`) dan **Admin** (`user.isAdmin`, sebagai *supervisor override*). Pelapor lain yang membuka tiket hanya memiliki akses baca (*read-only*).
  * **Konfirmasi Selesai:** Mengubah `isConfirmed` menjadi `true` (status tetap `ReportStatus.resolved`), menampilkan lencana *"Terkonfirmasi"*, dan menambahkan catatan log ke `riwayatStatus`.
  * **Belum Beres / Ajukan Ulang (*Re-open*):** Mewajibkan pengisian catatan/alasan singkat lewat dialog, mengembalikan status tiket dari `resolved` menjadi `assigned` (`resolvedAt: null`, `isConfirmed: false`), mencatat riwayat sanggahan di `riwayatStatus`, serta mengirim n* **Konsistensi Informasi, Tombol Riwayat Aset, & Anti-Loop Navigasi (`fromAssetHistory` & `sourceReportId`):**
  * Baris informasi aset menampilkan `report.assetNama` beserta lokasi (`report.assetLokasi`), dan apabila `assetId == null` ditampilkan penanda tambahan bahwa fasilitas belum terdaftar di inventaris.
  * Tombol **Lihat Riwayat Aset** selalu tampil aktif dan seragam untuk **semua role** (Pelapor, Admin, dan Teknisi) serta untuk semua kondisi tiket (`assetId != null` maupun `assetId == null`), mengarahkan pengguna ke `HistoryAssetScreen` dengan membawa `assetId`, `sourceReportId: report.id`, beserta data *fallback* `assetNama` dan `assetLokasi`.
  * **Pencegahan Loop Stack Dua Arah:**
    * `DetailLaporanScreen` menerima `bool fromAssetHistory = false`. Apabila dibuka dari `HistoryAssetScreen`, kirim `fromAssetHistory: true` agar mengetuk **Lihat Riwayat Aset** langsung melakukan `Navigator.pop(context)`.
    * `HistoryAssetScreen` menerima `String? sourceReportId`. Apabila dibuka dari `DetailLaporanScreen`, kirim `sourceReportId: report.id` agar mengetuk tiket yang sama di daftar riwayat langsung melakukan `Navigator.pop(context)` kembali ke detail asal tanpa menumpuk halaman duplikat.

### D. Riwayat Aset / Ruangan (`history_aset_screen.dart`)

Halaman ini menerima parameter `assetId` yang bersifat *nullable* (`String?`), `initialAsset` opsional, `userRole`, `sourceReportId` opsional, beserta data *fallback* (`fallbackNama` dan `fallbackLokasi`) untuk menangani dua skenario berikut:

1. **Jika `assetId != null` (Aset Terdaftar di Koleksi `assets`):**
   * Menampilkan detail fasilitas (`nama`, `kategori`, `gedung`, dan `ruangan` apabila tersedia) dari koleksi `assets` (otomatis di-*fetch* via `AssetService.instance.getAssetById`), ringkasan metrik (*Total Laporan*, *Sedang Aktif*, *Selesai*), chip filter (`Semua` / `Aktif` / `Selesai`), serta daftar seluruh laporan kerusakan pada `assetId` tersebut secara *real-time* lewat `ReportService.instance.streamReportsByAsset` (jika belum pernah dilaporkan, tampilkan *empty state* *"Belum ada riwayat kerusakan untuk aset ini"*).
   * **Aturan Data:** Laporan berstatus `ReportStatus.rejected` **tidak ditampilkan** di halaman ini agar rekam jejak kerusakan aset tetap valid.
   * **Pencegahan Laporan Ganda:** Jika di aset tersebut masih ada tiket aktif (`reported`, `verified`, `assigned`, atau `inProgress`), sistem menampilkan banner penanda bahwa kerusakan sedang ditangani.
   * **Interaksi Kartu & Batasan Role Ketat:** Mengetuk kartu laporan langsung membuka `DetailLaporanScreen` dengan `fromAssetHistory: true` (atau langsung `Navigator.pop(context)` jika `report.id == sourceReportId`) agar Pelapor dapat mengecek detail keluhan, Admin dapat langsung memverifikasi/menugaskan/mengonfirmasi tiket, dan Teknisi dapat langsung menindaklanjuti tugasnya. Tombol bawah **"Buat Laporan untuk Aset Ini"** **hanya ditampilkan untuk `UserRole.pelapor`** agar pembagian peran tetap ketat dan bebas celah konfirmasi mandiri.
2. **Jika `assetId == null` (Fasilitas Lainnya / Belum Terdaftar):**
   * Halaman tidak melakukan *query* ke koleksi `assets` maupun riwayat `reports`, melainkan menampilkan kartu informasi nama & lokasi fasilitas dari tiket dengan penanda **"Belum Terdaftar di Inventaris"**, disertai ilustrasi dan pesan penjelasan bahwa fasilitas dilaporkan secara manual sehingga belum memiliki rekam jejak unit.
   * **Khusus Admin (`user.isAdmin`):** Tepat di bawah pesan tersebut, tampilkan tombol aksi **"Daftarkan sebagai Aset Baru"** yang langsung membuka `TambahAsetScreen` dengan nama aset (`initialNama`) dan pemecahan lokasi `Gedung - Ruangan` (`initialGedung` & `initialRuangan` opsional) sudah terisi otomatis (*pre-filled*).

### E. Notifikasi Dalam Aplikasi & Foreground (`notification_screen.dart`)

* Menampilkan daftar dokumen dari koleksi `notifications` milik `recipientId == currentUser.uid`, diurutkan dari yang terbaru, dilengkapi filter **Semua / Belum Dibaca** serta aksi **Tandai semua dibaca**.
* Jumlah notifikasi belum dibaca ditampilkan sebagai indikator *unread* secara *real-time* pada tab Notifikasi di `BottomNavbar`.
* Saat aplikasi sedang aktif (*foreground*), listener di `NotificationService` menampilkan *heads-up banner* lokal (`flutter_local_notifications`) untuk setiap dokumen notifikasi baru yang masuk (melewati *snapshot* awal saat login agar tidak memicu *spam* notifikasi lama).
* Saat item notifikasi (atau *foreground banner*) ditekan:
  1. Field `isRead` diperbarui menjadi `true`.
  2. Pengguna langsung diarahkan ke `DetailLaporanScreen` sesuai `reportId` yang tersimpan di notifikasi.

### F. Profil Pengguna (`profile_screen.dart`)

* **Semua Role:** Melihat informasi akun (Nama, Email, Role), mengubah nama tampilan (otomatis memperbarui `nameLower`), mengubah/menghapus foto profil (`photoBase64` / `photoUrl` di `users/{uid}` dengan urutan prioritas `photoBase64` $\rightarrow$ `photoUrl` $\rightarrow$ inisial nama), mengatur preferensi **Notifikasi Aplikasi** (`notificationsEnabled` di `users/{uid}` yang terhubung dengan pemeriksaan izin notifikasi OS), menampilkan **QR Code Profil Akun** (`USER:${user.uid}` untuk keperluan aktivasi teknisi oleh Admin), dan tombol **Logout**. Halaman ini tidak memuat `bottomNavigationBar` sendiri sehingga dapat langsung disematkan ke dalam `IndexedStack` milik `PelaporMainScreen`, `AdminMainScreen`, maupun `TeknisiMainScreen`.

## 2. Alur Role: Pelapor (`screens/pelapor/`)

Aktor: Sivitas Akademika dan Pengunjung/Tamu Kampus.

### Alur Utama Pelaporan (Fleksibel: QR vs. Manual)

1. **Navigasi Utama (`pelapor_main_screen.dart`) & Beranda (`pelapor_home_screen.dart`):**
   * `PelaporMainScreen` membungkus 4 halaman tab (`Beranda`, `Riwayat`, `Notifikasi`, `Profil`) menggunakan `IndexedStack` dan 1 `BottomNavbar` permanen di bawah (dengan tombol tengah membuka `screens/shared/scan_qr_screen.dart` mode aset).
   * Di beranda, Pelapor melihat ringkasan jumlah laporan pribadi (*Menunggu*, *Diproses*, *Selesai*), daftar laporan aktif dengan progres tahapan, serta tombol cepat **Buat Laporan Baru**.
2. **Jalur 1 — Scan QR (`screens/shared/scan_qr_screen.dart`):**
   * Kamera memindai QR Code pada stiker ruangan/aset dengan format `ASSET:<assetId>` (berisi Auto-ID dokumen aset di Firestore).
   * **Validasi Prefix:** Sistem memastikan teks QR diawali `ASSET:` (jika berawalan `USER:` atau format tidak dikenal, tampilkan pesan error yang sesuai). Setelah valid, awalan `ASSET:` dilepas untuk mendapatkan `assetId` (Auto-ID dokumen).
   * Sistem mencocokkan `assetId` ke koleksi `assets`. Jika ditemukan, pengguna diarahkan ke `HistoryAssetScreen` untuk melihat riwayat aset tersebut terlebih dahulu, lalu menekan tombol **Buat Laporan untuk Aset Ini** menuju `FormPengaduanScreen` dengan data aset sudah terisi otomatis.
3. **Jalur 2 — Lapor Manual (`form_pengaduan_screen.dart`):**
   * **Aset Terdaftar di Sistem:** Jika masuk tanpa QR (`selectedAsset == null`), Pelapor cukup membaca teks **Nama Aset** (misalnya `Kursi#01` atau `APAR#01`) dan lokasi (`Gedung - Ruangan` atau nama `Gedung` saja untuk area umum) yang tercetak pada stiker QR fisik, lalu memilih **Gedung** $\rightarrow$ **Ruangan / Area Umum Gedung** $\rightarrow$ **Nama Aset** melalui pilihan berjenjang (*dropdown* / daftar yang mendukung pencarian jika item banyak) dari koleksi `assets` (mengisi `assetId`, `assetNama`, dan `assetLokasi` dari `asset.lokasiLengkap`). Jika di dalam gedung tersebut terdapat aset tanpa ruangan (`ruangan == ''`), pilihan lokasi setelah memilih gedung menyediakan opsi **"Area Umum / Tanpa Ruangan"** agar aset tersebut tetap dapat dipilih secara manual. Daftar pilihan gedung dan ruangan dideduplikasi secara *case-insensitive*. Saat aset terpilih, tersedia pula pintasan **"Lihat Riwayat Aset"** menuju `HistoryAssetScreen` agar Pelapor dapat mengecek riwayat aset sebelum mengirim laporan.
   * **Opsi Ekstra — "Fasilitas Lainnya / Tidak Terdaftar":** Digunakan apabila fasilitas yang rusak belum dibuatkan data master oleh Admin atau berupa kerusakan bangunan umum (misalnya keramik pecah, atap bocor, kaca retak, atau kran air rusak). Ketika opsi ini dipilih, pengguna cukup mengisi **Nama Fasilitas** (`assetNama`) dan **Lokasi** (`assetLokasi`) secara manual, sehingga laporan dikirim dengan nilai **`assetId: null`**.
4. **Pengisian & Pengiriman Laporan (`form_pengaduan_screen.dart`):**
   * Pengguna mengisi deskripsi kerusakan dan wajib melampirkan foto bukti (`fotoSebelum`) dari kamera atau galeri.
   * Saat dikirim:
     * Dokumen baru tersimpan di `reports` dengan `status: ReportStatus.reported`.
     * Sistem mengirim notifikasi ke Admin bahwa ada laporan baru masuk.
5. **Riwayat & Tindak Lanjut (`history_laporan_screen.dart`, `detail_laporan_screen.dart`, & `pelapor_report_actions.dart`):**
   * Pelapor memantau seluruh tiket miliknya via `ReportCard` (`showOperationalInfo: false`, sehingga prioritas & SLA internal tidak ditampilkan kepada Pelapor) dengan filter status dan kolom pencarian.
   * **Jika status `reported`:** Pelapor masih bisa **membatalkan/menghapus** laporan jika salah input.
   * **Jika status `rejected`:** Pelapor dapat membaca alasan penolakan (`rejectionReason`) dari Admin.
   * **Jika status `resolved` (dan `isConfirmed == false`):** Pelapor pembuat laporan melihat perbandingan foto sebelum & sesudah perbaikan, lalu memilih salah satu dari dua tindakan melalui `ResolutionActionBar`:
     * **Konfirmasi Selesai:** Menandai `isConfirmed = true` sebagai tanda perbaikan sudah sesuai.
     * **Belum Beres / Ajukan Ulang:** Mengisi catatan singkat apa yang masih bermasalah agar tiket dibuka kembali menjadi `assigned` (dengan tenggat SLA awal tetap berjalan).

## 3. Alur Role: Admin (`screens/admin/`)

Aktor: Pengelola Sarana & Prasarana Kampus.

### Alur Kerja Admin

1. **Navigasi Utama (`admin_main_screen.dart`) & Dashboard Pantauan (`admin_dashboard_screen.dart`):**
   * `AdminMainScreen` membungkus 4 halaman tab (`Beranda`, `Tiket`, `Notifikasi`, `Profil`) menggunakan `IndexedStack` dan 1 `BottomNavbar` permanen di bawah (dengan tombol tengah membuka `screens/shared/scan_qr_screen.dart` untuk memindai QR profil calon teknisi `USER:<uid>` maupun QR stiker aset `ASSET:<id>`).
   * Di dashboard, Admin melihat statistik tiket berdasarkan status (`reported`, `verified`/`assigned`/`inProgress`, `resolved`), daftar tiket **Overdue SLA** (tiket belum `resolved` dan waktu sekarang sudah melewati `deadlineAt` / `report.isOverdue`), serta daftar **Aktivitas Terbaru** yang langsung membuka `DetailLaporanScreen` saat diketuk. Pintasan dari ringkasan maupun seksi **Overdue SLA** dapat langsung berpindah ke tab `KelolaLaporanScreen` dengan filter status terkait sudah aktif.
2. **Verifikasi, Penolakan & Penugasan (`kelola_laporan_screen.dart`, `detail_laporan_screen.dart`, & `admin_report_actions.dart`):**
   * Admin memfilter daftar seluruh laporan masuk berdasarkan status (termasuk `Overdue` dan `Belum Terdaftar` untuk `assetId == null`), gedung, ruangan (termasuk `Tanpa Ruangan`), dan tingkat prioritas.
   * **Penanganan Laporan Tanpa ID Aset (`assetId == null`):** Laporan yang dikirim lewat opsi *Fasilitas Lainnya* tetap masuk ke antrean `reported` secara normal. Admin dapat langsung memverifikasi dan menugaskan teknisi **tanpa wajib membuat data baru di `TambahAsetScreen`**. Jika objek tersebut merupakan unit inventaris yang sering dilaporkan dan perlu stiker QR, Admin dapat membuka **Lihat Riwayat Aset** dari `DetailLaporanScreen` lalu menekan tombol **"Daftarkan sebagai Aset Baru"** di dalam `HistoryAssetScreen`.
   * **Aksi pada tiket `reported`:**
     * **Verifikasi & Tugaskan (*Modal Bottom Sheet*):** Admin wajib memilih **Tingkat Prioritas** (*Tinggi*, *Sedang*, *Rendah*) yang otomatis menghitung `deadlineAt`. Admin dapat langsung memilih **Teknisi** (status langsung menjadi `assigned`) atau mengosongkannya terlebih dahulu jika teknisi belum tersedia/menunggu suku cadang (status menjadi `verified`).
     * **Tolak Laporan (*Modal Dialog*):** Admin wajib mengisi alasan penolakan (`rejectionReason`). Status berubah menjadi `rejected` (final).
   * **Aksi pada tiket `verified`:** Admin memilih teknisi lewat *modal bottom sheet* untuk mengubah status menjadi `assigned`.
   * **Aksi pada tiket `assigned` / `inProgress`:** Admin dapat mengalihkan tugas ke teknisi baru/lain (**Alihkan Teknisi**) lewat *modal bottom sheet* jika terjadi kendala di lapangan atau setelah tiket dibuka kembali akibat perbaikan sebelumnya belum beres.
   * **Aksi pada tiket `resolved` (Pengawasan & *Supervisor Override*):** Admin menerima notifikasi saat teknisi menandai tugas selesai dan dapat mengecek foto hasil perbaikan (`fotoSesudah`). Melalui `ResolutionActionBar`, Admin berhak menekan **Konfirmasi Selesai** (`isConfirmed = true`) apabila pelapor tidak merespons dan hasil perbaikan sudah valid, atau menekan **Belum Beres / Ajukan Ulang** (mengembalikan status ke `assigned`) lalu mengalihkannya ke teknisi baru jika hasil kerja teknisi tidak sesuai.
   * *Catatan:* Setiap perubahan status otomatis mengirim notifikasi ke pihak terkait serta dicatat dalam `riwayatStatus`.
3. **Kelola Aset, Tambah Massal, & Generator QR (`kelola_aset_screen.dart`, `tambah_aset_screen.dart`, `detail_aset_screen.dart`):**
   * **Daftar & Filter Master Aset (`kelola_aset_screen.dart`):**
     * Menampilkan daftar seluruh master data fasilitas di koleksi `assets` secara *real-time* yang diurutkan berdasarkan `Gedung` $\rightarrow$ `Ruangan` $\rightarrow$ `Nama Aset`.
     * Mendukung pencarian teks serta filter berjenjang: baris pertama untuk lokasi (**Gedung** & **Ruangan**, yang otomatis menampilkan opsi **`Tanpa Ruangan`** apabila terdapat aset area umum gedung tanpa ruangan), dan baris kedua untuk **Kategori** disertai tombol cepat **Reset** saat ada filter aktif.
     * Mengetuk kartu aset membuka `DetailAsetScreen`, tombol pintasan ikon **QR** pada kartu langsung membuka `DetailAsetScreen` dan menggulir ke bagian stiker QR Code (`scrollToQr: true`), serta tersedia akses tambah aset menuju `TambahAsetScreen`.
   * **Tambah Aset Satuan & Batch Multi-Item (`tambah_aset_screen.dart`):**
     * Halaman form penuh dengan **`doc.id` menggunakan Auto-ID Firestore** (Admin tidak perlu menginput kode ID custom).
     * **Pemilihan & Input Gedung (Wajib) dan Ruangan (Opsional):** Field **Gedung** **wajib diisi** menggunakan `Autocomplete` yang menampilkan saran seluruh gedung unik yang sudah ada sekaligus mengizinkan pengetikan gedung baru. Field **Ruangan** bersifat **opsional** (boleh dikosongkan untuk fasilitas di koridor, lobi, tangga, atau area umum gedung) dan menggunakan `Autocomplete` yang menyarankan ruangan unik di dalam gedung terpilih. Input bersifat ***case-insensitive*** agar tidak memunculkan pilihan ganda akibat perbedaan huruf kapital atau spasi berlebih.
     * **Input Multi-Item & Batch per Lokasi:** Admin menetapkan **Gedung** (dan **Ruangan** jika ada) satu kali di kartu lokasi bagian atas, lalu dapat menambahkan beberapa baris jenis barang (`+ Tambah Jenis Barang Lain di Lokasi Ini`), masing-masing berisi **Nama Aset (atau Nama Dasar)**, **Kategori**, dan **Jumlah Unit** (default `1`).
     * **Batas Total Unit (Maksimal 500):** Form menampilkan penghitung total seluruh unit dari semua baris yang ditambahkan (misalnya `Total: 32 / 500 unit`). Total unit dalam sekali simpan wajib berada di rentang `1` hingga **`500` unit** sesuai batas transaksi `WriteBatch` Firestore.
     * **Aturan Unik per Lokasi `(gedung, ruangan)`, Karakter `#`, & Penomoran Otomatis pada `nama`:**
       * **Keunikan Berbasis `(gedung, ruangan, nama)` (*Case-Insensitive*):** Nama aset yang sama **diizinkan** apabila berada di gedung atau ruangan yang berbeda, termasuk membedakan aset di dalam ruangan dengan aset tanpa ruangan (`ruangan == ''`) di gedung yang sama (misalnya `APAR#01` di *Gedung A* tanpa ruangan dan `APAR#01` di *Gedung A - Ruang 204* sama-sama valid), tetapi **wajib ditolak** apabila sudah ada nama yang sama pada pasangan `(gedung, ruangan)` yang identik.
       * **Jika `Jumlah == 1` (Input Satuan):** Sistem menyimpan `nama` persis seperti yang diinput Admin (setelah merapikan spasi berlebih). Karakter `#` **diizinkan** pada mode satuan agar Admin dapat menyisipkan kembali nomor unit yang pernah terhapus di tengah pada lokasi tersebut (misalnya `Kursi#02`). Jika total unit yang disimpan adalah `1`, halaman otomatis diarahkan ke `DetailAsetScreen` untuk langsung melihat/mencetak QR-nya.
       * **Jika `Jumlah > 1` (Input Batch):** Karakter `#` **dilarang** diketik manual di kolom nama dasar. Sistem otomatis menambahkan pemisah `#` dan nomor urut 2 digit pada field `nama` (`<Nama Dasar>#01`, `<Nama Dasar>#02`, dst., atau 3 digit jika $\ge 100$) serta menampilkan pratinjau rentang nama yang akan dibuat secara langsung.
       * **Auto-Continue (`Max + 1` per Lokasi):** Apabila nama dasar tersebut sudah pernah terdaftar di pasangan `(gedung, ruangan)` yang sama (termasuk kombinasi `(gedung, '')` untuk aset tanpa ruangan), sistem mencari angka akhiran **tertinggi** di lokasi tersebut lalu melanjutkan batch baru dari `Max + 1` (`Kursi#05`, `Kursi#06`, dst.).
     * **Validasi Anti-Duplikat:** Sebelum `batch.commit()`, sistem menolak seluruh transaksi apabila ditemukan duplikat nama (*case-insensitive*) antar-baris dalam satu form maupun dengan data aset yang sudah terdaftar di `(gedung, ruangan)` yang sama.
   * **Detail Aset, Ubah/Hapus, Riwayat, & Generator Stiker QR (`detail_aset_screen.dart`):**
     * Menampilkan rincian lengkap aset (`nama`, `kategori`, `gedung`, `ruangan` atau keterangan *"Tidak ada (Area gedung)"* bila kosong, dan tanggal terdaftar), tombol **Ubah** (*bottom sheet* edit dengan `Autocomplete` lokasi, `gedung` wajib, `ruangan` opsional, serta validasi unik per lokasi) dan **Hapus** (dengan dialog konfirmasi) di AppBar.
     * **Generator & Label Stiker QR Code:** Payload QR Code men-encode **`ASSET:${asset.id}`** (Auto-ID dokumen Firestore) menggunakan `qr_flutter` dengan tombol **Simpan QR** (ke galeri perangkat) dan **Bagikan QR** (PNG resolusi tinggi). Tampilan stiker QR menampilkan teks label **`asset.nama`** (misalnya `Kursi#01` atau `APAR#01`) beserta lokasi (`asset.lokasiLengkap`, yaitu `Gedung - Ruangan` atau `Gedung` saja bila tanpa ruangan) di bawah kode QR—bukan Auto-ID mentah—sehingga apabila kamera perangkat tidak berfungsi, Pelapor tetap dapat membaca nama unit dan lokasinya pada stiker lalu memilihnya melalui jalur **Lapor Manual**.
     * **Pintasan Riwayat Kerusakan Aset:** Tepat di bawah kartu stiker QR tersedia kartu pintasan **"Riwayat Kerusakan Aset"** yang langsung membuka `HistoryAssetScreen` untuk mengecek rekam jejak laporan unit tersebut.
4. **Kelola Teknisi (`kelola_teknisi_screen.dart`):**
   * Melihat daftar seluruh teknisi (di-*stream* khusus untuk `role == teknisi` agar ringan) beserta **jumlah tiket aktif** (`assigned` + `inProgress`) yang sedang ditangani masing-masing teknisi sebagai acuan pembagian tugas.
   * **Mengaktifkan Akun Teknisi (`pelapor` $\rightarrow$ `teknisi`):** Admin dapat mengangkat pengguna terdaftar (yang masih berstatus `UserRole.pelapor`) menjadi `UserRole.teknisi` melalui **2 cara**:
     1. **Pencarian Email / Nama On-Demand (Jarak Jauh):** Pencarian kandidat (`role == pelapor`) dijalankan secara *on-demand* memakai *prefix query* pada field `nameLower` dan `email` (dengan batas hasil) agar hemat *read* Firestore dan tidak memuat seluruh koleksi `users` sekaligus, serta wajib menampilkan **Email** secara jelas di bawah nama sebagai pembeda unik agar tidak tertukar jika terdapat nama yang sama.
     2. **Scan QR Profil Akun (Tatap Muka / Screenshot):** Memindai QR Code dari `ProfileScreen` pengguna yang berawalan `USER:<uid>` menggunakan `screens/shared/scan_qr_screen.dart` dalam mode pemindaian user.
     * *Dialog Konfirmasi Wajib:* Sebelum mengubah role, tampilkan dialog konfirmasi yang mencantumkan **Nama dan Email** lengkap pengguna tersebut.
   * **Cabut Akses / Kembalikan ke Pelapor (`teknisi` $\rightarrow$ `pelapor`):** Admin dapat mengembalikan role teknisi menjadi `pelapor` (sebagai pengaman jika salah pilih orang atau petugas tidak lagi bertugas), **dengan syarat jumlah tiket aktif (`assigned` + `inProgress`) milik teknisi tersebut adalah `0`**.

## 4. Alur Role: Teknisi (`screens/teknisi/`)

Aktor: Petugas Perbaikan Lapangan (Staf Internal Kampus).

### Alur Kerja Teknisi

1. **Navigasi Utama (`teknisi_main_screen.dart`) & Beranda Teknisi (`teknisi_home_screen.dart`):**
   * `TeknisiMainScreen` membungkus 4 halaman tab (`Beranda`, `Tugas`, `Notifikasi`, `Profil`) menggunakan `IndexedStack` dan 1 `BottomNavbar` permanen di bawah (dengan tombol tengah membuka `screens/shared/scan_qr_screen.dart` untuk memindai QR stiker fasilitas di lapangan dan langsung mengecek `HistoryAssetScreen`).
   * Di beranda, Teknisi melihat ringkasan jumlah tugas pribadi (*Baru Ditugaskan*, *Sedang Dikerjakan*, *Selesai*) yang dapat diketuk untuk langsung berpindah ke tab `DaftarTugasScreen` dengan filter status terkait aktif, serta daftar tugas aktif menggunakan `ReportCard` (`showTechnician: false`) yang **diurutkan otomatis berdasarkan batas SLA terdekat / paling mendesak** (termasuk tiket *re-open* yang sudah melewati SLA awal).
2. **Daftar Tugas (`daftar_tugas_screen.dart`):**
   * Menampilkan seluruh laporan dengan `teknisiId == currentUser.uid` (baik yang memiliki `assetId` maupun yang `assetId == null`) menggunakan `ReportCard`.
   * Mendukung pencarian teks (aset, lokasi, deskripsi, atau pelapor), filter cepat **Status** (termasuk `Overdue`), filter lanjutan berdasarkan **Gedung**, **Ruangan** (*cascading* mengikuti gedung terpilih, termasuk opsi `Tanpa Ruangan` untuk area umum), dan **Prioritas** (`Tinggi`, `Sedang`, `Rendah`), serta pengurutan SLA (*SLA Terdekat* / *SLA Terjauh*).
3. **Eksekusi Perbaikan (`detail_laporan_screen.dart`, `teknisi_report_actions.dart`, & `form_penyelesaian_screen.dart`):**
   * **Jika status `assigned`:** Teknisi membuka detail tiket (dapat menekan **Lihat Riwayat Aset** untuk mengecek `HistoryAssetScreen`—baik untuk melihat riwayat servis unit terdaftar maupun keterangan bahwa fasilitas belum terdaftar di inventaris), lalu menekan tombol **Mulai Kerjakan** saat tiba di lokasi. Status berubah menjadi `inProgress` dan notifikasi terkirim ke Pelapor.
   * **Jika status `inProgress`:** Teknisi menekan tombol **Selesaikan Tugas** untuk membuka halaman penuh `FormPenyelesaianScreen`.
   * **Form Penyelesaian (`form_penyelesaian_screen.dart`):**
     * Teknisi wajib mengunggah foto hasil perbaikan (`fotoSesudah`) dan mengisi catatan tindakan perbaikan (`catatanTeknisi`).
     * Saat disimpan: status langsung berubah menjadi `resolved`, `resolvedAt` dicatat, dan sistem mengirim notifikasi ke Pelapor serta Admin. Jika Pelapor atau Admin mengajukan sanggahan (*Belum Beres*), tiket akan kembali muncul pada status `assigned` selama belum dialihkan Admin ke teknisi lain.

## 5. Catatan Teknis Penting (Wajib Diperhatikan Tim)

1. **Kompresi Foto & Batas 1 MB Dokumen Firestore:**
   * Karena penyimpanan foto menggunakan **string Base64 di dalam Firestore** (tanpa Firebase Storage), setiap foto **wajib dikompres** di `StorageService` (resolusi maksimal `800x800`, kualitas `~65%`) agar ukurannya berada di bawah **250 KB per foto**.
   * Satu dokumen `reports` menampung 2 foto (`fotoSebelum` dan `fotoSesudah`). Menjaga ukuran tiap foto di bawah 250 KB memastikan total dokumen tetap aman di bawah batas maksimal Firestore (1 MiB).
   * Untuk menampilkan gambar di UI, decode string Base64 menggunakan `StorageService.instance.base64ToBytes(base64String)`.
2. **Rumus Perhitungan SLA (`deadlineAt`) & Aturan *Re-open*:**
   * Dihitung otomatis saat Admin memverifikasi laporan berdasarkan prioritas yang dipilih (`ReportPriority.slaHours`):
     * **`tinggi`:** `verifiedAt + 24 jam`
     * **`sedang`:** `verifiedAt + 72 jam` (3 hari)
     * **`rendah`:** `verifiedAt + 168 jam` (7 hari)
   * `deadlineAt` bersifat tetap (*fixed timestamp*) dan **tidak di-reset** apabila tiket berstatus `resolved` dibuka kembali (*re-open*) menjadi `assigned` karena pekerjaan belum beres. Jika waktu saat *re-open* sudah melewati `deadlineAt`, maka `report.isOverdue` otomatis kembali bernilai `true`.
3. **Denormalisasi Data & Field `assetId` Nullable pada Koleksi `reports`:**
   * Saat membuat atau memperbarui tiket di `ReportService`, wajib ikut menyimpan `assetNama`, `assetLokasi`, `pelaporNama`, dan `teknisiNama` langsung di dokumen `reports`. Tujuannya agar halaman daftar tiket dapat menampilkan nama aset dan pelapor dalam satu kali *query* tanpa melakukan pembacaan ulang ke koleksi `assets` dan `users`.
   * Field `assetId` bersifat *nullable* (`String?`): terisi Auto-ID dokumen aset jika berasal dari Scan QR atau *dropdown* `assets`, dan bernilai `null` jika Pelapor memilih opsi *Fasilitas Lainnya / Tidak Terdaftar*.
4. **Normalisasi *Case-Insensitive* untuk `gedung` (Wajib) & `ruangan` (Opsional):**
   * Data `gedung` (wajib) dan `ruangan` (opsional, disimpan sebagai string kosong `''` jika aset tidak berada di dalam ruangan) tetap disimpan langsung di dalam dokumen koleksi `assets` tanpa membuat koleksi lokasi terpisah. Gunakan `asset.lokasiLengkap` agar format lokasi otomatis menjadi `Gedung - Ruangan` saat `ruangan` terisi, atau `Gedung` saja saat `ruangan` kosong.
   * Baik saat penyimpanan di `AssetService` maupun saat ekstraksi daftar pilihan unik di UI (`kelola_aset_screen.dart`, `tambah_aset_screen.dart`, dan `form_pengaduan_screen.dart`), perbandingan nilai `gedung` dan pasangan `(gedung, ruangan)` wajib dilakukan secara ***case-insensitive*** (mengabaikan perbedaan huruf besar/kecil dan spasi berlebih) agar pilihan pengguna bebas dari duplikat.
5. **Pemicu Notifikasi (`NotificationModel`) & Audit `riwayatStatus`:**
   * Pembuatan dokumen notifikasi dan penambahan log `StatusHistoryItem` pada array `riwayatStatus` dilakukan langsung di dalam *method* `ReportService` setiap kali status laporan berubah maupun saat tindakan **Konfirmasi Selesai** (`isConfirmed = true`) dan **Belum Beres** (*re-open* ke `assigned`) dijalankan—berjalan penuh pada paket Firebase Spark tanpa Cloud Functions.
   * Pengiriman notifikasi di `ReportService` dijalankan secara *best-effort* (dibungkus `try-catch` agar gangguan penulisan notifikasi tidak memunculkan error palsu setelah transaksi tiket berhasil) dan paralel (`Future.wait`), serta siap dikembangkan ke *push notification* FCM (*Firestore trigger* di Blaze) tanpa memengaruhi alur notifikasi *in-app*.
6. **Gunakan Enum dari File Model (Jangan Hardcode String):**
   * `UserRole` (ada di `user_model.dart`): `UserRole.pelapor`, `UserRole.admin`, `UserRole.teknisi`
   * `ReportStatus` (ada di `report_model.dart`): `ReportStatus.reported`, `ReportStatus.verified`, `ReportStatus.assigned`, `ReportStatus.inProgress`, `ReportStatus.resolved`, `ReportStatus.rejected`
   * `ReportPriority` (ada di `report_model.dart`): `ReportPriority.tinggi`, `ReportPriority.sedang`, `ReportPriority.rendah`
   * *Tips UI:* Untuk menampilkan teks Bahasa Indonesia ke layar, langsung panggil `.label` (contoh: `report.status.label` otomatis menghasilkan `"Sedang Dikerjakan"`).
7. **ID Dokumen Firestore (`doc.id` Murni) & Standar Prefix QR Code:**
   * Koleksi `users` dan `assets` tidak menyimpan ulang field `uid`/`id` di dalam dokumen. Koleksi `users` wajib disimpan menggunakan `.doc(uid).set(...)`, sedangkan koleksi `assets` menggunakan **Auto-ID Firestore** (`.doc()` / `.add(...)`) sehingga Admin tidak perlu menginput kode ID custom.
   * **Standar Payload QR Code & Stiker:** Meskipun `doc.id` di Firestore disimpan murni tanpa awalan, teks di dalam QR Code wajib memakai awalan agar pemindai bisa memvalidasi tipe QR secara otomatis:
     * QR Fasilitas / Aset: payload **`ASSET:<asset.id>`** (Auto-ID Firestore), sementara teks label cetak pada stiker menampilkan **`asset.nama`** (misal `Kursi#01`) dan lokasi (`asset.lokasiLengkap`).
     * QR Profil Pengguna: payload **`USER:<user.uid>`** (contoh: `USER:x9K2mP7qL1vB8nR4`).
8. **Aturan Batch Aset (`WriteBatch`), Pemisah `#`, dan `Max + 1` per Lokasi:**
   * Penambahan multi-item / massal di `AssetService` wajib dieksekusi dalam satu transaksi `WriteBatch` dengan total seluruh unit berada pada rentang **`1` hingga `500` dokumen** per submit.
   * Pemisah nomor urut batch (`#`) disematkan pada field **`nama`** (`<Nama Dasar>#01`), bukan pada `doc.id`. Karakter `#` hanya diizinkan pada input satuan (`Jumlah == 1` atau saat edit aset) untuk menyisipkan kembali nomor unit yang pernah terhapus di lokasi tersebut, dan **wajib ditolak** pada input massal (`Jumlah > 1`) agar sistem yang menghasilkan nomor urutnya secara otomatis.
   * Validasi keunikan `nama` bersifat *case-insensitive* per pasangan **`(gedung, ruangan)`** (termasuk `(gedung, '')` untuk aset tanpa ruangan; nama yang sama diizinkan jika gedung atau ruangannya berbeda), dan penomoran lanjutan batch berikutnya wajib dihitung dari **angka akhiran tertinggi (`Max + 1`)** pada kombinasi `(gedung, ruangan)` tersebut.
9. **Konfigurasi Native Android untuk Notifikasi Foreground (`flutter_local_notifications`):**
   * Membutuhkan izin `POST_NOTIFICATIONS` di `android/app/src/main/AndroidManifest.xml` (Android 13+) serta pengaktifan *core library desugaring* (`isCoreLibraryDesugaringEnabled = true` & `desugar_jdk_libs`) di `android/app/build.gradle.kts`.
   * Setelah `git pull` yang mencakup perubahan dependensi/native ini, anggota tim wajib menjalankan `flutter pub get` dan melakukan *full rebuild* (`flutter run`), bukan sekadar *hot reload*.

## 6. Checklist Pengerjaan Tim (Paralel & Anti-Blocking)

Agar seluruh anggota tim bisa mengerjakan tugas secara bersamaan tanpa saling menunggu (*blocking*), pengerjaan dibagi menjadi **Tahap Fondasi** (kontrak data) dan **Jalur Independen** yang bebas diambil oleh siapa saja sesuai kapasitas tim.

> **Aturan Kerja Anti-Blocking:**
> * **Klaim sebelum *coding*:** Tandai nama/inisial di samping item yang diambil (atau infokan di grup/GitHub Issue) sebelum membuat *branch* baru agar tidak terjadi tabrakan file.
> * **UI bisa berjalan lebih dulu:** Selama *method* atau integrasi belum selesai, halaman UI tetap bisa dikerjakan dan diuji menggunakan objek `Model` sementara (*mock object*) atau callback *preview*.

### Tahap 0 — Fondasi & Kontrak Data (Prioritas Pertama)

*Selesaikan tahap ini lebih dulu dan merge ke `main` agar semua jalur di bawah memiliki acuan tipe data yang sama.*

* [x] Buat `constants/app_colors.dart` & `constants/app_constants.dart` (konstanta warna & teks umum)
* [x] Buat `models/user_model.dart`
* [x] Buat `models/asset_model.dart`
* [x] Buat `models/report_model.dart`
* [x] Buat `models/notification_model.dart`

### Jalur A — Layanan Backend (`services/`)

* [x] `services/auth_service.dart` (Login, Register, Google Sign-In, verifikasi email, reset password, & kelola role)
* [x] `services/storage_service.dart` (Ambil gambar, kompres < 250 KB, & encode/decode Base64)
* [x] `services/asset_service.dart` (CRUD & batch multi-aset `#` per lokasi dengan `Max + 1`, dukungan ruangan opsional, validasi unik `(gedung, ruangan, nama)`, & lookup ID QR)
* [x] `services/notification_service.dart` (Stream notifikasi real-time, hitung belum dibaca, tandai dibaca, *foreground local notification*, & cek izin OS)
* [x] `services/report_service.dart` (CRUD laporan, transisi status, hitung SLA, konfirmasi/`re-open`, & pemicu notifikasi *best-effort*)

### Jalur B — Komponen UI Reusable (`widgets/`)

*Dapat dikerjakan sepenuhnya secara paralel tanpa menunggu koneksi Firebase.*

* [x] `widgets/bottom_navbar.dart` (Navigasi bawah reusable lintas role dengan tombol aksi tengah & indikator *unread* notifikasi)
* [x] `widgets/home_profile_avatar.dart` (Avatar profil reusable lintas role dengan *stream* profil mandiri)
* [x] `widgets/resolution_action_bar.dart` (Tombol & dialog Konfirmasi Selesai / Belum Beres bersama Pelapor & Admin — *tersambung ke `ReportService`*)
* [x] `widgets/status_badge.dart` (`StatusBadge`, `PriorityBadge`, & helper warna status/prioritas)
* [x] `widgets/report_card.dart` (Kartu ringkasan laporan reusable untuk daftar, *Overdue SLA*, & aktivitas terbaru, mendukung `showTechnician` & `showOperationalInfo`)
* [ ] `widgets/base64_image_viewer.dart` (Komponen render gambar dari string Base64 + tampilan saat error/kosong)

### Jalur C — Modul Autentikasi & Lintas Role (`screens/auth/` & `screens/shared/`)

* [x] `screens/auth/login_screen.dart` (termasuk pop-up Lupa Kata Sandi) & `register_screen.dart`
* [x] `screens/auth/email_verification_screen.dart` (Halaman tunggu verifikasi email & kirim ulang tautan)
* [x] `screens/auth/auth_wrapper.dart` (*Auto-routing* sesuai verifikasi email & `user.role`, serta siklus hidup listener notifikasi *foreground*)
* [x] `screens/shared/scan_qr_screen.dart` (Pemindai kamera QR lintas role & validasi prefix `ASSET:` / `USER:`)
* [x] `screens/shared/detail_laporan_screen.dart` (Struktur inti lintas role, *zoom* foto, timeline status, & anti-loop `fromAssetHistory` + `sourceReportId`; aksi Admin, Teknisi, Pelapor, & `ResolutionActionBar` tersambung Firestore)
* [x] `screens/shared/history_aset_screen.dart` (Tersambung Firestore *real-time*, filter status, anti-loop `sourceReportId`, serta navigasi ke `DetailLaporanScreen`, `TambahAsetScreen` *pre-filled*, & `CreateReportScreen` khusus Pelapor)
* [x] `screens/shared/notification_screen.dart` (Daftar notifikasi *real-time*, filter belum dibaca, tandai dibaca, & navigasi ke `DetailLaporanScreen`)
* [x] `screens/shared/profile_screen.dart` (Info profil, edit nama & foto, preferensi notifikasi + izin OS, QR Code profil `USER:<uid>`, bantuan, & logout)

### Jalur D — Modul Pelapor (`screens/pelapor/`)

* [x] `screens/pelapor/widgets/pelapor_report_actions.dart` (Tombol & dialog Batalkan Laporan + `ResolutionActionBar` tersambung `ReportService`)
* [x] `screens/pelapor/pelapor_main_screen.dart` (*Shell* utama dengan `IndexedStack` & `BottomNavbar` untuk tab Pelapor)
* [x] `screens/pelapor/pelapor_home_screen.dart` (Ringkasan status pribadi, pantau laporan aktif, & tombol buat laporan)
* [x] `screens/pelapor/form_pengaduan_screen.dart` (Form dual-mode: otomatis dari QR, pilihan berjenjang manual + dukungan aset area gedung tanpa ruangan, & opsi *Fasilitas Lainnya* dengan `assetId: null`)
* [x] `screens/pelapor/history_laporan_screen.dart` (Daftar riwayat laporan pelapor via `ReportCard` dengan `showOperationalInfo: false` + filter status)
* [ ] Penyempurnaan modul Pelapor (pindah *stream* ke `initState()`, sinkronisasi filter klik kartu ringkasan, *loading guard* batal laporan, & anti-loop `Riwayat Aset` $\leftrightarrow$ `Form Pengaduan`)

### Jalur E — Modul Admin (`screens/admin/`)

* [x] `screens/admin/widgets/admin_report_actions.dart` (Tersambung `ReportService` & `AuthService`: Dialog Tolak, *Modal Bottom Sheet* Verifikasi/SLA & Pilih/Alihkan Teknisi + `ResolutionActionBar`)
* [x] `screens/admin/widgets/dashboard_hero_illustration.dart` (Sub-widget ilustrasi hero khusus `AdminDashboardScreen`)
* [x] `screens/admin/widgets/teknisi_cards.dart` & `teknisi_sheets.dart` (Sub-widget kartu, avatar, & *bottom sheet* khusus `KelolaTeknisiScreen`)
* [x] `screens/admin/admin_main_screen.dart` (*Shell* utama dengan `IndexedStack`, `BottomNavbar`, 4 tab tersambung penuh, & sinkronisasi filter status dari Dashboard)
* [x] `screens/admin/admin_dashboard_screen.dart` (Tersambung `ReportService`: statistik tiket 3 kolom, daftar *Overdue SLA*, & aktivitas terbaru via `ReportCard`)
* [x] `screens/admin/kelola_laporan_screen.dart` (Tersambung `ReportService`: filter status, gedung, ruangan, prioritas, & daftar tiket via `ReportCard`)
* [x] `screens/admin/kelola_aset_screen.dart` (Daftar master aset, filter berjenjang Gedung/Ruangan/Kategori termasuk `Tanpa Ruangan`, & pintasan QR)
* [x] `screens/admin/tambah_aset_screen.dart` (Form tambah aset satuan & batch multi-item `#` dengan `Gedung` wajib, `Ruangan` opsional, & `Autocomplete` lokasi)
* [x] `screens/admin/detail_aset_screen.dart` (Detail aset, edit/hapus data dengan `Autocomplete` lokasi, simpan/bagikan stiker QR Code `ASSET:<id>` berlabel `asset.nama`, & pintasan **Riwayat Kerusakan Aset**)
* [x] `screens/admin/kelola_teknisi_screen.dart` (Tersambung `AuthService` & `ReportService`: daftar teknisi, beban tiket aktif, ubah role `pelapor` $\leftrightarrow$ `teknisi` via Search Email/Nama *on-demand* atau Scan QR Profil, & cabut akses syarat 0 tiket aktif)

### Jalur F — Modul Teknisi (`screens/teknisi/`)

* [x] `screens/teknisi/widgets/teknisi_home_components.dart` (Sub-widget kartu ringkasan tugas ringkas, ilustrasi header, & *empty state* `TeknisiHomeScreen`)
* [x] `screens/teknisi/widgets/teknisi_report_actions.dart` (Tersambung `ReportService`, `StorageService`, & `FormPenyelesaianScreen`: tombol Mulai Kerjakan & Selesaikan Tugas)
* [x] `screens/teknisi/teknisi_main_screen.dart` (*Shell* utama dengan `IndexedStack`, `BottomNavbar`, *stream* `ReportModel`, & sinkronisasi filter status dari Beranda)
* [x] `screens/teknisi/teknisi_home_screen.dart` (Ringkasan tugas pribadi dapat diketuk & daftar tugas aktif urut batas SLA terdekat via `ReportCard`)
* [x] `screens/teknisi/daftar_tugas_screen.dart` (Daftar tugas teknisi via `ReportCard` + filter status/overdue, lokasi gedung/ruangan *cascading*, prioritas, pencarian, & urut SLA)
creens/teknisi/teknisi_home_screen.dart` (Ringkasan tugas pribadi dapat diketuk & daftar tugas aktif urut batas SLA terdekat via `ReportCard`)
* [x] `screens/teknisi/daftar_tugas_screen.dart` (Daftar tugas teknisi via `ReportCard` + filter status, gedung, pencarian, & urut SLA)
* [x] `screens/teknisi/form_penyelesaian_screen.dart` (Form unggah foto sesudah perbaikan & catatan tindakan berbasis `ReportModel`)