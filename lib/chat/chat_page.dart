
import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import 'chat_service.dart';
import '../call/call_service.dart';
import '../call/voice_call_page.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _searchController =
      TextEditingController();

  final ChatService _chatService = ChatService();
  final CallService _callService = CallService();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _incomingCallSubscription;

  final List<_ChatItem> _chats = const [
    _ChatItem(
      id: 'dukcapil',
      name: 'Dukcapil',
      category: 'Pemerintahan',
      message: 'Layanan administrasi kependudukan',
      icon: Icons.account_balance_rounded,
      color: Colors.indigo,
    ),
    _ChatItem(
      id: 'police',
      name: 'Kepolisian',
      category: 'Layanan Polisi',
      message: 'Layanan pengaduan dan bantuan polisi',
      icon: Icons.local_police_rounded,
      color: Colors.blue,
    ),
    _ChatItem(
      id: 'health',
      name: 'Layanan Kesehatan',
      category: 'Kesehatan',
      message: 'Konsultasi dan layanan kesehatan',
      icon: Icons.local_hospital_rounded,
      color: Colors.green,
    ),
    _ChatItem(
      id: 'government',
      name: 'Kecamatan',
      category: 'Pemerintahan',
      message: 'Informasi pelayanan kecamatan',
      icon: Icons.location_city_rounded,
      color: Colors.orange,
    ),
    _ChatItem(
      id: 'desa',
      name: 'Desa / Kelurahan',
      category: 'Pemerintahan',
      message: 'Pelayanan administrasi desa',
      icon: Icons.home_work_rounded,
      color: Colors.teal,
    ),
  ];

  List<_ChatItem> _filteredChats = [];

  String? _activeIncomingCallId;
  bool _showingIncomingCall = false;

  @override
  void initState() {
    super.initState();

    _filteredChats = _chats;
    _searchController.addListener(_filterChats);

    _listenForIncomingCalls();
  }

  // ============================================================
  // INCOMING CALL LISTENER
  // ============================================================

  void _listenForIncomingCalls() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    _incomingCallSubscription?.cancel();

    _incomingCallSubscription =
        _callService.incomingCallsStream(user.uid).listen(
      (snapshot) {
        if (!mounted || _showingIncomingCall) return;

        for (final document in snapshot.docs) {
          final data = document.data();

          final callId = document.id;
          final status = data['status']?.toString();
          final type = data['type']?.toString();

          if (status != 'ringing' || type != 'voice') {
            continue;
          }

          if (_activeIncomingCallId == callId) {
            continue;
          }

          _activeIncomingCallId = callId;
          _showingIncomingCall = true;

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) {
              _showingIncomingCall = false;
              return;
            }

            _showIncomingCallDialog(
              callId: callId,
              data: data,
            );
          });

          break;
        }
      },
      onError: (error) {
        debugPrint('Incoming call error: $error');
      },
    );
  }

  Future<void> _showIncomingCallDialog({
    required String callId,
    required Map<String, dynamic> data,
  }) async {
    if (!mounted) return;

    final callerId = data['callerId']?.toString() ?? '';
    final callerName =
        data['callerName']?.toString() ?? 'Petugas Polisi';

    final institutionName =
        data['institutionName']?.toString() ?? 'Kepolisian';

    if (callerId.isEmpty) {
      _showingIncomingCall = false;
      _activeIncomingCallId = null;
      return;
    }

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return PopScope(
            canPop: false,
            child: AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 82,
                    height: 82,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEFF6FF),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.call,
                      size: 38,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Panggilan Masuk',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    callerName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    institutionName,
                    style: const TextStyle(
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 25),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: 13,
                            ),
                          ),
                          onPressed: () async {
                            try {
                              await _callService.rejectCall(callId);

                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext);
                              }
                            } catch (e) {
                              debugPrint('Reject call error: $e');
                            }
                          },
                          icon: const Icon(Icons.call_end),
                          label: const Text('Tolak'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: 13,
                            ),
                          ),
                          onPressed: () async {
                            try {
                              await _callService.acceptCall(callId);

                              if (!mounted ||
                                  !dialogContext.mounted) {
                                return;
                              }

                              Navigator.pop(dialogContext);

                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => VoiceCallPage(
                                    callId: callId,
                                    remoteUserId: callerId,
                                    remoteUserName: callerName,
                                    institutionName: institutionName,
                                    isCaller: false,
                                    color: const Color(0xFF2563EB),
                                  ),
                                ),
                              );
                            } catch (e) {
                              debugPrint('Accept call error: $e');

                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext);
                              }

                              if (mounted) {
                                _showMessage(
                                  'Gagal menerima panggilan: $e',
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.call),
                          label: const Text('Terima'),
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
    } finally {
      _showingIncomingCall = false;

      if (_activeIncomingCallId == callId) {
        _activeIncomingCallId = null;
      }
    }
  }

  // ============================================================
  // SEARCH
  // ============================================================

  void _filterChats() {
    final query = _searchController.text.toLowerCase().trim();

    if (!mounted) return;

    setState(() {
      _filteredChats = _chats.where((chat) {
        return chat.name.toLowerCase().contains(query) ||
            chat.category.toLowerCase().contains(query) ||
            chat.message.toLowerCase().contains(query);
      }).toList();
    });
  }

  // ============================================================
  // OPEN CHAT
  // ============================================================

  Future<void> _openChat(_ChatItem chat) async {
    try {
      await _chatService.createConversation(
        institutionId: chat.id,
        institutionName: chat.name,
        category: chat.category,
      );

      await _chatService.markMessagesAsRead(chat.id);

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatDetailPage(
            institutionId: chat.id,
            name: chat.name,
            category: chat.category,
            icon: chat.icon,
            color: chat.color,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal membuka chat: $e');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(message),
        ),
      );
  }

  @override
  void dispose() {
    _incomingCallSubscription?.cancel();
    _searchController.removeListener(_filterChats);
    _searchController.dispose();

    super.dispose();
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Chat',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari layanan atau instansi...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: _searchController.clear,
                        icon: const Icon(Icons.clear_rounded),
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFEFF6FF),
                    Color(0xFFF8FAFC),
                  ],
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.support_agent_rounded,
                    size: 42,
                    color: Color(0xFF2563EB),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Butuh bantuan?',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Pilih layanan yang ingin kamu hubungi.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _filteredChats.isEmpty
                ? const Center(
                    child: Text('Layanan tidak ditemukan'),
                  )
                : ListView.separated(
                    itemCount: _filteredChats.length,
                    separatorBuilder: (_, __) => const Divider(
                      height: 1,
                      indent: 88,
                    ),
                    itemBuilder: (context, index) {
                      final chat = _filteredChats[index];

                      return StreamBuilder<int>(
                        stream: _chatService.unreadCountStream(
                          chat.id,
                        ),
                        builder: (context, unreadSnapshot) {
                          final unread = unreadSnapshot.data ?? 0;

                          return StreamBuilder<
                              DocumentSnapshot<Map<String, dynamic>>>(
                            stream: _chatService
                                .conversationReference(chat.id)
                                .snapshots(),
                            builder: (context, conversationSnapshot) {
                              String lastMessage = chat.message;
                              String time = '';

                              if (conversationSnapshot.hasData &&
                                  conversationSnapshot.data!.exists) {
                                final data =
                                    conversationSnapshot.data!.data();

                                lastMessage =
                                    data?['lastMessage']?.toString() ??
                                        chat.message;

                                final timestamp =
                                    data?['lastMessageAt'] as Timestamp?;

                                if (timestamp != null) {
                                  final date = timestamp.toDate();

                                  time =
                                      '${date.hour.toString().padLeft(2, '0')}:'
                                      '${date.minute.toString().padLeft(2, '0')}';
                                }
                              }

                              return ListTile(
                                contentPadding:
                                    const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 7,
                                ),
                                leading: CircleAvatar(
                                  radius: 28,
                                  backgroundColor:
                                      chat.color.withValues(alpha: 0.12),
                                  child: Icon(
                                    chat.icon,
                                    color: chat.color,
                                    size: 27,
                                  ),
                                ),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        chat.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                    if (time.isNotEmpty)
                                      Text(
                                        time,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                  ],
                                ),
                                subtitle: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        lastMessage,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: unread > 0
                                              ? FontWeight.w600
                                              : FontWeight.normal,
                                        ),
                                      ),
                                    ),
                                    if (unread > 0) ...[
                                      const SizedBox(width: 8),
                                      CircleAvatar(
                                        radius: 11,
                                        backgroundColor:
                                            const Color(0xFF2563EB),
                                        child: Text(
                                          unread > 99 ? '99+' : '$unread',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                onTap: () => _openChat(chat),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// CHAT ITEM
// ============================================================

class _ChatItem {
  final String id;
  final String name;
  final String category;
  final String message;
  final IconData icon;
  final Color color;

  const _ChatItem({
    required this.id,
    required this.name,
    required this.category,
    required this.message,
    required this.icon,
    required this.color,
  });
}

// ============================================================
// CHAT DETAIL PAGE
// ============================================================

class ChatDetailPage extends StatefulWidget {
  final String institutionId;
  final String name;
  final String category;
  final IconData icon;
  final Color color;

  const ChatDetailPage({
    super.key,
    required this.institutionId,
    required this.name,
    required this.category,
    required this.icon,
    required this.color,
  });

  @override
  State<ChatDetailPage> createState() => _ChatDetailPageState();
}

class _ChatDetailPageState extends State<ChatDetailPage> {
  final TextEditingController _messageController =
      TextEditingController();

  final ChatService _chatService = ChatService();
  final CallService _callService = CallService();
  final ImagePicker _imagePicker = ImagePicker();

  bool _isSendingImage = false;
  bool _isSendingLocation = false;
  bool _isStartingCall = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _chatService.markMessagesAsRead(widget.institutionId);
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  // ============================================================
  // OUTGOING CALL: WARGA KE PETUGAS
  // ============================================================

  Future<void> _startVoiceCall() async {
    if (_isStartingCall) return;

    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    setState(() {
      _isStartingCall = true;
    });

    try {
      final normalizedInstitution =
          _chatService.normalizeInstitutionId(
        widget.institutionId,
      );

      // Ambil staff berdasarkan institutionId yang sudah dinormalisasi.
      final staffSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where(
            'institutionId',
            isEqualTo: normalizedInstitution,
          )
          .get();

      DocumentSnapshot<Map<String, dynamic>>? selectedStaff;

      for (final document in staffSnapshot.docs) {
        final data = document.data();

        final role = data['role']?.toString().toLowerCase() ?? '';
        final status = data['status']?.toString().toLowerCase() ?? '';

        final isStaff = role == 'staff' ||
            role == 'petugas' ||
            role == 'admin_staff' ||
            role == 'police';

        final isActive = status.isEmpty ||
            status == 'active' ||
            status == 'aktif';

        if (isStaff && isActive) {
          selectedStaff = document;
          break;
        }
      }

      selectedStaff ??=
          staffSnapshot.docs.isNotEmpty ? staffSnapshot.docs.first : null;

      if (selectedStaff == null) {
        _showMessage(
          'Belum ada petugas ${widget.name} yang tersedia.',
        );
        return;
      }

      final staffData = selectedStaff.data() ?? <String, dynamic>{};

      final staffId = selectedStaff.id;

      final staffName =
          (staffData['name'] ??
                  staffData['displayName'] ??
                  'Petugas ${widget.name}')
              .toString();

      final institutionName =
          (staffData['institutionName'] ?? widget.name).toString();

      final callerName =
          currentUser.displayName?.trim().isNotEmpty == true
              ? currentUser.displayName!.trim()
              : 'Warga';

      final conversationId = _chatService.conversationId(
        userId: currentUser.uid,
        institutionId: normalizedInstitution,
      );

      final callId = await _callService.createOutgoingCall(
        callerId: currentUser.uid,
        callerName: callerName,
        receiverId: staffId,
        receiverName: staffName,
        institutionId: normalizedInstitution,
        institutionName: institutionName,
        conversationId: conversationId,
      );

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VoiceCallPage(
            callId: callId,
            remoteUserId: staffId,
            remoteUserName: staffName,
            institutionName: institutionName,
            isCaller: true,
            color: widget.color,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        _showMessage('Gagal memulai panggilan: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isStartingCall = false;
        });
      }
    }
  }

  // ============================================================
  // SEND TEXT
  // ============================================================

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();

    if (message.isEmpty) return;

    _messageController.clear();

    try {
      await _chatService.sendMessage(
        institutionId: widget.institutionId,
        message: message,
        institutionName: widget.name,
        category: widget.category,
      );

      await _chatService.markMessagesAsRead(
        widget.institutionId,
      );
    } catch (e) {
      _messageController.text = message;

      if (!mounted) return;
      _showMessage('Pesan gagal dikirim: $e');
    }
  }

  // ============================================================
  // IMAGE OPTIONS
  // ============================================================

  Future<void> _showImageOptions() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: _imageOption(
                    Icons.photo_library_rounded,
                    'Galeri',
                    () {
                      Navigator.pop(context);
                      _pickImage(ImageSource.gallery);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _imageOption(
                    Icons.camera_alt_rounded,
                    'Kamera',
                    () {
                      Navigator.pop(context);
                      _pickImage(ImageSource.camera);
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _imageOption(
    IconData icon,
    String title,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 22),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
              color: const Color(0xFF2563EB),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isSendingImage) return;

    try {
      final pickedFile = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
      );

      if (pickedFile == null) return;

      final file = File(pickedFile.path);

      if (!mounted) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Kirim gambar?'),
            content: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.file(
                file,
                height: 260,
                fit: BoxFit.cover,
              ),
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
                child: const Text('Kirim'),
              ),
            ],
          );
        },
      );

      if (confirmed != true) return;

      setState(() {
        _isSendingImage = true;
      });

      await _chatService.sendImageMessage(
        institutionId: widget.institutionId,
        imageFile: file,
        institutionName: widget.name,
        category: widget.category,
      );

      await _chatService.markMessagesAsRead(
        widget.institutionId,
      );

      if (mounted) {
        _showMessage('Gambar berhasil dikirim.');
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Gagal mengirim gambar: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSendingImage = false;
        });
      }
    }
  }

  // ============================================================
  // LOCATION
  // ============================================================

  Future<void> _sendCurrentLocation() async {
    if (_isSendingLocation) return;

    try {
      setState(() {
        _isSendingLocation = true;
      });

      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw Exception('GPS belum aktif.');
      }

      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Izin lokasi belum diberikan.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Kirim lokasi?'),
            content: Text(
              'Latitude: ${position.latitude}\n'
              'Longitude: ${position.longitude}',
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
                child: const Text('Kirim'),
              ),
            ],
          );
        },
      );

      if (confirmed != true) return;

      await _chatService.sendLocationMessage(
        institutionId: widget.institutionId,
        latitude: position.latitude,
        longitude: position.longitude,
        institutionName: widget.name,
        category: widget.category,
      );

      await _chatService.markMessagesAsRead(
        widget.institutionId,
      );

      if (mounted) {
        _showMessage('Lokasi berhasil dikirim.');
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Gagal mengirim lokasi: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSendingLocation = false;
        });
      }
    }
  }

  Future<void> _openLocation(
    double latitude,
    double longitude,
  ) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/'
      '?api=1&query=$latitude,$longitude',
    );

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        throw Exception('Tidak dapat membuka Google Maps.');
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Gagal membuka lokasi: $e');
      }
    }
  }

  // ============================================================
  // MESSAGE HELPERS
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(message),
        ),
      );
  }

  double? _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value == null) return null;
    return double.tryParse(value.toString());
  }

  // ============================================================
  // MESSAGE BUILDER
  // ============================================================

  Widget _buildMessage(Map<String, dynamic> data) {
    final message = data['message']?.toString() ?? '';
    final senderType = data['senderType']?.toString() ?? '';
    final type = data['type']?.toString() ?? 'text';

    final isMe = senderType == 'citizen';

    final timestamp = data['createdAt'] as Timestamp?;

    String time = '';

    if (timestamp != null) {
      final date = timestamp.toDate();

      time =
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    }

    Widget content;

    if (type == 'image') {
      content = _buildImageMessage(data, isMe, time);
    } else if (type == 'location') {
      content = _buildLocationMessage(data, isMe, time);
    } else if (type == 'call') {
      content = _buildCallMessage(data, isMe, time);
    } else {
      content = _buildTextMessage(message, isMe, time);
    }

    return Align(
      alignment:
          isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: content,
    );
  }

  // ============================================================
  // TEXT MESSAGE
  // ============================================================

  Widget _buildTextMessage(
    String message,
    bool isMe,
    String time,
  ) {
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.78,
      ),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: isMe ? const Color(0xFF2563EB) : Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(17),
          topRight: const Radius.circular(17),
          bottomLeft: Radius.circular(isMe ? 17 : 5),
          bottomRight: Radius.circular(isMe ? 5 : 17),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              message,
              style: TextStyle(
                color: isMe
                    ? Colors.white
                    : const Color(0xFF0F172A),
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            time,
            style: TextStyle(
              fontSize: 9,
              color: isMe
                  ? Colors.white70
                  : const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // IMAGE MESSAGE
  // ============================================================

  Widget _buildImageMessage(
    Map<String, dynamic> data,
    bool isMe,
    String time,
  ) {
    final imageUrl = data['imageUrl']?.toString() ?? '';

    if (imageUrl.isEmpty) {
      return _buildTextMessage(
        'Gambar tidak tersedia',
        isMe,
        time,
      );
    }

    return Container(
      width: 240,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: isMe ? const Color(0xFF2563EB) : Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          GestureDetector(
            onTap: () {
              showDialog<void>(
                context: context,
                barrierColor: Colors.black87,
                builder: (dialogContext) {
                  return GestureDetector(
                    onTap: () => Navigator.pop(dialogContext),
                    child: InteractiveViewer(
                      child: Image.network(
                        imageUrl,
                        fit: BoxFit.contain,
                      ),
                    ),
                  );
                },
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                imageUrl,
                width: 230,
                height: 230,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) {
                  return const SizedBox(
                    width: 230,
                    height: 230,
                    child: Icon(Icons.broken_image, size: 45),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(6),
            child: Text(
              time,
              style: TextStyle(
                fontSize: 9,
                color: isMe
                    ? Colors.white70
                    : const Color(0xFF94A3B8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // LOCATION MESSAGE
  // ============================================================

  Widget _buildLocationMessage(
    Map<String, dynamic> data,
    bool isMe,
    String time,
  ) {
    final latitude = _toDouble(data['latitude']);
    final longitude = _toDouble(data['longitude']);

    if (latitude == null || longitude == null) {
      return _buildTextMessage(
        'Lokasi tidak tersedia',
        isMe,
        time,
      );
    }

    return Container(
      width: 260,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isMe ? const Color(0xFF2563EB) : Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.location_on,
                color: isMe ? Colors.white : Colors.red,
              ),
              const SizedBox(width: 8),
              Text(
                'Lokasi',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isMe ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${latitude.toStringAsFixed(6)}, '
            '${longitude.toStringAsFixed(6)}',
            style: TextStyle(
              fontSize: 11,
              color: isMe ? Colors.white70 : Colors.grey,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                _openLocation(latitude, longitude);
              },
              icon: const Icon(Icons.map_outlined),
              label: const Text('Buka Google Maps'),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              time,
              style: TextStyle(
                fontSize: 9,
                color: isMe ? Colors.white70 : Colors.grey,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CALL MESSAGE
  // ============================================================

  Widget _buildCallMessage(
    Map<String, dynamic> data,
    bool isMe,
    String time,
  ) {
    final message = data['message']?.toString() ?? 'Panggilan';
    final status = data['callStatus']?.toString() ?? '';

    return Container(
      width: 240,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isMe ? const Color(0xFF2563EB) : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.call,
                color: isMe ? Colors.white : Colors.blue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isMe ? Colors.white : Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            status,
            style: TextStyle(
              fontSize: 11,
              color: isMe ? Colors.white70 : Colors.grey,
            ),
          ),
          const SizedBox(height: 5),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              time,
              style: TextStyle(
                fontSize: 9,
                color: isMe ? Colors.white70 : Colors.grey,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // EMPTY CHAT
  // ============================================================

  Widget _buildEmptyChat() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.chat_bubble_outline_rounded,
            size: 60,
            color: Color(0xFF94A3B8),
          ),
          SizedBox(height: 12),
          Text(
            'Belum ada pesan',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Color(0xFF334155),
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Mulai percakapan dengan layanan ini.',
            style: TextStyle(
              color: Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: widget.color.withValues(alpha: 0.12),
              child: Icon(
                widget.icon,
                color: widget.color,
                size: 21,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    widget.category,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Panggilan suara',
            onPressed: _isStartingCall ? null : _startVoiceCall,
            icon: const Icon(
              Icons.phone_outlined,
              color: Color(0xFF2563EB),
            ),
          ),
          IconButton(
            onPressed: () {
              _showMessage('Informasi layanan akan tersedia berikutnya.');
            },
            icon: const Icon(Icons.info_outline_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: _chatService.messagesStream(
                widget.institutionId,
              ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Terjadi kesalahan mengambil pesan.\n\n'
                        '${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final docs = snapshot.data?.docs ?? [];

                if (docs.isEmpty) {
                  return _buildEmptyChat();
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 18, 14, 18),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    return _buildMessage(docs[index].data());
                  },
                );
              },
            ),
          ),
          if (_isSendingImage || _isSendingLocation)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              color: Colors.white,
              child: Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _isSendingImage
                        ? 'Mengupload gambar...'
                        : 'Mengirim lokasi...',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(7, 8, 7, 8),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(
                    color: Color(0xFFE2E8F0),
                  ),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed:
                        _isSendingImage ? null : _showImageOptions,
                    icon: const Icon(Icons.image_outlined),
                  ),
                  IconButton(
                    onPressed: _isSendingLocation
                        ? null
                        : _sendCurrentLocation,
                    icon: const Icon(Icons.location_on_outlined),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      maxLines: 4,
                      minLines: 1,
                      decoration: InputDecoration(
                        hintText: 'Tulis pesan...',
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: _sendMessage,
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
  