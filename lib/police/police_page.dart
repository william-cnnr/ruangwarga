import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'police_appointment_page.dart';
import 'police_information_page.dart';
import 'police_report_page.dart';
import 'sim_page.dart';
import 'skck_page.dart';

class PolicePage extends StatefulWidget {
  const PolicePage({super.key});

  @override
  State<PolicePage> createState() => _PolicePageState();
}

class _PolicePageState extends State<PolicePage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String get _userId => _auth.currentUser?.uid ?? '';

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    if (user == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F7FB),
        appBar: AppBar(
          title: const Text('Kepolisian'),
        ),
        body: const Center(
          child: Text(
            'Silakan login terlebih dahulu.',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFF1769AA),
          onRefresh: _refreshPage,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _buildHeader(),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
                sliver: SliverList(
                  delegate: SliverChildListDelegate(
                    [
                      _buildQuickActions(),
                      const SizedBox(height: 24),
                      _buildChatCard(),
                      const SizedBox(height: 24),
                      _buildSimSection(),
                      const SizedBox(height: 24),
                      _buildAppointmentSection(),
                      const SizedBox(height: 24),
                      _buildInformationCard(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // REFRESH
  // ============================================================

  Future<void> _refreshPage() async {
    await Future.delayed(
      const Duration(milliseconds: 600),
    );

    if (mounted) {
      setState(() {});
    }
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader() {
    final user = _auth.currentUser;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F4C81),
            Color(0xFF1769AA),
            Color(0xFF2388D9),
          ],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Material(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    Navigator.of(context).maybePop();
                  },
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.20),
                  ),
                ),
                child: const Icon(
                  Icons.local_police_rounded,
                  color: Colors.white,
                  size: 27,
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),
          const Text(
            'Layanan Kepolisian',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Halo, ${_getUserDisplayName(user)} 👋',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Kelola pengajuan SIM, janji pelayanan,\n'
            'dan komunikasi dengan petugas Kepolisian.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  String _getUserDisplayName(User? user) {
    final name = user?.displayName?.trim();

    if (name != null && name.isNotEmpty) {
      return name.split(' ').first;
    }

    final email = user?.email?.trim();

    if (email != null && email.isNotEmpty) {
      return email.split('@').first;
    }

    return 'Warga';
  }

  // ============================================================
  // QUICK ACTION
  // ============================================================

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Layanan Utama',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: Color(0xFF172033),
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Pilih layanan Kepolisian yang kamu butuhkan.',
          style: TextStyle(
            fontSize: 13,
            color: Color(0xFF7A8497),
          ),
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                icon: Icons.credit_card_rounded,
                title: 'Pengajuan SIM',
                subtitle: 'Buat atau perpanjang SIM',
                iconColor: const Color(0xFF1769AA),
                backgroundColor: const Color(0xFFEAF4FF),
                onTap: _openSimPage,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionCard(
                icon: Icons.calendar_month_rounded,
                title: 'Janji Polisi',
                subtitle: 'Buat jadwal pelayanan',
                iconColor: const Color(0xFF00897B),
                backgroundColor: const Color(0xFFE8F8F5),
                onTap: _openAppointmentPage,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                icon: Icons.verified_user_rounded,
                title: 'Pengajuan SKCK',
                subtitle: 'Ajukan dan urus SKCK',
                iconColor: const Color(0xFF0F766E),
                backgroundColor: const Color(0xFFE6F7F4),
                onTap: _openSkckPage,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionCard(
                icon: Icons.report_problem_rounded,
                title: 'Laporan Polisi',
                subtitle: 'Kirim pengaduan atau laporan',
                iconColor: const Color(0xFFDC2626),
                backgroundColor: const Color(0xFFFFEEEE),
                onTap: _openReportPage,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
    required Color backgroundColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 25,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF172033),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.35,
                  color: Color(0xFF7A8497),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // CHAT CARD
  // ============================================================

  Widget _buildChatCard() {
    if (_userId.isEmpty) {
      return const SizedBox.shrink();
    }

    final conversationId = '${_userId}_police';

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('conversations')
          .doc(conversationId)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();

        final lastMessage =
            (data?['lastMessage'] ?? '').toString().trim();

        final unread = _parseInt(
          data?['unreadForCitizen'],
        );

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: _openPoliceChat,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF4FF),
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: const Icon(
                      Icons.chat_bubble_rounded,
                      color: Color(0xFF1769AA),
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Chat Kepolisian',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF172033),
                                ),
                              ),
                            ),
                            if (unread > 0)
                              Container(
                                padding:
                                    const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE53935),
                                  borderRadius:
                                      BorderRadius.circular(20),
                                ),
                                child: Text(
                                  unread > 99
                                      ? '99+'
                                      : '$unread',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          lastMessage.isEmpty
                              ? 'Hubungi petugas Kepolisian'
                              : lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF7A8497),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: Color(0xFF9AA4B2),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // SIM
  // ============================================================

  Widget _buildSimSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Pengajuan SIM',
          subtitle:
              'Pantau pengajuan SIM kamu secara realtime.',
          icon: Icons.credit_card_rounded,
        ),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore
              .collection('sim_applications')
              .where(
                'userId',
                isEqualTo: _userId,
              )
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _buildErrorCard(
                'Data pengajuan SIM tidak dapat dimuat.',
                onRetry: () => setState(() {}),
              );
            }

            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return _buildLoadingCard();
            }

            final documents = snapshot.data?.docs ?? [];

            if (documents.isEmpty) {
              return _buildEmptyApplicationCard(
                icon: Icons.credit_card_off_rounded,
                title: 'Belum ada pengajuan SIM',
                subtitle:
                    'Kamu belum memiliki pengajuan SIM. '
                    'Silakan buat pengajuan jika membutuhkan layanan.',
                buttonText: 'Ajukan SIM',
                onTap: _openSimPage,
              );
            }

            final sorted = [...documents];

            sorted.sort(
              (a, b) {
                final aDate =
                    _timestampToDate(a.data()['createdAt']);

                final bDate =
                    _timestampToDate(b.data()['createdAt']);

                return bDate.compareTo(aDate);
              },
            );

            return _buildSimApplicationCard(
              sorted.first,
            );
          },
        ),
      ],
    );
  }

  Widget _buildSimApplicationCard(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    final simType =
        (data['simType'] ?? '-').toString();

    final serviceType =
        (data['serviceType'] ?? '-').toString();

    final location =
        (data['location'] ?? '-').toString();

    final status =
        (data['status'] ?? 'pending').toString();

    final statusLabel =
        (data['statusLabel'] ??
                _simStatusLabel(status))
            .toString();

    final date =
        _formatDate(data['appointmentDate']);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color:
                        _statusBackgroundColor(status),
                    borderRadius:
                        BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.credit_card_rounded,
                    color: _statusColor(status),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$simType • $serviceType',
                        maxLines: 1,
                        overflow:
                            TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight:
                              FontWeight.w800,
                          color:
                              Color(0xFF172033),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tanggal pelayanan: $date',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color:
                              Color(0xFF7A8497),
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusChip(
                  label: statusLabel,
                  status: status,
                ),
              ],
            ),
            const SizedBox(height: 17),
            _buildInfoRow(
              Icons.location_on_outlined,
              'Lokasi',
              location,
            ),
            const SizedBox(height: 10),
            _buildInfoRow(
              Icons.info_outline_rounded,
              'Status',
              statusLabel,
            ),
            const SizedBox(height: 17),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _openSimPage,
                    icon: const Icon(
                      Icons.add_circle_outline_rounded,
                      size: 18,
                    ),
                    label:
                        const Text('Pengajuan Baru'),
                    style:
                        OutlinedButton.styleFrom(
                      foregroundColor:
                          const Color(0xFF1769AA),
                      side: const BorderSide(
                        color:
                            Color(0xFFD5E7F7),
                      ),
                      padding:
                          const EdgeInsets.symmetric(
                        vertical: 12,
                      ),
                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(
                          13,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      _showSimDetail(data);
                    },
                    icon: const Icon(
                      Icons.visibility_outlined,
                      size: 18,
                    ),
                    label: const Text('Detail'),
                    style:
                        ElevatedButton.styleFrom(
                      backgroundColor:
                          const Color(0xFF1769AA),
                      foregroundColor:
                          Colors.white,
                      elevation: 0,
                      padding:
                          const EdgeInsets.symmetric(
                        vertical: 12,
                      ),
                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(
                          13,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // APPOINTMENT
  // ============================================================

  Widget _buildAppointmentSection() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Janji Pelayanan',
          subtitle:
              'Pantau jadwal pelayanan Kepolisian kamu.',
          icon: Icons.calendar_month_rounded,
        ),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore
              .collection('police_appointments')
              .where(
                'userId',
                isEqualTo: _userId,
              )
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _buildErrorCard(
                'Data janji pelayanan tidak dapat dimuat.',
                onRetry: () => setState(() {}),
              );
            }

            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return _buildLoadingCard();
            }

            final documents =
                snapshot.data?.docs ?? [];

            if (documents.isEmpty) {
              return _buildEmptyApplicationCard(
                icon: Icons.event_busy_rounded,
                title:
                    'Belum ada janji pelayanan',
                subtitle:
                    'Buat jadwal pelayanan agar kamu '
                    'dapat datang sesuai waktu yang dipilih.',
                buttonText: 'Buat Janji',
                onTap: _openAppointmentPage,
              );
            }

            final sorted = [...documents];

            sorted.sort(
              (a, b) {
                final aDate =
                    _timestampToDate(
                  a.data()['createdAt'],
                );

                final bDate =
                    _timestampToDate(
                  b.data()['createdAt'],
                );

                return bDate.compareTo(aDate);
              },
            );

            return _buildAppointmentCard(
              sorted.first,
            );
          },
        ),
      ],
    );
  }

  Widget _buildAppointmentCard(
    QueryDocumentSnapshot<Map<String, dynamic>>
        document,
  ) {
    final data = document.data();

    final serviceType =
        (data['serviceType'] ?? '-').toString();

    final location =
        (data['location'] ?? '-').toString();

    final appointmentTime =
        (data['appointmentTime'] ?? '-')
            .toString();

    final status =
        (data['status'] ?? 'pending').toString();

    final statusLabel =
        (data['statusLabel'] ??
                _appointmentStatusLabel(status))
            .toString();

    final date =
        _formatDate(data['appointmentDate']);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color:
                        _statusBackgroundColor(status),
                    borderRadius:
                        BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.calendar_month_rounded,
                    color: _statusColor(status),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        serviceType,
                        maxLines: 2,
                        overflow:
                            TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight:
                              FontWeight.w800,
                          color:
                              Color(0xFF172033),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$date • $appointmentTime',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color:
                              Color(0xFF7A8497),
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusChip(
                  label: statusLabel,
                  status: status,
                ),
              ],
            ),
            const SizedBox(height: 17),
            _buildInfoRow(
              Icons.location_on_outlined,
              'Lokasi',
              location,
            ),
            const SizedBox(height: 10),
            _buildInfoRow(
              Icons.event_available_rounded,
              'Jadwal',
              '$date • $appointmentTime',
            ),
            const SizedBox(height: 17),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed:
                        _openAppointmentPage,
                    icon: const Icon(
                      Icons.add_circle_outline_rounded,
                      size: 18,
                    ),
                    label:
                        const Text('Buat Janji'),
                    style:
                        OutlinedButton.styleFrom(
                      foregroundColor:
                          const Color(0xFF00897B),
                      side: const BorderSide(
                        color:
                            Color(0xFFCDEBE6),
                      ),
                      padding:
                          const EdgeInsets.symmetric(
                        vertical: 12,
                      ),
                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(
                          13,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      _showAppointmentDetail(
                        data,
                      );
                    },
                    icon: const Icon(
                      Icons.visibility_outlined,
                      size: 18,
                    ),
                    label: const Text('Detail'),
                    style:
                        ElevatedButton.styleFrom(
                      backgroundColor:
                          const Color(0xFF00897B),
                      foregroundColor:
                          Colors.white,
                      elevation: 0,
                      padding:
                          const EdgeInsets.symmetric(
                        vertical: 12,
                      ),
                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(
                          13,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // SECTION HEADER
  // ============================================================

  Widget _buildSectionHeader({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF4FF),
            borderRadius:
                BorderRadius.circular(13),
          ),
          child: Icon(
            icon,
            color: const Color(0xFF1769AA),
            size: 22,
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
                  fontSize: 18,
                  fontWeight:
                      FontWeight.w800,
                  color:
                      Color(0xFF172033),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color:
                      Color(0xFF7A8497),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // EMPTY
  // ============================================================

  Widget _buildEmptyApplicationCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonText,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFE7EBF2),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F3F8),
              borderRadius:
                  BorderRadius.circular(18),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF7A8497),
              size: 28,
            ),
          ),
          const SizedBox(height: 13),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight:
                  FontWeight.w800,
              color:
                  Color(0xFF172033),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.45,
              color:
                  Color(0xFF7A8497),
            ),
          ),
          const SizedBox(height: 15),
          ElevatedButton.icon(
            onPressed: onTap,
            icon: const Icon(
              Icons.arrow_forward_rounded,
              size: 18,
            ),
            label: Text(buttonText),
            style:
                ElevatedButton.styleFrom(
              backgroundColor:
                  const Color(0xFF1769AA),
              foregroundColor:
                  Colors.white,
              elevation: 0,
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 12,
              ),
              shape:
                  RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(13),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      width: double.infinity,
      height: 180,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(22),
      ),
      child: const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF1769AA),
        ),
      ),
    );
  }

  Widget _buildErrorCard(
    String message, {
    required VoidCallback onRetry,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5F5),
        borderRadius:
            BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFFFD8D8),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFFFE8E8),
              borderRadius:
                  BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFD32F2F),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: Color(0xFF7A3030),
              ),
            ),
          ),
          IconButton(
            onPressed: onRetry,
            icon: const Icon(
              Icons.refresh_rounded,
              color: Color(0xFFD32F2F),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // INFORMATION
  // ============================================================

  Widget _buildInformationCard() {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: _openInformationPage,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFEEF7FF),
                Color(0xFFF7FBFF),
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: const Color(0xFFDCECF9),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.info_outline_rounded,
                  color: Color(0xFF1769AA),
                ),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Informasi Kepolisian',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF172033),
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Lihat informasi SKCK, SIM, janji pelayanan, '
                      'pengaduan, dan layanan Kepolisian lainnya.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: Color(0xFF657083),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Ketuk untuk melihat informasi lengkap  →',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1769AA),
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

  // ============================================================
  // NAVIGATION
  // ============================================================

  Future<void> _openSimPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SimPage(),
      ),
    );
  }

  Future<void> _openAppointmentPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            const PoliceAppointmentPage(),
      ),
    );
  }

  Future<void> _openSkckPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SkckPage(),
      ),
    );
  }

  Future<void> _openReportPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const PoliceReportPage(),
      ),
    );
  }

  Future<void> _openInformationPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const PoliceInformationPage(),
      ),
    );
  }

  // ============================================================
  // POLICE CHAT
  // ============================================================

  Future<void> _openPoliceChat() async {
    if (_userId.isEmpty) {
      _showMessage(
        'Silakan login terlebih dahulu.',
        isError: true,
      );
      return;
    }

    try {
      final user = _auth.currentUser;

      final userSnapshot = await _firestore
          .collection('users')
          .doc(_userId)
          .get();

      final userData =
          userSnapshot.data() ?? {};

      final userName =
          (userData['name'] ??
                  userData['displayName'] ??
                  user?.displayName ??
                  user?.email
                      ?.split('@')
                      .first ??
                  'Warga')
              .toString();

      final userEmail =
          (userData['email'] ??
                  user?.email ??
                  '')
              .toString();

      final conversationId =
          '${_userId}_police';

      final conversationRef = _firestore
          .collection('conversations')
          .doc(conversationId);

      final existing =
          await conversationRef.get();

      if (!existing.exists) {
        await conversationRef.set(
          {
            'userId': _userId,
            'userName': userName,
            'userEmail': userEmail,
            'institutionId': 'police',
            'institutionName': 'Kepolisian',
            'category': 'Kepolisian',
            'staffId': null,
            'staffName': null,
            'lastMessage': '',
            'lastMessageType': 'text',
            'lastMessageAt': null,
            'unreadForStaff': 0,
            'unreadForCitizen': 0,
            'createdAt':
                FieldValue.serverTimestamp(),
            'updatedAt':
                FieldValue.serverTimestamp(),
          },
        );
      }

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PoliceChatPage(
            conversationId: conversationId,
            userId: _userId,
            userName: userName,
            userEmail: userEmail,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Gagal membuka chat Kepolisian.\n$e',
        isError: true,
      );
    }
  }

  // ============================================================
  // SIM DETAIL
  // ============================================================

  void _showSimDetail(
    Map<String, dynamic> data,
  ) {
    final status =
        (data['status'] ?? 'pending')
            .toString();

    final statusLabel =
        (data['statusLabel'] ??
                _simStatusLabel(status))
            .toString();

    _showDetailBottomSheet(
      title: 'Detail Pengajuan SIM',
      icon: Icons.credit_card_rounded,
      children: [
        _buildDetailItem(
          'Jenis SIM',
          (data['simType'] ?? '-')
              .toString(),
        ),
        _buildDetailItem(
          'Jenis Layanan',
          (data['serviceType'] ?? '-')
              .toString(),
        ),
        _buildDetailItem(
          'Lokasi',
          (data['location'] ?? '-')
              .toString(),
        ),
        _buildDetailItem(
          'Tanggal',
          _formatDate(
            data['appointmentDate'],
          ),
        ),
        _buildDetailItem(
          'Status',
          statusLabel,
          valueColor:
              _statusColor(status),
        ),
        _buildDetailItem(
          'Catatan Petugas',
          _safeStaffNotes(
            data['staffNotes'],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // APPOINTMENT DETAIL
  // ============================================================

  void _showAppointmentDetail(
    Map<String, dynamic> data,
  ) {
    final status =
        (data['status'] ?? 'pending')
            .toString();

    final statusLabel =
        (data['statusLabel'] ??
                _appointmentStatusLabel(status))
            .toString();

    _showDetailBottomSheet(
      title: 'Detail Janji Pelayanan',
      icon:
          Icons.calendar_month_rounded,
      children: [
        _buildDetailItem(
          'Pelayanan',
          (data['serviceType'] ?? '-')
              .toString(),
        ),
        _buildDetailItem(
          'Lokasi',
          (data['location'] ?? '-')
              .toString(),
        ),
        _buildDetailItem(
          'Tanggal',
          _formatDate(
            data['appointmentDate'],
          ),
        ),
        _buildDetailItem(
          'Waktu',
          (data['appointmentTime'] ?? '-')
              .toString(),
        ),
        _buildDetailItem(
          'Alasan',
          (data['reason'] ?? '-')
              .toString(),
        ),
        _buildDetailItem(
          'Status',
          statusLabel,
          valueColor:
              _statusColor(status),
        ),
        _buildDetailItem(
          'Catatan Petugas',
          _safeStaffNotes(
            data['staffNotes'],
          ),
        ),
      ],
    );
  }

  String _safeStaffNotes(dynamic value) {
    final result =
        value?.toString().trim() ?? '';

    return result.isEmpty ? '-' : result;
  }

  // ============================================================
  // DETAIL BOTTOM SHEET
  // ============================================================

  void _showDetailBottomSheet({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          constraints: BoxConstraints(
            maxHeight:
                MediaQuery.of(context)
                        .size
                        .height *
                    0.78,
          ),
          decoration:
              const BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.vertical(
              top: Radius.circular(28),
            ),
          ),
          child: SafeArea(
            child:
                SingleChildScrollView(
              padding:
                  const EdgeInsets.fromLTRB(
                20,
                12,
                20,
                24,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 5,
                      decoration:
                          BoxDecoration(
                        color: const Color(
                          0xFFD7DCE4,
                        ),
                        borderRadius:
                            BorderRadius.circular(
                          20,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration:
                            BoxDecoration(
                          color: const Color(
                            0xFFEAF4FF,
                          ),
                          borderRadius:
                              BorderRadius.circular(
                            15,
                          ),
                        ),
                        child: Icon(
                          icon,
                          color:
                              const Color(
                            0xFF1769AA,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          title,
                          style:
                              const TextStyle(
                            fontSize: 20,
                            fontWeight:
                                FontWeight.w800,
                            color:
                                Color(0xFF172033),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ...children,
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child:
                        ElevatedButton(
                      onPressed: () {
                        Navigator.pop(
                          context,
                        );
                      },
                      style:
                          ElevatedButton.styleFrom(
                        backgroundColor:
                            const Color(
                          0xFF1769AA,
                        ),
                        foregroundColor:
                            Colors.white,
                        elevation: 0,
                        padding:
                            const EdgeInsets
                                .symmetric(
                          vertical: 14,
                        ),
                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(
                            14,
                          ),
                        ),
                      ),
                      child: const Text(
                        'Tutup',
                        style: TextStyle(
                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailItem(
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Container(
      width: double.infinity,
      margin:
          const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FC),
        borderRadius:
            BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color:
                  Color(0xFF7A8497),
              fontWeight:
                  FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              color: valueColor ??
                  const Color(
                    0xFF172033,
                  ),
              fontWeight:
                  FontWeight.w700,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // COMMON UI
  // ============================================================

  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
          color:
              const Color(0xFF7A8497),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(
                fontSize: 12,
                color:
                    Color(0xFF657083),
              ),
              children: [
                TextSpan(
                  text: '$label: ',
                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.w700,
                    color:
                        Color(0xFF7A8497),
                  ),
                ),
                TextSpan(
                  text: value,
                  style:
                      const TextStyle(
                    color:
                        Color(0xFF172033),
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip({
    required String label,
    required String status,
  }) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color:
            _statusBackgroundColor(
          status,
        ),
        borderRadius:
            BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color:
              _statusColor(status),
          fontSize: 10,
          fontWeight:
              FontWeight.w800,
        ),
      ),
    );
  }

  // ============================================================
  // STATUS
  // ============================================================

  String _simStatusLabel(
    String status,
  ) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'disetujui':
        return 'Disetujui';

      case 'processing':
      case 'diproses':
        return 'Diproses';

      case 'rejected':
      case 'ditolak':
        return 'Ditolak';

      case 'completed':
      case 'selesai':
        return 'Selesai';

      case 'cancelled':
      case 'dibatalkan':
        return 'Dibatalkan';

      case 'pending':
      default:
        return 'Menunggu';
    }
  }

  String _appointmentStatusLabel(
    String status,
  ) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'disetujui':
        return 'Disetujui';

      case 'confirmed':
      case 'dikonfirmasi':
        return 'Dikonfirmasi';

      case 'processing':
      case 'diproses':
        return 'Diproses';

      case 'rejected':
      case 'ditolak':
        return 'Ditolak';

      case 'completed':
      case 'selesai':
        return 'Selesai';

      case 'cancelled':
      case 'dibatalkan':
        return 'Dibatalkan';

      case 'pending':
      default:
        return 'Menunggu';
    }
  }

  Color _statusColor(
    String status,
  ) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'disetujui':
      case 'confirmed':
      case 'dikonfirmasi':
      case 'completed':
      case 'selesai':
        return const Color(0xFF16845B);

      case 'processing':
      case 'diproses':
        return const Color(0xFF1769AA);

      case 'rejected':
      case 'ditolak':
      case 'cancelled':
      case 'dibatalkan':
        return const Color(0xFFD32F2F);

      case 'pending':
      default:
        return const Color(0xFFD68100);
    }
  }

  Color _statusBackgroundColor(
    String status,
  ) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'disetujui':
      case 'confirmed':
      case 'dikonfirmasi':
      case 'completed':
      case 'selesai':
        return const Color(0xFFE8F7F0);

      case 'processing':
      case 'diproses':
        return const Color(0xFFEAF4FF);

      case 'rejected':
      case 'ditolak':
      case 'cancelled':
      case 'dibatalkan':
        return const Color(0xFFFFEEEE);

      case 'pending':
      default:
        return const Color(0xFFFFF5E5);
    }
  }

  // ============================================================
  // DATA HELPERS
  // ============================================================

  DateTime _timestampToDate(
    dynamic value,
  ) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    if (value is String) {
      return DateTime.tryParse(
            value,
          ) ??
          DateTime(2000);
    }

    return DateTime(2000);
  }

  String _formatDate(
    dynamic value,
  ) {
    if (value == null) {
      return '-';
    }

    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    } else if (value is String) {
      date = DateTime.tryParse(value);
    }

    if (date == null) {
      return value.toString();
    }

    final day =
        date.day.toString().padLeft(2, '0');

    final month =
        date.month.toString().padLeft(2, '0');

    final year =
        date.year.toString();

    return '$day/$month/$year';
  }

  int _parseInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior:
              SnackBarBehavior.floating,
          backgroundColor: isError
              ? const Color(0xFFD32F2F)
              : null,
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(12),
          ),
        ),
      );
  }
}

