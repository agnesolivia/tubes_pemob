import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:tubes_pemob/constants/app_colors.dart';
import 'package:tubes_pemob/models/report_model.dart';
import 'package:tubes_pemob/models/user_model.dart';
import 'package:tubes_pemob/screens/shared/detail_laporan_screen.dart';
import 'package:tubes_pemob/screens/teknisi/daftar_tugas_screen.dart';
import 'package:tubes_pemob/screens/teknisi/widgets/teknisi_home_components.dart';
import 'package:tubes_pemob/widgets/report_card.dart';

class TeknisiHomeScreen extends StatefulWidget {
  final String currentUserUid;
  final String technicianName;
  final List<ReportModel> reports;

  final VoidCallback? onNotificationPressed;
  final VoidCallback? onViewAllTasksPressed;
  final ValueChanged<ReportStatus?>? onOpenTasksWithStatus;
  final ValueChanged<ReportModel>? onReportPressed;

  const TeknisiHomeScreen({
    super.key,
    required this.currentUserUid,
    required this.technicianName,
    this.reports = const [],
    this.onNotificationPressed,
    this.onViewAllTasksPressed,
    this.onOpenTasksWithStatus,
    this.onReportPressed,
  });

  @override
  State<TeknisiHomeScreen> createState() => _TeknisiHomeScreenState();
}

class _TeknisiHomeScreenState extends State<TeknisiHomeScreen> {
  static const Color _tealPrimary = Color(0xFF0F766E);
  static const List<Color> _tealGradient = [
    Color(0xFF0F766E),
    Color(0xFF0D9488),
  ];

  List<ReportModel> get _myReports {
    return widget.reports
        .where((report) => report.teknisiId == widget.currentUserUid)
        .toList();
  }

  int get _assignedCount =>
      _myReports.where((r) => r.status == ReportStatus.assigned).length;

  int get _inProgressCount =>
      _myReports.where((r) => r.status == ReportStatus.inProgress).length;

  int get _resolvedCount =>
      _myReports.where((r) => r.status == ReportStatus.resolved).length;

  List<ReportModel> get _activeReports {
    final active = _myReports.where((report) {
      return report.status == ReportStatus.assigned ||
          report.status == ReportStatus.inProgress;
    }).toList();

    // SLA terdekat (termasuk overdue) didahulukan; null deadline di akhir.
    active.sort((a, b) {
      if (a.deadlineAt == null && b.deadlineAt == null) {
        return b.createdAt.compareTo(a.createdAt);
      }
      if (a.deadlineAt == null) return 1;
      if (b.deadlineAt == null) return -1;
      return a.deadlineAt!.compareTo(b.deadlineAt!);
    });

    return active;
  }

  void _openTasksWithStatus(ReportStatus? status) {
    if (widget.onOpenTasksWithStatus != null) {
      widget.onOpenTasksWithStatus!(status);
      return;
    }

    if (status == null && widget.onViewAllTasksPressed != null) {
      widget.onViewAllTasksPressed!();
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DaftarTugasScreen(
          currentUserUid: widget.currentUserUid,
          reports: widget.reports,
          initialStatusFilter: status,
        ),
      ),
    );
  }

  void _onNotificationPressed() {
    if (widget.onNotificationPressed != null) {
      widget.onNotificationPressed!();
    } else {
      _showMessage('Halaman notifikasi belum dihubungkan.');
    }
  }

  void _onReportPressed(ReportModel report) {
    if (widget.onReportPressed != null) {
      widget.onReportPressed!(report);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DetailLaporanScreen(
          reportId: report.id,
          initialReport: report,
          userRole: UserRole.teknisi,
        ),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _tealPrimary,
        body: Stack(
          children: [
            // BACKGROUND WAVE
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Image.asset(
                'assets/images/wave_top.png',
                width: double.infinity,
                fit: BoxFit.fitWidth,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),

            // MAIN CONTENT
            Column(
              children: [
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
                    child: _buildHeader(),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF0FDFA),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(32),
                        topRight: Radius.circular(32),
                      ),
                    ),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 115),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSummarySection(),
                          const SizedBox(height: 26),
                          _buildActiveTaskSection(),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Image.asset(
              'assets/images/snafix_logo.png',
              width: 125,
              height: 40,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) {
                return Text(
                  'SnaFix',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.white,
                  ),
                );
              },
            ),
            Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  onPressed: _onNotificationPressed,
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.white,
                    size: 29,
                  ),
                ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF4D55),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Halo, ${widget.technicianName}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: AppColors.white,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Teknisi - Fasilitas Kampus USU',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const TeknisiHeaderIllustration(),
          ],
        ),
      ],
    );
  }

  Widget _buildSummarySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Ringkasan Tugas',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0A0D14),
              ),
            ),
            GestureDetector(
              onTap: () => _openTasksWithStatus(null),
              child: Row(
                children: [
                  Text(
                    'Lihat Semua Tugas',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _tealPrimary,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: _tealPrimary,
                    size: 20,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        TeknisiSummaryCard(
          label: 'Baru Ditugaskan',
          subtitle: 'Tugas menunggu pengerjaan',
          count: _assignedCount,
          icon: Icons.assignment_outlined,
          gradientColors: _tealGradient,
          onTap: () => _openTasksWithStatus(ReportStatus.assigned),
        ),
        const SizedBox(height: 9),
        TeknisiSummaryCard(
          label: 'Sedang Dikerjakan',
          subtitle: 'Tugas dalam proses perbaikan',
          count: _inProgressCount,
          icon: Icons.build_rounded,
          gradientColors: _tealGradient,
          onTap: () => _openTasksWithStatus(ReportStatus.inProgress),
        ),
        const SizedBox(height: 9),
        TeknisiSummaryCard(
          label: 'Selesai',
          subtitle: 'Tugas yang telah diselesaikan',
          count: _resolvedCount,
          icon: Icons.check_circle_outline_rounded,
          gradientColors: _tealGradient,
          onTap: () => _openTasksWithStatus(ReportStatus.resolved),
        ),
      ],
    );
  }

  Widget _buildActiveTaskSection() {
    final activeReports = _activeReports;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Tugas Aktif',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0A0D14),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFCCFBF1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    color: _tealPrimary,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Deadline Terdekat',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF115E59),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        if (activeReports.isEmpty)
          const TeknisiEmptyTaskCard()
        else
          ...activeReports.map(
            (report) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ReportCard(
                report: report,
                showTechnician: false,
                onTap: () => _onReportPressed(report),
              ),
            ),
          ),
      ],
    );
  }
}