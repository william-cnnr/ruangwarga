import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'staff_management_page.dart';
import 'institution_management_page.dart';

class SuperAdminPage extends StatefulWidget {
  const SuperAdminPage({super.key});

  @override
  State<SuperAdminPage> createState() => _SuperAdminPageState();
}

class _SuperAdminPageState extends State<SuperAdminPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  int _selectedMenu = 0;

  bool _checkingAccess = true;
  bool _hasAccess = false;

  // USER FILTER
  String _searchQuery = '';
  String _selectedRole = 'Semua';
  String _selectedStatus = 'Semua';

  // REPORT FILTER
  String _reportSearchQuery = '';
  String _selectedReportStatus = 'Semua';

  final List<String> _menuTitles = [
    'Dashboard',
    'Pengguna',
    'Verifikasi',
    'Laporan',
    'Layanan',
    'Pengaturan',
  ];

  final List<IconData> _menuIcons = [
    Icons.dashboard_rounded,
    Icons.people_alt_rounded,
    Icons.verified_user_rounded,
    Icons.assignment_rounded,
    Icons.miscellaneous_services_rounded,
    Icons.settings_rounded,
  ];

  final List<String> _roles = [
    'Semua',
    'citizen',
    'admin',
    'staff', // Ditambahkan di sini agar 'staff' valid di Dropdown
    'dukcapil',
    'police',
    'doctor',
    'hospital_admin',
    'village_officer',
    'district_officer',
    'super_admin',
  ];

  final List<String> _statuses = [
    'Semua',
    'active',
    'pending',
    'inactive',
    'rejected',
    'suspended',
  ];

  final List<String> _reportStatuses = [
    'Semua',
    'pending',
    'diproses',
    'ditindaklanjuti',
    'selesai',
    'ditolak',
  ];

  @override
  void initState() {
    super.initState();
    _checkAccess();
  }

  // ============================================================
  // ACCESS
  // ============================================================

  Future<void> _checkAccess() async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        if (!mounted) return;

        setState(() {
          _checkingAccess = false;
          _hasAccess = false;
        });
        return;
      }

      final doc = await _firestore.collection('users').doc(user.uid).get();

      if (!doc.exists) {
        if (!mounted) return;

        setState(() {
          _checkingAccess = false;
          _hasAccess = false;
        });
        return;
      }

      final data = doc.data() ?? {};

      final role = (data['role'] ?? '').toString();
      final status = (data['status'] ?? 'active').toString();

      if (!mounted) return;

      setState(() {
        _checkingAccess = false;
        _hasAccess =
            role == 'super_admin' &&
            (status == 'active' || status.isEmpty);
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _checkingAccess = false;
        _hasAccess = false;
      });
    }
  }

  // ============================================================
  // DATA HELPERS
  // ============================================================

  String _getName(Map<String, dynamic> data) {
    return (data['name'] ??
            data['nama'] ??
            data['displayName'] ??
            data['fullName'] ??
            data['nama_lengkap'] ??
            'Tanpa Nama')
        .toString();
  }

  String _getEmail(Map<String, dynamic> data) {
    return (data['email'] ?? data['emailAddress'] ?? '-').toString();
  }

  String _getPhone(Map<String, dynamic> data) {
    return (data['phone'] ??
            data['phoneNumber'] ??
            data['nomorTelepon'] ??
            data['nomor_telepon'] ??
            data['telephone'] ??
            data['telp'] ??
            '-')
        .toString();
  }

  String _getRole(Map<String, dynamic> data) {
    return (data['role'] ?? 'citizen').toString();
  }

  String _getStatus(Map<String, dynamic> data) {
    return (data['status'] ?? 'active').toString();
  }

  String _formatRole(String role) {
    switch (role) {
      case 'citizen':
        return 'Masyarakat';
      case 'admin':
        return 'Admin';
      case 'staff':
        return 'Staff'; // Format teks untuk role staff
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
      case 'super_admin':
        return 'Super Admin';
      default:
        return role;
    }
  }

  String _formatStatus(String status) {
    switch (status) {
      case 'active':
        return 'Aktif';
      case 'pending':
        return 'Menunggu';
      case 'inactive':
        return 'Tidak Aktif';
      case 'rejected':
        return 'Ditolak';
      case 'suspended':
        return 'Ditangguhkan';
      default:
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'active':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'inactive':
        return Colors.grey;
      case 'rejected':
        return Colors.red;
      case 'suspended':
        return Colors.deepOrange;
      default:
        return Colors.blueGrey;
    }
  }

  IconData _roleIcon(String role) {
    switch (role) {
      case 'citizen':
        return Icons.person_rounded;
      case 'admin':
        return Icons.admin_panel_settings_rounded;
      case 'staff':
        return Icons.badge_rounded; // Ikon untuk staff
      case 'dukcapil':
        return Icons.badge_rounded;
      case 'police':
        return Icons.local_police_rounded;
      case 'doctor':
        return Icons.medical_services_rounded;
      case 'hospital_admin':
        return Icons.local_hospital_rounded;
      case 'village_officer':
        return Icons.home_work_rounded;
      case 'district_officer':
        return Icons.account_balance_rounded;
      case 'super_admin':
        return Icons.security_rounded;
      default:
        return Icons.person_rounded;
    }
  }

  // ============================================================
  // REPORT HELPERS
  // ============================================================

  Future<void> _createReportNotification({
    required String userId,
    required String reportId,
    required String reportNumber,
    required String status,
    String response = '',
  }) async {
    if (userId.isEmpty) return;

    String title;
    String message;

    switch (status) {
      case 'diproses':
        title = 'Laporan sedang diproses';
        message = 'Laporan $reportNumber sedang diproses oleh petugas RuangWarga.';
        break;

      case 'ditindaklanjuti':
        title = 'Laporan ditindaklanjuti';
        message = 'Laporan $reportNumber sedang ditindaklanjuti oleh petugas.';
        break;

      case 'selesai':
        title = 'Laporan selesai';
        message = 'Laporan $reportNumber telah selesai ditangani oleh petugas.';
        break;

      case 'ditolak':
        title = 'Laporan ditolak';
        message = 'Laporan $reportNumber tidak dapat diproses oleh petugas.';
        break;

      case 'pending':
      default:
        title = 'Status laporan diperbarui';
        message = 'Status laporan $reportNumber telah diperbarui.';
        break;
    }

    if (response.trim().isNotEmpty) {
      message += ' Ada tanggapan baru dari petugas.';
    }

    await _firestore.collection('notifications').add({
      'userId': userId,
      'title': title,
      'message': message,
      'description': message,
      'type': 'report',
      'reportId': reportId,
      'reportNumber': reportNumber,
      'status': status,
      'isRead': false,
      'response': response.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  String _formatReportStatus(String status) {
    switch (status) {
      case 'pending':
        return 'Menunggu';
      case 'diproses':
        return 'Diproses';
      case 'ditindaklanjuti':
        return 'Ditindaklanjuti';
      case 'selesai':
        return 'Selesai';
      case 'ditolak':
        return 'Ditolak';
      default:
        return status.isEmpty ? 'Tidak Diketahui' : status;
    }
  }

  Color _reportStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'diproses':
        return Colors.blue;
      case 'ditindaklanjuti':
        return Colors.deepPurple;
      case 'selesai':
        return Colors.green;
      case 'ditolak':
        return Colors.red;
      default:
        return Colors.blueGrey;
    }
  }

  IconData _reportStatusIcon(String status) {
    switch (status) {
      case 'pending':
        return Icons.pending_actions_rounded;
      case 'diproses':
        return Icons.sync_rounded;
      case 'ditindaklanjuti':
        return Icons.handyman_rounded;
      case 'selesai':
        return Icons.check_circle_rounded;
      case 'ditolak':
        return Icons.cancel_rounded;
      default:
        return Icons.help_outline_rounded;
    }
  }

  String _getReportTitle(Map<String, dynamic> data) {
    return (data['title'] ?? data['judul'] ?? 'Tanpa Judul').toString();
  }

  String _getReportDescription(Map<String, dynamic> data) {
    return (data['description'] ?? data['deskripsi'] ?? '-').toString();
  }

  String _getReportNumber(Map<String, dynamic> data) {
    return (data['reportNumber'] ?? data['nomorLaporan'] ?? '-').toString();
  }

  String _getReportCategory(Map<String, dynamic> data) {
    return (data['category'] ?? data['kategori'] ?? 'Lainnya').toString();
  }

  String _getReportInstitution(Map<String, dynamic> data) {
    return (data['institutionName'] ??
            data['institution'] ??
            data['instansi'] ??
            'Pemerintahan')
        .toString();
  }

  String _getReportUserName(Map<String, dynamic> data) {
    return (data['userName'] ??
            data['namaPelapor'] ??
            data['name'] ??
            'Warga')
        .toString();
  }

  String _getReportUserEmail(Map<String, dynamic> data) {
    return (data['userEmail'] ??
            data['emailPelapor'] ??
            data['email'] ??
            '-')
        .toString();
  }

  String _getReportResponse(Map<String, dynamic> data) {
    return (data['response'] ?? data['tanggapan'] ?? '').toString();
  }

  String _getReportLocation(Map<String, dynamic> data) {
    return (data['location'] ?? data['lokasi'] ?? '').toString();
  }

  DateTime? _getTimestampDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return null;
  }

  String _formatDate(dynamic value) {
    final date = _getTimestampDate(value);

    if (date == null) {
      return '-';
    }

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    return '$day/$month/$year';
  }

  String _formatDateTime(dynamic value) {
    final date = _getTimestampDate(value);

    if (date == null) {
      return '-';
    }

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/$year • $hour:$minute';
  }

  // ============================================================
  // NAVIGATION
  // ============================================================

  void _selectMenu(
    int index, {
    bool closeDrawer = false,
  }) {
    setState(() {
      _selectedMenu = index;
    });

    if (closeDrawer && MediaQuery.of(context).size.width < 900) {
      Navigator.of(context).pop();
    }
  }

  // ============================================================
  // FIRESTORE USERS
  // ============================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> _usersStream() {
    return _firestore.collection('users').snapshots();
  }

  bool _matchesUser(Map<String, dynamic> data) {
    final name = _getName(data).toLowerCase();
    final email = _getEmail(data).toLowerCase();
    final phone = _getPhone(data).toLowerCase();
    final role = _getRole(data);
    final status = _getStatus(data);

    final query = _searchQuery.toLowerCase().trim();

    final matchesSearch = query.isEmpty ||
        name.contains(query) ||
        email.contains(query) ||
        phone.contains(query) ||
        role.toLowerCase().contains(query);

    final matchesRole =
        _selectedRole == 'Semua' || role == _selectedRole;

    final matchesStatus =
        _selectedStatus == 'Semua' || status == _selectedStatus;

    return matchesSearch && matchesRole && matchesStatus;
  }

  Future<void> _updateUserStatus(
    String uid,
    String status,
  ) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Status berhasil diubah menjadi ${_formatStatus(status)}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengubah status: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _updateUserRole(
    String uid,
    String role,
  ) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'role': role,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Role berhasil diubah menjadi ${_formatRole(role)}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengubah role: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteUser(
    String uid,
    String name,
  ) async {
    final currentUser = _auth.currentUser;

    if (currentUser?.uid == uid) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Akun Super Admin yang sedang digunakan tidak dapat dihapus.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Hapus Pengguna'),
          content: Text(
            'Apakah Anda yakin ingin menghapus akun "$name"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await _firestore.collection('users').doc(uid).delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pengguna berhasil dihapus.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus pengguna: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Keluar'),
          content: const Text(
            'Apakah Anda yakin ingin keluar dari akun Super Admin?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    await _auth.signOut();
  }

  // ============================================================
  // REPORT FIRESTORE
  // ============================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> _reportsStream() {
    return _firestore.collection('reports').snapshots();
  }

  bool _matchesReport(Map<String, dynamic> data) {
    final title = _getReportTitle(data).toLowerCase();
    final number = _getReportNumber(data).toLowerCase();
    final userName = _getReportUserName(data).toLowerCase();
    final category = _getReportCategory(data).toLowerCase();
    final institution = _getReportInstitution(data).toLowerCase();
    final status = (data['status'] ?? 'pending').toString();

    final query = _reportSearchQuery.toLowerCase().trim();

    final matchesSearch = query.isEmpty ||
        title.contains(query) ||
        number.contains(query) ||
        userName.contains(query) ||
        category.contains(query) ||
        institution.contains(query);

    final matchesStatus = _selectedReportStatus == 'Semua' ||
        status == _selectedReportStatus;

    return matchesSearch && matchesStatus;
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (_checkingAccess) {
      return const _LoadingPage();
    }

    if (!_hasAccess) {
      return const _AccessDeniedPage();
    }

    final isDesktop = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      drawer: !isDesktop
          ? Drawer(
              child: _buildSidebar(isDrawer: true),
            )
          : null,
      body: SafeArea(
        child: Row(
          children: [
            if (isDesktop)
              SizedBox(
                width: 245,
                child: _buildSidebar(),
              ),
            Expanded(
              child: Column(
                children: [
                  _buildTopBar(),
                  Expanded(
                    child: _buildContent(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // SIDEBAR
  // ============================================================

  Widget _buildSidebar({
    bool isDrawer = false,
  }) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF111827),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF2563EB),
                          Color(0xFF4F46E5),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.shield_rounded,
                      color: Colors.white,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'RuangWarga',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 1),
                        Text(
                          'SUPER ADMIN',
                          style: TextStyle(
                            color: Color(0xFF93C5FD),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 23),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  _sidebarLabel('MENU UTAMA'),
                  const SizedBox(height: 6),
                  for (int i = 0; i < _menuTitles.length; i++)
                    _sidebarItem(
                      index: i,
                      icon: _menuIcons[i],
                      title: _menuTitles[i],
                      onTap: () {
                        _selectMenu(
                          i,
                          closeDrawer: isDrawer,
                        );
                      },
                    ),
                  const SizedBox(height: 18),
                  _sidebarLabel('AKUN'),
                  const SizedBox(height: 6),
                  _sidebarItem(
                    index: -1,
                    icon: Icons.logout_rounded,
                    title: 'Keluar',
                    color: Colors.redAccent,
                    onTap: _logout,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 6, 11, 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 18,
                      backgroundColor: Color(0xFF2563EB),
                      child: Icon(
                        Icons.admin_panel_settings_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: StreamBuilder<
                          DocumentSnapshot<Map<String, dynamic>>>(
                        stream: _auth.currentUser == null
                            ? null
                            : _firestore
                                .collection('users')
                                .doc(_auth.currentUser!.uid)
                                .snapshots(),
                        builder: (context, snapshot) {
                          final data = snapshot.data?.data() ?? {};

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _getName(data),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Super Administrator',
                                style: TextStyle(
                                  color: Color(0xFF9CA3AF),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sidebarLabel(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 11),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF6B7280),
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _sidebarItem({
    required int index,
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    final selected = index >= 0 && _selectedMenu == index;
    final itemColor = color ?? Colors.white;

    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0xFF2563EB)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected
                      ? Colors.white
                      : itemColor.withValues(alpha: 0.72),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: selected
                          ? Colors.white
                          : itemColor.withValues(alpha: 0.80),
                      fontSize: 14,
                      fontWeight:
                          selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                if (selected)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // TOP BAR
  // ============================================================

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(
            color: Colors.grey.shade200,
          ),
        ),
      ),
      child: Row(
        children: [
          if (MediaQuery.of(context).size.width < 900)
            Builder(
              builder: (context) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: IconButton(
                    onPressed: () {
                      Scaffold.of(context).openDrawer();
                    },
                    icon: const Icon(
                      Icons.menu_rounded,
                      size: 24,
                    ),
                  ),
                );
              },
            ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _menuTitles[_selectedMenu],
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Kelola sistem RuangWarga',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Stack(
              children: [
                Center(
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: () {
                      _selectMenu(3);
                    },
                    icon: const Icon(
                      Icons.notifications_none_rounded,
                      size: 22,
                    ),
                  ),
                ),
                Positioned(
                  top: 9,
                  right: 9,
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _firestore
                        .collection('reports')
                        .where('status', isEqualTo: 'pending')
                        .snapshots(),
                    builder: (context, snapshot) {
                      final count = snapshot.data?.docs.length ?? 0;

                      if (count == 0) {
                        return const SizedBox.shrink();
                      }

                      return Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (MediaQuery.of(context).size.width >= 600)
            const Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Color(0xFFEFF6FF),
                  child: Icon(
                    Icons.security_rounded,
                    color: Color(0xFF2563EB),
                    size: 20,
                  ),
                ),
                SizedBox(width: 10),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Super Admin',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      'Administrator',
                      style: TextStyle(
                        color: Color(0xFF9CA3AF),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ============================================================
  // CONTENT
  // ============================================================

  Widget _buildContent() {
    switch (_selectedMenu) {
      case 0:
        return _buildDashboard();
      case 1:
        return _buildUserManagement();
      case 2:
        return _buildVerification();
      case 3:
        return _buildReports();
      case 4:
        return _buildServices();
      case 5:
        return _buildSettings();
      default:
        return _buildDashboard();
    }
  }

  // ============================================================
  // DASHBOARD
  // ============================================================

  Widget _buildDashboard() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _usersStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return _errorState(snapshot.error.toString());
        }

        final documents = snapshot.data?.docs ?? [];

        int total = documents.length;
        int active = 0;
        int pending = 0;
        int inactive = 0;
        int rejected = 0;

        final Map<String, int> roleCounts = {};

        for (final doc in documents) {
          final data = doc.data();

          final status = _getStatus(data);
          final role = _getRole(data);

          if (status == 'active') active++;
          if (status == 'pending') pending++;
          if (status == 'inactive') inactive++;
          if (status == 'rejected') rejected++;

          roleCounts[role] = (roleCounts[role] ?? 0) + 1;
        }

        return RefreshIndicator(
          onRefresh: _checkAccess,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildWelcomeCard(),
              const SizedBox(height: 20),
              _sectionTitle(
                'Ringkasan Sistem',
                'Statistik pengguna RuangWarga',
              ),
              const SizedBox(height: 12),
              _buildStatsGrid(
                total: total,
                active: active,
                pending: pending,
                inactive: inactive,
              ),
              const SizedBox(height: 24),
              _sectionTitle(
                'Aksi Cepat',
                'Akses fitur administrasi',
              ),
              const SizedBox(height: 12),
              _buildQuickActions(),
              const SizedBox(height: 24),
              _buildReportSummaryDashboard(),
              const SizedBox(height: 24),
              _buildAnalyticsSection(
                roleCounts,
                active,
                pending,
                inactive,
                rejected,
              ),
              const SizedBox(height: 24),
              _buildRecentUsers(documents),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWelcomeCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1D4ED8),
            Color(0xFF4F46E5),
          ],
        ),
        borderRadius: BorderRadius.circular(19),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.shield_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'SUPER ADMIN',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.9,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Selamat datang di\nRuangWarga 👋',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    height: 1.15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Pantau pengguna, laporan, dan layanan publik\ndari satu tempat.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (MediaQuery.of(context).size.width >= 550)
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.admin_panel_settings_rounded,
                color: Colors.white,
                size: 50,
              ),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // USER STATS
  // ============================================================

  Widget _buildStatsGrid({
    required int total,
    required int active,
    required int pending,
    required int inactive,
  }) {
    final stats = [
      (
        'Total Pengguna',
        total,
        Icons.people_alt_rounded,
        const Color(0xFF2563EB),
      ),
      (
        'Pengguna Aktif',
        active,
        Icons.check_circle_rounded,
        const Color(0xFF16A34A),
      ),
      (
        'Menunggu',
        pending,
        Icons.pending_actions_rounded,
        const Color(0xFFF59E0B),
      ),
      (
        'Tidak Aktif',
        inactive,
        Icons.person_off_rounded,
        const Color(0xFF64748B),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        int columns;

        if (constraints.maxWidth >= 1000) {
          columns = 4;
        } else if (constraints.maxWidth >= 600) {
          columns = 2;
        } else {
          columns = 1;
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: stats.length,
          gridDelegate:
              SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: columns == 1 ? 3.8 : 2.2,
          ),
          itemBuilder: (context, index) {
            final stat = stats[index];

            return _statCard(
              title: stat.$1,
              value: stat.$2.toString(),
              icon: stat.$3,
              color: stat.$4,
            );
          },
        );
      },
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // QUICK ACTION
  // ============================================================

  Widget _buildQuickActions() {
    final actions = [
      (
        'Kelola Pengguna',
        'Atur akun & role',
        Icons.people_alt_rounded,
        const Color(0xFF2563EB),
        1,
      ),
      (
        'Verifikasi',
        'Periksa akun baru',
        Icons.verified_user_rounded,
        const Color(0xFFF59E0B),
        2,
      ),
      (
        'Laporan',
        'Kelola laporan warga',
        Icons.assignment_rounded,
        const Color(0xFFDC2626),
        3,
      ),
      (
        'Layanan Publik',
        'Kelola layanan',
        Icons.miscellaneous_services_rounded,
        const Color(0xFF7C3AED),
        4,
      ),
      (
        'Pengaturan',
        'Konfigurasi sistem',
        Icons.settings_rounded,
        const Color(0xFF0F766E),
        5,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        int columns;

        if (constraints.maxWidth >= 1200) {
          columns = 5;
        } else if (constraints.maxWidth >= 800) {
          columns = 3;
        } else if (constraints.maxWidth >= 600) {
          columns = 2;
        } else {
          columns = 1;
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: actions.length,
          gridDelegate:
              SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: columns == 1 ? 4.0 : 2.2,
          ),
          itemBuilder: (context, index) {
            final action = actions[index];

            return _quickActionCard(
              title: action.$1,
              subtitle: action.$2,
              icon: action.$3,
              color: action.$4,
              onTap: () {
                _selectMenu(action.$5);
              },
            );
          },
        );
      },
    );
  }

  Widget _quickActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFE5E7EB),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF111827),
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF9CA3AF),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: Colors.grey.shade400,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // DASHBOARD REPORT SUMMARY
  // ============================================================

  Widget _buildReportSummaryDashboard() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _reportsStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const SizedBox.shrink();
        }

        final docs = snapshot.data?.docs ?? [];

        int pending = 0;
        int processing = 0;
        int followUp = 0;
        int finished = 0;
        int rejected = 0;

        for (final doc in docs) {
          final status =
              (doc.data()['status'] ?? 'pending').toString();

          switch (status) {
            case 'pending':
              pending++;
              break;
            case 'diproses':
              processing++;
              break;
            case 'ditindaklanjuti':
              followUp++;
              break;
            case 'selesai':
              finished++;
              break;
            case 'ditolak':
              rejected++;
              break;
          }
        }

        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: const Color(0xFFE5E7EB),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.assignment_rounded,
                      color: Color(0xFFDC2626),
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ringkasan Laporan',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Status laporan masyarakat',
                          style: TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => _selectMenu(3),
                    child: const Text('Lihat Semua'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _reportMiniStat(
                    'Total',
                    docs.length,
                    const Color(0xFF2563EB),
                  ),
                  _reportMiniStat(
                    'Menunggu',
                    pending,
                    Colors.orange,
                  ),
                  _reportMiniStat(
                    'Diproses',
                    processing,
                    Colors.blue,
                  ),
                  _reportMiniStat(
                    'Ditindaklanjuti',
                    followUp,
                    Colors.deepPurple,
                  ),
                  _reportMiniStat(
                    'Selesai',
                    finished,
                    Colors.green,
                  ),
                  _reportMiniStat(
                    'Ditolak',
                    rejected,
                    Colors.red,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _reportMiniStat(
    String title,
    int value,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.circle,
            size: 8,
            color: color,
          ),
          const SizedBox(width: 7),
          Text(
            '$title: ',
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            '$value',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // REPORT MANAGEMENT
  // ============================================================

  Widget _buildReports() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _reportsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return _errorState(snapshot.error.toString());
        }

        final documents = snapshot.data?.docs ?? [];

        final filtered = documents
            .where((doc) => _matchesReport(doc.data()))
            .toList();

        filtered.sort((a, b) {
          final aDate =
              _getTimestampDate(a.data()['createdAt']);
          final bDate =
              _getTimestampDate(b.data()['createdAt']);

          if (aDate == null && bDate == null) return 0;
          if (aDate == null) return 1;
          if (bDate == null) return -1;

          return bDate.compareTo(aDate);
        });

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sectionTitle(
              'Laporan Masyarakat',
              'Kelola laporan yang dikirim oleh warga',
            ),
            const SizedBox(height: 16),
            _buildReportStats(documents),
            const SizedBox(height: 16),
            _buildReportFilter(),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text(
                  'Daftar Laporan',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Text(
                    '${filtered.length}',
                    style: const TextStyle(
                      color: Color(0xFF2563EB),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (filtered.isEmpty)
              _emptyState(
                icon: Icons.assignment_outlined,
                title: 'Tidak ada laporan',
                subtitle:
                    'Belum ada laporan atau laporan tidak sesuai filter.',
              )
            else
              ...filtered.map(
                (doc) => _buildReportCard(
                  doc.id,
                  doc.data(),
                ),
              ),
            const SizedBox(height: 20),
          ],
        );
      },
    );
  }

  Widget _buildReportStats(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) {
    int total = documents.length;
    int pending = 0;
    int processing = 0;
    int followUp = 0;
    int finished = 0;
    int rejected = 0;

    for (final doc in documents) {
      final status =
          (doc.data()['status'] ?? 'pending').toString();

      switch (status) {
        case 'pending':
          pending++;
          break;
        case 'diproses':
          processing++;
          break;
        case 'ditindaklanjuti':
          followUp++;
          break;
        case 'selesai':
          finished++;
          break;
        case 'ditolak':
          rejected++;
          break;
      }
    }

    final stats = [
      (
        'Total',
        total,
        Icons.assignment_rounded,
        const Color(0xFF2563EB),
      ),
      (
        'Menunggu',
        pending,
        Icons.pending_actions_rounded,
        Colors.orange,
      ),
      (
        'Diproses',
        processing,
        Icons.sync_rounded,
        Colors.blue,
      ),
      (
        'Ditindaklanjuti',
        followUp,
        Icons.handyman_rounded,
        Colors.deepPurple,
      ),
      (
        'Selesai',
        finished,
        Icons.check_circle_rounded,
        Colors.green,
      ),
      (
        'Ditolak',
        rejected,
        Icons.cancel_rounded,
        Colors.red,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        int columns;

        if (constraints.maxWidth >= 1200) {
          columns = 6;
        } else if (constraints.maxWidth >= 850) {
          columns = 3;
        } else if (constraints.maxWidth >= 550) {
          columns = 2;
        } else {
          columns = 1;
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: stats.length,
          gridDelegate:
              SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: columns == 1 ? 4.2 : 1.45,
          ),
          itemBuilder: (context, index) {
            final item = stats[index];

            return Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFE5E7EB),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: item.$4.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      item.$3,
                      color: item.$4,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF6B7280),
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${item.$2}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildReportFilter() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 700;

          final search = TextField(
            style: const TextStyle(fontSize: 13),
            onChanged: (value) {
              setState(() {
                _reportSearchQuery = value;
              });
            },
            decoration: InputDecoration(
              hintText:
                  'Cari nomor, judul, pelapor, kategori...',
              hintStyle: const TextStyle(fontSize: 13),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
              ),
              filled: true,
              fillColor: const Color(0xFFF9FAFB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: BorderSide.none,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 12),
            ),
          );

          final status = DropdownButtonFormField<String>(
            initialValue: _selectedReportStatus,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF111827),
            ),
            decoration: InputDecoration(
              labelText: 'Status Laporan',
              labelStyle: const TextStyle(fontSize: 12),
              filled: true,
              fillColor: const Color(0xFFF9FAFB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: BorderSide.none,
              ),
            ),
            items: _reportStatuses.map((status) {
              return DropdownMenuItem(
                value: status,
                child: Text(
                  status == 'Semua'
                      ? 'Semua Status'
                      : _formatReportStatus(status),
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                _selectedReportStatus = value;
              });
            },
          );

          if (compact) {
            return Column(
              children: [
                search,
                const SizedBox(height: 12),
                status,
              ],
            );
          }

          return Row(
            children: [
              Expanded(
                flex: 2,
                child: search,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: status,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildReportCard(
    String reportId,
    Map<String, dynamic> data,
  ) {
    final title = _getReportTitle(data);
    final number = _getReportNumber(data);
    final category = _getReportCategory(data);
    final institution = _getReportInstitution(data);
    final userName = _getReportUserName(data);
    final status = (data['status'] ?? 'pending').toString();
    final statusColor = _reportStatusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 700;

          final info = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  _reportStatusIcon(status),
                  color: statusColor,
                  size: 24,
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
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      number,
                      style: const TextStyle(
                        color: Color(0xFF2563EB),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _badge(
                          category,
                          const Color(0xFF7C3AED),
                        ),
                        _badge(
                          institution,
                          const Color(0xFF0F766E),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );

          final rightInfo = Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(
                  _formatReportStatus(status),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _formatDate(data['createdAt']),
                style: const TextStyle(
                  color: Color(0xFF9CA3AF),
                  fontSize: 10,
                ),
              ),
            ],
          );

          final userInfo = Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                const Icon(
                  Icons.person_outline_rounded,
                  size: 17,
                  color: Color(0xFF9CA3AF),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Pelapor: $userName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF6B7280),
                      fontSize: 11,
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 13,
                  color: Color(0xFF9CA3AF),
                ),
              ],
            ),
          );

          if (compact) {
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _showReportDetail(
                reportId,
                data,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Expanded(child: info),
                      const SizedBox(width: 8),
                      rightInfo,
                    ],
                  ),
                  userInfo,
                ],
              ),
            );
          }

          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _showReportDetail(
              reportId,
              data,
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: info,
                ),
                const SizedBox(width: 15),
                rightInfo,
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF9CA3AF),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // REPORT DETAIL
  // ============================================================

  Future<void> _showReportDetail(
    String reportId,
    Map<String, dynamic> data,
  ) async {
    final responseController = TextEditingController(
      text: _getReportResponse(data),
    );

    String selectedStatus =
        (data['status'] ?? 'pending').toString();

    final userId = (data['userId'] ?? data['uid'] ?? '').toString();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final title = _getReportTitle(data);
            final number = _getReportNumber(data);
            final description =
                _getReportDescription(data);
            final category =
                _getReportCategory(data);
            final institution =
                _getReportInstitution(data);
            final userName =
                _getReportUserName(data);
            final userEmail =
                _getReportUserEmail(data);
            final location =
                _getReportLocation(data);

            final statusColor =
                _reportStatusColor(selectedStatus);

            Future<void> handleSave() async {
              final oldStatus = data['status']?.toString() ?? 'pending';
              final oldResponse = data['response']?.toString() ?? '';
              final responseText = responseController.text.trim();

              try {
                await _firestore.collection('reports').doc(reportId).update({
                  'status': selectedStatus,
                  'response': responseText,
                  'updatedAt': FieldValue.serverTimestamp(),
                });

                if (oldStatus != selectedStatus || oldResponse != responseText) {
                  await _createReportNotification(
                    userId: userId,
                    reportId: reportId,
                    reportNumber: number,
                    status: selectedStatus,
                    response: responseText,
                  );
                  data['status'] = selectedStatus;
                  data['response'] = responseText;
                }

                if (mounted) {
                  setSheetState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Perubahan status dan tanggapan berhasil disimpan.'),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal menyimpan perubahan: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            }

            return Container(
              height: MediaQuery.of(context).size.height *
                  0.90,
              decoration: const BoxDecoration(
                color: Color(0xFFF5F7FB),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(25),
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    Container(
                      width: 45,
                      height: 5,
                      margin: const EdgeInsets.symmetric(
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD1D5DB),
                        borderRadius:
                            BorderRadius.circular(10),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        18,
                        0,
                        12,
                        12,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: statusColor.withValues(
                                alpha: 0.10,
                              ),
                              borderRadius:
                                  BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.assignment_rounded,
                              color: statusColor,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Detail Laporan',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () =>
                                Navigator.pop(sheetContext),
                            icon: const Icon(
                              Icons.close_rounded,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(
                          18,
                          4,
                          18,
                          25,
                        ),
                        children: [
                          _reportDetailHeader(
                            title,
                            number,
                            selectedStatus,
                          ),
                          const SizedBox(height: 14),
                          _reportInformationCard(
                            userName: userName,
                            userEmail: userEmail,
                            category: category,
                            institution: institution,
                            location: location,
                            createdAt:
                                data['createdAt'],
                          ),
                          const SizedBox(height: 14),
                          _reportContentCard(
                            title: title,
                            description: description,
                          ),
                          const SizedBox(height: 14),
                          _reportTimeline(
                            selectedStatus,
                          ),
                          const SizedBox(height: 14),
                          _reportResponseCard(
                            responseController,
                          ),
                          const SizedBox(height: 14),
                          _reportActionCard(
                            selectedStatus:
                                selectedStatus,
                            statusColor: statusColor,
                            onStatusChanged: (value) {
                              setSheetState(() {
                                selectedStatus = value;
                              });
                            },
                            onSaveStatus: handleSave,
                            onSaveResponse: handleSave,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    responseController.dispose();
  }

  Widget _reportDetailHeader(
    String title,
    String number,
    String status,
  ) {
    final color = _reportStatusColor(status);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1D4ED8),
            Color(0xFF4F46E5),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _formatReportStatus(status),
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reportInformationCard({
    required String userName,
    required String userEmail,
    required String category,
    required String institution,
    required String location,
    required dynamic createdAt,
  }) {
    return _reportPanel(
      title: 'Informasi Laporan',
      icon: Icons.info_outline_rounded,
      child: Column(
        children: [
          _reportInfoRow(
            Icons.person_outline_rounded,
            'Pelapor',
            userName,
          ),
          _reportInfoRow(
            Icons.email_outlined,
            'Email',
            userEmail,
          ),
          _reportInfoRow(
            Icons.category_outlined,
            'Kategori',
            category,
          ),
          _reportInfoRow(
            Icons.account_balance_outlined,
            'Instansi',
            institution,
          ),
          _reportInfoRow(
            Icons.location_on_outlined,
            'Lokasi',
            location.isEmpty ? 'Tidak tersedia' : location,
          ),
          _reportInfoRow(
            Icons.calendar_today_outlined,
            'Dibuat',
            _formatDateTime(createdAt),
          ),
        ],
      ),
    );
  }

  Widget _reportInfoRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 18,
            color: const Color(0xFF6B7280),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 75,
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Color(0xFF111827),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reportContentCard({
    required String title,
    required String description,
  }) {
    return _reportPanel(
      title: 'Isi Laporan',
      icon: Icons.description_outlined,
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              color: Color(0xFF4B5563),
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _reportTimeline(String status) {
    final steps = [
      ('pending', 'Menunggu', Icons.pending_actions_rounded),
      ('diproses', 'Diproses', Icons.sync_rounded),
      (
        'ditindaklanjuti',
        'Ditindaklanjuti',
        Icons.handyman_rounded,
      ),
      ('selesai', 'Selesai', Icons.check_circle_rounded),
    ];

    final currentIndex =
        steps.indexWhere((step) => step.$1 == status);

    return _reportPanel(
      title: 'Perjalanan Laporan',
      icon: Icons.timeline_rounded,
      child: Column(
        children: [
          ...List.generate(
            steps.length,
            (index) {
              final step = steps[index];
              final completed =
                  currentIndex >= index &&
                  currentIndex != -1;

              final active =
                  status == step.$1;

              final color = completed
                  ? _reportStatusColor(step.$1)
                  : const Color(0xFFD1D5DB);

              return Row(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color.withValues(
                            alpha: 0.10,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          step.$3,
                          color: color,
                          size: 17,
                        ),
                      ),
                      if (index != steps.length - 1)
                        Container(
                          width: 2,
                          height: 25,
                          color: completed
                              ? color.withValues(alpha: 0.35)
                              : const Color(0xFFE5E7EB),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(
                        top: 8,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              step.$2,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: active
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                color: active
                                    ? color
                                    : const Color(0xFF6B7280),
                              ),
                            ),
                          ),
                          if (active)
                            Container(
                              padding:
                                  const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    color.withValues(alpha: 0.10),
                                borderRadius:
                                    BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Saat ini',
                                style: TextStyle(
                                  color: color,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          if (status == 'ditolak')
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.cancel_outlined,
                    color: Colors.red,
                    size: 19,
                  ),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Laporan ini ditolak.',
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _reportResponseCard(
    TextEditingController controller,
  ) {
    return _reportPanel(
      title: 'Tanggapan Petugas',
      icon: Icons.chat_bubble_outline_rounded,
      child: TextField(
        controller: controller,
        maxLines: 5,
        minLines: 3,
        decoration: InputDecoration(
          hintText:
              'Tuliskan tanggapan atau informasi kepada warga...',
          hintStyle: const TextStyle(
            color: Color(0xFF9CA3AF),
            fontSize: 12,
          ),
          filled: true,
          fillColor: const Color(0xFFF9FAFB),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _reportActionCard({
    required String selectedStatus,
    required Color statusColor,
    required ValueChanged<String> onStatusChanged,
    required VoidCallback onSaveStatus,
    required VoidCallback onSaveResponse,
  }) {
    return _reportPanel(
      title: 'Tindakan Admin',
      icon: Icons.admin_panel_settings_outlined,
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Text(
            'Ubah status laporan',
            style: TextStyle(
              color: Color(0xFF6B7280),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _reportStatuses
                    .contains(selectedStatus)
                ? selectedStatus
                : 'pending',
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFFF9FAFB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            items: _reportStatuses
                .where((item) => item != 'Semua')
                .map(
                  (status) => DropdownMenuItem(
                    value: status,
                    child: Row(
                      children: [
                        Icon(
                          _reportStatusIcon(status),
                          color: _reportStatusColor(status),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatReportStatus(status),
                          style: TextStyle(
                            color:
                                _reportStatusColor(status),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                onStatusChanged(value);
              }
            },
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onSaveStatus,
              icon: const Icon(
                Icons.save_rounded,
                size: 18,
              ),
              label: const Text(
                'Simpan Status & Tanggapan',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: statusColor,
                padding: const EdgeInsets.symmetric(
                  vertical: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reportPanel({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFF2563EB),
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  // ============================================================
  // ANALYTICS
  // ============================================================

  Widget _buildAnalyticsSection(
    Map<String, int> roleCounts,
    int active,
    int pending,
    int inactive,
    int rejected,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 800;

        final roleCard =
            _buildRoleDistribution(roleCounts);

        final statusCard =
            _buildStatusDistribution(
          active,
          pending,
          inactive,
          rejected,
        );

        if (wide) {
          return Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Expanded(child: roleCard),
              const SizedBox(width: 12),
              Expanded(child: statusCard),
            ],
          );
        }

        return Column(
          children: [
            roleCard,
            const SizedBox(height: 12),
            statusCard,
          ],
        );
      },
    );
  }

  Widget _buildRoleDistribution(
    Map<String, int> roleCounts,
  ) {
    final sorted = roleCounts.entries.toList()
      ..sort(
        (a, b) => b.value.compareTo(a.value),
      );

    return _analyticsCard(
      title: 'Distribusi Role',
      icon: Icons.groups_rounded,
      child: sorted.isEmpty
          ? _emptySmall('Belum ada data pengguna.')
          : Column(
              children: sorted.take(6).map((entry) {
                return Padding(
                  padding:
                      const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFFEFF6FF),
                          borderRadius:
                              BorderRadius.circular(10),
                        ),
                        child: Icon(
                          _roleIcon(entry.key),
                          color:
                              const Color(0xFF2563EB),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _formatRole(entry.key),
                          style: const TextStyle(
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Text(
                        entry.value.toString(),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildStatusDistribution(
    int active,
    int pending,
    int inactive,
    int rejected,
  ) {
    final statuses = [
      ('Aktif', active, Colors.green),
      ('Menunggu', pending, Colors.orange),
      ('Tidak Aktif', inactive, Colors.grey),
      ('Ditolak', rejected, Colors.red),
    ];

    return _analyticsCard(
      title: 'Status Pengguna',
      icon: Icons.analytics_rounded,
      child: Column(
        children: statuses.map((item) {
          return Padding(
            padding:
                const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: item.$3,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.$1,
                    style: const TextStyle(
                      fontSize: 13,
                    ),
                  ),
                ),
                Text(
                  item.$2.toString(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _analyticsCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius:
                      BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFF2563EB),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  // ============================================================
  // RECENT USERS
  // ============================================================

  Widget _buildRecentUsers(
    List<QueryDocumentSnapshot<Map<String, dynamic>>>
        documents,
  ) {
    final recent =
        documents.reversed.take(5).toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius:
                      BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.history_rounded,
                  color: Color(0xFF374151),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pengguna Terbaru',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Akun yang tersedia di sistem',
                      style: TextStyle(
                        color: Color(0xFF9CA3AF),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal: 10,
                  ),
                ),
                onPressed: () => _selectMenu(1),
                child: const Text(
                  'Lihat Semua',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (recent.isEmpty)
            _emptySmall('Belum ada pengguna.')
          else
            ...recent.map((doc) {
              final data = doc.data();

              return _recentUserItem(
                name: _getName(data),
                email: _getEmail(data),
                role: _getRole(data),
                status: _getStatus(data),
              );
            }),
        ],
      ),
    );
  }

  Widget _recentUserItem({
    required String name,
    required String email,
    required String role,
    required String status,
  }) {
    final color = _statusColor(status);

    return Container(
      margin:
          const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor:
                const Color(0xFFEFF6FF),
            child: Icon(
              _roleIcon(role),
              color: const Color(0xFF2563EB),
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF9CA3AF),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color:
                  color.withValues(alpha: 0.10),
              borderRadius:
                  BorderRadius.circular(15),
            ),
            child: Text(
              _formatStatus(status),
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // USER MANAGEMENT
  // ============================================================

  Widget _buildStaffManagementButton() {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.badge_rounded,
              color: Color(0xFF2563EB),
              size: 28,
            ),
          ),
          const SizedBox(width: 15),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Manajemen Staff',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Buat dan kelola akun petugas setiap instansi.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const StaffManagementPage(),
                ),
              );
            },
            icon: const Icon(
              Icons.arrow_forward_rounded,
              size: 18,
            ),
            label: const Text('Kelola'),
            style: ButtonStyle(
              backgroundColor: WidgetStateProperty.all(
                const Color(0xFF2563EB),
              ),
              foregroundColor: WidgetStateProperty.all(
                Colors.white,
              ),
              padding: WidgetStateProperty.all(
                const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              shape: WidgetStateProperty.all(
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserManagement() {
    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: _usersStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return _errorState(
            snapshot.error.toString(),
          );
        }

        final documents =
            snapshot.data?.docs ?? [];

        final filtered = documents
            .where(
              (doc) =>
                  _matchesUser(doc.data()),
            )
            .toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sectionTitle(
              'Manajemen Pengguna',
              'Kelola akun, role, dan status pengguna',
            ),
            const SizedBox(height: 16),
            _buildStaffManagementButton(),
            _buildFilterPanel(),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text(
                  'Daftar Pengguna',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color:
                        const Color(0xFFEFF6FF),
                    borderRadius:
                        BorderRadius.circular(15),
                  ),
                  child: Text(
                    '${filtered.length}',
                    style: const TextStyle(
                      color:
                          Color(0xFF2563EB),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (filtered.isEmpty)
              _emptyState(
                icon:
                    Icons.people_outline_rounded,
                title:
                    'Tidak ada pengguna',
                subtitle:
                    'Tidak ditemukan pengguna sesuai filter.',
              )
            else
              ...filtered.map(
                (doc) =>
                    _buildUserManagementCard(
                  doc.id,
                  doc.data(),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildFilterPanel() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxWidth < 700;

          final search = TextField(
            style:
                const TextStyle(fontSize: 13),
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
            decoration: InputDecoration(
              hintText:
                  'Cari nama, email, nomor telepon...',
              hintStyle:
                  const TextStyle(fontSize: 13),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
              ),
              filled: true,
              fillColor:
                  const Color(0xFFF9FAFB),
              border: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(11),
                borderSide:
                    BorderSide.none,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(
                vertical: 12,
              ),
            ),
          );

          final role = _roleDropdown();
          final status = _statusDropdown();

          if (compact) {
            return Column(
              children: [
                search,
                const SizedBox(height: 12),
                role,
                const SizedBox(height: 12),
                status,
              ],
            );
          }

          return Row(
            children: [
              Expanded(
                flex: 2,
                child: search,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: role,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: status,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _roleDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedRole,
      style: const TextStyle(
        fontSize: 13,
        color: Color(0xFF111827),
      ),
      decoration: InputDecoration(
        labelText: 'Role',
        labelStyle:
            const TextStyle(fontSize: 12),
        filled: true,
        fillColor:
            const Color(0xFFF9FAFB),
        border: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(11),
          borderSide:
              BorderSide.none,
        ),
      ),
      items: _roles.map((role) {
        return DropdownMenuItem(
          value: role,
          child: Text(
            role == 'Semua'
                ? 'Semua Role'
                : _formatRole(role),
            overflow:
                TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: (value) {
        if (value == null) return;

        setState(() {
          _selectedRole = value;
        });
      },
    );
  }

  Widget _statusDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedStatus,
      style: const TextStyle(
        fontSize: 13,
        color: Color(0xFF111827),
      ),
      decoration: InputDecoration(
        labelText: 'Status',
        labelStyle:
            const TextStyle(fontSize: 12),
        filled: true,
        fillColor:
            const Color(0xFFF9FAFB),
        border: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(11),
          borderSide:
              BorderSide.none,
        ),
      ),
      items: _statuses.map((status) {
        return DropdownMenuItem(
          value: status,
          child: Text(
            status == 'Semua'
                ? 'Semua Status'
                : _formatStatus(status),
            overflow:
                TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: (value) {
        if (value == null) return;

        setState(() {
          _selectedStatus = value;
        });
      },
    );
  }

  Widget _buildUserManagementCard(
    String uid,
    Map<String, dynamic> data,
  ) {
    final name = _getName(data);
    final email = _getEmail(data);
    final phone = _getPhone(data);
    final role = _getRole(data);
    final status = _getStatus(data);

    final statusColor =
        _statusColor(status);

    return Container(
      margin:
          const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(16),
        border: Border.all(
          color:
              const Color(0xFFE5E7EB),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxWidth < 700;

          final information = Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor:
                    const Color(0xFFEFF6FF),
                child: Icon(
                  _roleIcon(role),
                  color:
                      const Color(0xFF2563EB),
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow:
                          TextOverflow.ellipsis,
                      style:
                          const TextStyle(
                        fontWeight:
                            FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      email,
                      maxLines: 1,
                      overflow:
                          TextOverflow.ellipsis,
                      style:
                          const TextStyle(
                        color:
                            Color(0xFF6B7280),
                        fontSize: 12,
                      ),
                    ),
                    if (phone != '-')
                      Padding(
                        padding:
                            const EdgeInsets
                                .only(top: 3),
                        child: Text(
                          phone,
                          style:
                              const TextStyle(
                            color:
                                Color(0xFF9CA3AF),
                            fontSize: 11,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );

          final badges = Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _badge(
                _formatRole(role),
                const Color(0xFF2563EB),
              ),
              _badge(
                _formatStatus(status),
                statusColor,
              ),
            ],
          );

          final actions = Row(
            mainAxisSize:
                MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Role',
                onPressed: () =>
                    _showRoleDialog(
                  uid,
                  role,
                  name,
                ),
                icon: const Icon(
                  Icons.manage_accounts_rounded,
                  size: 22,
                ),
              ),
              IconButton(
                tooltip: 'Status',
                onPressed: () =>
                    _showStatusDialog(
                  uid,
                  status,
                  name,
                ),
                icon: const Icon(
                  Icons.toggle_on_rounded,
                  size: 22,
                ),
              ),
              IconButton(
                tooltip: 'Hapus',
                onPressed: () =>
                    _deleteUser(
                  uid,
                  name,
                ),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 22,
                  color: Colors.red,
                ),
              ),
            ],
          );

          if (compact) {
            return Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                information,
                const SizedBox(height: 12),
                badges,
                const SizedBox(height: 8),
                Align(
                  alignment:
                      Alignment.centerRight,
                  child: actions,
                ),
              ],
            );
          }

          return Row(
            children: [
              Expanded(
                flex: 3,
                child: information,
              ),
              Expanded(
                flex: 2,
                child: badges,
              ),
              actions,
            ],
          );
        },
      ),
    );
  }

  Widget _badge(
    String text,
    Color color,
  ) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color:
            color.withValues(alpha: 0.10),
        borderRadius:
            BorderRadius.circular(15),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ============================================================
  // ROLE & STATUS DIALOGS
  // ============================================================

  Future<void> _showRoleDialog(
    String uid,
    String currentRole,
    String name,
  ) async {
    // Memastikan currentRole valid di dalam list, jika tidak maka fallback ke 'citizen'
    String selectedRole = _roles.contains(currentRole) ? currentRole : 'citizen';

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder:
              (context, setDialogState) {
            return AlertDialog(
              title:
                  const Text('Ubah Role'),
              content: Column(
                mainAxisSize:
                    MainAxisSize.min,
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style:
                        const TextStyle(
                    fontWeight:
                        FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<
                      String>(
                    initialValue:
                        selectedRole,
                    decoration:
                        const InputDecoration(
                    labelText:
                        'Role pengguna',
                    border:
                        OutlineInputBorder(),
                    ),
                    items: _roles
                        .where(
                          (e) =>
                              e != 'Semua',
                        )
                        .map(
                          (role) =>
                              DropdownMenuItem(
                            value: role,
                            child: Text(
                              _formatRole(
                                role,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged:
                        (value) {
                      if (value == null)
                        return;

                      setDialogState(
                        () =>
                            selectedRole =
                                value,
                      );
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(
                    context,
                  ),
                  child:
                      const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () async {
                    Navigator.pop(
                      context,
                    );

                    await _updateUserRole(
                      uid,
                      selectedRole,
                    );
                  },
                  child:
                      const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showStatusDialog(
    String uid,
    String currentStatus,
    String name,
  ) async {
    String selectedStatus =
        currentStatus;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder:
              (context, setDialogState) {
            return AlertDialog(
              title:
                  const Text('Ubah Status'),
              content: Column(
                mainAxisSize:
                    MainAxisSize.min,
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style:
                        const TextStyle(
                    fontWeight:
                        FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<
                      String>(
                    initialValue:
                        selectedStatus,
                    decoration:
                        const InputDecoration(
                    labelText:
                        'Status pengguna',
                    border:
                        OutlineInputBorder(),
                    ),
                    items: _statuses
                        .where(
                          (e) =>
                              e != 'Semua',
                        )
                        .map(
                          (status) =>
                              DropdownMenuItem(
                            value: status,
                            child: Text(
                              _formatStatus(
                                status,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged:
                        (value) {
                      if (value == null)
                        return;

                      setDialogState(
                        () =>
                            selectedStatus =
                                value,
                      );
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(
                    context,
                  ),
                  child:
                      const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () async {
                    Navigator.pop(
                      context,
                    );

                    await _updateUserStatus(
                      uid,
                      selectedStatus,
                    );
                  },
                  child:
                      const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ============================================================
  // VERIFICATION
  // ============================================================

  Widget _buildVerification() {
    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('users')
          .where(
            'status',
            isEqualTo: 'pending',
          )
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child:
                CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return _errorState(
            snapshot.error.toString(),
          );
        }

        final documents =
            snapshot.data?.docs ?? [];

        return ListView(
          padding:
              const EdgeInsets.all(16),
          children: [
            _sectionTitle(
              'Verifikasi Pengguna',
              'Periksa akun yang menunggu persetujuan',
            ),
            const SizedBox(height: 16),
            Container(
              padding:
                  const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color:
                    const Color(0xFFFFFBEB),
                borderRadius:
                    BorderRadius.circular(16),
                border: Border.all(
                  color:
                      const Color(0xFFFDE68A),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration:
                        BoxDecoration(
                      color: Colors.orange
                          .withValues(
                        alpha: 0.12,
                      ),
                      borderRadius:
                          BorderRadius.circular(
                        12,
                      ),
                    ),
                    child:
                        const Icon(
                      Icons
                          .pending_actions_rounded,
                      color:
                          Colors.orange,
                      size: 22,
                    ),
                  ),
                  const SizedBox(
                      width: 14),
                  Expanded(
                    child: Text(
                      '${documents.length} pengguna sedang menunggu verifikasi.',
                      style:
                          const TextStyle(
                        fontSize: 13,
                        fontWeight:
                            FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (documents.isEmpty)
              _emptyState(
                icon:
                    Icons.verified_rounded,
                title:
                    'Tidak ada verifikasi',
                subtitle:
                    'Saat ini tidak ada akun yang menunggu verifikasi.',
              )
            else
              ...documents.map(
                (doc) =>
                    _verificationCard(
                  doc.id,
                  doc.data(),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _verificationCard(
    String uid,
    Map<String, dynamic> data,
  ) {
    final name = _getName(data);
    final email = _getEmail(data);
    final phone = _getPhone(data);
    final role = _getRole(data);

    return Container(
      margin:
          const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(16),
        border: Border.all(
          color:
              const Color(0xFFE5E7EB),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxWidth < 650;

          final info = Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor:
                    const Color(0xFFFFF7ED),
                child: Icon(
                  _roleIcon(role),
                  color: Colors.orange,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style:
                          const TextStyle(
                        fontSize: 14,
                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      email,
                      style:
                          const TextStyle(
                        fontSize: 12,
                        color:
                            Color(0xFF6B7280),
                      ),
                    ),
                    if (phone != '-')
                      Padding(
                        padding:
                            const EdgeInsets
                                .only(top: 3),
                        child: Text(
                          phone,
                          style:
                              const TextStyle(
                          fontSize: 11,
                          color:
                              Color(0xFF9CA3AF),
                          ),
                        ),
                      ),
                    const SizedBox(
                        height: 8),
                    _badge(
                      _formatRole(role),
                      const Color(
                        0xFF2563EB,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          final buttons = Row(
            mainAxisSize:
                MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                onPressed: () =>
                    _updateUserStatus(
                  uid,
                  'rejected',
                ),
                icon: const Icon(
                  Icons.close_rounded,
                  size: 16,
                ),
                label:
                    const Text('Tolak'),
                style: OutlinedButton
                    .styleFrom(
                  foregroundColor:
                      Colors.red,
                  side:
                      const BorderSide(
                    color: Colors.red,
                  ),
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () =>
                    _updateUserStatus(
                  uid,
                  'active',
                ),
                icon: const Icon(
                  Icons.check_rounded,
                  size: 16,
                ),
                label:
                    const Text('Setujui'),
                style: FilledButton
                    .styleFrom(
                  backgroundColor:
                      Colors.green,
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
            ],
          );

          if (compact) {
            return Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                info,
                const SizedBox(
                    height: 14),
                Align(
                  alignment:
                      Alignment.centerRight,
                  child: buttons,
                ),
              ],
            );
          }

          return Row(
            children: [
              Expanded(
                child: info,
              ),
              buttons,
            ],
          );
        },
      ),
    );
  }

  // ============================================================
  // SERVICES
  // ============================================================

  Widget _buildServices() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _sectionTitle(
          'Layanan Publik',
          'Kelola layanan yang tersedia di RuangWarga',
        ),
        const SizedBox(height: 16),
        _serviceCard(
          title: 'Manajemen Institusi',
          subtitle:
              'Kelola data instansi pemerintahan dan layanan publik.',
          icon:
              Icons.account_balance_rounded,
          color:
              const Color(0xFF2563EB),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    const InstitutionManagementPage(),
              ),
            );
          },
        ),
        _serviceCard(
          title: 'Layanan Kesehatan',
          subtitle:
              'Pengaturan dokter, rumah sakit, dan layanan kesehatan.',
          icon:
              Icons.local_hospital_rounded,
          color: Colors.green,
          onTap: () =>
              _showComingSoon(
            'Layanan Kesehatan',
          ),
        ),
        _serviceCard(
          title: 'Layanan Kepolisian',
          subtitle:
              'Pengaturan layanan dan kontak kepolisian.',
          icon:
              Icons.local_police_rounded,
          color: Colors.indigo,
          onTap: () =>
              _showComingSoon(
            'Layanan Kepolisian',
          ),
        ),
        _serviceCard(
          title:
              'Administrasi Pemerintahan',
          subtitle:
              'Kelola layanan administrasi pemerintahan.',
          icon:
              Icons.business_center_rounded,
          color: Colors.orange,
          onTap: () =>
              _showComingSoon(
            'Administrasi Pemerintahan',
          ),
        ),
      ],
    );
  }

  Widget _serviceCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      margin:
          const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(16),
        border: Border.all(
          color:
              const Color(0xFFE5E7EB),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius:
              BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding:
                const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration:
                      BoxDecoration(
                    color: color.withValues(
                      alpha: 0.10,
                    ),
                    borderRadius:
                        BorderRadius.circular(
                      14,
                    ),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      Text(
                        title,
                        style:
                            const TextStyle(
                          fontWeight:
                              FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(
                          height: 4),
                      Text(
                        subtitle,
                        style:
                            const TextStyle(
                        color:
                            Color(0xFF6B7280),
                        fontSize: 12,
                        height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons
                      .arrow_forward_ios_rounded,
                  size: 16,
                  color:
                      Color(0xFF9CA3AF),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showComingSoon(String title) {
    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(
          '$title sedang dalam tahap pengembangan.',
        ),
      ),
    );
  }

  // ============================================================
  // SETTINGS
  // ============================================================

  Widget _buildSettings() {
    return StreamBuilder<
        DocumentSnapshot<Map<String, dynamic>>>(
      stream: _auth.currentUser == null
          ? null
          : _firestore
              .collection('users')
              .doc(_auth.currentUser!.uid)
              .snapshots(),
      builder: (context, snapshot) {
        final data =
            snapshot.data?.data() ?? {};

        return ListView(
          padding:
              const EdgeInsets.all(16),
          children: [
            _sectionTitle(
              'Pengaturan',
              'Kelola akun dan informasi sistem',
            ),
            const SizedBox(height: 16),
            Container(
              padding:
                  const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                    BorderRadius.circular(17),
                border: Border.all(
                  color:
                      const Color(0xFFE5E7EB),
                ),
              ),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 36,
                    backgroundColor:
                        Color(0xFFEFF6FF),
                    child: Icon(
                      Icons.security_rounded,
                      color:
                          Color(0xFF2563EB),
                      size: 34,
                    ),
                  ),
                  const SizedBox(
                      height: 12),
                  Text(
                    _getName(data),
                    style:
                        const TextStyle(
                    fontSize: 16,
                    fontWeight:
                        FontWeight.bold,
                    ),
                  ),
                  const SizedBox(
                      height: 4),
                  Text(
                    _getEmail(data),
                    style:
                        const TextStyle(
                    color:
                        Color(0xFF6B7280),
                    fontSize: 12,
                    ),
                  ),
                  const SizedBox(
                      height: 12),
                  _badge(
                    'SUPER ADMIN',
                    const Color(
                      0xFF2563EB,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _settingItem(
              icon:
                  Icons.person_outline_rounded,
              title: 'Nama Akun',
              value: _getName(data),
            ),
            _settingItem(
              icon:
                  Icons.email_outlined,
              title: 'Email',
              value: _getEmail(data),
            ),
            _settingItem(
              icon:
                  Icons.phone_outlined,
              title: 'Nomor Telepon',
              value: _getPhone(data),
            ),
            _settingItem(
              icon:
                  Icons.security_outlined,
              title: 'Role',
              value: 'Super Admin',
            ),
            const SizedBox(height: 8),
            Container(
              decoration:
                  BoxDecoration(
                color: Colors.white,
                borderRadius:
                    BorderRadius.circular(15),
                border: Border.all(
                  color:
                      const Color(0xFFE5E7EB),
                ),
              ),
              child: ListTile(
                dense: true,
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration:
                      BoxDecoration(
                    color:
                        const Color(0xFFEFF6FF),
                    borderRadius:
                        BorderRadius.circular(
                      10,
                    ),
                  ),
                  child: const Icon(
                    Icons.info_outline_rounded,
                    color:
                        Color(0xFF2563EB),
                    size: 20,
                  ),
                ),
                title: const Text(
                  'Tentang RuangWarga',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
                subtitle:
                    const Text(
                  'Informasi aplikasi dan versi sistem',
                  style:
                      TextStyle(fontSize: 11),
                ),
                trailing:
                    const Icon(
                  Icons
                      .arrow_forward_ios_rounded,
                  size: 14,
                ),
                onTap: _showAbout,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _settingItem({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      margin:
          const EdgeInsets.only(bottom: 10),
      padding:
          const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(14),
        border: Border.all(
          color:
              const Color(0xFFE5E7EB),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration:
                BoxDecoration(
              color:
                  const Color(0xFFF3F4F6),
              borderRadius:
                  BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color:
                  const Color(0xFF4B5563),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style:
                      const TextStyle(
                  color:
                      Color(0xFF9CA3AF),
                  fontSize: 11,
                  ),
                ),
                const SizedBox(
                    height: 4),
                Text(
                  value,
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                  style:
                      const TextStyle(
                  color:
                      Color(0xFF111827),
                  fontSize: 13,
                  fontWeight:
                      FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAbout() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration:
                    BoxDecoration(
                  color:
                      const Color(0xFFEFF6FF),
                  borderRadius:
                      BorderRadius.circular(
                    12,
                  ),
                ),
                child: const Icon(
                  Icons.shield_rounded,
                  color:
                      Color(0xFF2563EB),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'RuangWarga',
                style:
                    TextStyle(fontSize: 18),
              ),
            ],
          ),
          content: const Text(
            'RuangWarga adalah aplikasi layanan publik '
            'yang membantu masyarakat berkomunikasi dan '
            'mengakses berbagai layanan pemerintahan, '
            'kesehatan, kepolisian, dan layanan publik lainnya.\n\n'
            'Panel Super Admin digunakan untuk mengelola '
            'pengguna, role, verifikasi, laporan, institusi, '
            'dan konfigurasi sistem.',
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(context),
              child:
                  const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // HELPERS
  // ============================================================

  Widget _sectionTitle(
    String title,
    String subtitle,
  ) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style:
              const TextStyle(
            fontSize: 18,
            fontWeight:
                FontWeight.bold,
            color:
                Color(0xFF111827),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style:
              const TextStyle(
            color:
                Color(0xFF6B7280),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _emptySmall(String text) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(
        vertical: 14,
      ),
      child: Text(
        text,
        style:
            const TextStyle(
          color:
              Color(0xFF9CA3AF),
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding:
          const EdgeInsets.all(28),
      decoration:
          BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(18),
        border: Border.all(
          color:
              const Color(0xFFE5E7EB),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration:
                const BoxDecoration(
              color:
                  Color(0xFFF3F4F6),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color:
                  const Color(0xFF9CA3AF),
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style:
                const TextStyle(
              fontSize: 15,
              fontWeight:
                  FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign:
                TextAlign.center,
            style:
                const TextStyle(
              color:
                  Color(0xFF9CA3AF),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorState(String error) {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(24),
        child: Column(
          mainAxisSize:
              MainAxisSize.min,
          children: [
            const Icon(
              Icons
                  .error_outline_rounded,
              color: Colors.red,
              size: 45,
            ),
            const SizedBox(height: 12),
            const Text(
              'Terjadi kesalahan',
              style:
                  TextStyle(
                fontWeight:
                    FontWeight.bold,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              error,
              textAlign:
                  TextAlign.center,
              style:
                  const TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// LOADING
// ============================================================

class _LoadingPage extends StatelessWidget {
  const _LoadingPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor:
          Color(0xFFF5F7FB),
      body: Center(
        child: Column(
          mainAxisSize:
              MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              color:
                  Color(0xFF2563EB),
            ),
            SizedBox(height: 16),
            Text(
              'Memeriksa akses Super Admin...',
              style: TextStyle(
                color:
                    Color(0xFF6B7280),
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ACCESS DENIED
// ============================================================

class _AccessDeniedPage
    extends StatelessWidget {
  const _AccessDeniedPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF5F7FB),
      body: Center(
        child: Padding(
          padding:
              const EdgeInsets.all(20),
          child: Container(
            constraints:
                const BoxConstraints(
              maxWidth: 380,
            ),
            padding:
                const EdgeInsets.all(28),
            decoration:
                BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.circular(20),
              border: Border.all(
                color:
                    const Color(0xFFE5E7EB),
              ),
            ),
            child: Column(
              mainAxisSize:
                  MainAxisSize.min,
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration:
                      const BoxDecoration(
                    color:
                        Color(0xFFFFF1F2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons
                        .lock_outline_rounded,
                    color: Colors.red,
                    size: 34,
                  ),
                ),
                const SizedBox(
                    height: 18),
                const Text(
                  'Akses Ditolak',
                  style:
                      TextStyle(
                    fontSize: 20,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Halaman ini hanya dapat diakses oleh\nakun Super Admin yang aktif.',
                  textAlign:
                      TextAlign.center,
                  style:
                      TextStyle(
                    color:
                        Color(0xFF6B7280),
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(
                    height: 22),
                FilledButton.icon(
                  onPressed: () =>
                      Navigator.pop(
                    context,
                  ),
                  icon: const Icon(
                    Icons
                        .arrow_back_rounded,
                    size: 20,
                  ),
                  label: const Text(
                    'Kembali',
                    style: TextStyle(
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}