// ================================================================
// POLICE CHAT PAGE
// ================================================================

class PoliceChatPage extends StatefulWidget {
  final String conversationId;
  final String userId;
  final String userName;
  final String userEmail;

  const PoliceChatPage({
    super.key,
    required this.conversationId,
    required this.userId,
    required this.userName,
    required this.userEmail,
  });

  @override
  State<PoliceChatPage> createState() =>
      _PoliceChatPageState();
}

class _PoliceChatPageState
    extends State<PoliceChatPage> {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final TextEditingController
      _messageController =
      TextEditingController();

  final ScrollController
      _scrollController =
      ScrollController();

  bool _isSending = false;

  DocumentReference<Map<String, dynamic>>
      get _conversationRef {
    return _firestore
        .collection('conversations')
        .doc(widget.conversationId);
  }

  CollectionReference<Map<String, dynamic>>
      get _messagesRef {
    return _conversationRef.collection(
      'messages',
    );
  }

  @override
  void initState() {
    super.initState();

    _markMessagesAsRead();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF5F7FB),
      appBar: AppBar(
        elevation: 0,
        backgroundColor:
            const Color(0xFF1769AA),
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white
                    .withValues(alpha: 0.15),
                borderRadius:
                    BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.local_police_rounded,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Kepolisian',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight:
                        FontWeight.w800,
                  ),
                ),
                Text(
                  'Layanan Kepolisian',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildInfoBanner(),
          Expanded(
            child: _buildMessages(),
          ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  // ============================================================
  // INFO BANNER
  // ============================================================

  Widget _buildInfoBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        15,
        15,
        15,
        5,
      ),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE3E8EF),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF4FF),
              borderRadius:
                  BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: Color(0xFF1769AA),
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Sampaikan pertanyaan atau kebutuhan '
              'pelayanan kepada petugas Kepolisian.',
              style: TextStyle(
                fontSize: 11.5,
                height: 1.4,
                color: Color(0xFF687385),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // MESSAGES
  // ============================================================

  Widget _buildMessages() {
    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: _messagesRef
          .orderBy('createdAt')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'Pesan tidak dapat dimuat.',
              style: TextStyle(
                color: Color(0xFF7A8497),
              ),
            ),
          );
        }

        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child:
                CircularProgressIndicator(
              color: Color(0xFF1769AA),
            ),
          );
        }

        final messages =
            snapshot.data?.docs ?? [];

        if (messages.isEmpty) {
          return _buildEmptyChat();
        }

        WidgetsBinding.instance
            .addPostFrameCallback((_) {
          if (_scrollController
              .hasClients) {
            _scrollController.jumpTo(
              _scrollController
                  .position.maxScrollExtent,
            );
          }
        });

        return ListView.builder(
          controller: _scrollController,
          padding:
              const EdgeInsets.fromLTRB(
            15,
            10,
            15,
            15,
          ),
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final data =
                messages[index].data();

            final senderId =
                (data['senderId'] ?? '')
                    .toString();

            final isMine =
                senderId == widget.userId;

            return _buildMessageBubble(
              data,
              isMine,
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyChat() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color:
                    const Color(0xFFEAF4FF),
                borderRadius:
                    BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.chat_rounded,
                color:
                    Color(0xFF1769AA),
                size: 34,
              ),
            ),
            const SizedBox(height: 15),
            const Text(
              'Belum ada pesan',
              style: TextStyle(
                fontSize: 17,
                fontWeight:
                    FontWeight.w800,
                color:
                    Color(0xFF172033),
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Mulai percakapan dengan petugas '
              'Kepolisian melalui kolom pesan di bawah.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color:
                    Color(0xFF7A8497),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // MESSAGE BUBBLE
  // ============================================================

  Widget _buildMessageBubble(
    Map<String, dynamic> data,
    bool isMine,
  ) {
    final message =
        (data['message'] ?? '')
            .toString();

    final senderName =
        (data['senderName'] ?? '')
            .toString();

    final type =
        (data['type'] ?? 'text')
            .toString();

    final timestamp =
        data['createdAt'];

    final time =
        _formatTime(timestamp);

    return Align(
      alignment: isMine
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Container(
        constraints:
            const BoxConstraints(
          maxWidth: 310,
        ),
        margin:
            const EdgeInsets.only(
          bottom: 10,
        ),
        padding:
            const EdgeInsets.fromLTRB(
          13,
          10,
          13,
          9,
        ),
        decoration: BoxDecoration(
          color: isMine
              ? const Color(0xFF1769AA)
              : Colors.white,
          borderRadius:
              BorderRadius.only(
            topLeft:
                const Radius.circular(17),
            topRight:
                const Radius.circular(17),
            bottomLeft:
                Radius.circular(
              isMine ? 17 : 4,
            ),
            bottomRight:
                Radius.circular(
              isMine ? 4 : 17,
            ),
          ),
          border: isMine
              ? null
              : Border.all(
                  color:
                      const Color(
                    0xFFE3E8EF,
                  ),
                ),
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            if (!isMine &&
                senderName.isNotEmpty)
              Padding(
                padding:
                    const EdgeInsets.only(
                  bottom: 4,
                ),
                child: Text(
                  senderName,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight:
                        FontWeight.w800,
                    color:
                        Color(0xFF1769AA),
                  ),
                ),
              ),
            if (type == 'location')
              _buildLocationMessage(
                data,
                isMine,
              )
            else if (type == 'image')
              _buildImageMessage(
                data,
                isMine,
              )
            else
              Text(
                message,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: isMine
                      ? Colors.white
                      : const Color(
                          0xFF172033,
                        ),
                ),
              ),
            const SizedBox(height: 4),
            Align(
              alignment:
                  Alignment.bottomRight,
              child: Text(
                time,
                style: TextStyle(
                  fontSize: 9,
                  color: isMine
                      ? Colors.white70
                      : const Color(
                          0xFF9AA4B2,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageMessage(
    Map<String, dynamic> data,
    bool isMine,
  ) {
    final imageUrl =
        (data['imageUrl'] ?? '')
            .toString();

    if (imageUrl.isEmpty) {
      return Text(
        (data['message'] ?? 'Gambar')
            .toString(),
        style: TextStyle(
          color: isMine
              ? Colors.white
              : const Color(0xFF172033),
        ),
      );
    }

    return ClipRRect(
      borderRadius:
          BorderRadius.circular(12),
      child: Image.network(
        imageUrl,
        width: 220,
        height: 180,
        fit: BoxFit.cover,
        errorBuilder:
            (context, error, stackTrace) {
          return Container(
            width: 220,
            height: 120,
            color: const Color(
              0xFFF0F2F5,
            ),
            alignment:
                Alignment.center,
            child: const Icon(
              Icons.broken_image_outlined,
              color:
                  Color(0xFF7A8497),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLocationMessage(
    Map<String, dynamic> data,
    bool isMine,
  ) {
    final latitude =
        data['latitude'];

    final longitude =
        data['longitude'];

    return Row(
      mainAxisSize:
          MainAxisSize.min,
      children: [
        Icon(
          Icons.location_on_rounded,
          color: isMine
              ? Colors.white
              : const Color(
                  0xFFE53935,
                ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            'Lokasi dikirim\n'
            '${latitude ?? '-'}, ${longitude ?? '-'}',
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: isMine
                  ? Colors.white
                  : const Color(
                      0xFF172033,
                    ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // INPUT
  // ============================================================

  Widget _buildMessageInput() {
    return SafeArea(
      top: false,
      child: Container(
        padding:
            const EdgeInsets.fromLTRB(
          12,
          9,
          12,
          9,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black
                  .withValues(alpha: 0.05),
              blurRadius: 12,
              offset:
                  const Offset(0, -3),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration:
                    BoxDecoration(
                  color:
                      const Color(
                    0xFFF3F5F8,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    18,
                  ),
                ),
                child: TextField(
                  controller:
                      _messageController,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization:
                      TextCapitalization.sentences,
                  decoration:
                      const InputDecoration(
                    hintText:
                        'Tulis pesan...',
                    hintStyle:
                        TextStyle(
                      color:
                          Color(0xFF9AA4B2),
                      fontSize: 13,
                    ),
                    border:
                        InputBorder.none,
                    contentPadding:
                        EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color:
                  const Color(0xFF1769AA),
              borderRadius:
                  BorderRadius.circular(
                17,
              ),
              child: InkWell(
                borderRadius:
                    BorderRadius.circular(
                  17,
                ),
                onTap:
                    _isSending
                        ? null
                        : _sendMessage,
                child: SizedBox(
                  width: 50,
                  height: 50,
                  child: _isSending
                      ? const Padding(
                          padding:
                              EdgeInsets.all(
                            15,
                          ),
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
                          size: 22,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // SEND MESSAGE
  // ============================================================

  Future<void> _sendMessage() async {
    final message =
        _messageController.text.trim();

    if (message.isEmpty ||
        _isSending) {
      return;
    }

    setState(() {
      _isSending = true;
    });

    try {
      final now =
          FieldValue.serverTimestamp();

      await _messagesRef.add(
        {
          'senderId':
              widget.userId,
          'senderType':
              'citizen',
          'senderName':
              widget.userName,
          'message':
              message,
          'type':
              'text',
          'imageUrl':
              null,
          'latitude':
              null,
          'longitude':
              null,
          'isRead':
              false,
          'createdAt':
              now,
        },
      );

      await _conversationRef.set(
        {
          'userId':
              widget.userId,
          'userName':
              widget.userName,
          'userEmail':
              widget.userEmail,
          'institutionId':
              'police',
          'institutionName':
              'Kepolisian',
          'category':
              'Kepolisian',
          'lastMessage':
              message,
          'lastMessageType':
              'text',
          'lastMessageAt':
              now,
          'updatedAt':
              now,
          'unreadForStaff':
              FieldValue.increment(1),
          'unreadForCitizen':
              0,
        },
        SetOptions(
          merge: true,
        ),
      );

      _messageController.clear();

      await Future.delayed(
        const Duration(
          milliseconds: 100,
        ),
      );

      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Gagal mengirim pesan.\n$e',
          ),
          behavior:
              SnackBarBehavior.floating,
          backgroundColor:
              const Color(0xFFD32F2F),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  // ============================================================
  // READ STATUS
  // ============================================================

  Future<void> _markMessagesAsRead() async {
    try {
      await _conversationRef.update(
        {
          'unreadForCitizen': 0,
        },
      );

      final snapshot =
          await _messagesRef
              .where(
                'senderType',
                isEqualTo:
                    'institution',
              )
              .where(
                'isRead',
                isEqualTo: false,
              )
              .get();

      if (snapshot.docs.isEmpty) {
        return;
      }

      final batch =
          _firestore.batch();

      for (final document
          in snapshot.docs) {
        batch.update(
          document.reference,
          {
            'isRead': true,
          },
        );
      }

      await batch.commit();
    } catch (_) {
      // Tidak menghentikan tampilan chat
      // jika proses update read gagal.
    }
  }

  void _scrollToBottom() {
    if (!_scrollController
        .hasClients) {
      return;
    }

    _scrollController.animateTo(
      _scrollController
          .position
          .maxScrollExtent,
      duration:
          const Duration(
        milliseconds: 250,
      ),
      curve:
          Curves.easeOut,
    );
  }

  String _formatTime(dynamic value) {
    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    }

    if (date == null) {
      return '';
    }

    final hour =
        date.hour.toString().padLeft(
              2,
              '0',
            );

    final minute =
        date.minute.toString().padLeft(
              2,
              '0',
            );

    return '$hour:$minute';
  }
}