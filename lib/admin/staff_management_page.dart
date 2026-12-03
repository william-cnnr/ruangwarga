import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

class StaffManagementPage extends StatefulWidget {
  const StaffManagementPage({super.key});

  @override
  State<StaffManagementPage> createState() =>
      _StaffManagementPageState();
}

class _StaffManagementPageState extends State<StaffManagementPage> {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  String _searchQuery = '';
  String _selectedInstitutionFilter = 'all';
  String _selectedStatusFilter = 'all';

  static const List<Map<String, String>> _institutions = [
    {
      'id': 'dukcapil',
      'name': 'Dukcapil',
    },
    {
      'id': 'polisi',
      'name': 'Kepolisian',
    },
    {
      'id': 'kesehatan',
      'name': 'Layanan Kesehatan',
    },
    {
      'id': 'kecamatan',
      'name': 'Kecamatan',
    },
    {
      'id': 'desa',
      'name': 'Desa/Kelurahan',
    },
  ];

  Stream<QuerySnapshot<Map<String, dynamic>>>
      get _staffStream {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'staff')
        .snapshots();
  }

  Future<void> _showStaffForm({
    DocumentSnapshot<Map<String, dynamic>>? staff,
  }) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) {
          return StaffFormPage(
            staff: staff,
            institutions: _institutions,
          );
        },
      ),
    );

    if (!mounted || result != true) {
      return;
    }

    _showMessage(
      staff == null
          ? 'Akun Staff berhasil dibuat.'
          : 'Data Staff berhasil diperbarui.',
      isError: false,
    );
  }

  Future<void> _openStaffDashboard(
    DocumentSnapshot<Map<String, dynamic>> staff,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StaffDashboardPage(
          staff: staff,
        ),
      ),
    );
  }

  Future<void> _changeStaffStatus(
    DocumentSnapshot<Map<String, dynamic>> staff,
    bool active,
  ) async {
    try {
      await _firestore
          .collection('users')
          .doc(staff.id)
          .update({
        'status': active ? 'active' : 'inactive',
        'isOnline': false,
        'lastSeen': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) {
        return;
      }

      _showMessage(
        active
            ? 'Staff berhasil diaktifkan.'
            : 'Staff berhasil dinonaktifkan.',
        isError: false,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      _showMessage(
        'Gagal mengubah status Staff.',
        isError: true,
      );
    }
  }

  Future<void> _deleteStaff(
    DocumentSnapshot<Map<String, dynamic>> staff,
  ) async {
    final data = staff.data() ?? {};

    final name =
        data['name']?.toString() ?? 'Staff';

    final email =
        data['email']?.toString() ?? '-';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'Hapus Staff?',
            style: TextStyle(
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor:
                    const Color(0xFFEFF6FF),
                child: Text(
                  _initial(name),
                  style: const TextStyle(
                    color: Color(0xFF2563EB),
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                email,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Data Staff akan dihapus dari Firestore.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF64748B),
                  height: 1.4,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Batal'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              icon: const Icon(
                Icons.delete_outline_rounded,
              ),
              label: const Text('Hapus'),
              style: FilledButton.styleFrom(
                backgroundColor:
                    const Color(0xFFDC2626),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await _firestore
          .collection('users')
          .doc(staff.id)
          .delete();

      if (!mounted) {
        return;
      }

      _showMessage(
        'Data Staff berhasil dihapus.',
        isError: false,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      _showMessage(
        'Gagal menghapus data Staff.',
        isError: true,
      );
    }
  }

  void _showMessage(
    String message, {
    required bool isError,
  }) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: Colors.white,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(message),
              ),
            ],
          ),
          backgroundColor: isError
              ? const Color(0xFFDC2626)
              : const Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Manajemen Staff',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              'Kelola petugas & aktivitas layanan',
              style: TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              setState(() {});
            },
            icon: const Icon(
              Icons.refresh_rounded,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: _staffStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF2563EB),
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment:
                    MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 50,
                    color: Color(0xFFDC2626),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Gagal memuat Staff',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () {
                      setState(() {});
                    },
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          return _buildContent(docs);
        },
      ),
      floatingActionButton:
          FloatingActionButton.extended(
        onPressed: () => _showStaffForm(),
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        icon: const Icon(
          Icons.person_add_alt_1_rounded,
        ),
        label: const Text(
          'Tambah Staff',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    List<DocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final filteredDocs = _filterStaff(docs);

    final total = docs.length;

    final active = docs.where((doc) {
      return doc.data()?['status'] == 'active';
    }).length;

    final inactive = docs.where((doc) {
      return doc.data()?['status'] == 'inactive';
    }).length;

    final online = docs.where((doc) {
      final data = doc.data() ?? {};

      return data['status'] == 'active' &&
          data['isOnline'] == true;
    }).length;

    return RefreshIndicator(
      color: const Color(0xFF2563EB),
      onRefresh: () async {
        setState(() {});
        await Future<void>.delayed(
          const Duration(milliseconds: 300),
        );
      },
      child: ListView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(
          top: 18,
          bottom: 120,
        ),
        children: [
          _buildHeroHeader(
            total: total,
            active: active,
            online: online,
          ),
          _buildStatistics(
            total: total,
            active: active,
            online: online,
            inactive: inactive,
          ),
          _buildSearchAndFilter(),
          if (filteredDocs.isEmpty)
            _buildEmptyState()
          else
            Padding(
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 20,
              ),
              child: Column(
                children: [
                  ...filteredDocs.map(
                    (staff) =>
                        Padding(
                      padding:
                          const EdgeInsets.only(
                        bottom: 12,
                      ),
                      child:
                          _buildStaffCard(staff),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeroHeader({
    required int total,
    required int active,
    required int online,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: 20,
      ),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1D4ED8),
            Color(0xFF4F46E5),
          ],
        ),
        borderRadius: BorderRadius.circular(25),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white
                            .withValues(alpha: .15),
                        borderRadius:
                            BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.admin_panel_settings_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Panel Petugas',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Staff\nRuangWarga',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '$total petugas • $active aktif',
                  style: TextStyle(
                    color: Colors.white
                        .withValues(alpha: .78),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 85,
            height: 85,
            decoration: BoxDecoration(
              color: Colors.white
                  .withValues(alpha: .12),
              shape: BoxShape.circle,
            ),
            child: Column(
              mainAxisAlignment:
                  MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.wifi_rounded,
                  color: Colors.white,
                ),
                const SizedBox(height: 4),
                Text(
                  '$online',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Text(
                  'Online',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatistics({
    required int total,
    required int active,
    required int online,
    required int inactive,
  }) {
    final cards = [
      ['Total', total, Icons.groups_rounded],
      ['Aktif', active, Icons.check_circle_rounded],
      ['Online', online, Icons.wifi_rounded],
      ['Nonaktif', inactive, Icons.pause_circle_rounded],
    ];

    return SizedBox(
      height: 95,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          20,
          16,
          20,
          0,
        ),
        scrollDirection: Axis.horizontal,
        itemCount: cards.length,
        separatorBuilder: (_, __) =>
            const SizedBox(width: 10),
        itemBuilder: (_, index) {
          final item = cards[index];

          return Container(
            width: 145,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius:
                        BorderRadius.circular(12),
                  ),
                  child: Icon(
                    item[2] as IconData,
                    color:
                        const Color(0xFF2563EB),
                    size: 19,
                  ),
                ),
                const SizedBox(width: 9),
                Column(
                  mainAxisAlignment:
                      MainAxisAlignment.center,
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item[1]}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight:
                            FontWeight.w900,
                      ),
                    ),
                    Text(
                      item[0] as String,
                      style: const TextStyle(
                        fontSize: 10,
                        color:
                            Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        20,
        18,
        20,
        16,
      ),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        children: [
          TextField(
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
            decoration: InputDecoration(
              hintText:
                  'Cari nama, email, instansi...',
              prefixIcon: const Icon(
                Icons.search_rounded,
              ),
              filled: true,
              fillColor:
                  const Color(0xFFF8FAFC),
              border: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed:
                      _showInstitutionFilter,
                  icon: const Icon(
                    Icons.business_outlined,
                    size: 17,
                  ),
                  label: Text(
                    _institutionFilterLabel(),
                    overflow:
                        TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _showStatusFilter,
                  icon: const Icon(
                    Icons.tune_rounded,
                    size: 17,
                  ),
                  label: Text(
                    _statusFilterLabel(),
                    overflow:
                        TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showInstitutionFilter() async {
    final selected =
        await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (_) {
        return _FilterSheet(
          title: 'Filter Instansi',
          selectedValue:
              _selectedInstitutionFilter,
          options: [
            const _FilterOption(
              value: 'all',
              label: 'Semua Instansi',
            ),
            ..._institutions.map(
              (item) => _FilterOption(
                value: item['id']!,
                label: item['name']!,
              ),
            ),
          ],
        );
      },
    );

    if (!mounted || selected == null) {
      return;
    }

    setState(() {
      _selectedInstitutionFilter =
          selected;
    });
  }

  Future<void> _showStatusFilter() async {
    final selected =
        await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (_) {
        return _FilterSheet(
          title: 'Filter Status',
          selectedValue:
              _selectedStatusFilter,
          options: const [
            _FilterOption(
              value: 'all',
              label: 'Semua Status',
            ),
            _FilterOption(
              value: 'active',
              label: 'Aktif',
            ),
            _FilterOption(
              value: 'inactive',
              label: 'Nonaktif',
            ),
          ],
        );
      },
    );

    if (!mounted || selected == null) {
      return;
    }

    setState(() {
      _selectedStatusFilter = selected;
    });
  }

  List<DocumentSnapshot<Map<String, dynamic>>>
      _filterStaff(
    List<DocumentSnapshot<Map<String, dynamic>>>
        docs,
  ) {
    final query =
        _searchQuery.trim().toLowerCase();

    final filtered = docs.where((doc) {
      final data = doc.data() ?? {};

      final name =
          data['name']
                  ?.toString()
                  .toLowerCase() ??
              '';

      final email =
          data['email']
                  ?.toString()
                  .toLowerCase() ??
              '';

      final institution =
          data['institutionName']
                  ?.toString()
                  .toLowerCase() ??
              '';

      final institutionId =
          data['institutionId']
                  ?.toString()
                  .toLowerCase() ??
              '';

      final status =
          data['status']
                  ?.toString()
                  .toLowerCase() ??
              '';

      final matchesSearch =
          query.isEmpty ||
              name.contains(query) ||
              email.contains(query) ||
              institution.contains(query);

      final matchesInstitution =
          _selectedInstitutionFilter ==
                  'all' ||
              institutionId ==
                  _selectedInstitutionFilter;

      final matchesStatus =
          _selectedStatusFilter == 'all' ||
              status ==
                  _selectedStatusFilter;

      return matchesSearch &&
          matchesInstitution &&
          matchesStatus;
    }).toList();

    filtered.sort((a, b) {
      final aName =
          a.data()?['name']
                  ?.toString()
                  .toLowerCase() ??
              '';

      final bName =
          b.data()?['name']
                  ?.toString()
                  .toLowerCase() ??
              '';

      return aName.compareTo(bName);
    });

    return filtered;
  }

  String _institutionFilterLabel() {
    if (_selectedInstitutionFilter == 'all') {
      return 'Semua Instansi';
    }

    final result = _institutions.where(
      (item) =>
          item['id'] ==
          _selectedInstitutionFilter,
    );

    return result.isEmpty
        ? 'Semua Instansi'
        : result.first['name']!;
  }

  String _statusFilterLabel() {
    switch (_selectedStatusFilter) {
      case 'active':
        return 'Aktif';
      case 'inactive':
        return 'Nonaktif';
      default:
        return 'Semua Status';
    }
  }

  Widget _buildStaffCard(
    DocumentSnapshot<Map<String, dynamic>>
        staff,
  ) {
    final data = staff.data() ?? {};

    final name =
        data['name']?.toString() ??
            'Tanpa Nama';

    final email =
        data['email']?.toString() ?? '-';

    final institution =
        data['institutionName']?.toString() ??
            'Belum ada instansi';

    final status =
        data['status']?.toString() ??
            'inactive';

    final isActive =
        status == 'active';

    final isOnline =
        isActive &&
            data['isOnline'] == true;

    return InkWell(
      borderRadius:
          BorderRadius.circular(21),
      onTap: () =>
          _openStaffDashboard(staff),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius:
              BorderRadius.circular(21),
          border: Border.all(
            color: const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          children: [
            Stack(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient:
                        const LinearGradient(
                      colors: [
                        Color(0xFF2563EB),
                        Color(0xFF4F46E5),
                      ],
                    ),
                    borderRadius:
                        BorderRadius.circular(17),
                  ),
                  alignment:
                      Alignment.center,
                  child: Text(
                    _initial(name),
                    style:
                        const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight:
                          FontWeight.w900,
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration:
                        BoxDecoration(
                      color: isOnline
                          ? const Color(
                              0xFF22C55E)
                          : const Color(
                              0xFFCBD5E1),
                      shape: BoxShape.circle,
                      border:
                          Border.all(
                        color: Colors.white,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow:
                              TextOverflow.ellipsis,
                          style:
                              const TextStyle(
                            fontWeight:
                                FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      _statusBadge(
                        isActive
                            ? 'Aktif'
                            : 'Nonaktif',
                        isActive
                            ? const Color(
                                0xFF16A34A)
                            : const Color(
                                0xFF64748B),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    email,
                    maxLines: 1,
                    overflow:
                        TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color:
                          Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    institution,
                    maxLines: 1,
                    overflow:
                        TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color:
                          Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        isOnline
                            ? Icons.wifi_rounded
                            : Icons.wifi_off_rounded,
                        size: 14,
                        color: isOnline
                            ? const Color(
                                0xFF16A34A)
                            : const Color(
                                0xFF94A3B8),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isOnline
                            ? 'Online'
                            : 'Offline',
                        style: TextStyle(
                          fontSize: 11,
                          color: isOnline
                              ? const Color(
                                  0xFF15803D)
                              : const Color(
                                  0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              children: [
                const Icon(
                  Icons.chevron_right_rounded,
                  color:
                      Color(0xFF94A3B8),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    size: 20,
                  ),
                  onSelected: (value) {
                    switch (value) {
                      case 'edit':
                        _showStaffForm(
                          staff: staff,
                        );
                        break;
                      case 'status':
                        _changeStaffStatus(
                          staff,
                          !isActive,
                        );
                        break;
                      case 'delete':
                        _deleteStaff(staff);
                        break;
                    }
                  },
                  itemBuilder: (_) {
                    return [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text(
                          'Edit Staff',
                        ),
                      ),
                      PopupMenuItem(
                        value: 'status',
                        child: Text(
                          isActive
                              ? 'Nonaktifkan'
                              : 'Aktifkan',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          'Hapus Data',
                          style: TextStyle(
                            color:
                                Color(0xFFDC2626),
                          ),
                        ),
                      ),
                    ];
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(
    String text,
    Color color,
  ) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(
          alpha: .10,
        ),
        borderRadius:
            BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 8,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Padding(
      padding: EdgeInsets.all(40),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.badge_outlined,
              size: 60,
              color: Color(0xFF94A3B8),
            ),
            SizedBox(height: 15),
            Text(
              'Staff tidak ditemukan',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _initial(String name) {
    final trimmed = name.trim();

    if (trimmed.isEmpty) {
      return 'S';
    }

    final parts =
        trimmed.split(RegExp(r'\s+'));

    if (parts.length >= 2) {
      return '${parts.first[0]}${parts[1][0]}'
          .toUpperCase();
    }

    return trimmed[0].toUpperCase();
  }
}

/* ============================================================
   STAFF DASHBOARD
   ============================================================ */

class StaffDashboardPage extends StatelessWidget {
  final DocumentSnapshot<Map<String, dynamic>>
      staff;

  const StaffDashboardPage({
    super.key,
    required this.staff,
  });

  @override
  Widget build(BuildContext context) {
    final data = staff.data() ?? {};

    final name =
        data['name']?.toString() ??
            'Staff';

    final institution =
        data['institutionName']?.toString() ??
            '-';

    final email =
        data['email']?.toString() ?? '-';

    final isOnline =
        data['isOnline'] == true;

    return Scaffold(
      backgroundColor:
          const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Dashboard Staff',
          style: TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: StreamBuilder<
          DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(staff.id)
            .snapshots(),
        builder: (context, snapshot) {
          final currentData =
              snapshot.data?.data() ??
                  data;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _StaffProfileHeader(
                name: name,
                email: email,
                institution: institution,
                isOnline:
                    currentData['isOnline'] ==
                        true,
              ),
              const SizedBox(height: 18),

              /*
               * STATISTIK AKTIVITAS
               */
              _ActivityStatistics(
                staffId: staff.id,
              ),

              const SizedBox(height: 20),

              const Text(
                'Aktivitas Layanan',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),

              const SizedBox(height: 12),

              /*
               * CHAT
               */
              _DashboardMenuCard(
                icon: Icons.chat_bubble_rounded,
                color: const Color(0xFF2563EB),
                title: 'Chat Warga',
                subtitle:
                    'Lihat percakapan Staff dengan warga',
                collectionName:
                    'conversations',
                staffId: staff.id,
                pageBuilder: () =>
                    StaffChatListPage(
                  staffId: staff.id,
                  staffName: name,
                ),
              ),

              /*
               * CALL
               */
              _DashboardMenuCard(
                icon: Icons.call_rounded,
                color: const Color(0xFF16A34A),
                title: 'Panggilan',
                subtitle:
                    'Lihat riwayat telepon dan panggilan video',
                collectionName: 'calls',
                staffId: staff.id,
                pageBuilder: () =>
                    StaffCallsPage(
                  staffId: staff.id,
                ),
              ),

              /*
               * DOKUMEN
               */
              _DashboardMenuCard(
                icon: Icons.folder_rounded,
                color: const Color(0xFFF59E0B),
                title: 'Dokumen Warga',
                subtitle:
                    'Kelola dokumen dan berkas warga',
                collectionName: 'documents',
                staffId: staff.id,
                pageBuilder: () =>
                    StaffDocumentsPage(
                  staffId: staff.id,
                ),
              ),

              /*
               * PENGAJUAN
               */
              _DashboardMenuCard(
                icon: Icons.assignment_rounded,
                color: const Color(0xFF7C3AED),
                title: 'Pengajuan & Appointment',
                subtitle:
                    'Lihat permohonan dan jadwal warga',
                collectionName:
                    'appointments',
                staffId: staff.id,
                pageBuilder: () =>
                    StaffAppointmentsPage(
                  staffId: staff.id,
                ),
              ),

              /*
               * LOKASI
               */
              _DashboardMenuCard(
                icon: Icons.location_on_rounded,
                color: const Color(0xFFEF4444),
                title: 'Aktivitas & Lokasi',
                subtitle:
                    'Lihat aktivitas terakhir Staff',
                collectionName: 'staff_activity',
                staffId: staff.id,
                pageBuilder: () =>
                    StaffActivityPage(
                  staffId: staff.id,
                ),
              ),

              /*
               * INFORMASI STAFF
               */
              _DashboardMenuCard(
                icon: Icons.person_rounded,
                color: const Color(0xFF0891B2),
                title: 'Informasi Staff',
                subtitle:
                    'Detail akun dan hak akses',
                collectionName: '',
                staffId: staff.id,
                pageBuilder: () =>
                    StaffInformationPage(
                  staff: staff,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/* ============================================================
   PROFILE HEADER
   ============================================================ */

class _StaffProfileHeader
    extends StatelessWidget {
  final String name;
  final String email;
  final String institution;
  final bool isOnline;

  const _StaffProfileHeader({
    required this.name,
    required this.email,
    required this.institution,
    required this.isOnline,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1D4ED8),
            Color(0xFF4F46E5),
          ],
        ),
        borderRadius:
            BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor:
                Colors.white.withValues(
              alpha: .15,
            ),
            child: Text(
              _initial(name),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  institution,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  email,
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration:
                          BoxDecoration(
                        color: isOnline
                            ? const Color(
                                0xFF22C55E)
                            : Colors.white38,
                        shape:
                            BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isOnline
                          ? 'Sedang Online'
                          : 'Offline',
                      style:
                          const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight:
                            FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _initial(String value) {
    final parts =
        value.trim().split(RegExp(r'\s+'));

    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'
          .toUpperCase();
    }

    return value.isEmpty
        ? 'S'
        : value[0].toUpperCase();
  }
}

/* ============================================================
   STATISTICS
   ============================================================ */

class _ActivityStatistics
    extends StatelessWidget {
  final String staffId;

  const _ActivityStatistics({
    required this.staffId,
  });

  Stream<int> _count(
    String collection,
  ) {
    return FirebaseFirestore.instance
        .collection(collection)
        .where(
          'staffId',
          isEqualTo: staffId,
        )
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.length);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatisticStreamCard(
            title: 'Chat',
            icon: Icons.chat_rounded,
            color: const Color(0xFF2563EB),
            stream: _count('conversations'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatisticStreamCard(
            title: 'Call',
            icon: Icons.call_rounded,
            color: const Color(0xFF16A34A),
            stream: _count('calls'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatisticStreamCard(
            title: 'Dokumen',
            icon: Icons.folder_rounded,
            color: const Color(0xFFF59E0B),
            stream: _count('documents'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatisticStreamCard(
            title: 'Pengajuan',
            icon: Icons.assignment_rounded,
            color: const Color(0xFF7C3AED),
            stream: _count('appointments'),
          ),
        ),
      ],
    );
  }
}

class _StatisticStreamCard
    extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Stream<int> stream;

  const _StatisticStreamCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.stream,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 14,
        horizontal: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: StreamBuilder<int>(
        stream: stream,
        builder: (_, snapshot) {
          return Column(
            children: [
              Icon(
                icon,
                color: color,
                size: 20,
              ),
              const SizedBox(height: 7),
              Text(
                '${snapshot.data ?? 0}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 9,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/* ============================================================
   DASHBOARD MENU
   ============================================================ */

class _DashboardMenuCard
    extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String collectionName;
  final String staffId;
  final Widget Function() pageBuilder;

  const _DashboardMenuCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.collectionName,
    required this.staffId,
    required this.pageBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin:
          const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(20),
        child: InkWell(
          borderRadius:
              BorderRadius.circular(20),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    pageBuilder(),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(17),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: color.withValues(
                      alpha: .10,
                    ),
                    borderRadius:
                        BorderRadius.circular(
                      16,
                    ),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style:
                            const TextStyle(
                          fontSize: 15,
                          fontWeight:
                              FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style:
                            const TextStyle(
                          fontSize: 11,
                          color:
                              Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF94A3B8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/* ============================================================
   CHAT LIST
   ============================================================ */

class StaffChatListPage
    extends StatelessWidget {
  final String staffId;
  final String staffName;

  const StaffChatListPage({
    super.key,
    required this.staffId,
    required this.staffName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Chat Warga',
          style: TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('conversations')
            .where(
              'staffId',
              isEqualTo: staffId,
            )
            .orderBy(
              'updatedAt',
              descending: true,
            )
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _FirestoreError(
              message:
                  'Tidak dapat memuat chat.\n\nPastikan field staffId dan updatedAt tersedia di conversations.',
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child:
                  CircularProgressIndicator(),
            );
          }

          final docs =
              snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const _EmptyActivity(
              icon: Icons.chat_bubble_outline,
              title: 'Belum ada chat',
              subtitle:
                  'Percakapan warga dengan Staff akan muncul di sini.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) =>
                const SizedBox(height: 10),
            itemBuilder: (_, index) {
              return _ConversationCard(
                document: docs[index],
                staffId: staffId,
                staffName: staffName,
              );
            },
          );
        },
      ),
    );
  }
}

class _ConversationCard
    extends StatelessWidget {
  final DocumentSnapshot<
      Map<String, dynamic>> document;
  final String staffId;
  final String staffName;

  const _ConversationCard({
    required this.document,
    required this.staffId,
    required this.staffName,
  });

  @override
  Widget build(BuildContext context) {
    final data =
        document.data() ?? {};

    final wargaName =
        data['citizenName']?.toString() ??
            data['userName']?.toString() ??
            data['name']?.toString() ??
            'Warga';

    final lastMessage =
        data['lastMessage']?.toString() ??
            'Belum ada pesan';

    final unread =
        (data['unreadCount'] as num?)
                ?.toInt() ??
            0;

    return Material(
      color: Colors.white,
      borderRadius:
          BorderRadius.circular(18),
      child: InkWell(
        borderRadius:
            BorderRadius.circular(18),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  StaffConversationPage(
                conversationId:
                    document.id,
                staffId: staffId,
                staffName: staffName,
                wargaName: wargaName,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor:
                    const Color(0xFFEFF6FF),
                child: Text(
                  _initial(wargaName),
                  style: const TextStyle(
                    color:
                        Color(0xFF2563EB),
                    fontWeight:
                        FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      wargaName,
                      style:
                          const TextStyle(
                        fontWeight:
                            FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      lastMessage,
                      maxLines: 1,
                      overflow:
                          TextOverflow.ellipsis,
                      style:
                          const TextStyle(
                        fontSize: 12,
                        color:
                            Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              if (unread > 0)
                Container(
                  padding:
                      const EdgeInsets.all(7),
                  decoration:
                      const BoxDecoration(
                    color:
                        Color(0xFF2563EB),
                    shape:
                        BoxShape.circle,
                  ),
                  child: Text(
                    '$unread',
                    style:
                        const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight:
                          FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _initial(String name) {
    if (name.trim().isEmpty) {
      return 'W';
    }

    return name
        .trim()
        .substring(0, 1)
        .toUpperCase();
  }
}

/* ============================================================
   CHAT DETAIL
   ============================================================ */

class StaffConversationPage
    extends StatefulWidget {
  final String conversationId;
  final String staffId;
  final String staffName;
  final String wargaName;

  const StaffConversationPage({
    super.key,
    required this.conversationId,
    required this.staffId,
    required this.staffName,
    required this.wargaName,
  });

  @override
  State<StaffConversationPage> createState() =>
      _StaffConversationPageState();
}

class _StaffConversationPageState
    extends State<StaffConversationPage> {
  final TextEditingController
      _messageController =
      TextEditingController();

  bool _sending = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final message =
        _messageController.text.trim();

    if (message.isEmpty ||
        _sending) {
      return;
    }

    setState(() {
      _sending = true;
    });

    try {
      final messages =
          FirebaseFirestore.instance
              .collection('conversations')
              .doc(widget.conversationId)
              .collection('messages');

      await messages.add({
        'senderId': widget.staffId,
        'senderName': widget.staffName,
        'senderRole': 'staff',
        'receiverName': widget.wargaName,
        'text': message,
        'type': 'text',
        'createdAt':
            FieldValue.serverTimestamp(),
      });

      await FirebaseFirestore.instance
          .collection('conversations')
          .doc(widget.conversationId)
          .set({
        'staffId': widget.staffId,
        'staffName': widget.staffName,
        'citizenName': widget.wargaName,
        'lastMessage': message,
        'lastSenderId': widget.staffId,
        'updatedAt':
            FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      _messageController.clear();
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Gagal mengirim pesan: $e',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Text(
              widget.wargaName,
              style: const TextStyle(
                fontWeight:
                    FontWeight.w800,
              ),
            ),
            const Text(
              'Percakapan warga',
              style: TextStyle(
                fontSize: 10,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Telepon',
            onPressed: () {
              _showCallDialog(
                context,
                video: false,
              );
            },
            icon: const Icon(
              Icons.call_rounded,
            ),
          ),
          IconButton(
            tooltip: 'Video Call',
            onPressed: () {
              _showCallDialog(
                context,
                video: true,
              );
            },
            icon: const Icon(
              Icons.videocam_rounded,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<
                QuerySnapshot<
                    Map<String, dynamic>>>(
              stream:
                  FirebaseFirestore.instance
                      .collection(
                        'conversations',
                      )
                      .doc(
                        widget.conversationId,
                      )
                      .collection('messages')
                      .orderBy(
                        'createdAt',
                        descending: false,
                      )
                      .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'Gagal memuat pesan.',
                    ),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child:
                        CircularProgressIndicator(),
                  );
                }

                final messages =
                    snapshot.data?.docs ??
                        [];

                if (messages.isEmpty) {
                  return const _EmptyActivity(
                    icon:
                        Icons.chat_bubble_outline,
                    title:
                        'Belum ada pesan',
                    subtitle:
                        'Mulai percakapan dengan warga.',
                  );
                }

                return ListView.builder(
                  padding:
                      const EdgeInsets.all(16),
                  itemCount:
                      messages.length,
                  itemBuilder:
                      (_, index) {
                    final data =
                        messages[index]
                                .data();

                    final mine =
                        data['senderId'] ==
                            widget.staffId;

                    final text =
                        data['text']
                                ?.toString() ??
                            '';

                    return Align(
                      alignment: mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin:
                            const EdgeInsets.only(
                          bottom: 9,
                        ),
                        padding:
                            const EdgeInsets
                                .symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        constraints:
                            const BoxConstraints(
                          maxWidth: 310,
                        ),
                        decoration:
                            BoxDecoration(
                          color: mine
                              ? const Color(
                                  0xFF2563EB)
                              : Colors.white,
                          borderRadius:
                              BorderRadius
                                  .circular(
                            17,
                          ),
                        ),
                        child: Text(
                          text,
                          style: TextStyle(
                            color: mine
                                ? Colors.white
                                : const Color(
                                    0xFF0F172A),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding:
                const EdgeInsets.all(10),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller:
                        _messageController,
                    minLines: 1,
                    maxLines: 4,
                    decoration:
                        InputDecoration(
                      hintText:
                          'Tulis pesan...',
                      filled: true,
                      fillColor:
                          const Color(
                              0xFFF8FAFC),
                      border:
                          OutlineInputBorder(
                        borderRadius:
                            BorderRadius
                                .circular(18),
                        borderSide:
                            BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor:
                      const Color(0xFF2563EB),
                  child: IconButton(
                    onPressed:
                        _sending
                            ? null
                            : _sendMessage,
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child:
                                CircularProgressIndicator(
                              strokeWidth: 2,
                              color:
                                  Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.send_rounded,
                            color:
                                Colors.white,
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

  void _showCallDialog(
    BuildContext context, {
    required bool video,
  }) {
    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: Text(
            video
                ? 'Video Call'
                : 'Panggilan Suara',
          ),
          content: Text(
            video
                ? 'Fitur video call siap dihubungkan dengan modul WebRTC RuangWarga.'
                : 'Fitur panggilan suara siap dihubungkan dengan modul CallService.',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }
}

/* ============================================================
   CALLS
   ============================================================ */

class StaffCallsPage
    extends StatelessWidget {
  final String staffId;

  const StaffCallsPage({
    super.key,
    required this.staffId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Riwayat Panggilan',
          style: TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('calls')
            .where(
              'staffId',
              isEqualTo: staffId,
            )
            .orderBy(
              'createdAt',
              descending: true,
            )
            .snapshots(),
        builder: (_, snapshot) {
          if (snapshot.hasError) {
            return const _FirestoreError(
              message:
                  'Gagal memuat panggilan.',
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child:
                  CircularProgressIndicator(),
            );
          }

          final docs =
              snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const _EmptyActivity(
              icon: Icons.call_outlined,
              title:
                  'Belum ada panggilan',
              subtitle:
                  'Riwayat telepon atau video call akan muncul di sini.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) =>
                const SizedBox(height: 10),
            itemBuilder: (_, index) {
              final data =
                  docs[index].data();

              final name =
                  data['citizenName']
                          ?.toString() ??
                      'Warga';

              final type =
                  data['type']?.toString() ??
                      'voice';

              final status =
                  data['status']?.toString() ??
                      'unknown';

              return Container(
                padding:
                    const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.circular(
                    18,
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor:
                          const Color(
                        0xFFECFDF5,
                      ),
                      child: Icon(
                        type == 'video'
                            ? Icons
                                .videocam_rounded
                            : Icons
                                .call_rounded,
                        color:
                            const Color(
                          0xFF16A34A,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: [
                          Text(
                            name,
                            style:
                                const TextStyle(
                              fontWeight:
                                  FontWeight
                                      .w800,
                            ),
                          ),
                          const SizedBox(
                              height: 4),
                          Text(
                            type == 'video'
                                ? 'Video Call'
                                : 'Panggilan Suara',
                            style:
                                const TextStyle(
                              fontSize: 11,
                              color: Color(
                                  0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      status,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight:
                            FontWeight.w700,
                        color:
                            Color(0xFF16A34A),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/* ============================================================
   DOCUMENTS
   ============================================================ */

class StaffDocumentsPage
    extends StatelessWidget {
  final String staffId;

  const StaffDocumentsPage({
    super.key,
    required this.staffId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Dokumen Warga',
          style: TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('documents')
            .where(
              'staffId',
              isEqualTo: staffId,
            )
            .orderBy(
              'createdAt',
              descending: true,
            )
            .snapshots(),
        builder: (_, snapshot) {
          if (snapshot.hasError) {
            return const _FirestoreError(
              message:
                  'Gagal memuat dokumen.',
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child:
                  CircularProgressIndicator(),
            );
          }

          final docs =
              snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const _EmptyActivity(
              icon: Icons.folder_open_rounded,
              title:
                  'Belum ada dokumen',
              subtitle:
                  'Dokumen warga yang ditangani Staff akan muncul di sini.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) =>
                const SizedBox(height: 10),
            itemBuilder: (_, index) {
              final data =
                  docs[index].data();

              final title =
                  data['title']
                          ?.toString() ??
                      data['documentName']
                          ?.toString() ??
                      'Dokumen';

              final citizen =
                  data['citizenName']
                          ?.toString() ??
                      'Warga';

              final status =
                  data['status']?.toString() ??
                      'pending';

              return Container(
                padding:
                    const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.circular(
                    18,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration:
                          BoxDecoration(
                        color:
                            const Color(
                          0xFFFFF7ED,
                        ),
                        borderRadius:
                            BorderRadius
                                .circular(
                          14,
                        ),
                      ),
                      child: const Icon(
                        Icons.description_rounded,
                        color:
                            Color(0xFFF59E0B),
                      ),
                    ),
                    const SizedBox(width: 12),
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
                                  FontWeight
                                      .w800,
                            ),
                          ),
                          const SizedBox(
                              height: 4),
                          Text(
                            citizen,
                            style:
                                const TextStyle(
                              fontSize: 11,
                              color: Color(
                                  0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _StatusChip(
                      text: status,
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/* ============================================================
   APPOINTMENTS
   ============================================================ */

class StaffAppointmentsPage
    extends StatelessWidget {
  final String staffId;

  const StaffAppointmentsPage({
    super.key,
    required this.staffId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Pengajuan & Appointment',
          style: TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('appointments')
            .where(
              'staffId',
              isEqualTo: staffId,
            )
            .orderBy(
              'createdAt',
              descending: true,
            )
            .snapshots(),
        builder: (_, snapshot) {
          if (snapshot.hasError) {
            return const _FirestoreError(
              message:
                  'Gagal memuat pengajuan.',
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child:
                  CircularProgressIndicator(),
            );
          }

          final docs =
              snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const _EmptyActivity(
              icon:
                  Icons.assignment_outlined,
              title:
                  'Belum ada pengajuan',
              subtitle:
                  'Appointment atau pengajuan warga akan muncul di sini.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) =>
                const SizedBox(height: 10),
            itemBuilder: (_, index) {
              final data =
                  docs[index].data();

              final title =
                  data['title']
                          ?.toString() ??
                      data['serviceName']
                          ?.toString() ??
                      'Pengajuan Layanan';

              final citizen =
                  data['citizenName']
                          ?.toString() ??
                      'Warga';

              final status =
                  data['status']?.toString() ??
                      'pending';

              return Container(
                padding:
                    const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.circular(
                    18,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration:
                          BoxDecoration(
                        color:
                            const Color(
                          0xFFF5F3FF,
                        ),
                        borderRadius:
                            BorderRadius
                                .circular(
                          14,
                        ),
                      ),
                      child: const Icon(
                        Icons.assignment_rounded,
                        color:
                            Color(0xFF7C3AED),
                      ),
                    ),
                    const SizedBox(width: 12),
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
                                  FontWeight
                                      .w800,
                            ),
                          ),
                          const SizedBox(
                              height: 4),
                          Text(
                            citizen,
                            style:
                                const TextStyle(
                              fontSize: 11,
                              color: Color(
                                  0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _StatusChip(
                      text: status,
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/* ============================================================
   ACTIVITY
   ============================================================ */

class StaffActivityPage
    extends StatelessWidget {
  final String staffId;

  const StaffActivityPage({
    super.key,
    required this.staffId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Aktivitas Staff',
          style: TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('staff_activity')
            .where(
              'staffId',
              isEqualTo: staffId,
            )
            .orderBy(
              'createdAt',
              descending: true,
            )
            .limit(100)
            .snapshots(),
        builder: (_, snapshot) {
          if (snapshot.hasError) {
            return const _FirestoreError(
              message:
                  'Gagal memuat aktivitas Staff.',
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child:
                  CircularProgressIndicator(),
            );
          }

          final docs =
              snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const _EmptyActivity(
              icon:
                  Icons.history_rounded,
              title:
                  'Belum ada aktivitas',
              subtitle:
                  'Aktivitas Staff akan tercatat di halaman ini.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) =>
                const SizedBox(height: 10),
            itemBuilder: (_, index) {
              final data =
                  docs[index].data();

              final action =
                  data['action']?.toString() ??
                      'Aktivitas';

              final description =
                  data['description']
                          ?.toString() ??
                      '';

              return Container(
                padding:
                    const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.circular(
                    18,
                  ),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor:
                          Color(0xFFEFF6FF),
                      child: Icon(
                        Icons.history_rounded,
                        color:
                            Color(0xFF2563EB),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: [
                          Text(
                            action,
                            style:
                                const TextStyle(
                              fontWeight:
                                  FontWeight
                                      .w800,
                            ),
                          ),
                          if (description
                              .isNotEmpty)
                            const SizedBox(
                                height: 4),
                          if (description
                              .isNotEmpty)
                            Text(
                              description,
                              style:
                                  const TextStyle(
                                fontSize: 11,
                                color: Color(
                                    0xFF64748B),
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
      ),
    );
  }
}

/* ============================================================
   STAFF INFORMATION
   ============================================================ */

class StaffInformationPage
    extends StatelessWidget {
  final DocumentSnapshot<
      Map<String, dynamic>> staff;

  const StaffInformationPage({
    super.key,
    required this.staff,
  });

  @override
  Widget build(BuildContext context) {
    final data =
        staff.data() ?? {};

    final permissions =
        data['permissions'];

    final List<String> permissionList =
        permissions is List
            ? permissions
                .map((e) => e.toString())
                .toList()
            : [
                'chat',
                'voice_call',
                'documents',
                'appointments',
              ];

    return Scaffold(
      backgroundColor:
          const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Informasi Staff',
          style: TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _InfoTile(
            title: 'Nama',
            value:
                data['name']?.toString() ??
                    '-',
            icon: Icons.person_rounded,
          ),
          _InfoTile(
            title: 'Email',
            value:
                data['email']?.toString() ??
                    '-',
            icon: Icons.email_rounded,
          ),
          _InfoTile(
            title: 'Role',
            value:
                data['role']?.toString() ??
                    'staff',
            icon: Icons.security_rounded,
          ),
          _InfoTile(
            title: 'Instansi',
            value:
                data['institutionName']
                        ?.toString() ??
                    '-',
            icon:
                Icons.account_balance_rounded,
          ),
          _InfoTile(
            title: 'Status',
            value:
                data['status']?.toString() ??
                    '-',
            icon: Icons.toggle_on_rounded,
          ),
          const SizedBox(height: 18),
          const Text(
            'Hak Akses',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          ...permissionList.map(
            (permission) => Container(
              margin:
                  const EdgeInsets.only(
                bottom: 8,
              ),
              padding:
                  const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                    BorderRadius.circular(15),
                border: Border.all(
                  color:
                      const Color(0xFFE2E8F0),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color:
                        Color(0xFF16A34A),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _permissionName(
                      permission,
                    ),
                    style:
                        const TextStyle(
                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _permissionName(String value) {
    switch (value) {
      case 'chat':
        return 'Chat dengan Warga';
      case 'voice_call':
        return 'Panggilan Suara';
      case 'video_call':
        return 'Video Call';
      case 'documents':
        return 'Dokumen';
      case 'appointments':
        return 'Appointment';
      case 'reports':
        return 'Laporan';
      default:
        return value;
    }
  }
}

/* ============================================================
   SMALL WIDGETS
   ============================================================ */

class _InfoTile extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _InfoTile({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin:
          const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor:
                const Color(0xFFEFF6FF),
            child: Icon(
              icon,
              color:
                  const Color(0xFF2563EB),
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
                  style: const TextStyle(
                    fontSize: 10,
                    color:
                        Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight:
                        FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip
    extends StatelessWidget {
  final String text;

  const _StatusChip({
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    Color color;

    switch (text.toLowerCase()) {
      case 'approved':
      case 'completed':
      case 'success':
      case 'accepted':
        color = const Color(0xFF16A34A);
        break;
      case 'rejected':
      case 'cancelled':
        color = const Color(0xFFDC2626);
        break;
      default:
        color = const Color(0xFFF59E0B);
    }

    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color:
            color.withValues(alpha: .10),
        borderRadius:
            BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _EmptyActivity
    extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyActivity({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(35),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color:
                    const Color(0xFFEFF6FF),
                borderRadius:
                    BorderRadius.circular(25),
              ),
              child: Icon(
                icon,
                size: 40,
                color:
                    const Color(0xFF2563EB),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight:
                    FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color:
                    Color(0xFF64748B),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FirestoreError
    extends StatelessWidget {
  final String message;

  const _FirestoreError({
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 55,
              color:
                  Color(0xFFDC2626),
            ),
            const SizedBox(height: 15),
            const Text(
              'Data belum dapat dimuat',
              style: TextStyle(
                fontSize: 18,
                fontWeight:
                    FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign:
                  TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color:
                    Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterOption {
  final String value;
  final String label;

  const _FilterOption({
    required this.value,
    required this.label,
  });
}

class _FilterSheet
    extends StatelessWidget {
  final String title;
  final String selectedValue;
  final List<_FilterOption> options;

  const _FilterSheet({
    required this.title,
    required this.selectedValue,
    required this.options,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize:
              MainAxisSize.min,
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 19,
                fontWeight:
                    FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            ...options.map(
              (option) => ListTile(
                contentPadding:
                    EdgeInsets.zero,
                leading: Icon(
                  option.value ==
                          selectedValue
                      ? Icons.check_circle_rounded
                      : Icons.circle_outlined,
                  color: option.value ==
                          selectedValue
                      ? const Color(
                          0xFF2563EB)
                      : const Color(
                          0xFF94A3B8),
                ),
                title: Text(
                  option.label,
                  style: TextStyle(
                    fontWeight:
                        option.value ==
                                selectedValue
                            ? FontWeight.w800
                            : FontWeight.w500,
                  ),
                ),
                onTap: () {
                  Navigator.of(context)
                      .pop(option.value);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* ============================================================
   STAFF FORM
   ============================================================ */

class StaffFormPage
    extends StatefulWidget {
  final DocumentSnapshot<
      Map<String, dynamic>>? staff;

  final List<Map<String, String>>
      institutions;

  const StaffFormPage({
    super.key,
    this.staff,
    required this.institutions,
  });

  @override
  State<StaffFormPage> createState() =>
      _StaffFormPageState();
}

class _StaffFormPageState
    extends State<StaffFormPage> {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final GlobalKey<FormState> _formKey =
      GlobalKey<FormState>();

  late final TextEditingController
      _nameController;

  late final TextEditingController
      _emailController;

  late final TextEditingController
      _passwordController;

  String _selectedInstitutionId = '';
  String _selectedStatus = 'active';

  bool _obscurePassword = true;
  bool _isLoading = false;

  bool get _isEdit =>
      widget.staff != null;

  @override
  void initState() {
    super.initState();

    final data =
        widget.staff?.data() ?? {};

    _nameController =
        TextEditingController(
      text:
          data['name']?.toString() ?? '',
    );

    _emailController =
        TextEditingController(
      text:
          data['email']?.toString() ?? '',
    );

    _passwordController =
        TextEditingController();

    _selectedInstitutionId =
        data['institutionId']
                ?.toString() ??
            (widget.institutions.isNotEmpty
                ? widget.institutions
                    .first['id']!
                : '');

    _selectedStatus =
        data['status']?.toString() ==
                'inactive'
            ? 'inactive'
            : 'active';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _saveStaff() async {
    if (!(_formKey.currentState
            ?.validate() ??
        false)) {
      return;
    }

    if (_isLoading) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final name =
          _nameController.text.trim();

      final email =
          _emailController.text.trim();

      final password =
          _passwordController.text.trim();

      final selected =
          widget.institutions.where(
        (item) =>
            item['id'] ==
            _selectedInstitutionId,
      );

      final institutionName =
          selected.isNotEmpty
              ? selected.first['name'] ??
                  'Instansi'
              : 'Instansi';

      if (_isEdit) {
        await _firestore
            .collection('users')
            .doc(widget.staff!.id)
            .update({
          'name': name,
          'institutionId':
              _selectedInstitutionId,
          'institutionName':
              institutionName,
          'status': _selectedStatus,

          /*
           * Hak akses Staff
           */
          'permissions': [
            'chat',
            'voice_call',
            'video_call',
            'documents',
            'appointments',
            'reports',
          ],

          'updatedAt':
              FieldValue.serverTimestamp(),
        });
      } else {
        if (password.length < 6) {
          throw Exception(
            'Password minimal 6 karakter.',
          );
        }

        FirebaseApp? secondaryApp;

        try {
          secondaryApp =
              await Firebase.initializeApp(
            name:
                'staff_${DateTime.now().microsecondsSinceEpoch}',
            options:
                Firebase.app().options,
          );

          final secondaryAuth =
              FirebaseAuth.instanceFor(
            app: secondaryApp,
          );

          final credential =
              await secondaryAuth
                  .createUserWithEmailAndPassword(
            email: email,
            password: password,
          );

          final user =
              credential.user;

          if (user == null) {
            throw Exception(
              'Akun Staff gagal dibuat.',
            );
          }

          await _firestore
              .collection('users')
              .doc(user.uid)
              .set({
            'uid': user.uid,
            'name': name,
            'email': email,
            'role': 'staff',
            'status': _selectedStatus,
            'institutionId':
                _selectedInstitutionId,
            'institutionName':
                institutionName,
            'isOnline': false,
            'isAvailable': true,

            /*
             * FITUR STAFF
             */
            'permissions': [
              'chat',
              'voice_call',
              'video_call',
              'documents',
              'appointments',
              'reports',
            ],

            'canChat': true,
            'canCall': true,
            'canVideoCall': true,
            'canHandleDocuments':
                true,
            'canHandleAppointments':
                true,

            'lastSeen':
                FieldValue.serverTimestamp(),
            'createdAt':
                FieldValue.serverTimestamp(),
            'updatedAt':
                FieldValue.serverTimestamp(),
          });

          await secondaryAuth.signOut();
        } finally {
          if (secondaryApp != null) {
            try {
              await secondaryApp
                  .delete();
            } catch (_) {}
          }
        }
      }

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop(true);
    } on FirebaseAuthException catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            e.message ??
                'Gagal membuat akun Staff.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst(
                  'Exception: ',
                  '',
                ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(
          _isEdit
              ? 'Edit Staff'
              : 'Tambah Staff',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _field(
              controller: _nameController,
              label: 'Nama Staff',
              icon: Icons.person_outline,
              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty) {
                  return 'Nama wajib diisi.';
                }

                return null;
              },
            ),
            const SizedBox(height: 14),
            _field(
              controller: _emailController,
              label: 'Email',
              icon: Icons.email_outlined,
              enabled: !_isEdit,
              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty) {
                  return 'Email wajib diisi.';
                }

                if (!value.contains('@')) {
                  return 'Email tidak valid.';
                }

                return null;
              },
            ),
            if (!_isEdit) ...[
              const SizedBox(height: 14),
              _field(
                controller:
                    _passwordController,
                label: 'Password',
                icon:
                    Icons.lock_outline_rounded,
                obscureText:
                    _obscurePassword,
                suffix: IconButton(
                  onPressed: () {
                    setState(() {
                      _obscurePassword =
                          !_obscurePassword;
                    });
                  },
                  icon: Icon(
                    _obscurePassword
                        ? Icons
                            .visibility_off
                        : Icons
                            .visibility,
                  ),
                ),
                validator: (value) {
                  if (value == null ||
                      value.length < 6) {
                    return 'Minimal 6 karakter.';
                  }

                  return null;
                },
              ),
            ],
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value:
                  _selectedInstitutionId
                          .isEmpty
                      ? null
                      : _selectedInstitutionId,
              decoration:
                  const InputDecoration(
                labelText: 'Instansi',
                prefixIcon: Icon(
                  Icons.business_outlined,
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              items: widget.institutions
                  .map(
                    (item) =>
                        DropdownMenuItem<
                            String>(
                      value: item['id'],
                      child: Text(
                        item['name'] ?? '',
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) {
                  return;
                }

                setState(() {
                  _selectedInstitutionId =
                      value;
                });
              },
              validator: (value) {
                if (value == null ||
                    value.isEmpty) {
                  return 'Pilih instansi.';
                }

                return null;
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: _selectedStatus,
              decoration:
                  const InputDecoration(
                labelText: 'Status',
                prefixIcon: Icon(
                  Icons.toggle_on_outlined,
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              items: const [
                DropdownMenuItem(
                  value: 'active',
                  child: Text('Aktif'),
                ),
                DropdownMenuItem(
                  value: 'inactive',
                  child: Text('Nonaktif'),
                ),
              ],
              onChanged: (value) {
                if (value == null) {
                  return;
                }

                setState(() {
                  _selectedStatus =
                      value;
                });
              },
            ),
            const SizedBox(height: 25),
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                onPressed: _isLoading
                    ? null
                    : _saveStaff,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child:
                            CircularProgressIndicator(
                          strokeWidth: 2,
                          color:
                              Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.save_rounded,
                      ),
                label: Text(
                  _isLoading
                      ? 'Menyimpan...'
                      : 'Simpan Staff',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController
        controller,
    required String label,
    required IconData icon,
    bool enabled = true,
    bool obscureText = false,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled:
          enabled && !_isLoading,
      obscureText: obscureText,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}