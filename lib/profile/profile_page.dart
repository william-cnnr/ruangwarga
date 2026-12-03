import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../auth/auth_service.dart';
import '../auth/login_page.dart';
import '../admin/super_admin_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthService authService = AuthService();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, authSnapshot) {
        final User? user = authSnapshot.data;

        // ============================================================
        // GUEST
        // ============================================================

        if (user == null || user.isAnonymous) {
          return _buildGuestProfile(context);
        }

        // ============================================================
        // USER LOGIN
        // ============================================================

        return StreamBuilder<
            DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(),
          builder: (context, userSnapshot) {
            // ========================================================
            // LOADING
            // ========================================================

            if (userSnapshot.connectionState ==
                ConnectionState.waiting) {
              return const Scaffold(
                backgroundColor: Color(0xFFF5F7FA),
                body: Center(
                  child: CircularProgressIndicator(
                    color: Color(0xFF2563EB),
                  ),
                ),
              );
            }

            // ========================================================
            // FIRESTORE ERROR
            // ========================================================

            if (userSnapshot.hasError) {
              return _buildFirestoreError(
                context,
                user.uid,
                userSnapshot.error.toString(),
              );
            }

            final DocumentSnapshot<Map<String, dynamic>>?
                document = userSnapshot.data;

            // ========================================================
            // PROFILE TIDAK DITEMUKAN
            // ========================================================

            if (document == null || !document.exists) {
              return _buildLoggedInWithoutProfile(
                context,
                user,
                authService,
              );
            }

            // ========================================================
            // DATA FIRESTORE
            // ========================================================

            final Map<String, dynamic> data =
                document.data() ?? <String, dynamic>{};

            final String role =
                (data['role'] ?? '').toString().trim().toLowerCase();

            final String status =
                (data['status'] ?? '').toString().trim().toLowerCase();

            return _buildLoggedInProfile(
              context,
              user,
              authService,
              role,
              status,
              data,
            );
          },
        );
      },
    );
  }

  // ================================================================
  // GUEST PROFILE
  // ================================================================

  Widget _buildGuestProfile(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Profile',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 25),

            Container(
              width: 95,
              height: 95,
              decoration: const BoxDecoration(
                color: Color(0xFFEFF6FF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_outline_rounded,
                size: 55,
                color: Color(0xFF2563EB),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Selamat Datang di RuangWarga',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Kamu sedang menggunakan RuangWarga sebagai '
              'Guest.\nLogin untuk mengakses layanan publik '
              'yang membutuhkan akun.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
                height: 1.5,
              ),
            ),

            const SizedBox(height: 12),

            _buildBadge(
              icon: Icons.person_outline_rounded,
              text: 'Guest',
              backgroundColor: const Color(0xFFEFF6FF),
              textColor: const Color(0xFF2563EB),
            ),

            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LoginPage(),
                    ),
                  );
                },
                icon: const Icon(Icons.login_rounded),
                label: const Text(
                  'Login ke RuangWarga',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),

            _buildFeatureCard(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'Chat Layanan Publik',
              description:
                  'Kamu tetap dapat berkomunikasi dengan '
                  'layanan publik tanpa harus login.',
            ),

            const SizedBox(height: 12),

            _buildFeatureCard(
              icon: Icons.calendar_month_outlined,
              title: 'Buat Janji',
              description:
                  'Login untuk membuat janji dengan dokter '
                  'atau layanan pemerintahan.',
            ),

            const SizedBox(height: 12),

            _buildFeatureCard(
              icon: Icons.description_outlined,
              title: 'Pengajuan Dokumen',
              description:
                  'Login untuk mengajukan dan memantau '
                  'dokumen layanan publik.',
            ),

            const SizedBox(height: 12),

            _buildFeatureCard(
              icon: Icons.history_rounded,
              title: 'Riwayat Layanan',
              description:
                  'Login untuk menyimpan dan melihat '
                  'riwayat layanan kamu.',
            ),

            const SizedBox(height: 25),

            const Text(
              'Chat layanan publik tetap dapat digunakan '
              'tanpa login.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================================================================
  // LOGIN TANPA PROFILE
  // ================================================================

  Widget _buildLoggedInWithoutProfile(
    BuildContext context,
    User user,
    AuthService authService,
  ) {
    final String displayName =
        user.displayName?.trim().isNotEmpty == true
            ? user.displayName!.trim()
            : 'Pengguna RuangWarga';

    final String email = user.email ?? '-';

    final String initial = displayName.isNotEmpty
        ? displayName.substring(0, 1).toUpperCase()
        : 'P';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Profile',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 15),

            _buildAvatar(initial),

            const SizedBox(height: 15),

            Text(
              displayName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),

            const SizedBox(height: 5),

            Text(
              email,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
              ),
            ),

            const SizedBox(height: 15),

            _buildBadge(
              icon: Icons.help_outline_rounded,
              text: 'Pengguna RuangWarga',
              backgroundColor: const Color(0xFFEFF6FF),
              textColor: const Color(0xFF2563EB),
            ),

            const SizedBox(height: 10),

            _buildBadge(
              icon: Icons.warning_amber_rounded,
              text: 'Profil Belum Terdaftar',
              backgroundColor: const Color(0xFFFEF3C7),
              textColor: const Color(0xFFB45309),
            ),

            const SizedBox(height: 28),

            _buildSectionTitle('Informasi Akun'),

            const SizedBox(height: 12),

            _buildInfoCard(
              icon: Icons.person_outline_rounded,
              title: 'Nama',
              value: displayName,
            ),

            const SizedBox(height: 10),

            _buildInfoCard(
              icon: Icons.email_outlined,
              title: 'Email',
              value: email,
            ),

            const SizedBox(height: 10),

            _buildInfoCard(
              icon: Icons.badge_outlined,
              title: 'Role',
              value: 'Belum ditentukan',
            ),

            const SizedBox(height: 10),

            _buildInfoCard(
              icon: Icons.verified_user_outlined,
              title: 'Status Akun',
              value: 'Belum terdaftar',
            ),

            const SizedBox(height: 28),

            _buildLogoutButton(
              context,
              authService,
            ),
          ],
        ),
      ),
    );
  }

  // ================================================================
  // PROFILE LOGIN
  // ================================================================

  Widget _buildLoggedInProfile(
    BuildContext context,
    User user,
    AuthService authService,
    String role,
    String status,
    Map<String, dynamic> data,
  ) {
    final String firestoreName =
        (data['name'] ?? '').toString().trim();

    final String displayName =
        firestoreName.isNotEmpty
            ? firestoreName
            : user.displayName?.trim().isNotEmpty == true
                ? user.displayName!.trim()
                : 'Pengguna RuangWarga';

    final String email =
        (data['email'] ?? user.email ?? '-').toString();

    final String phone =
        (data['phone'] ??
                data['phoneNumber'] ??
                data['nomorTelepon'] ??
                '')
            .toString();

    final String nik =
        (data['nik'] ?? '').toString();

    final String address =
        (data['address'] ??
                data['alamat'] ??
                '')
            .toString();

    final String gender =
        (data['gender'] ??
                data['jenisKelamin'] ??
                '')
            .toString();

    final String birthDate =
        (data['birthDate'] ??
                data['tanggalLahir'] ??
                '')
            .toString();

    final String initial = displayName.isNotEmpty
        ? displayName.substring(0, 1).toUpperCase()
        : 'P';

    final String roleName = _getRoleName(role);
    final String statusName = _getStatusName(status);

    final bool isSuperAdmin = role == 'super_admin';
    final bool isActive = status == 'active';

    final bool isInstitutionRole =
        role == 'admin' ||
        role == 'dukcapil' ||
        role == 'police' ||
        role == 'doctor' ||
        role == 'hospital_admin' ||
        role == 'village_officer' ||
        role == 'district_officer';

    final bool isCitizen = role == 'citizen';

    Color roleBackgroundColor;
    Color roleTextColor;

    if (isSuperAdmin) {
      roleBackgroundColor = const Color(0xFFFEF3C7);
      roleTextColor = const Color(0xFFB45309);
    } else if (isInstitutionRole) {
      roleBackgroundColor = const Color(0xFFEFF6FF);
      roleTextColor = const Color(0xFF2563EB);
    } else if (isCitizen) {
      roleBackgroundColor = const Color(0xFFDCFCE7);
      roleTextColor = const Color(0xFF15803D);
    } else {
      roleBackgroundColor = const Color(0xFFF1F5F9);
      roleTextColor = const Color(0xFF475569);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Profile',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Edit Profil',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EditProfilePage(
                    user: user,
                    data: data,
                  ),
                ),
              );
            },
            icon: const Icon(
              Icons.edit_rounded,
              color: Color(0xFF2563EB),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 15),

            // ======================================================
            // AVATAR
            // ======================================================

            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: isSuperAdmin
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFF2563EB),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2563EB)
                        .withValues(alpha: 0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: isSuperAdmin
                  ? const Icon(
                      Icons.admin_panel_settings_rounded,
                      color: Colors.white,
                      size: 48,
                    )
                  : Text(
                      initial,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),

            const SizedBox(height: 15),

            Text(
              displayName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),

            const SizedBox(height: 5),

            Text(
              email,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
              ),
            ),

            const SizedBox(height: 10),

            _buildBadge(
              icon: isSuperAdmin
                  ? Icons.admin_panel_settings_rounded
                  : isInstitutionRole
                      ? Icons.business_rounded
                      : isCitizen
                          ? Icons.person_rounded
                          : Icons.help_outline_rounded,
              text: roleName,
              backgroundColor: roleBackgroundColor,
              textColor: roleTextColor,
            ),

            const SizedBox(height: 10),

            _buildStatusBadge(
              statusName,
              isActive,
            ),

            // ======================================================
            // EDIT PROFILE BUTTON
            // ======================================================

            const SizedBox(height: 22),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditProfilePage(
                        user: user,
                        data: data,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.edit_rounded),
                label: const Text(
                  'Edit Profil',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),

            // ======================================================
            // SUPER ADMIN
            // ======================================================

            if (isSuperAdmin && isActive) ...[
              const SizedBox(height: 28),

              _buildSectionTitle('Administrator'),

              const SizedBox(height: 12),

              _buildMenuCard(
                icon: Icons.admin_panel_settings_rounded,
                title: 'Dashboard Super Admin',
                subtitle:
                    'Kelola pengguna, role, dan pendaftaran',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SuperAdminPage(),
                    ),
                  );
                },
              ),
            ],

            const SizedBox(height: 28),

            // ======================================================
            // INFORMASI AKUN
            // ======================================================

            _buildSectionTitle('Informasi Akun'),

            const SizedBox(height: 12),

            _buildInfoCard(
              icon: Icons.person_outline_rounded,
              title: 'Nama',
              value: displayName,
            ),

            const SizedBox(height: 10),

            _buildInfoCard(
              icon: Icons.email_outlined,
              title: 'Email',
              value: email,
            ),

            const SizedBox(height: 10),

            _buildInfoCard(
              icon: Icons.phone_outlined,
              title: 'Nomor Telepon',
              value: phone.isNotEmpty ? phone : 'Belum diisi',
            ),

            const SizedBox(height: 10),

            _buildInfoCard(
              icon: Icons.badge_outlined,
              title: 'NIK',
              value: nik.isNotEmpty ? nik : 'Belum diisi',
            ),

            const SizedBox(height: 10),

            _buildInfoCard(
              icon: Icons.location_on_outlined,
              title: 'Alamat',
              value:
                  address.isNotEmpty ? address : 'Belum diisi',
            ),

            const SizedBox(height: 10),

            _buildInfoCard(
              icon: Icons.wc_outlined,
              title: 'Jenis Kelamin',
              value:
                  gender.isNotEmpty ? gender : 'Belum diisi',
            ),

            const SizedBox(height: 10),

            _buildInfoCard(
              icon: Icons.cake_outlined,
              title: 'Tanggal Lahir',
              value: birthDate.isNotEmpty
                  ? birthDate
                  : 'Belum diisi',
            ),

            const SizedBox(height: 10),

            _buildInfoCard(
              icon: Icons.badge_outlined,
              title: 'Role',
              value: roleName,
            ),

            const SizedBox(height: 10),

            _buildInfoCard(
              icon: Icons.verified_user_outlined,
              title: 'Status Akun',
              value: statusName,
            ),

            const SizedBox(height: 28),

            // ======================================================
            // LAYANAN
            // ======================================================

            _buildCitizenServices(context),

            const SizedBox(height: 28),

            _buildLogoutButton(
              context,
              authService,
            ),

            const SizedBox(height: 25),

            const Text(
              'RuangWarga',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF94A3B8),
              ),
            ),

            const SizedBox(height: 4),

            const Text(
              'Layanan Publik Dalam Satu Aplikasi',
              style: TextStyle(
                fontSize: 10,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================================================================
  // LAYANAN
  // ================================================================

  Widget _buildCitizenServices(BuildContext context) {
    return Column(
      children: [
        _buildSectionTitle('Layanan Saya'),

        const SizedBox(height: 12),

        _buildMenuCard(
          icon: Icons.calendar_month_outlined,
          title: 'Janji Saya',
          subtitle: 'Lihat janji dan jadwal layanan',
          onTap: () {
            _showMessage(
              context,
              'Menu Janji Saya dapat dibuka dari tab Janji.',
            );
          },
        ),

        const SizedBox(height: 10),

        _buildMenuCard(
          icon: Icons.description_outlined,
          title: 'Dokumen Saya',
          subtitle: 'Lihat status pengajuan dokumen',
          onTap: () {
            _showMessage(
              context,
              'Menu Dokumen Saya dapat dibuka dari tab Dokumen.',
            );
          },
        ),

        const SizedBox(height: 10),

        _buildMenuCard(
          icon: Icons.history_rounded,
          title: 'Riwayat Layanan',
          subtitle: 'Lihat aktivitas layanan kamu',
          onTap: () {
            _showMessage(
              context,
              'Riwayat layanan akan mengikuti aktivitas akun kamu.',
            );
          },
        ),
      ],
    );
  }

  // ================================================================
  // ROLE
  // ================================================================

  String _getRoleName(String role) {
    switch (role) {
      case 'super_admin':
        return 'Super Admin';
      case 'admin':
        return 'Admin';
      case 'dukcapil':
        return 'Dukcapil';
      case 'police':
        return 'Kepolisian';
      case 'doctor':
        return 'Dokter';
      case 'hospital_admin':
        return 'Admin Rumah Sakit';
      case 'village_officer':
        return 'Perangkat Desa';
      case 'district_officer':
        return 'Perangkat Kecamatan';
      case 'citizen':
        return 'Akun Masyarakat';
      case '':
        return 'Role Belum Ditentukan';
      default:
        return 'Role Belum Ditentukan';
    }
  }

  // ================================================================
  // STATUS
  // ================================================================

  String _getStatusName(String status) {
    switch (status) {
      case 'active':
        return 'Akun Aktif';
      case 'pending':
        return 'Menunggu Verifikasi';
      case 'rejected':
        return 'Akun Ditolak';
      case 'suspended':
        return 'Akun Ditangguhkan';
      case '':
        return 'Status Belum Ditentukan';
      default:
        return 'Status Belum Ditentukan';
    }
  }

  // ================================================================
  // AVATAR
  // ================================================================

  Widget _buildAvatar(String initial) {
    return Container(
      width: 95,
      height: 95,
      decoration: const BoxDecoration(
        color: Color(0xFF2563EB),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 38,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ================================================================
  // BADGE
  // ================================================================

  Widget _buildBadge({
    required IconData icon,
    required String text,
    required Color backgroundColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15,
            color: textColor,
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  // ================================================================
  // STATUS BADGE
  // ================================================================

  Widget _buildStatusBadge(
    String statusName,
    bool isActive,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: isActive
            ? const Color(0xFFDCFCE7)
            : const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        statusName,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: isActive
              ? const Color(0xFF15803D)
              : const Color(0xFFB45309),
        ),
      ),
    );
  }

  // ================================================================
  // FEATURE CARD
  // ================================================================

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF2563EB),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================================================================
  // SECTION TITLE
  // ================================================================

  Widget _buildSectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF0F172A),
        ),
      ),
    );
  }

  // ================================================================
  // INFO CARD
  // ================================================================

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF475569),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================================================================
  // MENU CARD
  // ================================================================

  Widget _buildMenuCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFE2E8F0),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFF2563EB),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: Color(0xFF94A3B8),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ================================================================
  // LOGOUT
  // ================================================================

  Widget _buildLogoutButton(
    BuildContext context,
    AuthService authService,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: () {
          _showLogoutDialog(
            context,
            authService,
          );
        },
        icon: const Icon(Icons.logout_rounded),
        label: const Text(
          'Logout',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFDC2626),
          side: const BorderSide(
            color: Color(0xFFFCA5A5),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  // ================================================================
  // FIRESTORE ERROR
  // ================================================================

  Widget _buildFirestoreError(
    BuildContext context,
    String uid,
    String error,
  ) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Profile',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 60,
                color: Color(0xFFDC2626),
              ),
              const SizedBox(height: 15),
              const Text(
                'Gagal membaca data profile',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Firestore menolak akses ke data profile.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFE2E8F0),
                  ),
                ),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'UID akun yang sedang login:',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 5),
                    SelectableText(
                      uid,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Error:',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 5),
                    SelectableText(
                      error,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ================================================================
  // LOGOUT DIALOG
  // ================================================================

  void _showLogoutDialog(
    BuildContext context,
    AuthService authService,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Logout',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Apakah kamu yakin ingin logout dari akun RuangWarga?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);

                await authService.logout();

                if (!context.mounted) return;

                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Berhasil logout.',
                      ),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
              ),
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );
  }

  // ================================================================
  // MESSAGE
  // ================================================================

  void _showMessage(
    BuildContext context,
    String message,
  ) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}

