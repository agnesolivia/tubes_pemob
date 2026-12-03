import 'package:flutter/material.dart';
import 'package:tubes_pemob/models/technician_task_item.dart';
import 'package:tubes_pemob/models/user_model.dart';
import 'package:tubes_pemob/screens/shared/notification_screen.dart';
import 'package:tubes_pemob/screens/shared/profile_screen.dart';
import 'package:tubes_pemob/screens/shared/scan_qr_screen.dart';
import 'package:tubes_pemob/screens/teknisi/daftar_tugas_screen.dart';
import 'package:tubes_pemob/screens/teknisi/teknisi_home_screen.dart';
import 'package:tubes_pemob/services/auth_service.dart';
import 'package:tubes_pemob/services/report_service.dart';
import 'package:tubes_pemob/widgets/bottom_navbar.dart';

class TeknisiMainScreen extends StatefulWidget {
  final String? currentUserUid;
  final String? technicianName;
  final List<TechnicianTaskItem> tasks;

  const TeknisiMainScreen({
    super.key,
    this.currentUserUid,
    this.technicianName,
    this.tasks = const [],
  });

  @override
  State<TeknisiMainScreen> createState() => _TeknisiMainScreenState();
}

class _TeknisiMainScreenState extends State<TeknisiMainScreen> {
  int _selectedIndex = 0;

  // Stream dibuat SEKALI di initState, bukan setiap build.
  late final Stream<UserModel?>? _userStream;
  late final Stream<List<TechnicianTaskItem>>? _taskStream;

  String get _uid =>
      widget.currentUserUid ?? AuthService.instance.currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _userStream =
        _uid.isEmpty ? null : AuthService.instance.streamUserData(_uid);
    _taskStream = _uid.isEmpty
        ? null
        : ReportService.instance
            .streamReportsByTeknisi(_uid)
            .map((list) => list.map(TechnicianTaskItem.fromReport).toList());
  }

  String _resolveTechnicianName(UserModel? userData) {
    final explicitName = widget.technicianName?.trim();
    if (explicitName != null && explicitName.isNotEmpty) {
      return explicitName;
    }

    final firestoreName = userData?.nama.trim();
    if (firestoreName != null && firestoreName.isNotEmpty) {
      return firestoreName;
    }

    final authDisplayName =
        AuthService.instance.currentUser?.displayName?.trim();
    if (authDisplayName != null && authDisplayName.isNotEmpty) {
      return authDisplayName;
    }

    return 'Teknisi';
  }

  void _onTabSelected(int index) {
    if (_selectedIndex == index) return;
    setState(() {
      _selectedIndex = index;
    });
  }

  void _onScanQrPressed() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ScanQrScreen(
          mode: ScanQrMode.asset,
          role: UserRole.teknisi,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserModel?>(
      stream: _userStream,
      builder: (context, userSnap) {
        final resolvedName = _resolveTechnicianName(userSnap.data);

        return StreamBuilder<List<TechnicianTaskItem>>(
          stream: _taskStream,
          builder: (context, taskSnap) {
            // Jika widget.tasks diisi (mode preview/mock), pakai itu.
            // Jika tidak, pakai data asli dari Firestore.
            final tasks = widget.tasks.isNotEmpty
                ? widget.tasks
                : (taskSnap.data ?? const <TechnicianTaskItem>[]);

            return Scaffold(
              extendBody: true,
              body: IndexedStack(
                index: _selectedIndex,
                children: [
                  TeknisiHomeScreen(
                    currentUserUid: _uid,
                    technicianName: resolvedName,
                    tasks: tasks,
                    onViewAllTasksPressed: () => _onTabSelected(1),
                    onNotificationPressed: () => _onTabSelected(2),
                  ),
                  DaftarTugasScreen(
                    currentUserUid: _uid,
                    tasks: tasks,
                    showBackButton: false,
                  ),
                  const NotificationScreen(),
                  const ProfileScreen(),
                ],
              ),
              bottomNavigationBar: BottomNavbar(
                role: UserRole.teknisi,
                selectedIndex: _selectedIndex,
                onItemTapped: _onTabSelected,
                onCenterPressed: _onScanQrPressed,
              ),
            );
          },
        );
      },
    );
  }
}