import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'core/theme/app_theme.dart';

import 'auth/login_page.dart';

import 'home/home_page.dart';
import 'chat/chat_page.dart';
import 'appointments/appointments_page.dart';
import 'documents/documents_page.dart';
import 'profile/profile_page.dart';

import 'services/public_services_page.dart';

import 'admin/super_admin_page.dart';

// =========================================================
// STAFF
// =========================================================

import 'staff/police_staff_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    const RuangWargaApp(),
  );
}

// =========================================================
// RUANGWARGA APP
// =========================================================

class RuangWargaApp extends StatelessWidget {
  const RuangWargaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      title: 'RuangWarga',

      theme: AppTheme.lightTheme,

      routes: {
        // =====================================================
        // AUTH
        // =====================================================

        '/login': (context) => const LoginPage(),

        // =====================================================
        // USER / WARGA
        // =====================================================

        '/main': (context) => const MainNavigation(),

        '/home': (context) => const HomePage(),

        '/chat': (context) => const ChatPage(),

        '/appointments': (context) =>
            const AppointmentsPage(),

        '/documents': (context) =>
            const DocumentsPage(),

        '/profile': (context) =>
            const ProfilePage(),

        '/services': (context) =>
            const PublicServicesPage(),

        // =====================================================
        // SUPER ADMIN
        // =====================================================

        '/super-admin': (context) =>
            const SuperAdminPage(),

        // =====================================================
        // STAFF POLISI
        // =====================================================

        '/police-staff': (context) =>
            const PoliceStaffPage(),
      },

      home: const AuthGate(),
    );
  }
}