// ====================================================================
// EDIT PROFILE PAGE
// ====================================================================

class EditProfilePage extends StatefulWidget {
  final User user;
  final Map<String, dynamic> data;

  const EditProfilePage({
    super.key,
    required this.user,
    required this.data,
  });

  @override
  State<EditProfilePage> createState() =>
      _EditProfilePageState();
}

class _EditProfilePageState
    extends State<EditProfilePage> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _nikController;
  late final TextEditingController _addressController;
  late final TextEditingController _birthDateController;

  String _gender = '';

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: (widget.data['name'] ?? '').toString(),
    );

    _phoneController = TextEditingController(
      text: (widget.data['phone'] ??
              widget.data['phoneNumber'] ??
              widget.data['nomorTelepon'] ??
              '')
          .toString(),
    );

    _nikController = TextEditingController(
      text: (widget.data['nik'] ?? '').toString(),
    );

    _addressController = TextEditingController(
      text: (widget.data['address'] ??
              widget.data['alamat'] ??
              '')
          .toString(),
    );

    _birthDateController = TextEditingController(
      text: (widget.data['birthDate'] ??
              widget.data['tanggalLahir'] ??
              '')
          .toString(),
    );

    _gender = (widget.data['gender'] ??
            widget.data['jenisKelamin'] ??
            '')
        .toString();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _nikController.dispose();
    _addressController.dispose();
    _birthDateController.dispose();

    super.dispose();
  }

  // ================================================================
  // SAVE PROFILE
  // ================================================================

  Future<void> _saveProfile() async {
    if (_isSaving) {
      return;
    }

    final String name =
        _nameController.text.trim();

    final String phone =
        _phoneController.text.trim();

    final String nik =
        _nikController.text.trim();

    final String address =
        _addressController.text.trim();

    final String birthDate =
        _birthDateController.text.trim();

    if (name.isEmpty) {
      _showError('Nama tidak boleh kosong.');
      return;
    }

    if (phone.isNotEmpty &&
        phone.length < 10) {
      _showError(
        'Nomor telepon tidak valid.',
      );
      return;
    }

    if (nik.isNotEmpty &&
        nik.length != 16) {
      _showError(
        'NIK harus terdiri dari 16 digit.',
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final DocumentReference<Map<String, dynamic>>
          userReference = FirebaseFirestore
              .instance
              .collection('users')
              .doc(widget.user.uid);

      await userReference.update({
        'name': name,
        'phone': phone,
        'nik': nik,
        'address': address,
        'gender': _gender,
        'birthDate': birthDate,
        'updatedAt':
            FieldValue.serverTimestamp(),
      });

      // Update displayName Firebase Auth juga
      // supaya data nama tetap sinkron.
      if (widget.user.displayName != name) {
        try {
          await widget.user.updateDisplayName(name);
          await widget.user.reload();
        } catch (e) {
          debugPrint(
            'Gagal update displayName Firebase Auth: $e',
          );
        }
      }

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Profil berhasil diperbarui.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );

      Navigator.pop(context);
    } on FirebaseException catch (e) {
      debugPrint(
        'Gagal update profile: ${e.code}',
      );

      if (mounted) {
        _showError(
          'Gagal menyimpan profil: ${e.message ?? e.code}',
        );
      }
    } catch (e) {
      debugPrint(
        'Gagal update profile: $e',
      );

      if (mounted) {
        _showError(
          'Terjadi kesalahan saat menyimpan profil.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  // ================================================================
  // DATE PICKER
  // ================================================================

  Future<void> _selectBirthDate() async {
    DateTime initialDate = DateTime(2000);

    final String current =
        _birthDateController.text.trim();

    if (current.isNotEmpty) {
      try {
        final List<String> parts =
            current.split('-');

        if (parts.length == 3) {
          initialDate = DateTime(
            int.parse(parts[0]),
            int.parse(parts[1]),
            int.parse(parts[2]),
          );
        }
      } catch (_) {}
    }

    final DateTime now = DateTime.now();

    final DateTime? selected =
        await showDatePicker(
      context: context,
      initialDate: initialDate.isAfter(now)
          ? now
          : initialDate,
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Pilih tanggal lahir',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );

    if (selected == null) {
      return;
    }

    final String month =
        selected.month.toString().padLeft(2, '0');

    final String day =
        selected.day.toString().padLeft(2, '0');

    _birthDateController.text =
        '${selected.year}-$month-$day';
  }

  // ================================================================
  // ERROR
  // ================================================================

  void _showError(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // ================================================================
  // TEXT FIELD
  // ================================================================

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    bool readOnly = false,
    VoidCallback? onTap,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      readOnly: readOnly,
      onTap: onTap,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(
          icon,
          color: const Color(0xFF64748B),
        ),
        suffixIcon: readOnly
            ? const Icon(
                Icons.calendar_month_rounded,
                color: Color(0xFF2563EB),
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        labelStyle: const TextStyle(
          color: Color(0xFF64748B),
        ),
        hintStyle: const TextStyle(
          color: Color(0xFF94A3B8),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color(0xFFE2E8F0),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color(0xFFE2E8F0),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color(0xFF2563EB),
            width: 1.5,
          ),
        ),
      ),
    );
  }

  // ================================================================
  // GENDER
  // ================================================================

  Widget _buildGenderDropdown() {
    return DropdownButtonFormField<String>(
      initialValue:
          _gender.isEmpty ? null : _gender,
      decoration: InputDecoration(
        labelText: 'Jenis Kelamin',
        prefixIcon: const Icon(
          Icons.wc_outlined,
          color: Color(0xFF64748B),
        ),
        filled: true,
        fillColor: Colors.white,
        labelStyle: const TextStyle(
          color: Color(0xFF64748B),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color(0xFFE2E8F0),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color(0xFFE2E8F0),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color(0xFF2563EB),
            width: 1.5,
          ),
        ),
      ),
      items: const [
        DropdownMenuItem(
          value: 'Laki-laki',
          child: Text('Laki-laki'),
        ),
        DropdownMenuItem(
          value: 'Perempuan',
          child: Text('Perempuan'),
        ),
      ],
      onChanged: (String? value) {
        setState(() {
          _gender = value ?? '';
        });
      },
    );
  }

  // ================================================================
  // BUILD
  // ================================================================

  @override
  Widget build(BuildContext context) {
    final String displayName =
        _nameController.text.trim().isNotEmpty
            ? _nameController.text.trim()
            : 'Pengguna RuangWarga';

    final String initial = displayName.isNotEmpty
        ? displayName.substring(0, 1).toUpperCase()
        : 'P';

    final String email =
        (widget.data['email'] ??
                widget.user.email ??
                '-')
            .toString();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: _isSaving
              ? null
              : () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: Color(0xFF0F172A),
          ),
        ),
        title: const Text(
          'Edit Profil',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            20,
            20,
            20,
            30,
          ),
          child: Column(
            children: [
              // ====================================================
              // HEADER
              // ====================================================

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF2563EB),
                      Color(0xFF1D4ED8),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color: Colors.white
                            .withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Edit Profil Kamu',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            email,
                            maxLines: 1,
                            overflow:
                                TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white
                                  .withValues(alpha: 0.78),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // ====================================================
              // DATA PRIBADI
              // ====================================================

              Align(
                alignment: Alignment.centerLeft,
                child: const Text(
                  'Data Pribadi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),

              const SizedBox(height: 7),

              Align(
                alignment: Alignment.centerLeft,
                child: const Text(
                  'Lengkapi informasi agar layanan RuangWarga '
                  'dapat digunakan dengan lebih baik.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                    height: 1.4,
                  ),
                ),
              ),

              const SizedBox(height: 18),

              _buildTextField(
                controller: _nameController,
                label: 'Nama Lengkap',
                hint: 'Masukkan nama lengkap',
                icon: Icons.person_outline_rounded,
                keyboardType: TextInputType.name,
              ),

              const SizedBox(height: 14),

              _buildTextField(
                controller: _phoneController,
                label: 'Nomor Telepon',
                hint: 'Contoh: 081234567890',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
              ),

              const SizedBox(height: 14),

              _buildTextField(
                controller: _nikController,
                label: 'NIK',
                hint: 'Masukkan 16 digit NIK',
                icon: Icons.badge_outlined,
                keyboardType: TextInputType.number,
              ),

              const SizedBox(height: 14),

              _buildGenderDropdown(),

              const SizedBox(height: 14),

              _buildTextField(
                controller: _birthDateController,
                label: 'Tanggal Lahir',
                hint: 'Pilih tanggal lahir',
                icon: Icons.cake_outlined,
                readOnly: true,
                onTap: _selectBirthDate,
              ),

              const SizedBox(height: 14),

              _buildTextField(
                controller: _addressController,
                label: 'Alamat',
                hint: 'Masukkan alamat lengkap',
                icon: Icons.location_on_outlined,
                keyboardType:
                    TextInputType.streetAddress,
                maxLines: 3,
              ),

              const SizedBox(height: 25),

              // ====================================================
              // EMAIL
              // ====================================================

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFE2E8F0),
                  ),
                ),
                child: Row(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.email_outlined,
                      color: Color(0xFF64748B),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Email',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            email,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Email akun tidak diubah dari halaman ini.',
                            style: TextStyle(
                              fontSize: 10,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // ====================================================
              // SAVE
              // ====================================================

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed:
                      _isSaving ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        const Color(0xFF93C5FD),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(15),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child:
                              CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.save_rounded,
                            ),
                            SizedBox(width: 9),
                            Text(
                              'Simpan Perubahan',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Perubahan akan langsung tersimpan ke akun RuangWarga.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}