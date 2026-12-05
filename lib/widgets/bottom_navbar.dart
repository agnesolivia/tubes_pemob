import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tubes_pemob/constants/app_colors.dart';
import 'package:tubes_pemob/models/user_model.dart';
import 'package:tubes_pemob/screens/pelapor/history_laporan_screen.dart';
import 'package:tubes_pemob/screens/shared/notification_screen.dart';
import '../screens/shared/profile_screen.dart';
import 'package:tubes_pemob/screens/shared/scan_qr_screen.dart';
import 'package:tubes_pemob/screens/teknisi/daftar_tugas_screen.dart';
import 'package:tubes_pemob/services/auth_service.dart';
import 'package:tubes_pemob/services/notification_service.dart';

class _NavItemData {
  final IconData icon;
  final String label;

  const _NavItemData({required this.icon, required this.label});
}

class BottomNavbar extends StatefulWidget {
  final int selectedIndex;
  final UserRole role;
  final ValueChanged<int>? onItemTapped;
  final VoidCallback? onCenterPressed;

  const BottomNavbar({
    super.key,
    required this.selectedIndex,
    this.role = UserRole.pelapor,
    this.onItemTapped,
    this.onCenterPressed,
  });

  @override
  State<BottomNavbar> createState() => _BottomNavbarState();
}

class _BottomNavbarState extends State<BottomNavbar> {
  String? _currentUid;
  Stream<int>? _unreadCountStream;

  @override
  void initState() {
    super.initState();
    _syncUnreadStream();
  }

  @override
  void didUpdateWidget(covariant BottomNavbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncUnreadStream();
  }

  void _syncUnreadStream() {
    final uid = AuthService.instance.currentUser?.uid;
    if (uid == _currentUid && (_unreadCountStream != null || uid == null)) {
      return;
    }
    _currentUid = uid;
    _unreadCountStream = (uid != null && uid.isNotEmpty)
        ? NotificationService.instance.streamUnreadCount(uid)
        : null;
  }

  List<_NavItemData> get _items {
    final secondItem = switch (widget.role) {
      UserRole.pelapor => const _NavItemData(
        icon: Icons.assignment_outlined,
        label: 'Riwayat',
      ),
      UserRole.admin => const _NavItemData(
        icon: Icons.assignment_outlined,
        label: 'Tiket',
      ),
      UserRole.teknisi => const _NavItemData(
        icon: Icons.handyman_outlined,
        label: 'Tugas',
      ),
    };

    return [
      const _NavItemData(icon: Icons.home_rounded, label: 'Beranda'),
      secondItem,
      const _NavItemData(
        icon: Icons.notifications_none_rounded,
        label: 'Notifikasi',
      ),
      const _NavItemData(icon: Icons.person_outline_rounded, label: 'Profil'),
    ];
  }

  IconData get _centerIcon => Icons.qr_code_scanner_rounded;

  void _handleDefaultTap(BuildContext context, int index) {
    if (index == widget.selectedIndex) return;

    switch (index) {
      case 0:
        Navigator.of(context).popUntil((route) => route.isFirst);
        break;
      case 1:
        if (widget.role == UserRole.pelapor) {
          _navigateToTab(context, const RiwayatLaporanPage());
        } else if (widget.role == UserRole.teknisi) {
          final uid = AuthService.instance.currentUser?.uid ?? '';
          _navigateToTab(context, DaftarTugasScreen(currentUserUid: uid));
        } else {
          _showUnavailableMessage(
            context,
            'Halaman Daftar Tiket belum tersedia.',
          );
        }
        break;
      case 2:
        _navigateToTab(context, NotificationScreen(userRole: widget.role));
        break;
      case 3:
        _navigateToTab(context, const ProfileScreen());
        break;
    }
  }

  void _showUnavailableMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.plusJakartaSans(fontSize: 12),
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _navigateToTab(BuildContext context, Widget destination) {
    final route = MaterialPageRoute(builder: (_) => destination);
    if (widget.selectedIndex == 0) {
      Navigator.of(context).push(route);
    } else {
      Navigator.of(context).pushReplacement(route);
    }
  }