// =========================================================
// AUTH GATE
// =========================================================
//
// Alur:
//
// BELUM LOGIN
//      ↓
// LoginPage
//
// WARGA
//      ↓
// MainNavigation
//
// SUPER ADMIN
//      ↓
// SuperAdminPage
//
// STAFF POLISI
//      ↓
// PoliceStaffPage
//
// STAFF INSTANSI LAIN
//      ↓
// Dashboard sesuai instansi
//
// =========================================================

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),

      builder: (context, authSnapshot) {
        // =====================================================
        // AUTH MASIH LOADING
        // =====================================================

        if (authSnapshot.connectionState ==
            ConnectionState.waiting) {
          return const _LoadingScreen();
        }

        // =====================================================
        // BELUM LOGIN
        // =====================================================

        final user = authSnapshot.data;

        if (user == null) {
          return const LoginPage();
        }

        // =====================================================
        // SUDAH LOGIN
        // AMBIL DATA USERS
        // =====================================================

        return StreamBuilder<
            DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(),

          builder: (
            context,
            userSnapshot,
          ) {
            // =================================================
            // FIRESTORE MASIH LOADING
            // =================================================

            if (userSnapshot.connectionState ==
                ConnectionState.waiting) {
              return const _LoadingScreen();
            }

            // =================================================
            // FIRESTORE ERROR
            // =================================================

            if (userSnapshot.hasError) {
              return const _AccountErrorScreen(
                message:
                    'Gagal mengambil data akun.',
              );
            }

            // =================================================
            // DOCUMENT
            // =================================================

            final document =
                userSnapshot.data;

            if (document == null ||
                !document.exists) {
              return const _AccountErrorScreen(
                message:
                    'Data profil pengguna tidak ditemukan.',
              );
            }

            // =================================================
            // DATA USER
            // =================================================

            final data =
                document.data() ?? {};

            // =================================================
            // ROLE
            // =================================================

            final role =
                (data['role'] ?? '')
                    .toString()
                    .trim()
                    .toLowerCase();

            // =================================================
            // STATUS
            // =================================================

            final status =
                (data['status'] ?? '')
                    .toString()
                    .trim()
                    .toLowerCase();

            // =================================================
            // INSTITUTION ID
            // =================================================

            final institutionId =
                (data['institutionId'] ?? '')
                    .toString()
                    .trim()
                    .toLowerCase();

            // =================================================
            // INSTITUTION NAME
            // =================================================

            final institutionName =
                (data['institutionName'] ?? '')
                    .toString()
                    .trim()
                    .toLowerCase();

            // =================================================
            // DEBUG
            // =================================================

            debugPrint(
              '==========================================',
            );

            debugPrint(
              'RUANGWARGA AUTH GATE',
            );

            debugPrint(
              'UID              : ${user.uid}',
            );

            debugPrint(
              'EMAIL            : ${user.email}',
            );

            debugPrint(
              'ROLE             : $role',
            );

            debugPrint(
              'STATUS           : $status',
            );

            debugPrint(
              'INSTITUTION ID   : $institutionId',
            );

            debugPrint(
              'INSTITUTION NAME : $institutionName',
            );

            debugPrint(
              '==========================================',
            );

            // =================================================
            // SUPER ADMIN
            // =================================================

            if (role == 'super_admin') {
              if (status == 'active') {
                return const SuperAdminPage();
              }

              return _InactiveAdminScreen(
                status: status,
              );
            }

            // =================================================
            // STAFF / PETUGAS
            // =================================================

            if (role == 'staff') {
              // -----------------------------------------------
              // STAFF TIDAK AKTIF
              // -----------------------------------------------

              if (status != 'active') {
                return _InactiveStaffScreen(
                  status: status,
                );
              }

              // -----------------------------------------------
              // STAFF POLISI
              // -----------------------------------------------

              if (_isPoliceInstitution(
                institutionId: institutionId,
                institutionName: institutionName,
              )) {
                return const PoliceStaffPage();
              }

              // -----------------------------------------------
              // STAFF KESEHATAN
              // -----------------------------------------------
              //
              // Nanti ketika HealthStaffPage sudah dibuat,
              // tambahkan:
              //
              // if (_isHealthInstitution(...)) {
              //   return const HealthStaffPage();
              // }
              //
              // -----------------------------------------------

              if (_isHealthInstitution(
                institutionId: institutionId,
                institutionName: institutionName,
              )) {
                return const _InstitutionNotReadyScreen(
                  institutionName:
                      'Layanan Kesehatan',
                  icon:
                      Icons.local_hospital_outlined,
                );
              }

              // -----------------------------------------------
              // STAFF PEMERINTAH / DUKCAPIL
              // -----------------------------------------------

              if (_isGovernmentInstitution(
                institutionId: institutionId,
                institutionName: institutionName,
              )) {
                return const _InstitutionNotReadyScreen(
                  institutionName:
                      'Instansi Pemerintahan',
                  icon:
                      Icons.account_balance_outlined,
                );
              }

              // -----------------------------------------------
              // STAFF INSTANSI LAIN
              // -----------------------------------------------

              return _UnknownStaffInstitutionScreen(
                institutionName:
                    institutionName.isEmpty
                        ? 'Instansi belum ditentukan'
                        : data['institutionName']
                                ?.toString() ??
                            'Instansi',
              );
            }

            // =================================================
            // ROLE KHUSUS INSTANSI
            // =================================================
            //
            // Kalau sistem kamu nanti menggunakan role seperti:
            //
            // police
            // doctor
            // dukcapil
            //
            // tetap kita dukung.
            // =================================================

            if (role == 'police' ||
                role == 'police_staff') {
              if (status == 'active') {
                return const PoliceStaffPage();
              }

              return _InactiveStaffScreen(
                status: status,
              );
            }

            // =================================================
            // ROLE WARGA
            // =================================================

            return const MainNavigation();
          },
        );
      },
    );
  }

  // =========================================================
  // CEK INSTANSI POLISI
  // =========================================================

  static bool _isPoliceInstitution({
    required String institutionId,
    required String institutionName,
  }) {
    final id = institutionId
        .replaceAll('_', '')
        .replaceAll('-', '')
        .replaceAll(' ', '');

    final name = institutionName
        .replaceAll('_', '')
        .replaceAll('-', '')
        .replaceAll(' ', '');

    return id.contains('police') ||
        id.contains('polisi') ||
        id.contains('kepolisian') ||
        name.contains('police') ||
        name.contains('polisi') ||
        name.contains('kepolisian') ||
        name.contains('polri') ||
        name.contains('polda') ||
        name.contains('polres') ||
        name.contains('polsek');
  }

  // =========================================================
  // CEK INSTANSI KESEHATAN
  // =========================================================

  static bool _isHealthInstitution({
    required String institutionId,
    required String institutionName,
  }) {
    final id = institutionId
        .replaceAll('_', '')
        .replaceAll('-', '')
        .replaceAll(' ', '');

    final name = institutionName
        .replaceAll('_', '')
        .replaceAll('-', '')
        .replaceAll(' ', '');

    return id.contains('health') ||
        id.contains('kesehatan') ||
        id.contains('doctor') ||
        id.contains('dokter') ||
        name.contains('health') ||
        name.contains('kesehatan') ||
        name.contains('dokter') ||
        name.contains('rumahsakit') ||
        name.contains('puskesmas') ||
        name.contains('klinik');
  }

  // =========================================================
  // CEK INSTANSI PEMERINTAH
  // =========================================================

  static bool _isGovernmentInstitution({
    required String institutionId,
    required String institutionName,
  }) {
    final id = institutionId
        .replaceAll('_', '')
        .replaceAll('-', '')
        .replaceAll(' ', '');

    final name = institutionName
        .replaceAll('_', '')
        .replaceAll('-', '')
        .replaceAll(' ', '');

    return id.contains('government') ||
        id.contains('pemerintah') ||
        id.contains('dukcapil') ||
        id.contains('disdukcapil') ||
        name.contains('government') ||
        name.contains('pemerintah') ||
        name.contains('dukcapil') ||
        name.contains('disdukcapil') ||
        name.contains('kependudukan');
  }
}

