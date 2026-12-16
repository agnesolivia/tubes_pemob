import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:tubes_pemob/constants/app_colors.dart';
import 'package:tubes_pemob/models/report_model.dart';
import 'package:tubes_pemob/models/user_model.dart';
import 'package:tubes_pemob/screens/shared/detail_laporan_screen.dart';
import 'package:tubes_pemob/services/auth_service.dart';
import 'package:tubes_pemob/services/report_service.dart';
import 'package:tubes_pemob/widgets/report_card.dart';

// --------------------------------------------------------------- COLORS

class HistoryColors {
  static const primary = Color(0xFF0B63F6);
  static const background = Color(0xFFF7F9FC);
  static const textDark = Color(0xFF1B1F2A);
  static const textGrey = Color(0xFF8A92A3);
  static const border = Color(0xFFE8ECF3);
  static const orange = Color(0xFFF5A623);
}

// --------------------------------------------------------------- PAGE

class RiwayatLaporanPage extends StatefulWidget {
  final VoidCallback? onBackToHome;
  final int initialFilterIndex;
  final int filterRequestVersion;

  const RiwayatLaporanPage({
    super.key,
    this.onBackToHome,
    this.initialFilterIndex = 0,
    this.filterRequestVersion = 0,
  });

  @override
  State<RiwayatLaporanPage> createState() => _RiwayatLaporanPageState();
}

class _RiwayatLaporanPageState extends State<RiwayatLaporanPage> {
  final _searchController = TextEditingController();

  final _filters = const [
    'Semua',
    'Menunggu',
    'Diproses',
    'Selesai',
    'Ditolak',
  ];

  int _filterIndex = 0;
  String _query = '';

  late final Stream<List<ReportModel>>? _reportsStream;

  @override
  void initState() {
    super.initState();
    final uid = AuthService.instance.currentUser?.uid;
    _reportsStream = uid == null
        ? null
        : ReportService.instance.streamReportsByPelapor(uid);
    _filterIndex = widget.initialFilterIndex;
  }

  @override
  void didUpdateWidget(covariant RiwayatLaporanPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filterRequestVersion != oldWidget.filterRequestVersion) {
      _searchController.clear();
      _query = '';
      _filterIndex = widget.initialFilterIndex;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // --------------------------------------------------------- FILTER DATA

  List<ReportModel> _filterReports(List<ReportModel> reports) {
    return reports.where((report) {
      final cocokFilter = switch (_filterIndex) {
        1 => report.status == ReportStatus.reported,
        2 =>
          report.status == ReportStatus.verified ||
              report.status == ReportStatus.assigned ||
              report.status == ReportStatus.inProgress,
        3 => report.status == ReportStatus.resolved,
        4 => report.status == ReportStatus.rejected,
        _ => true,
      };

      final q = _query.trim().toLowerCase();

      final cocokCari =
          q.isEmpty ||
          report.assetNama.toLowerCase().contains(q) ||
          report.assetLokasi.toLowerCase().contains(q) ||
          report.deskripsi.toLowerCase().contains(q);

      return cocokFilter && cocokCari;
    }).toList();
  }

  void _openDetail(ReportModel report) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailLaporanScreen(
          reportId: report.id,
          initialReport: report,
          userRole: UserRole.pelapor,
        ),
      ),
    );
  }

  // --------------------------------------------------------------- BUILD

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HistoryColors.primary,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: HistoryColors.background,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  _buildFilterChips(),
                  const SizedBox(height: 12),
                  Expanded(
                    child: _reportsStream == null
                        ? const Center(
                            child: Text('Silakan masuk terlebih dahulu.'),
                          )
                        : StreamBuilder<List<ReportModel>>(
                            stream: _reportsStream,
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                      ConnectionState.waiting &&
                                  !snapshot.hasData) {
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              }

                              if (snapshot.hasError) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Text(
                                      'Gagal memuat riwayat laporan. Periksa koneksi internetmu.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFFD93636),
                                      ),
                                    ),
                                  ),
                                );
                              }

                              final data = _filterReports(snapshot.data ?? []);

                              if (data.isEmpty) {
                                return _buildEmptyState();
                              }

                              return ListView.separated(
                                physics: const BouncingScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  4,
                                  16,
                                  105,
                                ),
                                itemCount: data.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (_, i) {
                                  final report = data[i];
                                  return ReportCard(
                                    report: report,
                                    showOperationalInfo: false,
                                    onTap: () => _openDetail(report),
                                  );
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------- HEADER

  Widget _buildHeader() {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    onTap:
                        widget.onBackToHome ?? () => Navigator.maybePop(context),
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: AppColors.white,
                        size: 17,
                      ),
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Riwayat Laporan',
                      style: GoogleFonts.plusJakartaSans(
                        color: AppColors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Pantau progres & status laporanmu',
                      style: GoogleFonts.plusJakartaSans(
                        color: AppColors.white.withValues(alpha: 0.88),
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0A0D14).withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() => _query = value);
                },
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: HistoryColors.textDark,
                ),
                decoration: InputDecoration(
                  hintText: 'Cari fasilitas, gedung, atau deskripsi...',
                  hintStyle: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: HistoryColors.textGrey,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: HistoryColors.primary,
                  ),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: HistoryColors.textGrey,
                          ),
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------- FILTER CHIPS

  Widget _buildFilterChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: List.generate(_filters.length, (i) {
          final aktif = i == _filterIndex;

          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                right: i == _filters.length - 1 ? 0 : 8,
              ),
              child: GestureDetector(
                onTap: () => setState(() => _filterIndex = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 36,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: aktif ? HistoryColors.primary : AppColors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: aktif
                          ? HistoryColors.primary
                          : HistoryColors.border,
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _filters[i],
                      maxLines: 1,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: aktif ? FontWeight.w700 : FontWeight.w600,
                        color: aktif ? AppColors.white : HistoryColors.textDark,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // --------------------------------------------------------- EMPTY STATE

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 24, 32, 105),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: const BoxDecoration(
                color: Color(0xFFE6EFFF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.assignment_outlined,
                color: HistoryColors.primary,
                size: 28,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Laporan tidak ditemukan',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: HistoryColors.textDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Coba gunakan kata kunci pencarian atau filter status lainnya.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: HistoryColors.textGrey,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}