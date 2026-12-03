
import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../call/call_service.dart';
import '../call/voice_call_page.dart';

class PoliceStaffPage extends StatefulWidget {
  const PoliceStaffPage({super.key});

  @override
  State<PoliceStaffPage> createState() => _PoliceStaffPageState();
}

class _PoliceStaffPageState extends State<PoliceStaffPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  int _currentIndex = 0;

  String _staffName = 'Petugas Polisi';
  String _institutionName = 'Kepolisian';
  String _institutionId = 'police';

  bool _loadingProfile = true;

  final CallService _callService = CallService();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _incomingCallSubscription;

  final Set<String> _handledIncomingCallIds = <String>{};

  bool _incomingListenerStarted = false;
  bool _incomingDialogVisible = false;

  @override
  void initState() {
    super.initState();

    _loadStaffProfile().then((_) {
      if (!mounted) return;
      _listenForIncomingCalls();
    });
  }

  // ============================================================
  // SET ONLINE / OFFLINE
  // ============================================================

  Future<void> _setStaffOnline(bool isOnline) async {
    final user = _auth.currentUser;

    if (user == null) return;

    try {
      final staffRef = _firestore.collection('users').doc(user.uid);

      final snapshot = await staffRef.get();

      if (!snapshot.exists) {
        debugPrint(
          'Dokumen petugas tidak ditemukan. Status online tidak diubah.',
        );
        return;
      }

      await staffRef.update({
        'isOnline': isOnline,
      });

      debugPrint(
        'Status petugas berhasil diubah: isOnline = $isOnline',
      );
    } catch (e) {
      debugPrint('Gagal mengubah status online petugas: $e');
    }
  }

  // ============================================================
  // LOAD PROFILE
  // ============================================================

  Future<void> _loadStaffProfile() async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        if (mounted) {
          setState(() {
            _loadingProfile = false;
          });
        }
        return;
      }

      final snapshot =
          await _firestore.collection('users').doc(user.uid).get();

      if (snapshot.exists) {
        final data = snapshot.data() ?? {};

        _staffName = (data['name'] ??
                data['displayName'] ??
                'Petugas Polisi')
            .toString();

        _institutionName =
            (data['institutionName'] ?? 'Kepolisian').toString();

        final databaseInstitutionId =
            (data['institutionId'] ?? '').toString().trim().toLowerCase();

        if (databaseInstitutionId.contains('police') ||
            databaseInstitutionId.contains('polisi') ||
            databaseInstitutionId.contains('kepolisian')) {
          _institutionId = 'police';
        }

        await _setStaffOnline(true);
      } else {
        debugPrint('Dokumen profil petugas tidak ditemukan.');
      }
    } catch (e) {
      debugPrint('Gagal mengambil profile staff: $e');
    }

    if (!mounted) return;

    setState(() {
      _loadingProfile = false;
    });
  }

  // ============================================================
  // HELPER
  // ============================================================

  String _firstNonEmpty(List<dynamic> values) {
    for (final value in values) {
      final text = value?.toString().trim() ?? '';

      if (text.isNotEmpty && text != 'null' && text != '-') {
        return text;
      }
    }

    return '';
  }

  // ============================================================
  // HANDLE INCOMING CALL
  // ============================================================

  Future<void> _handleIncomingCall(
    String callId,
    Map<String, dynamic> data,
  ) async {
    final callerId = (data['callerId'] ?? '').toString().trim();
    final conversationId =
        (data['conversationId'] ?? '').toString().trim();

    if (callerId.isEmpty) {
      debugPrint('UID warga pada panggilan masuk kosong.');
      return;
    }

    // Hubungkan panggilan dengan percakapan berdasarkan ID,
    // bukan berdasarkan nama warga.
    if (conversationId.isNotEmpty) {
      try {
        final conversationRef =
            _firestore.collection('conversations').doc(conversationId);

        final conversationSnapshot = await conversationRef.get();

        if (conversationSnapshot.exists) {
          final conversation = conversationSnapshot.data() ?? {};

          final existingCitizenId = _firstNonEmpty([
            conversation['userId'],
            conversation['citizenId'],
            conversation['citizenUid'],
            conversation['userUid'],
            conversation['uid'],
            conversation['citizenID'],
          ]);

          // Jangan menimpa UID jika sudah terhubung ke warga lain.
          if (existingCitizenId.isEmpty ||
              existingCitizenId == callerId) {
            await conversationRef.set({
              'userId': callerId,
              'citizenId': callerId,
              'citizenUid': callerId,
              'userUid': callerId,
              'lastIncomingCallerId': callerId,
              'lastIncomingCallAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          } else {
            debugPrint(
              'UID percakapan berbeda dengan penelepon. '
              'Pengaitan otomatis dibatalkan.',
            );
          }
        }
      } catch (e) {
        debugPrint('Gagal memverifikasi percakapan: $e');
      }
    } else {
      debugPrint(
        'Panggilan tidak memiliki conversationId. '
        'Tidak dilakukan pencarian berdasarkan nama.',
      );
    }

    if (!mounted) return;

    await _showIncomingCallDialog(callId, data);
  }

  // ============================================================
  // INCOMING VOICE CALL LISTENER
  // ============================================================

  void _listenForIncomingCalls() {
    if (!mounted || _incomingListenerStarted) return;

    final user = _auth.currentUser;

    if (user == null) {
      debugPrint('Listener panggilan: pengguna belum login.');
      return;
    }

    _incomingListenerStarted = true;

    debugPrint(
      'Listener panggilan polisi aktif untuk UID: ${user.uid}',
    );

    _incomingCallSubscription =
        _callService.incomingCallsStream(user.uid).listen(
      (snapshot) {
        if (!mounted) return;

        for (final doc in snapshot.docs) {
          final data = doc.data();

          final status =
              (data['status'] ?? '').toString().toLowerCase();

          final type =
              (data['type'] ?? '').toString().toLowerCase();

          final institutionId =
              (data['institutionId'] ?? '').toString().trim().toLowerCase();

          final isPolice = institutionId == 'police' ||
              institutionId == 'polisi' ||
              institutionId == 'kepolisian';

          if (status != 'ringing' ||
              type != 'voice' ||
              !isPolice ||
              _handledIncomingCallIds.contains(doc.id) ||
              _incomingDialogVisible) {
            continue;
          }

          _handledIncomingCallIds.add(doc.id);

          debugPrint('Panggilan masuk ditemukan: ${doc.id}');

          unawaited(_handleIncomingCall(doc.id, data));

          break;
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Listener panggilan polisi error: $error');
      },
    );
  }

  // ============================================================
  // INCOMING CALL DIALOG
  // ============================================================

  Future<void> _showIncomingCallDialog(
    String callId,
    Map<String, dynamic> data,
  ) async {
    if (!mounted || _incomingDialogVisible) return;

    _incomingDialogVisible = true;

    final callerName = (data['callerName'] ?? 'Warga').toString();
    final callerId = (data['callerId'] ?? '').toString();

    final institutionName =
        (data['institutionName'] ?? _institutionName).toString();

    String? result;

    try {
      result = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            icon: const CircleAvatar(
              radius: 30,
              backgroundColor: Color(0xFFDCFCE7),
              child: Icon(
                Icons.call,
                color: Color(0xFF15803D),
                size: 30,
              ),
            ),
            title: const Text('Panggilan Masuk'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  callerName,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Warga sedang menelepon $institutionName.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            actionsAlignment: MainAxisAlignment.spaceEvenly,
            actions: [
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(dialogContext, 'reject');
                },
                icon: const Icon(
                  Icons.call_end,
                  color: Colors.red,
                ),
                label: const Text(
                  'Tolak',
                  style: TextStyle(color: Colors.red),
                ),
              ),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(dialogContext, 'answer');
                },
                icon: const Icon(Icons.call),
                label: const Text('Angkat'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF15803D),
                ),
              ),
            ],
          );
        },
      );
    } catch (e) {
      debugPrint('Dialog panggilan gagal: $e');
    } finally {
      _incomingDialogVisible = false;
    }

    if (!mounted) return;

    if (result == 'reject') {
      try {
        await _callService.rejectCall(callId);
      } catch (e) {
        debugPrint('Gagal menolak panggilan: $e');
      }
      return;
    }

    if (result == 'answer') {
      try {
        await _callService.acceptCall(callId);

        if (!mounted) return;

        await Navigator.push<void>(
          context,
          MaterialPageRoute<void>(
            builder: (_) => VoiceCallPage(
              callId: callId,
              remoteUserId: callerId,
              remoteUserName: callerName,
              institutionName: institutionName,
              isCaller: false,
              color: const Color(0xFF0F766E),
            ),
          ),
        );
      } catch (e) {
        debugPrint('Gagal menerima panggilan: $e');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Panggilan gagal diterima. Silakan coba lagi.',
              ),
            ),
          );
        }
      }
    }
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Keluar dari akun?'),
          content: const Text(
            'Kamu akan keluar dari akun petugas Polisi.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    await _setStaffOnline(false);
    await _auth.signOut();
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (_loadingProfile) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final pages = [
      _buildDashboard(),
      _buildChatPage(),
      _buildAppointmentPage(),
      _buildSimPage(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: pages[_currentIndex],
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Chat',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today),
            label: 'Janji',
          ),
          NavigationDestination(
            icon: Icon(Icons.badge_outlined),
            selectedIcon: Icon(Icons.badge),
            label: 'SIM',
          ),
        ],
      ),
    );
  }

  // ============================================================
  // DASHBOARD
  // ============================================================

  Widget _buildDashboard() {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _loadStaffProfile,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Dashboard Petugas',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Halo, $_staffName 👋',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF0F766E),
                    Color(0xFF14B8A6),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.local_police_outlined,
                      color: Colors.white,
                      size: 31,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Instansi',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _institutionName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Panel pelayanan Polisi',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            _buildStatistics(),
            const SizedBox(height: 24),
            const Text(
              'Akses Cepat',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildQuickAction(
                    icon: Icons.chat_bubble_outline,
                    title: 'Chat Warga',
                    subtitle: 'Percakapan',
                    onTap: () {
                      setState(() {
                        _currentIndex = 1;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildQuickAction(
                    icon: Icons.calendar_month_outlined,
                    title: 'Janji',
                    subtitle: 'Appointment',
                    onTap: () {
                      setState(() {
                        _currentIndex = 2;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildQuickAction(
                    icon: Icons.badge_outlined,
                    title: 'Pengajuan SIM',
                    subtitle: 'Kelola SIM',
                    onTap: () {
                      setState(() {
                        _currentIndex = 3;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildQuickAction(
                    icon: Icons.refresh,
                    title: 'Refresh',
                    subtitle: 'Perbarui data',
                    onTap: _loadStaffProfile,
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
  // STATISTICS
  // ============================================================

  Widget _buildStatistics() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('conversations')
          .where('institutionId', isEqualTo: _institutionId)
          .snapshots(),
      builder: (context, snapshot) {
        int unread = 0;

        if (snapshot.hasData) {
          for (final doc in snapshot.data!.docs) {
            unread += _intValue(doc.data()['unreadForStaff']);
          }
        }

        return Row(
          children: [
            Expanded(
              child: _buildStatCard(
                title: 'Percakapan',
                value: snapshot.hasData
                    ? snapshot.data!.docs.length.toString()
                    : '...',
                icon: Icons.chat_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildStatCard(
                title: 'Belum Dibaca',
                value: unread.toString(),
                icon: Icons.mark_chat_unread_outlined,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: const Color(0xFF0F766E),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFE2E8F0),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                color: const Color(0xFF0F766E),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 3),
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
    );
  }

  // ============================================================
  // CHAT LIST
  // ============================================================

  Widget _buildChatPage() {
    return SafeArea(
      child: Column(
        children: [
          _buildPageHeader(
            title: 'Chat Warga',
            subtitle: 'Percakapan realtime dengan warga',
            icon: Icons.chat_bubble_outline,
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _firestore
                  .collection('conversations')
                  .where('institutionId', isEqualTo: _institutionId)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return _buildError(
                    'Gagal mengambil percakapan.\n${snapshot.error}',
                  );
                }

                final docs = snapshot.data?.docs ?? [];

                if (docs.isEmpty) {
                  return _buildEmpty(
                    icon: Icons.chat_outlined,
                    title: 'Belum ada percakapan',
                    message:
                        'Chat dari warga akan muncul secara realtime.',
                  );
                }

                final sorted = [...docs];

                sorted.sort((a, b) {
                  final aTime =
                      _timestampValue(a.data()['lastMessageAt']);
                  final bTime =
                      _timestampValue(b.data()['lastMessageAt']);

                  return bTime.compareTo(aTime);
                });

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: sorted.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    return _buildConversationCard(sorted[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationCard(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    final userName = (data['userName'] ?? 'Warga').toString();

    final lastMessage =
        (data['lastMessage'] ?? 'Belum ada pesan').toString();

    final unread = _intValue(data['unreadForStaff']);

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PoliceStaffChatPage(
              conversationId: doc.id,
              userName: userName,
              userPhone: (data['phone'] ?? data['phoneNumber'] ?? '')
                  .toString(),
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 27,
              backgroundColor: const Color(0xFFECFDF5),
              child: Text(
                userName.isNotEmpty ? userName[0].toUpperCase() : 'W',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F766E),
                ),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            if (unread > 0)
              Container(
                constraints: const BoxConstraints(minWidth: 25),
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 5,
                ),
                decoration: const BoxDecoration(
                  color: Color(0xFF0F766E),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  unread.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // APPOINTMENT & SIM
  // ============================================================

  Widget _buildAppointmentPage() {
    return const SafeArea(
      child: Center(
        child: Text(
          'Appointment Polisi',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildSimPage() {
    return const SafeArea(
      child: Center(
        child: Text(
          'Pengajuan SIM Polisi',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // PAGE HEADER
  // ============================================================

  Widget _buildPageHeader({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      color: Colors.white,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF0F766E),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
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
  // EMPTY & ERROR
  // ============================================================

  Widget _buildEmpty({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 60,
              color: const Color(0xFF94A3B8),
            ),
            const SizedBox(height: 15),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // HELPERS
  // ============================================================

  int _intValue(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  int _timestampValue(dynamic value) {
    if (value is Timestamp) {
      return value.millisecondsSinceEpoch;
    }

    return 0;
  }

  @override
  void dispose() {
    _incomingCallSubscription?.cancel();
    _callService.dispose();
    super.dispose();
  }
}

// ============================================================
// STAFF CHAT DETAIL
// ============================================================

class PoliceStaffChatPage extends StatefulWidget {
  final String conversationId;
  final String userName;
  final String userPhone;

  const PoliceStaffChatPage({
    super.key,
    required this.conversationId,
    required this.userName,
    this.userPhone = '',
  });

  @override
  State<PoliceStaffChatPage> createState() =>
      _PoliceStaffChatPageState();
}

class _PoliceStaffChatPageState extends State<PoliceStaffChatPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final CallService _callService = CallService();
  final ImagePicker _picker = ImagePicker();

  final TextEditingController _messageController =
      TextEditingController();

  bool _sending = false;
  bool _isCalling = false;

  static const String _cloudName = 'nuh912sx';
  static const String _uploadPreset = 'ruangwarga_upload';

  @override
  void initState() {
    super.initState();
    _markMessagesAsRead();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _callService.dispose();
    super.dispose();
  }

  // ============================================================
  // HELPER
  // ============================================================

  String _firstNonEmpty(List<dynamic> values) {
    for (final value in values) {
      final text = value?.toString().trim() ?? '';

      if (text.isNotEmpty && text != 'null' && text != '-') {
        return text;
      }
    }

    return '';
  }

  // ============================================================
  // MARK READ
  // ============================================================

  Future<void> _markMessagesAsRead() async {
    try {
      final ref = _firestore
          .collection('conversations')
          .doc(widget.conversationId);

      await ref.update({
        'unreadForStaff': 0,
      });

      final messages = await ref
          .collection('messages')
          .where('senderType', isEqualTo: 'citizen')
          .where('isRead', isEqualTo: false)
          .get();

      if (messages.docs.isEmpty) return;

      final batch = _firestore.batch();

      for (final doc in messages.docs) {
        batch.update(doc.reference, {
          'isRead': true,
        });
      }

      await batch.commit();
    } catch (e) {
      debugPrint('Mark read error: $e');
    }
  }

  // ============================================================
  // SEND TEXT
  // ============================================================

  Future<void> _sendText() async {
    final text = _messageController.text.trim();

    if (text.isEmpty || _sending) return;

    final user = _auth.currentUser;

    if (user == null) return;

    setState(() {
      _sending = true;
    });

    try {
      final staffSnapshot =
          await _firestore.collection('users').doc(user.uid).get();

      final staffData = staffSnapshot.data() ?? {};

      final staffName = (staffData['name'] ??
              staffData['displayName'] ??
              'Petugas Polisi')
          .toString();

      final ref = _firestore
          .collection('conversations')
          .doc(widget.conversationId);

      await ref.collection('messages').add({
        'senderId': user.uid,
        'senderType': 'institution',
        'senderName': staffName,
        'message': text,
        'type': 'text',
        'imageUrl': null,
        'latitude': null,
        'longitude': null,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await ref.update({
        'lastMessage': text,
        'lastMessageType': 'text',
        'lastMessageAt': FieldValue.serverTimestamp(),
        'unreadForCitizen': FieldValue.increment(1),
        'unreadForStaff': 0,
        'staffId': user.uid,
        'staffName': staffName,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _messageController.clear();
    } catch (e) {
      _showError('Pesan gagal dikirim.\n$e');
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }
  }

  // ============================================================
  // PICK IMAGE
  // ============================================================

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
        maxHeight: 1600,
      );

      if (file == null) return;

      await _uploadAndSendImage(file);
    } catch (e) {
      _showError('Gagal mengambil foto.\n$e');
    }
  }

  // ============================================================
  // CLOUDINARY
  // ============================================================

  Future<String> _uploadToCloudinary(XFile file) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri);

    request.fields['upload_preset'] = _uploadPreset;

    request.files.add(
      await http.MultipartFile.fromPath('file', file.path),
    );

    final response = await request.send();
    final body = await response.stream.bytesToString();

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Cloudinary gagal: $body');
    }

    final json = jsonDecode(body) as Map<String, dynamic>;

    final secureUrl = json['secure_url']?.toString();

    if (secureUrl == null || secureUrl.isEmpty) {
      throw Exception('URL foto tidak ditemukan.');
    }

    return secureUrl;
  }

  // ============================================================
  // SEND IMAGE
  // ============================================================

  Future<void> _uploadAndSendImage(XFile file) async {
    if (_sending) return;

    final user = _auth.currentUser;

    if (user == null) return;

    setState(() {
      _sending = true;
    });

    try {
      final imageUrl = await _uploadToCloudinary(file);

      final staffSnapshot =
          await _firestore.collection('users').doc(user.uid).get();

      final staffData = staffSnapshot.data() ?? {};

      final staffName = (staffData['name'] ??
              staffData['displayName'] ??
              'Petugas Polisi')
          .toString();

      final ref = _firestore
          .collection('conversations')
          .doc(widget.conversationId);

      await ref.collection('messages').add({
        'senderId': user.uid,
        'senderType': 'institution',
        'senderName': staffName,
        'message': '📷 Mengirim foto',
        'type': 'image',
        'imageUrl': imageUrl,
        'latitude': null,
        'longitude': null,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await ref.update({
        'lastMessage': '📷 Mengirim foto',
        'lastMessageType': 'image',
        'lastMessageAt': FieldValue.serverTimestamp(),
        'unreadForCitizen': FieldValue.increment(1),
        'unreadForStaff': 0,
        'staffId': user.uid,
        'staffName': staffName,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      _showError('Foto gagal dikirim.\n$e');
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }
  }

  // ============================================================
  // LOCATION
  // ============================================================

  Future<void> _sendLocation() async {
    try {
      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        _showError('GPS/lokasi pada perangkat belum aktif.');
        return;
      }

      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showError('Izin lokasi belum diberikan.');
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      await _sendLocationToFirestore(
        position.latitude,
        position.longitude,
      );
    } catch (e) {
      _showError('Gagal mengambil lokasi.\n$e');
    }
  }

  // ============================================================
  // SEND LOCATION FIRESTORE
  // ============================================================

  Future<void> _sendLocationToFirestore(
    double latitude,
    double longitude,
  ) async {
    final user = _auth.currentUser;

    if (user == null) return;

    try {
      final staffSnapshot =
          await _firestore.collection('users').doc(user.uid).get();

      final staffData = staffSnapshot.data() ?? {};

      final staffName = (staffData['name'] ??
              staffData['displayName'] ??
              'Petugas Polisi')
          .toString();

      final ref = _firestore
          .collection('conversations')
          .doc(widget.conversationId);

      await ref.collection('messages').add({
        'senderId': user.uid,
        'senderType': 'institution',
        'senderName': staffName,
        'message': '📍 Mengirim lokasi',
        'type': 'location',
        'imageUrl': null,
        'latitude': latitude,
        'longitude': longitude,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await ref.update({
        'lastMessage': '📍 Mengirim lokasi',
        'lastMessageType': 'location',
        'lastMessageAt': FieldValue.serverTimestamp(),
        'unreadForCitizen': FieldValue.increment(1),
        'unreadForStaff': 0,
        'staffId': user.uid,
        'staffName': staffName,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      _showError('Lokasi gagal dikirim.\n$e');
    }
  }

  // ============================================================
  // CALL CITIZEN
  // ============================================================

  Future<void> _callCitizen() async {
    if (_isCalling) return;

    final currentUser = _auth.currentUser;

    if (currentUser == null) {
      _showError('Sesi petugas berakhir. Silakan login kembali.');
      return;
    }

    setState(() {
      _isCalling = true;
    });

    try {
      final conversationRef =
          _firestore.collection('conversations').doc(widget.conversationId);

      final conversationSnapshot = await conversationRef.get();

      if (!conversationSnapshot.exists) {
        throw Exception('Percakapan warga tidak ditemukan.');
      }

      final conversation = conversationSnapshot.data() ?? {};

      // Prioritaskan UID utama, bukan UID panggilan lama.
      String citizenId = _firstNonEmpty([
        conversation['userId'],
        conversation['citizenId'],
        conversation['citizenUid'],
        conversation['userUid'],
        conversation['uid'],
        conversation['citizenID'],
      ]);

      // Fallback jika struktur lama menggunakan participants.
      if (citizenId.isEmpty && conversation['participants'] is List) {
        final participants =
            (conversation['participants'] as List)
                .map((value) => value.toString().trim())
                .where((id) =>
                    id.isNotEmpty && id != currentUser.uid)
                .toList();

        if (participants.length == 1) {
          citizenId = participants.first;
        }
      }

      if (citizenId.isEmpty || citizenId == currentUser.uid) {
        throw Exception(
          'UID akun warga belum ditemukan pada percakapan ini. '
          'Pastikan userId atau citizenId tersimpan di Firestore.',
        );
      }

      // Verifikasi bahwa UID tersebut benar-benar akun warga.
      final citizenSnapshot =
          await _firestore.collection('users').doc(citizenId).get();

      if (!citizenSnapshot.exists) {
        throw Exception(
          'Akun warga tidak ditemukan. Periksa UID pada percakapan.',
        );
      }

      String callerName =
          currentUser.displayName?.trim() ?? '';

      final staffSnapshot =
          await _firestore.collection('users').doc(currentUser.uid).get();

      final staffData = staffSnapshot.data() ?? {};

      callerName = _firstNonEmpty([
        staffData['name'],
        staffData['fullName'],
        staffData['nama'],
        currentUser.displayName,
        'Petugas Polisi',
      ]);

      final callId = await _callService.createOutgoingCall(
        callerId: currentUser.uid,
        receiverId: citizenId,
        institutionId: 'police',
        institutionName: 'Kepolisian',
        callerName: callerName,
        receiverName: widget.userName,
        conversationId: widget.conversationId,
      );

      if (!mounted) return;

      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => VoiceCallPage(
            callId: callId,
            remoteUserId: citizenId,
            remoteUserName: widget.userName,
            institutionName: 'Kepolisian',
            isCaller: true,
            color: const Color(0xFF0F766E),
          ),
        ),
      );
    } catch (e) {
      debugPrint('Gagal memulai panggilan: $e');

      if (mounted) {
        _showError(
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCalling = false;
        });
      }
    }
  }

  // ============================================================
  // BUILD CHAT
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Color(0xFF0F172A),
        ),
        title: Row(
          children: [
            const CircleAvatar(
              backgroundColor: Color(0xFFECFDF5),
              child: Icon(
                Icons.person_outline,
                color: Color(0xFF0F766E),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.userName,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Telepon',
            onPressed: _isCalling ? null : _callCitizen,
            icon: _isCalling
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.call_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: _firestore
                  .collection('conversations')
                  .doc(widget.conversationId)
                  .collection('messages')
                  .orderBy('createdAt', descending: false)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Gagal mengambil pesan.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                final messages = snapshot.data?.docs ?? [];

                if (messages.isEmpty) {
                  return const Center(
                    child: Text(
                      'Belum ada pesan.',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final data = messages[index].data();

                    return _buildMessageBubble(data);
                  },
                );
              },
            ),
          ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  // ============================================================
  // MESSAGE BUBBLE
  // ============================================================

  Widget _buildMessageBubble(
    Map<String, dynamic> data,
  ) {
    final isStaff = data['senderType'] == 'institution';

    final type = (data['type'] ?? 'text').toString();
    final message = (data['message'] ?? '').toString();
    final imageUrl = (data['imageUrl'] ?? '').toString();

    final latitude = data['latitude'];
    final longitude = data['longitude'];

    return Align(
      alignment:
          isStaff ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: isStaff ? const Color(0xFF0F766E) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: isStaff
              ? null
              : Border.all(
                  color: const Color(0xFFE2E8F0),
                ),
        ),
        child: _buildMessageContent(
          type: type,
          message: message,
          imageUrl: imageUrl,
          latitude: latitude,
          longitude: longitude,
          isStaff: isStaff,
        ),
      ),
    );
  }

  Widget _buildMessageContent({
    required String type,
    required String message,
    required String imageUrl,
    required dynamic latitude,
    required dynamic longitude,
    required bool isStaff,
  }) {
    if (type == 'image' && imageUrl.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.network(
              imageUrl,
              width: 280,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 160,
                  width: 280,
                  color: Colors.black12,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.broken_image_outlined,
                  ),
                );
              },
            ),
          ),
          if (message.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                message,
                style: TextStyle(
                  color: isStaff
                      ? Colors.white
                      : const Color(0xFF0F172A),
                ),
              ),
            ),
        ],
      );
    }

    if (type == 'location' &&
        latitude != null &&
        longitude != null) {
      return InkWell(
        onTap: () {
          _openMap(
            double.tryParse(latitude.toString()) ?? 0,
            double.tryParse(longitude.toString()) ?? 0,
          );
        },
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.location_on,
                color: Colors.white,
                size: 30,
              ),
              const SizedBox(width: 10),
              Text(
                'Buka lokasi',
                style: TextStyle(
                  color: isStaff
                      ? Colors.white
                      : const Color(0xFF0F172A),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 8,
      ),
      child: Text(
        message,
        style: TextStyle(
          color: isStaff
              ? Colors.white
              : const Color(0xFF0F172A),
          height: 1.4,
        ),
      ),
    );
  }

  // ============================================================
  // OPEN MAP
  // ============================================================

  Future<void> _openMap(
    double latitude,
    double longitude,
  ) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
    );

    if (!await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    )) {
      _showError('Tidak dapat membuka Google Maps.');
    }
  }

  // ============================================================
  // MESSAGE INPUT
  // ============================================================

  Widget _buildMessageInput() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
        color: Colors.white,
        child: Row(
          children: [
            IconButton(
              tooltip: 'Lampiran',
              onPressed: _showAttachmentMenu,
              icon: const Icon(
                Icons.add_circle_outline,
                color: Color(0xFF0F766E),
              ),
            ),
            Expanded(
              child: TextField(
                controller: _messageController,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendText(),
                decoration: InputDecoration(
                  hintText: 'Tulis balasan...',
                  filled: true,
                  fillColor: const Color(0xFFF1F5F9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 17,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: Color(0xFF0F766E),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                onPressed: _sending ? null : _sendText,
                icon: _sending
                    ? const SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(
                        Icons.send,
                        color: Colors.white,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ATTACHMENT MENU
  // ============================================================

  void _showAttachmentMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 25),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(28),
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 45,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 20),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Kirim sesuatu',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: _attachmentButton(
                        icon: Icons.camera_alt_outlined,
                        title: 'Kamera',
                        onTap: () {
                          Navigator.pop(bottomSheetContext);
                          _pickImage(ImageSource.camera);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _attachmentButton(
                        icon: Icons.photo_library_outlined,
                        title: 'Galeri',
                        onTap: () {
                          Navigator.pop(bottomSheetContext);
                          _pickImage(ImageSource.gallery);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _attachmentButton(
                        icon: Icons.location_on_outlined,
                        title: 'Lokasi',
                        onTap: () {
                          Navigator.pop(bottomSheetContext);
                          _sendLocation();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _attachmentButton({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFE2E8F0),
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: const Color(0xFF0F766E),
              size: 27,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ERROR
  // ============================================================

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