// =========================================================
// LOADING SCREEN
// =========================================================

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFFF8FAFC),

      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            CircularProgressIndicator(),

            SizedBox(height: 15),

            Text(
              'Memuat RuangWarga...',
              style: TextStyle(
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// ACCOUNT ERROR
// =========================================================

class _AccountErrorScreen extends StatelessWidget {
  final String message;

  const _AccountErrorScreen({
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF8FAFC),

      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(25),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              Container(
                width: 75,
                height: 75,

                decoration: BoxDecoration(
                  color:
                      const Color(0xFFFEE2E2),

                  borderRadius:
                      BorderRadius.circular(20),
                ),

                child: const Icon(
                  Icons.error_outline,
                  color:
                      Color(0xFFDC2626),
                  size: 40,
                ),
              ),

              const SizedBox(height: 18),

              const Text(
                'Terjadi Masalah',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight:
                      FontWeight.bold,
                  color:
                      Color(0xFF0F172A),
                ),
              ),

              const SizedBox(height: 8),

              Text(
                message,
                textAlign:
                    TextAlign.center,

                style: const TextStyle(
                  color:
                      Color(0xFF64748B),
                ),
              ),

              const SizedBox(height: 20),

              ElevatedButton.icon(
                onPressed: () async {
                  await FirebaseAuth
                      .instance
                      .signOut();
                },

                icon: const Icon(
                  Icons.logout,
                ),

                label: const Text(
                  'Kembali ke Login',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =========================================================
// INACTIVE ADMIN
// =========================================================

class _InactiveAdminScreen
    extends StatelessWidget {
  final String status;

  const _InactiveAdminScreen({
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    String message;

    switch (status) {
      case 'pending':
        message =
            'Akun Super Admin masih menunggu aktivasi.';
        break;

      case 'suspended':
        message =
            'Akun Super Admin sedang ditangguhkan.';
        break;

      case 'rejected':
        message =
            'Akun Super Admin ditolak.';
        break;

      default:
        message =
            'Akun Super Admin belum dapat digunakan.';
    }

    return Scaffold(
      backgroundColor:
          const Color(0xFFF8FAFC),

      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(25),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              Container(
                width: 80,
                height: 80,

                decoration: BoxDecoration(
                  color:
                      const Color(0xFFFFF7ED),

                  borderRadius:
                      BorderRadius.circular(22),
                ),

                child: const Icon(
                  Icons
                      .admin_panel_settings_outlined,
                  color:
                      Color(0xFFD97706),
                  size: 43,
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Akun Belum Aktif',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight:
                      FontWeight.bold,
                  color:
                      Color(0xFF0F172A),
                ),
              ),

              const SizedBox(height: 8),

              Text(
                message,
                textAlign:
                    TextAlign.center,

                style: const TextStyle(
                  color:
                      Color(0xFF64748B),
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 20),

              ElevatedButton.icon(
                onPressed: () async {
                  await FirebaseAuth
                      .instance
                      .signOut();
                },

                icon: const Icon(
                  Icons.logout,
                ),

                label: const Text(
                  'Keluar',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =========================================================
// INACTIVE STAFF
// =========================================================

class _InactiveStaffScreen
    extends StatelessWidget {
  final String status;

  const _InactiveStaffScreen({
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    String message;

    switch (status) {
      case 'pending':
        message =
            'Akun petugas masih menunggu aktivasi.';
        break;

      case 'suspended':
        message =
            'Akun petugas sedang ditangguhkan.';
        break;

      case 'rejected':
        message =
            'Akun petugas ditolak.';
        break;

      default:
        message =
            'Akun petugas belum dapat digunakan.';
    }

    return Scaffold(
      backgroundColor:
          const Color(0xFFF8FAFC),

      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(25),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              Container(
                width: 80,
                height: 80,

                decoration: BoxDecoration(
                  color:
                      const Color(0xFFFFF7ED),

                  borderRadius:
                      BorderRadius.circular(22),
                ),

                child: const Icon(
                  Icons.badge_outlined,
                  color:
                      Color(0xFFD97706),
                  size: 43,
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Akun Petugas Belum Aktif',
                textAlign:
                    TextAlign.center,

                style: TextStyle(
                  fontSize: 23,
                  fontWeight:
                      FontWeight.bold,
                  color:
                      Color(0xFF0F172A),
                ),
              ),

              const SizedBox(height: 8),

              Text(
                message,
                textAlign:
                    TextAlign.center,

                style: const TextStyle(
                  color:
                      Color(0xFF64748B),
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 20),

              ElevatedButton.icon(
                onPressed: () async {
                  await FirebaseAuth
                      .instance
                      .signOut();
                },

                icon: const Icon(
                  Icons.logout,
                ),

                label: const Text(
                  'Keluar',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =========================================================
// INSTANSI BELUM SIAP
// =========================================================

class _InstitutionNotReadyScreen
    extends StatelessWidget {
  final String institutionName;
  final IconData icon;

  const _InstitutionNotReadyScreen({
    required this.institutionName,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF8FAFC),

      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(25),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              Container(
                width: 85,
                height: 85,

                decoration: BoxDecoration(
                  color:
                      const Color(0xFFEFF6FF),

                  borderRadius:
                      BorderRadius.circular(24),
                ),

                child: Icon(
                  icon,
                  color:
                      const Color(0xFF2563EB),
                  size: 45,
                ),
              ),

              const SizedBox(height: 20),

              Text(
                institutionName,
                textAlign:
                    TextAlign.center,

                style: const TextStyle(
                  fontSize: 23,
                  fontWeight:
                      FontWeight.bold,
                  color:
                      Color(0xFF0F172A),
                ),
              ),

              const SizedBox(height: 10),

              const Text(
                'Akun petugas berhasil dikenali, '
                'tetapi dashboard instansi ini '
                'belum terhubung.',
                textAlign:
                    TextAlign.center,

                style: TextStyle(
                  color:
                      Color(0xFF64748B),
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 25),

              ElevatedButton.icon(
                onPressed: () async {
                  await FirebaseAuth
                      .instance
                      .signOut();
                },

                icon: const Icon(
                  Icons.logout,
                ),

                label: const Text(
                  'Keluar',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =========================================================
// UNKNOWN STAFF INSTITUTION
// =========================================================

class _UnknownStaffInstitutionScreen
    extends StatelessWidget {
  final String institutionName;

  const _UnknownStaffInstitutionScreen({
    required this.institutionName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF8FAFC),

      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(25),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              Container(
                width: 85,
                height: 85,

                decoration: BoxDecoration(
                  color:
                      const Color(0xFFF1F5F9),

                  borderRadius:
                      BorderRadius.circular(24),
                ),

                child: const Icon(
                  Icons.business_outlined,
                  color:
                      Color(0xFF475569),
                  size: 45,
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Instansi Petugas',
                textAlign:
                    TextAlign.center,

                style: TextStyle(
                  fontSize: 23,
                  fontWeight:
                      FontWeight.bold,
                  color:
                      Color(0xFF0F172A),
                ),
              ),

              const SizedBox(height: 8),

              Text(
                institutionName,
                textAlign:
                    TextAlign.center,

                style: const TextStyle(
                  color:
                      Color(0xFF2563EB),
                  fontWeight:
                      FontWeight.w600,
                  fontSize: 16,
                ),
              ),

              const SizedBox(height: 10),

              const Text(
                'Instansi sudah terdaftar, '
                'tetapi dashboard petugasnya '
                'belum dikonfigurasi.',
                textAlign:
                    TextAlign.center,

                style: TextStyle(
                  color:
                      Color(0xFF64748B),
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 25),

              ElevatedButton.icon(
                onPressed: () async {
                  await FirebaseAuth
                      .instance
                      .signOut();
                },

                icon: const Icon(
                  Icons.logout,
                ),

                label: const Text(
                  'Keluar',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =========================================================
// MAIN NAVIGATION WARGA
// =========================================================

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() =>
      _MainNavigationState();
}

class _MainNavigationState
    extends State<MainNavigation> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    HomePage(),
    ChatPage(),
    AppointmentsPage(),
    DocumentsPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),

      bottomNavigationBar:
          NavigationBar(
        selectedIndex:
            _currentIndex,

        onDestinationSelected:
            (index) {
          setState(() {
            _currentIndex = index;
          });
        },

        destinations: const [
          NavigationDestination(
            icon: Icon(
              Icons.home_outlined,
            ),
            selectedIcon: Icon(
              Icons.home,
            ),
            label: 'Beranda',
          ),

          NavigationDestination(
            icon: Icon(
              Icons.chat_bubble_outline,
            ),
            selectedIcon: Icon(
              Icons.chat_bubble,
            ),
            label: 'Chat',
          ),

          NavigationDestination(
            icon: Icon(
              Icons.calendar_month_outlined,
            ),
            selectedIcon: Icon(
              Icons.calendar_month,
            ),
            label: 'Janji',
          ),

          NavigationDestination(
            icon: Icon(
              Icons.description_outlined,
            ),
            selectedIcon: Icon(
              Icons.description,
            ),
            label: 'Dokumen',
          ),

          NavigationDestination(
            icon: Icon(
              Icons.person_outline,
            ),
            selectedIcon: Icon(
              Icons.person,
            ),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}