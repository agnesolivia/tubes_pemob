import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:tubes_pemob/constants/app_colors.dart';
import 'package:tubes_pemob/models/report_model.dart';
import 'package:tubes_pemob/models/user_model.dart';
import 'package:tubes_pemob/screens/shared/detail_laporan_screen.dart';
import 'package:tubes_pemob/widgets/report_card.dart';

class DaftarTugasScreen extends StatefulWidget {
  final String currentUserUid;
  final List<ReportModel> reports;
  final bool showBackButton;
  final ReportStatus? initialStatusFilter;
  final int filterRequestVersion;
  final ValueChanged<ReportModel>? onReportPressed;

  const DaftarTugasScreen({
    super.key,
    required this.currentUserUid,
    this.reports = const [],
    this.showBackButton = true,
    this.initialStatusFilter,
    this.filterRequestVersion = 0,
    this.onReportPressed,
  });

  @override
  State<DaftarTugasScreen> createState() => _DaftarTugasScreenState();
}

class _DaftarTugasScreenState extends State<DaftarTugasScreen> {
  static const Color _tealPrimary = Color(0xFF0F766E);
  static const Color _tealSoft = Color(0xFFCCFBF1);
  static const Color _tealDark = Color(0xFF115E59);

  final TextEditingController _searchController = TextEditingController();

  Set<ReportStatus> _selectedStatuses = {};
  String _selectedBuilding = 'Semua Gedung';
  bool _sortNearestDeadline = true;

