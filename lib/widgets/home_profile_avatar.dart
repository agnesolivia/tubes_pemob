import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tubes_pemob/constants/app_colors.dart';
import 'package:tubes_pemob/models/user_model.dart';
import 'package:tubes_pemob/services/auth_service.dart';
import 'package:tubes_pemob/services/storage_service.dart';

/// Avatar profil 42x42 untuk sudut kanan atas AppBar beranda (Pelapor, Admin, Teknisi).
class HomeProfileAvatar extends StatefulWidget {
  final VoidCallback onTap;
  final Color backgroundColor;
  final String fallbackInitial;

  const HomeProfileAvatar({
    super.key,
    required this.onTap,
    required this.backgroundColor,
    this.fallbackInitial = 'U',
  });

  @override
  State<HomeProfileAvatar> createState() => _HomeProfileAvatarState();
}

class _HomeProfileAvatarState extends State<HomeProfileAvatar> {
  Stream<UserModel?>? _userStream;

  @override
  void initState() {
    super.initState();
    final uid = AuthService.instance.currentUser?.uid;
    if (uid != null && uid.isNotEmpty) {
      _userStream = AuthService.instance.streamUserData(uid);
    }
  }

  Widget _buildInitialText(String initial) {
    return Text(
      initial,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.white,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.white.withValues(alpha: 0.4),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: StreamBuilder<UserModel?>(
          stream: _userStream,
          builder: (context, snapshot) {
            final user = snapshot.data;
            final nama =
                user?.nama ??
                AuthService.instance.currentUser?.displayName ??
                widget.fallbackInitial;
            final initial = nama.trim().isEmpty
                ? widget.fallbackInitial
                : nama.trim()[0].toUpperCase();

            final bytes = StorageService.instance.base64ToBytes(
              user?.photoBase64,
            );
            if (bytes != null) {
              return ClipOval(
                child: Image.memory(
                  bytes,
                  width: 42,
                  height: 42,
                  fit: BoxFit.cover,
                ),
              );
            }

            final photoUrl = (user?.photoUrl?.isNotEmpty ?? false)
                ? user!.photoUrl
                : AuthService.instance.currentUser?.photoURL;
            if (photoUrl != null && photoUrl.isNotEmpty) {
              return ClipOval(
                child: Image.network(
                  photoUrl,
                  width: 42,
                  height: 42,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _buildInitialText(initial),
                ),
              );
            }

            return _buildInitialText(initial);
          },
        ),
      ),
    );
  }
}