  void _handleDefaultCenterPress(BuildContext context) {
    final scanMode = widget.role == UserRole.admin
        ? ScanQrMode.all
        : ScanQrMode.asset;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ScanQrScreen(mode: scanMode, role: widget.role),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final items = _items;

    final isAdmin = widget.role == UserRole.admin;
    final isTechnician = widget.role == UserRole.teknisi;

    final navBackgroundColor = isAdmin
        ? const Color(0xFF173B6C)
        : isTechnician
            ? const Color(0xFF0F766E)
            : AppColors.white;

    final navSelectedColor =
    (isAdmin || isTechnician) ? Colors.white : AppColors.primaryBlue;

    final navUnselectedColor = isAdmin
        ? const Color(0xFFB8C7DA)
        : isTechnician
            ? const Color(0xFFB2DFDB)
            : const Color(0xFF8A94A6);

    return SizedBox(
      height: 78 + bottomPadding,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Container(
            height: 64 + bottomPadding,
            padding: EdgeInsets.only(bottom: bottomPadding),
            decoration: BoxDecoration(
              color: navBackgroundColor,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavBarItem(
                  icon: items[0].icon,
                  label: items[0].label,
                  isSelected: widget.selectedIndex == 0,
                  selectedColor: navSelectedColor,
                  unselectedColor: navUnselectedColor,
                  onTap: () => widget.onItemTapped != null
                      ? widget.onItemTapped!(0)
                      : _handleDefaultTap(context, 0),
                ),
                _NavBarItem(
                  icon: items[1].icon,
                  label: items[1].label,
                  isSelected: widget.selectedIndex == 1,
                  selectedColor: navSelectedColor,
                  unselectedColor: navUnselectedColor,
                  onTap: () => widget.onItemTapped != null
                      ? widget.onItemTapped!(1)
                      : _handleDefaultTap(context, 1),
                ),
                const SizedBox(width: 64),
                StreamBuilder<int>(
                  stream: _unreadCountStream,
                  builder: (context, snapshot) {
                    final hasUnread = (snapshot.data ?? 0) > 0;
                    return _NavBarItem(
                      icon: items[2].icon,
                      label: items[2].label,
                      isSelected: widget.selectedIndex == 2,
                      selectedColor: navSelectedColor,
                      unselectedColor: navUnselectedColor,
                      showBadgeDot: hasUnread,
                      onTap: () => widget.onItemTapped != null
                          ? widget.onItemTapped!(2)
                          : _handleDefaultTap(context, 2),
                    );
                  },
                ),
                _NavBarItem(
                  icon: items[3].icon,
                  label: items[3].label,
                  isSelected: widget.selectedIndex == 3,
                  selectedColor: navSelectedColor,
                  unselectedColor: navUnselectedColor,
                  onTap: () => widget.onItemTapped != null
                      ? widget.onItemTapped!(3)
                      : _handleDefaultTap(context, 3),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                onTap:
                    widget.onCenterPressed ??
                    () => _handleDefaultCenterPress(context),
                customBorder: const CircleBorder(),
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: isAdmin
                        ? const Color(0xFF2563EB)
                        : isTechnician
                          ? const Color(0xFF14B8A6)
                          : AppColors.primaryBlue,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.accentYellow,
                      width: 2.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryBlue.withValues(alpha: 0.30),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(_centerIcon, color: AppColors.white, size: 26),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final bool showBadgeDot;
  final VoidCallback onTap;
  final Color selectedColor;
  final Color unselectedColor;

  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.selectedColor,
    required this.unselectedColor,
    this.showBadgeDot = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? selectedColor : unselectedColor;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, color: color, size: 23),
                if (showBadgeDot)
                  Positioned(
                    right: -1,
                    top: -1,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE53935),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.white, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
