import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tubes_pemob/constants/app_colors.dart';
import 'package:tubes_pemob/models/report_model.dart';
import 'package:tubes_pemob/models/technician_task_item.dart';
import 'package:tubes_pemob/models/user_model.dart';
import 'package:tubes_pemob/screens/teknisi/form_penyelesaian_screen.dart';
import 'package:tubes_pemob/services/auth_service.dart';
import 'package:tubes_pemob/services/report_service.dart';
import 'package:tubes_pemob/services/storage_service.dart';

/// Bagian tombol aksi khusus role Teknisi pada `DetailLaporanScreen`.
class TeknisiReportActions extends StatefulWidget {
  final ReportStatus status;

  /// true jika user saat ini adalah teknisi yang ditugaskan (PIC tiket).
  final bool isAssignedTechnician;

  /// Data tiket. Wajib diisi agar tombol tersambung ke ReportService.
  final ReportModel? report;

  /// Override opsional (mis. untuk mode legacy/preview).
  final VoidCallback? onStartWork;
  final VoidCallback? onCompleteWork;

  const TeknisiReportActions({
    super.key,
    required this.status,
    this.isAssignedTechnician = true,
    this.report,
    this.onStartWork,
    this.onCompleteWork,
  });

  @override
  State<TeknisiReportActions> createState() => _TeknisiReportActionsState();
}

class _TeknisiReportActionsState extends State<TeknisiReportActions> {
  bool _isLoading = false;

  String _cleanError(Object e) =>
      e.toString().replaceFirst('Exception: ', '').trim();

  void _showMessage(String message, {bool isError = false}) {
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
          backgroundColor: isError
              ? const Color(0xFFDC2626)
              : AppColors.primaryBlue,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<UserModel> _currentTeknisi() async {
    final uid = AuthService.instance.currentUser?.uid;
    if (uid == null) {
      throw Exception('Sesi login tidak ditemukan. Silakan login ulang.');
    }
    final user = await AuthService.instance.getUserData(uid);
    if (user == null) {
      throw Exception('Data pengguna tidak ditemukan.');
    }
    return user;
  }

  Future<void> _handleStartWork() async {
    if (widget.onStartWork != null) {
      widget.onStartWork!();
      return;
    }

    final report = widget.report;
    if (report == null) {
      _showMessage('Data laporan tidak tersedia.', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final teknisi = await _currentTeknisi();
      await ReportService.instance.startWork(report: report, teknisi: teknisi);
      if (!mounted) return;
      _showMessage('Status tugas berubah menjadi Sedang Dikerjakan.');
    } catch (e) {
      if (!mounted) return;
      _showMessage(_cleanError(e), isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleCompleteWork() async {
    if (widget.onCompleteWork != null) {
      widget.onCompleteWork!();
      return;
    }

    final report = widget.report;
    if (report == null) {
      _showMessage('Data laporan tidak tersedia.', isError: true);
      return;
    }

    final success = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => FormPenyelesaianScreen(
          task: TechnicianTaskItem.fromReport(report),
          onSubmit: (task, fotoSesudah, catatan) async {
            final teknisi = await _currentTeknisi();
            final fotoBase64 = await StorageService.instance.compressPickedFile(
              fotoSesudah,
            );

            await ReportService.instance.completeWork(
              report: report,
              fotoSesudahBase64: fotoBase64,
              catatanTeknisi: catatan,
              teknisi: teknisi,
            );
          },
        ),
      ),
    );

    if (success == true && mounted) {
      _showMessage('Tugas berhasil diselesaikan.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isAssignedTechnician) return const SizedBox.shrink();

    Widget? button;

    if (widget.status == ReportStatus.assigned) {
      button = ElevatedButton.icon(
        onPressed: _isLoading ? null : _handleStartWork,
        icon: _isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.white,
                ),
              )
            : const Icon(Icons.play_arrow_rounded, size: 23),
        label: Text(
          'Mulai Kerjakan',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryBlue,
          foregroundColor: AppColors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      );
    } else if (widget.status == ReportStatus.inProgress) {
      button = ElevatedButton.icon(
        onPressed: _handleCompleteWork,
        icon: const Icon(Icons.check_rounded, size: 22),
        label: Text(
          'Selesaikan Tugas',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF15803D),
          foregroundColor: AppColors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      );
    } else if (widget.status == ReportStatus.resolved) {
      button = Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: const Color(0xFFE1F7E9),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Text(
          'Tugas Telah Diselesaikan',
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF15803D),
          ),
        ),
      );
    }

    if (button == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(width: double.infinity, child: button),
      ),
    );
  }
}