  final List<ReportStatus> _statusOptions = const [
    ReportStatus.assigned,
    ReportStatus.inProgress,
    ReportStatus.resolved,
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialStatusFilter != null) {
      _selectedStatuses = {widget.initialStatusFilter!};
    }
  }

  @override
  void didUpdateWidget(covariant DaftarTugasScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filterRequestVersion != oldWidget.filterRequestVersion) {
      _searchController.clear();
      _selectedBuilding = 'Semua Gedung';
      _selectedStatuses = widget.initialStatusFilter != null
          ? {widget.initialStatusFilter!}
          : {};
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ReportModel> get _myReports {
    return widget.reports.where((report) {
      final isMyTask = report.teknisiId == widget.currentUserUid;
      final isValidStatus =
          report.status == ReportStatus.assigned ||
          report.status == ReportStatus.inProgress ||
          report.status == ReportStatus.resolved;
      return isMyTask && isValidStatus;
    }).toList();
  }

  String _getBuildingName(String location) {
    final trimmed = location.trim();
    if (trimmed.isEmpty) return '';
    final match = RegExp(r'\s+[-–]\s+').firstMatch(trimmed);
    if (match != null) {
      return trimmed.substring(0, match.start).trim();
    }
    return trimmed;
  }

  List<String> get _buildingOptions {
    final Map<String, String> uniqueMap = {};
    for (final report in _myReports) {
      final building = _getBuildingName(report.assetLokasi);
      if (building.isNotEmpty) {
        uniqueMap.putIfAbsent(building.toLowerCase(), () => building);
      }
    }
    final sorted = uniqueMap.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return ['Semua Gedung', ...sorted];
  }

  List<ReportModel> get _filteredReports {
    final query = _searchController.text.trim().toLowerCase();

    final list = _myReports.where((report) {
      final matchesSearch =
          query.isEmpty ||
          report.assetNama.toLowerCase().contains(query) ||
          report.assetLokasi.toLowerCase().contains(query) ||
          report.deskripsi.toLowerCase().contains(query) ||
          report.pelaporNama.toLowerCase().contains(query);

      final matchesStatus =
          _selectedStatuses.isEmpty ||
          _selectedStatuses.contains(report.status);

      final matchesBuilding =
          _selectedBuilding == 'Semua Gedung' ||
          _getBuildingName(report.assetLokasi).toLowerCase() ==
              _selectedBuilding.toLowerCase();

      return matchesSearch && matchesStatus && matchesBuilding;
    }).toList();

    int compareDeadline(ReportModel a, ReportModel b) {
      if (a.deadlineAt == null && b.deadlineAt == null) {
        return b.createdAt.compareTo(a.createdAt);
      }
      if (a.deadlineAt == null) return 1;
      if (b.deadlineAt == null) return -1;
      return a.deadlineAt!.compareTo(b.deadlineAt!);
    }

    list.sort((a, b) {
      if (_sortNearestDeadline) {
        if (a.isOverdue != b.isOverdue) return a.isOverdue ? -1 : 1;
        if (a.isClosed != b.isClosed) return a.isClosed ? 1 : -1;
        return compareDeadline(a, b);
      }

      if (a.deadlineAt == null && b.deadlineAt == null) {
        return b.createdAt.compareTo(a.createdAt);
      }
      if (a.deadlineAt == null) return 1;
      if (b.deadlineAt == null) return -1;
      return b.deadlineAt!.compareTo(a.deadlineAt!);
    });

    return list;
  }

  bool get _hasActiveFilter {
    return _selectedStatuses.isNotEmpty || _selectedBuilding != 'Semua Gedung';
  }

  void _resetFilters() {
    setState(() {
      _selectedStatuses.clear();
      _selectedBuilding = 'Semua Gedung';
      _searchController.clear();
    });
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
        appBar: AppBar(
          backgroundColor: _tealPrimary,
          foregroundColor: AppColors.white,
          elevation: 0,
          centerTitle: true,
          automaticallyImplyLeading: widget.showBackButton,
          title: Text(
            'Daftar Tugas',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.white,
            ),
          ),
          leading: widget.showBackButton
              ? IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_rounded),
                )
              : null,
        ),
        body: SafeArea(
          top: false,
          bottom: widget.showBackButton,
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  child: _buildSearchField(),
                ),
                const SizedBox(height: 15),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _buildFilterButtons(),
                ),
                const SizedBox(height: 12),
                if (_hasActiveFilter)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildActiveFilterChips(),
                  ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _buildTaskHeader(),
                ),
                const SizedBox(height: 13),
                Expanded(child: _buildTaskList()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      style: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: 'Cari aset, lokasi, deskripsi, atau pelapor...',
        hintStyle: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          color: AppColors.textSecondary,
        ),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppColors.textPrimary,
          size: 21,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
                icon: const Icon(Icons.close_rounded, size: 18),
              )
            : null,
        filled: true,
        fillColor: const Color(0xFFEEF2FA),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _tealPrimary, width: 1.3),
        ),
      ),
    );
  }

  Widget _buildFilterButtons() {
    return Row(
      children: [
        Expanded(
          child: _FilterButton(
            icon: Icons.filter_list_rounded,
            label: _selectedStatuses.isEmpty
                ? 'Status'
                : 'Status (${_selectedStatuses.length})',
            isActive: _selectedStatuses.isNotEmpty,
            onTap: _showFilterSheet,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _FilterButton(
            icon: Icons.apartment_rounded,
            label: _selectedBuilding == 'Semua Gedung'
                ? 'Gedung'
                : _selectedBuilding,
            isActive: _selectedBuilding != 'Semua Gedung',
            onTap: _showFilterSheet,
          ),
        ),
      ],
    );
  }

  Widget _buildActiveFilterChips() {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ..._selectedStatuses.map((status) {
            return _ActiveFilterChip(
              label: 'Status: ${status.label}',
              onDeleted: () {
                setState(() => _selectedStatuses.remove(status));
              },
            );
          }),
          if (_selectedBuilding != 'Semua Gedung')
            _ActiveFilterChip(
              label: 'Gedung: $_selectedBuilding',
              onDeleted: () {
                setState(() => _selectedBuilding = 'Semua Gedung');
              },
            ),
          if (_hasActiveFilter)
            GestureDetector(
              onTap: () {
                setState(() {
                  _selectedStatuses.clear();
                  _selectedBuilding = 'Semua Gedung';
                });
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Text(
                  'Reset',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.statusRejectedText,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTaskHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Total Tugas (${_filteredReports.length})',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        PopupMenuButton<bool>(
          initialValue: _sortNearestDeadline,
          onSelected: (value) {
            setState(() => _sortNearestDeadline = value);
          },
          color: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          itemBuilder: (context) => [
            PopupMenuItem<bool>(
              value: true,
              child: Text(
                'SLA Terdekat',
                style: GoogleFonts.plusJakartaSans(fontSize: 11),
              ),
            ),
            PopupMenuItem<bool>(
              value: false,
              child: Text(
                'SLA Terjauh',
                style: GoogleFonts.plusJakartaSans(fontSize: 11),
              ),
            ),
          ],
          child: Row(
            children: [
              Text(
                'Urutkan: ${_sortNearestDeadline ? 'SLA Terdekat' : 'SLA Terjauh'}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 19,
                color: AppColors.textPrimary,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTaskList() {
    final reports = _filteredReports;

    if (reports.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(20, 0, 20, widget.showBackButton ? 25 : 115),
      itemCount: reports.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final report = reports[index];
        return ReportCard(
          report: report,
          showTechnician: false,
          onTap: () => _onReportPressed(report),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    final isSearching = _searchController.text.isNotEmpty;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          25,
          25,
          25,
          widget.showBackButton ? 25 : 115,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: _tealSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.assignment_outlined,
                color: _tealPrimary,
                size: 38,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isSearching || _hasActiveFilter
                  ? 'Tugas Tidak Ditemukan'
                  : 'Belum Ada Tugas',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              isSearching || _hasActiveFilter
                  ? 'Coba gunakan kata kunci lain atau ubah filter.'
                  : 'Tugas yang diberikan oleh Admin akan muncul di halaman ini.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            if (_hasActiveFilter || isSearching) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: _resetFilters,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _tealPrimary,
                  side: const BorderSide(color: _tealPrimary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Text(
                  'Reset Pencarian dan Filter',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showFilterSheet() {
    Set<ReportStatus> temporaryStatuses = {..._selectedStatuses};
    String temporaryBuilding = _selectedBuilding;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final buildings = _buildingOptions;
            if (!buildings.contains(temporaryBuilding)) {
              temporaryBuilding = 'Semua Gedung';
            }

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.80,
              ),
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(27)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 5,
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCE3ED),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: Text(
                          'Filter Tugas',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 25),
                      Flexible(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Status Laporan',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  children: [
                                    ..._statusOptions.asMap().entries.map((
                                      entry,
                                    ) {
                                      final index = entry.key;
                                      final status = entry.value;
                                      final isSelected = temporaryStatuses
                                          .contains(status);

                                      return Column(
                                        children: [
                                          CheckboxListTile(
                                            value: isSelected,
                                            onChanged: (value) {
                                              setModalState(() {
                                                if (value == true) {
                                                  temporaryStatuses.add(status);
                                                } else {
                                                  temporaryStatuses.remove(
                                                    status,
                                                  );
                                                }
                                              });
                                            },
                                            activeColor: _tealPrimary,
                                            controlAffinity:
                                                ListTileControlAffinity.leading,
                                            dense: true,
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                ),
                                            title: Text(
                                              status.label,
                                              style:
                                                  GoogleFonts.plusJakartaSans(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                            ),
                                          ),
                                          if (index !=
                                              _statusOptions.length - 1)
                                            const Divider(
                                              height: 1,
                                              color: AppColors.border,
                                            ),
                                        ],
                                      );
                                    }),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 25),
                              Text(
                                'Gedung',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                key: ValueKey(temporaryBuilding),
                                initialValue: temporaryBuilding,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  prefixIcon: const Icon(
                                    Icons.apartment_rounded,
                                    color: AppColors.textSecondary,
                                    size: 21,
                                  ),
                                  filled: true,
                                  fillColor: AppColors.white,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 13,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: _tealPrimary,
                                    ),
                                  ),
                                ),
                                items: buildings.map((building) {
                                  return DropdownMenuItem(
                                    value: building,
                                    child: Text(
                                      building,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  if (value == null) return;
                                  setModalState(() {
                                    temporaryBuilding = value;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setModalState(() {
                                  temporaryStatuses.clear();
                                  temporaryBuilding = 'Semua Gedung';
                                });
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _tealPrimary,
                                side: const BorderSide(color: _tealPrimary),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              child: Text(
                                'Reset',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  _selectedStatuses = {...temporaryStatuses};
                                  _selectedBuilding = temporaryBuilding;
                                });
                                Navigator.pop(sheetContext);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _tealPrimary,
                                foregroundColor: AppColors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              child: Text(
                                'Terapkan',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ============================================================
// FILTER BUTTON
// ============================================================

class _FilterButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _FilterButton({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const activeColor = _DaftarTugasScreenState._tealPrimary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? _DaftarTugasScreenState._tealSoft : AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isActive ? activeColor : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: isActive ? activeColor : AppColors.textPrimary,
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isActive ? activeColor : AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 5),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: isActive ? activeColor : AppColors.textPrimary,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ACTIVE FILTER CHIP
// ============================================================

class _ActiveFilterChip extends StatelessWidget {
  final String label;
  final VoidCallback onDeleted;

  const _ActiveFilterChip({required this.label, required this.onDeleted});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: _DaftarTugasScreenState._tealSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: _DaftarTugasScreenState._tealDark,
            ),
          ),
          const SizedBox(width: 7),
          InkWell(
            onTap: onDeleted,
            child: const Icon(
              Icons.close_rounded,
              size: 14,
              color: _DaftarTugasScreenState._tealDark,
            ),
          ),
        ],
      ),
    );
  }
}