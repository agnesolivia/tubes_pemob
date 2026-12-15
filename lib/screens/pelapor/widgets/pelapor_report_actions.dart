import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tubes_pemob/constants/app_colors.dart';
import 'package:tubes_pemob/models/report_model.dart';
import 'package:tubes_pemob/widgets/resolution_action_bar.dart';
import 'package:tubes_pemob/services/report_service.dart';

/// Bagian tombol aksi khusus role Pelapor pada `DetailLaporanScreen`.
class PelaporReportActions extends StatefulWidget {
  final ReportModel report;
  final bool isReportOwner;
  final VoidCallback? onCancelReport;
  final VoidCallback? onConfirmResolution;
  final ValueChanged<String>? onReopenReport;

  const PelaporReportActions({
    super.key,
    required this.report,
    this.isReportOwner = true,
    this.onCancelReport,
    this.onConfirmResolution,
    this.onReopenReport,
  });

  @override
  State<PelaporReportActions> createState() => _PelaporReportActionsState();
}

class _PelaporReportActionsState extends State<PelaporReportActions> {
  bool _isCancelling = false;

  void _showPreviewSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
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
              ? AppColors.statusRejectedText
              : AppColors.primaryBlue,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _confirmCancel() async {
    if (_isCancelling) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Batalkan Laporan?',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Laporan kerusakan pada "${widget.report.assetNama}" akan dihapus secara permanen. Lanjutkan?',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Tidak',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusRejectedText,
              foregroundColor: AppColors.white,
              elevation: 0,
            ),
            child: Text(
              'Ya, Batalkan',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    if (widget.onCancelReport != null) {
      widget.onCancelReport!();
      return;
    }

    setState(() => _isCancelling = true);
    try {
      await ReportService.instance.cancelReport(widget.report.id);
      if (!mounted) return;
      _showPreviewSnackBar(
        context,
        'Laporan "${widget.report.assetNama}" berhasil dibatalkan.',
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      _showPreviewSnackBar(
        context,
        'Gagal membatalkan: $msg',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isReportOwner) return const SizedBox.shrink();

    Widget? content;

    if (widget.report.status == ReportStatus.reported) {
      content = SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _isCancelling ? null : _confirmCancel,
          icon: _isCancelling
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.statusRejectedText,
                  ),
                )
              : const Icon(Icons.delete_outline_rounded, size: 20),
          label: Text(
            _isCancelling ? 'Membatalkan...' : 'Batalkan Laporan',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.statusRejectedText,
            side: const BorderSide(color: AppColors.statusRejectedText),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
        ),
      );
    } else if (widget.report.isAwaitingConfirmation) {
      content = ResolutionActionBar(
        report: widget.report,
        onConfirm: widget.onConfirmResolution,
        onReopen: widget.onReopenReport,
      );
    }

    if (content == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(top: false, child: content),
    );
  }
}
