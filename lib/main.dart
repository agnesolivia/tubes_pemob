
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';

import 'firebase_options.dart';

import 'screens/splash_screen.dart';
import 'screens/auth/auth_wrapper.dart';
import 'screens/admin/admin_main_screen.dart';
import 'screens/pelapor/pelapor_main_screen.dart';
import 'screens/pelapor/history_laporan_screen.dart';
import 'screens/shared/profile_screen.dart';
import 'screens/teknisi/teknisi_main_screen.dart';
import 'screens/shared/notification_screen.dart';

import 'services/auth_service.dart';
import 'services/notification_service.dart';

// import 'utils/firestore_seeder.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await AuthService.instance.initialize();
  await NotificationService.instance.initializeLocalNotifications();

  // await FirestoreSeeder.seedAll();
  // await FirestoreSeeder.seedNotificationsFromExistingReports();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: NotificationService.navigatorKey,
      title: 'Pelaporan Fasilitas Kampus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
        ),
        useMaterial3: true,
        fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/auth': (context) => const AuthWrapper(),
        '/admin-main': (context) => const AdminMainScreen(),
        '/admin-dashboard': (context) => const AdminMainScreen(),
        '/pelapor-main': (context) => const PelaporMainScreen(),
        '/teknisi-main': (context) => const TeknisiMainScreen(),
        '/riwayat-laporan': (context) => const RiwayatLaporanPage(),
        '/profile': (context) => const ProfileScreen(),
        '/notifikasi': (context) => const NotificationScreen(),
      },
    );
  }
}
