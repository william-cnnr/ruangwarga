import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../call/call_service.dart';
import '../call/voice_call_page.dart';
import '../services/institution_service.dart';
import 'chat_service.dart';

class ChatDetailPage extends StatefulWidget {
  final String institutionId;
  final String institutionName;
  final String category;
  final IconData icon;
  final Color color;

  const ChatDetailPage({
    super.key,
    required this.institutionId,
    required this.institutionName,
    required this.category,
    required this.icon,
    required this.color,
  });

  @override
  State<ChatDetailPage> createState() => _ChatDetailPageState();
}

class _ChatDetailPageState extends State<ChatDetailPage> {
  final ChatService _chatService = ChatService();
  final InstitutionService _institutionService = InstitutionService();
  final CallService _callService = CallService();

  final TextEditingController _messageController =
      TextEditingController();

  final ScrollController _scrollController = ScrollController();
  final ImagePicker _imagePicker = ImagePicker();

  bool _isSending = false;
  bool _isCalling = false;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _callService.dispose();
    super.dispose();
  }

  // ============================================================
  // NOTIFICATION MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  // ============================================================
  // SEND TEXT MESSAGE
  // ============================================================

  Future<void> _sendMessage() async {
    final String text = _messageController.text.trim();

    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);

    try {
      await _chatService.sendMessage(
        institutionId: widget.institutionId,
        message: text,
      );

      if (!mounted) return;

      _messageController.clear();
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;

      _showMessage('Gagal mengirim pesan: $e');
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  // ============================================================
  // SEND IMAGE
  // ============================================================

  Future<void> _pickImage(ImageSource source) async {
    if (_isSending) return;

    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
      );

      if (pickedFile == null || !mounted) return;

      setState(() => _isSending = true);

      await _chatService.sendImageMessage(
        institutionId: widget.institutionId,
        imageFile: File(pickedFile.path),
      );

      if (!mounted) return;

      _scrollToBottom();
      _showMessage('Gambar berhasil dikirim.');
    } catch (e) {
      if (!mounted) return;

      _showMessage('Gagal mengirim gambar: $e');
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  // ============================================================
  // SEND LOCATION
  // ============================================================

  Future<void> _sendLocation() async {
    if (_isSending) return;

    try {
      final bool serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        _showMessage('Aktifkan lokasi terlebih dahulu.');
        return;
      }

      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;

        _showMessage(
          permission == LocationPermission.deniedForever
              ? 'Izin lokasi ditolak permanen. Aktifkan melalui pengaturan perangkat.'
              : 'Izin lokasi ditolak.',
        );
        return;
      }

      setState(() => _isSending = true);

      final Position position =
          await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      await _chatService.sendMessage(
        institutionId: widget.institutionId,
        message: '📍 Lokasi saya\n'
            '${position.latitude},${position.longitude}',
      );

      if (!mounted) return;

      _scrollToBottom();
      _showMessage('Lokasi berhasil dibagikan.');
    } catch (e) {
      if (!mounted) return;

      _showMessage('Gagal mengirim lokasi: $e');
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  // ============================================================
  // OPEN LOCATION
  // ============================================================

  Future<void> _openLocation(String message) async {
    try {
      final RegExp regex = RegExp(
        r'(-?\d+(?:\.\d+)?),\s*(-?\d+(?:\.\d+)?)',
      );

      final Match? match = regex.firstMatch(message);

      if (match == null) {
        _showMessage('Koordinat lokasi tidak ditemukan.');
        return;
      }

      final String latitude = match.group(1)!;
      final String longitude = match.group(2)!;

      final Uri uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1'
        '&query=$latitude,$longitude',
      );

      final bool opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        _showMessage('Tidak dapat membuka Google Maps.');
      }
    } catch (e) {
      if (!mounted) return;

      _showMessage('Tidak dapat membuka lokasi: $e');
    }
  }

  // ============================================================
  // FIND ACTIVE ONLINE STAFF
  // ============================================================

  Future<String?> _findAvailableStaff() async {
    final User? currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) return null;

    final FirebaseFirestore firestore = FirebaseFirestore.instance;

    // Beberapa instansi mungkin menggunakan ID "polisi",
    // sedangkan dokumen petugas menggunakan ID "police".
    final List<String> institutionIds = <String>[
      widget.institutionId,
    ];

    if (widget.institutionId == 'polisi') {
      institutionIds.add('police');
    } else if (widget.institutionId == 'police') {
      institutionIds.add('polisi');
    }

    const Set<String> excludedRoles = <String>{
      '',
      'citizen',
      'warga',
      'super_admin',
    };

    try {
      for (final String institutionId in institutionIds) {
        final QuerySnapshot<Map<String, dynamic>> snapshot =
            await firestore
                .collection('users')
                .where(
                  'institutionId',
                  isEqualTo: institutionId,
                )
                .where(
                  'status',
                  isEqualTo: 'active',
                )
                .where(
                  'isOnline',
                  isEqualTo: true,
                )
                .get();

        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in snapshot.docs) {
          if (doc.id == currentUser.uid) continue;

          final Map<String, dynamic> data = doc.data();

          final String role = (data['role'] ?? '')
              .toString()
              .trim()
              .toLowerCase();

          if (excludedRoles.contains(role)) continue;

          return doc.id;
        }
      }
    } catch (e, stackTrace) {
      debugPrint('Gagal mencari petugas online: $e');
      debugPrintStack(stackTrace: stackTrace);
    }

    return null;
  }

  // ============================================================
  // CALL INSTITUTION
  // ============================================================

  Future<void> _callInstitution() async {
    if (_isCalling) return;

    final User? currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      _showMessage(
        'Silakan login terlebih dahulu untuk melakukan panggilan.',
      );
      return;
    }

    setState(() => _isCalling = true);

    String? createdCallId;
    bool callPageOpened = false;

    try {
      // 1. Periksa ketersediaan petugas pada instansi.
      final bool hasActiveStaff =
          await _institutionService.hasActiveStaff(
        widget.institutionId,
      );

      if (!mounted) return;

      if (!hasActiveStaff) {
        _showMessage(
          'Belum ada petugas aktif pada layanan ini.',
        );
        return;
      }

      // 2. Cari petugas yang online.
      final String? staffId = await _findAvailableStaff();

      if (!mounted) return;

      if (staffId == null) {
        _showMessage(
          'Belum ada petugas online yang bisa menerima panggilan. '
          'Pastikan petugas sudah login dan status online aktif.',
        );
        return;
      }

      // 3. Ambil data petugas dari Firestore.
      final DocumentSnapshot<Map<String, dynamic>> staffSnapshot =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(staffId)
              .get();

      if (!mounted) return;

      if (!staffSnapshot.exists) {
        _showMessage('Data petugas tidak ditemukan. Coba lagi.');
        return;
      }

      final Map<String, dynamic> staffData =
          staffSnapshot.data() ?? <String, dynamic>{};

      final String staffName = (
        staffData['name'] ??
        staffData['displayName'] ??
        staffData['fullName'] ??
        staffData['nama'] ??
        'Petugas ${widget.institutionName}'
      ).toString();

      final String staffInstitutionId =
          (staffData['institutionId'] ?? widget.institutionId)
              .toString();

      final String institutionName =
          (staffData['institutionName'] ??
                  staffData['namaInstansi'] ??
                  widget.institutionName)
              .toString();

      final String callerName = (
        currentUser.displayName ??
        currentUser.email?.split('@').first ??
        'Warga'
      ).toString();

      // 4. Buat dokumen panggilan di Firestore.
      //
      // receiverName WAJIB diberikan sesuai signature
      // createOutgoingCall() pada CallService.
      //
      // Jangan membuat PeerConnection atau offer di halaman ini.
      // Proses WebRTC dilakukan oleh VoiceCallPage.
      createdCallId = await _callService.createOutgoingCall(
        callerId: currentUser.uid,
        callerName: callerName,
        receiverId: staffId,
        receiverName: staffName,
        institutionId: staffInstitutionId,
        institutionName: institutionName,
      );

      if (!mounted) {
        try {
          await _callService.updateCallStatus(
            callId: createdCallId,
            status: 'ended',
          );
        } catch (e) {
          debugPrint('Gagal menutup panggilan yang dibatalkan: $e');
        }
        return;
      }

      // 5. Buka halaman panggilan suara.
      // VoiceCallPage bertanggung jawab atas WebRTC,
      // mikrofon, offer/answer, dan pertukaran ICE candidate.
      callPageOpened = true;

      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (BuildContext routeContext) {
            return VoiceCallPage(
              callId: createdCallId!,
              remoteUserId: staffId,
              remoteUserName: staffName,
              institutionName: institutionName,
              isCaller: true,
              color: widget.color,
            );
          },
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('Gagal memulai panggilan: $e');
      debugPrintStack(stackTrace: stackTrace);

      // Jika halaman panggilan belum terbuka, jangan biarkan
      // dokumen yang sudah dibuat tertinggal sebagai ringing.
      if (createdCallId != null && !callPageOpened) {
        try {
          await _callService.updateCallStatus(
            callId: createdCallId,
            status: 'ended',
          );
        } catch (statusError) {
          debugPrint(
            'Gagal memperbarui status panggilan: $statusError',
          );
        }
      }

      if (!mounted) return;

      _showMessage('Panggilan gagal dimulai: $e');
    } finally {
      if (mounted) {
        setState(() => _isCalling = false);
      }
    }
  }

  // ============================================================
  // ATTACHMENT MENU
  // ============================================================

  void _showAttachmentMenu() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(28),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                const SizedBox(height: 22),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Kirim sesuatu',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _attachmentItem(
                        icon: Icons.camera_alt_rounded,
                        label: 'Kamera',
                        color: Colors.blue,
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _pickImage(ImageSource.camera);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _attachmentItem(
                        icon: Icons.photo_library_rounded,
                        label: 'Galeri',
                        color: Colors.purple,
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _pickImage(ImageSource.gallery);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _attachmentItem(
                        icon: Icons.location_on_rounded,
                        label: 'Lokasi',
                        color: Colors.red,
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _sendLocation();
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _attachmentItem(
                        icon: Icons.insert_drive_file_rounded,
                        label: 'Dokumen',
                        color: Colors.orange,
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _showMessage(
                            'Fitur dokumen belum diaktifkan.',
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _attachmentItem(
                        icon: Icons.mic_rounded,
                        label: 'Voice Note',
                        color: Colors.teal,
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _showMessage(
                            'Fitur voice note belum diaktifkan.',
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _attachmentItem(
                        icon: Icons.close_rounded,
                        label: 'Tutup',
                        color: Colors.grey,
                        onTap: () => Navigator.pop(sheetContext),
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

  Widget _attachmentItem({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 16,
          horizontal: 8,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: color.withValues(alpha: 0.12),
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 23),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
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
  // INSTITUTION INFO
  // ============================================================

  void _showInstitutionInfo() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 30),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(30),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: widget.color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    widget.icon,
                    color: widget.color,
                    size: 38,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  widget.institutionName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.category,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 24),
                _infoRow(Icons.verified_rounded, 'Layanan resmi'),
                _infoRow(Icons.chat_rounded, 'Chat dengan petugas'),
                _infoRow(
                  Icons.phone_in_talk_rounded,
                  'Panggilan suara',
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _isCalling
                        ? null
                        : () {
                            Navigator.pop(sheetContext);
                            _callInstitution();
                          },
                    icon: const Icon(Icons.phone_rounded),
                    label: const Text('Hubungi Petugas'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.color,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: widget.color.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: widget.color, size: 20),
          ),
          const SizedBox(width: 12),
          Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SCROLL TO BOTTOM
  // ============================================================

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  // ============================================================
  // MESSAGE BUBBLE
  // ============================================================

  Widget _buildMessageBubble(Map<String, dynamic> data) {
    final String senderId = data['senderId']?.toString() ?? '';
    final String currentUserId =
        FirebaseAuth.instance.currentUser?.uid ?? '';

    final bool isMe = senderId.isNotEmpty &&
        currentUserId.isNotEmpty &&
        senderId == currentUserId;

    final String message = data['message']?.toString() ?? '';
    final String type = data['type']?.toString() ?? 'text';

    Timestamp? timestamp;

    if (data['createdAt'] is Timestamp) {
      timestamp = data['createdAt'] as Timestamp;
    }

    final String timeText = timestamp == null
        ? ''
        : _formatTime(timestamp.toDate());

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: EdgeInsets.only(
          left: isMe ? 55 : 12,
          right: isMe ? 12 : 55,
          bottom: 8,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: isMe ? widget.color : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 5),
            bottomRight: Radius.circular(isMe ? 5 : 18),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: _buildMessageContent(
          message: message,
          type: type,
          isMe: isMe,
          timeText: timeText,
          data: data,
        ),
      ),
    );
  }

  Widget _buildMessageContent({
    required String message,
    required String type,
    required bool isMe,
    required String timeText,
    required Map<String, dynamic> data,
  }) {
    final Color textColor = isMe ? Colors.white : Colors.black87;

    if (type == 'image') {
      final String imageUrl =
          data['imageUrl']?.toString() ??
          data['url']?.toString() ??
          '';

      if (imageUrl.isNotEmpty) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                imageUrl,
                width: 230,
                height: 230,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;

                  return SizedBox(
                    width: 230,
                    height: 230,
                    child: Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: widget.color,
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: 230,
                    height: 160,
                    color: Colors.grey.shade200,
                    child: const Center(
                      child: Icon(
                        Icons.broken_image_rounded,
                        size: 42,
                        color: Colors.grey,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 5),
            Text(
              timeText,
              style: TextStyle(
                fontSize: 10,
                color: isMe ? Colors.white70 : Colors.grey.shade500,
              ),
            ),
          ],
        );
      }
    }

    if (message.startsWith('📍')) {
      return InkWell(
        onTap: () => _openLocation(message),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.location_on_rounded,
                  color: isMe ? Colors.white : Colors.red,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Lokasi',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Ketuk untuk membuka Google Maps',
              style: TextStyle(
                color: isMe ? Colors.white70 : Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 5),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                timeText,
                style: TextStyle(
                  fontSize: 10,
                  color: isMe ? Colors.white70 : Colors.grey.shade500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            message,
            style: TextStyle(
              color: textColor,
              fontSize: 14.5,
              height: 1.35,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          timeText,
          style: TextStyle(
            fontSize: 10,
            color: isMe ? Colors.white70 : Colors.grey.shade500,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // FORMAT TIME
  // ============================================================

  String _formatTime(DateTime dateTime) {
    final String hour = dateTime.hour.toString().padLeft(2, '0');
    final String minute =
        dateTime.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  // ============================================================
  // BUILD PAGE
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: Colors.black87,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: widget.color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                widget.icon,
                color: widget.color,
                size: 22,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.institutionName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Layanan publik',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Panggil',
            onPressed: _isCalling ? null : _callInstitution,
            icon: _isCalling
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: widget.color,
                    ),
                  )
                : Icon(
                    Icons.phone_rounded,
                    color: widget.color,
                  ),
          ),
          IconButton(
            tooltip: 'Info',
            onPressed: _showInstitutionInfo,
            icon: const Icon(
              Icons.info_outline_rounded,
              color: Colors.black87,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 11,
            ),
            decoration: BoxDecoration(
              color: widget.color.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: widget.color.withValues(alpha: 0.10),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.shield_rounded,
                  color: widget.color,
                  size: 19,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Komunikasi dengan layanan '
                    '${widget.institutionName}.',
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: _chatService.messagesStream(
                widget.institutionId,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(
                      color: widget.color,
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            color: Colors.red.shade400,
                            size: 45,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Gagal memuat percakapan',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final List<QueryDocumentSnapshot<Map<String, dynamic>>>
                    docs = snapshot.data?.docs ?? [];

                if (docs.isEmpty) return _buildEmptyChat();

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _scrollToBottom();
                });

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 14),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    return _buildMessageBubble(docs[index].data());
                  },
                );
              },
            ),
          ),
          if (_isSending)
            LinearProgressIndicator(
              minHeight: 2,
              color: widget.color,
              backgroundColor: widget.color.withValues(alpha: 0.08),
            ),
          _buildInputArea(),
        ],
      ),
    );
  }

  // ============================================================
  // EMPTY CHAT
  // ============================================================

  Widget _buildEmptyChat() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                color: widget.color.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(
                widget.icon,
                color: widget.color,
                size: 42,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Mulai Percakapan',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              'Sampaikan pertanyaan atau kebutuhan layanan Anda '
              'kepada ${widget.institutionName}.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // INPUT AREA
  // ============================================================

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                tooltip: 'Lampiran',
                onPressed: _showAttachmentMenu,
                icon: const Icon(
                  Icons.add_rounded,
                  color: Colors.black87,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: 44,
                  maxHeight: 120,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: TextField(
                  controller: _messageController,
                  minLines: 1,
                  maxLines: 5,
                  textInputAction: TextInputAction.newline,
                  decoration: const InputDecoration(
                    hintText: 'Tulis pesan...',
                    hintStyle: TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 11,
                    ),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: widget.color,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                tooltip: 'Kirim',
                onPressed: _isSending ? null : _sendMessage,
                icon: Icon(
                  Icons.send_rounded,
                  color: _isSending ? Colors.white54 : Colors.white,
                  size: 21,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}