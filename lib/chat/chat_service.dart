import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class ChatService {
  ChatService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore =
            firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  // ============================================================
  // CLOUDINARY
  // ============================================================

  static const String cloudinaryCloudName =
      'nuh912sx';

  static const String cloudinaryUploadPreset =
      'ruangwarga_upload';

  // ============================================================
  // INSTITUTION ID
  // ============================================================
  //
  // PENTING:
  //
  // Semua halaman harus menggunakan ID yang sama.
  //
  // Polisi:
  // police
  //
  // Jangan menggunakan:
  // polisi
  // Kepolisian
  // POLICE
  //
  // Karena conversation ID akan berbeda.
  //
  // ============================================================

  static const String policeInstitutionId =
      'police';

  // ============================================================
  // CURRENT USER
  // ============================================================

  User? get currentUser {
    return _auth.currentUser;
  }

  String? get currentUserId {
    return _auth.currentUser?.uid;
  }

  bool get isLoggedIn {
    return _auth.currentUser != null;
  }

  Future<String> getOrCreateUserId() async {
    final User? user = _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Pengguna belum login.',
      );
    }

    return user.uid;
  }

  // ============================================================
  // NORMALIZE INSTITUTION ID
  // ============================================================

  String normalizeInstitutionId(
    String institutionId,
  ) {
    final String value =
        institutionId.trim().toLowerCase();

    if (value == 'polisi' ||
        value == 'kepolisian' ||
        value == 'police') {
      return policeInstitutionId;
    }

    if (value == 'dukcapil' ||
        value == 'disdukcapil' ||
        value == 'government' ||
        value == 'pemerintah') {
      return 'government';
    }

    if (value == 'dokter' ||
        value == 'kesehatan' ||
        value == 'health') {
      return 'health';
    }

    return value;
  }

  // ============================================================
  // CONVERSATION ID
  // ============================================================
  //
  // SATU FORMAT UNTUK SEMUA HALAMAN.
  //
  // Contoh:
  //
  // abc123_police
  // abc123_health
  // abc123_government
  //
  // ============================================================

  String conversationId({
    required String userId,
    required String institutionId,
  }) {
    final String normalizedInstitution =
        normalizeInstitutionId(
      institutionId,
    );

    return '${userId}_$normalizedInstitution';
  }

  // ============================================================
  // CONVERSATION REFERENCE
  // ============================================================

  DocumentReference<Map<String, dynamic>>
      conversationReference(
    String institutionId,
  ) {
    final String? userId =
        currentUserId;

    if (userId == null) {
      throw Exception(
        'Pengguna belum login.',
      );
    }

    final String normalizedInstitution =
        normalizeInstitutionId(
      institutionId,
    );

    return _firestore
        .collection('conversations')
        .doc(
          conversationId(
            userId: userId,
            institutionId:
                normalizedInstitution,
          ),
        );
  }

  // ============================================================
  // CREATE / GET CONVERSATION
  // ============================================================

  Future<
      DocumentReference<Map<String, dynamic>>>
      createConversation({
    required String institutionId,
    required String institutionName,
    required String category,
  }) async {
    final String userId =
        await getOrCreateUserId();

    final User? user =
        _auth.currentUser;

    final String normalizedInstitution =
        normalizeInstitutionId(
      institutionId,
    );

    final DocumentReference<
            Map<String, dynamic>>
        conversation =
        _firestore
            .collection('conversations')
            .doc(
              conversationId(
                userId: userId,
                institutionId:
                    normalizedInstitution,
              ),
            );

    final DocumentSnapshot<
        Map<String, dynamic>> snapshot =
        await conversation.get();

    // ==========================================================
    // DATA WARGA
    // ==========================================================

    final String userName =
        user?.displayName?.trim().isNotEmpty ==
                true
            ? user!.displayName!.trim()
            : 'Pengguna';

    final String userEmail =
        user?.email ?? '';

    // ==========================================================
    // CONVERSATION BARU
    // ==========================================================

    if (!snapshot.exists) {
      await conversation.set({
        'userId': userId,
        'userName': userName,
        'userEmail': userEmail,

        'institutionId':
            normalizedInstitution,

        'institutionName':
            institutionName.trim().isNotEmpty
                ? institutionName.trim()
                : normalizedInstitution,

        'category':
            category.trim().isNotEmpty
                ? category.trim()
                : 'Layanan Publik',

        'staffId': null,
        'staffName': null,

        'lastMessage': '',
        'lastMessageType': 'text',

        'lastMessageAt':
            FieldValue.serverTimestamp(),

        'unreadForStaff': 0,
        'unreadForCitizen': 0,

        'createdAt':
            FieldValue.serverTimestamp(),

        'updatedAt':
            FieldValue.serverTimestamp(),
      });

      return conversation;
    }

    // ==========================================================
    // CONVERSATION SUDAH ADA
    // ==========================================================

    final Map<String, dynamic>
        updateData = {
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'institutionId':
          normalizedInstitution,
      'updatedAt':
          FieldValue.serverTimestamp(),
    };

    if (institutionName
        .trim()
        .isNotEmpty) {
      updateData['institutionName'] =
          institutionName.trim();
    }

    if (category
        .trim()
        .isNotEmpty) {
      updateData['category'] =
          category.trim();
    }

    await conversation.set(
      updateData,
      SetOptions(
        merge: true,
      ),
    );

    return conversation;
  }

  // ============================================================
  // SEND TEXT MESSAGE
  // ============================================================

  Future<void> sendMessage({
    required String institutionId,
    required String message,
    String institutionName = '',
    String category = '',
  }) async {
    final String cleanMessage =
        message.trim();

    if (cleanMessage.isEmpty) {
      return;
    }

    final String userId =
        await getOrCreateUserId();

    final User? user =
        _auth.currentUser;

    final DocumentReference<
            Map<String, dynamic>>
        conversation =
        await createConversation(
      institutionId:
          institutionId,
      institutionName:
          institutionName,
      category:
          category,
    );

    final CollectionReference<
            Map<String, dynamic>>
        messages =
        conversation.collection(
      'messages',
    );

    // ==========================================================
    // TAMBAH PESAN
    // ==========================================================

    await messages.add({
      'senderId': userId,
      'senderType': 'citizen',

      'senderName':
          user?.displayName?.trim().isNotEmpty ==
                  true
              ? user!.displayName!.trim()
              : 'Pengguna',

      'message': cleanMessage,

      'type': 'text',

      'imageUrl': '',

      'latitude': null,
      'longitude': null,

      'isRead': false,

      'createdAt':
          FieldValue.serverTimestamp(),
    });

    // ==========================================================
    // UPDATE CONVERSATION
    // ==========================================================

    await conversation.set(
      {
        'lastMessage':
            cleanMessage,

        'lastMessageType':
            'text',

        'lastMessageAt':
            FieldValue.serverTimestamp(),

        'updatedAt':
            FieldValue.serverTimestamp(),

        'unreadForStaff':
            FieldValue.increment(1),

        'unreadForCitizen':
            0,
      },
      SetOptions(
        merge: true,
      ),
    );
  }

  // ============================================================
  // CLOUDINARY UPLOAD
  // ============================================================

  Future<String> uploadImageToCloudinary(
    File imageFile,
  ) async {
    if (!await imageFile.exists()) {
      throw Exception(
        'File gambar tidak ditemukan.',
      );
    }

    final Uri uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/'
      '$cloudinaryCloudName/image/upload',
    );

    final http.MultipartRequest request =
        http.MultipartRequest(
      'POST',
      uri,
    );

    request.fields[
            'upload_preset'] =
        cloudinaryUploadPreset;

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        imageFile.path,
      ),
    );

    final http.StreamedResponse response =
        await request.send();

    final String responseBody =
        await response.stream
            .bytesToString();

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw Exception(
        'Upload gambar gagal.\n'
        'Status: ${response.statusCode}\n'
        '$responseBody',
      );
    }

    try {
      final dynamic decoded =
          jsonDecode(
        responseBody,
      );

      if (decoded is Map) {
        final dynamic secureUrl =
            decoded['secure_url'];

        if (secureUrl != null &&
            secureUrl
                .toString()
                .trim()
                .isNotEmpty) {
          return secureUrl
              .toString()
              .trim();
        }
      }
    } catch (_) {
      // Gunakan fallback regex.
    }

    final RegExp pattern =
        RegExp(
      r'"secure_url"\s*:\s*"([^"]+)"',
    );

    final Match? match =
        pattern.firstMatch(
      responseBody,
    );

    if (match == null ||
        match.group(1) == null ||
        match.group(1)!
            .trim()
            .isEmpty) {
      throw Exception(
        'URL gambar Cloudinary tidak ditemukan.',
      );
    }

    return match.group(1)!.trim();
  }

  // ============================================================
  // SEND IMAGE MESSAGE
  // ============================================================

  Future<void> sendImageMessage({
    required String institutionId,
    required File imageFile,
    String institutionName = '',
    String category = '',
    String caption = '',
  }) async {
    final String userId =
        await getOrCreateUserId();

    final User? user =
        _auth.currentUser;

    if (!await imageFile.exists()) {
      throw Exception(
        'File foto tidak ditemukan.',
      );
    }

    final DocumentReference<
            Map<String, dynamic>>
        conversation =
        await createConversation(
      institutionId:
          institutionId,
      institutionName:
          institutionName,
      category:
          category,
    );

    // ==========================================================
    // UPLOAD
    // ==========================================================

    final String imageUrl =
        await uploadImageToCloudinary(
      imageFile,
    );

    final String cleanCaption =
        caption.trim();

    // ==========================================================
    // ADD MESSAGE
    // ==========================================================

    await conversation
        .collection('messages')
        .add({
      'senderId': userId,

      'senderType':
          'citizen',

      'senderName':
          user?.displayName?.trim().isNotEmpty ==
                  true
              ? user!.displayName!.trim()
              : 'Pengguna',

      'message':
          cleanCaption,

      'type':
          'image',

      'imageUrl':
          imageUrl,

      'latitude':
          null,

      'longitude':
          null,

      'isRead':
          false,

      'createdAt':
          FieldValue.serverTimestamp(),
    });

    // ==========================================================
    // UPDATE CONVERSATION
    // ==========================================================

    await conversation.set(
      {
        'lastMessage':
            cleanCaption.isEmpty
                ? '📷 Foto'
                : '📷 $cleanCaption',

        'lastMessageType':
            'image',

        'lastMessageAt':
            FieldValue.serverTimestamp(),

        'updatedAt':
            FieldValue.serverTimestamp(),

        'unreadForStaff':
            FieldValue.increment(1),

        'unreadForCitizen':
            0,
      },
      SetOptions(
        merge: true,
      ),
    );
  }

  // ============================================================
  // SEND IMAGE FILE
  // ============================================================
  //
  // Alias supaya halaman chat bisa menggunakan nama yang lebih
  // sederhana.
  //
  // ============================================================

  Future<void> sendImageFile({
    required String institutionId,
    required File imageFile,
    String institutionName = '',
    String category = '',
    String caption = '',
  }) async {
    await sendImageMessage(
      institutionId:
          institutionId,
      imageFile:
          imageFile,
      institutionName:
          institutionName,
      category:
          category,
      caption:
          caption,
    );
  }

  // ============================================================
  // SEND LOCATION
  // ============================================================

  Future<void> sendLocationMessage({
    required String institutionId,
    required double latitude,
    required double longitude,
    String institutionName = '',
    String category = '',
    String locationLabel = '',
  }) async {
    final String userId =
        await getOrCreateUserId();

    final User? user =
        _auth.currentUser;

    if (latitude < -90 ||
        latitude > 90) {
      throw Exception(
        'Latitude tidak valid.',
      );
    }

    if (longitude < -180 ||
        longitude > 180) {
      throw Exception(
        'Longitude tidak valid.',
      );
    }

    final DocumentReference<
            Map<String, dynamic>>
        conversation =
        await createConversation(
      institutionId:
          institutionId,
      institutionName:
          institutionName,
      category:
          category,
    );

    final String messageText =
        locationLabel.trim().isEmpty
            ? '📍 Lokasi saya'
            : '📍 ${locationLabel.trim()}';

    await conversation
        .collection('messages')
        .add({
      'senderId': userId,

      'senderType':
          'citizen',

      'senderName':
          user?.displayName?.trim().isNotEmpty ==
                  true
              ? user!.displayName!.trim()
              : 'Pengguna',

      'message':
          messageText,

      'type':
          'location',

      'imageUrl':
          '',

      'latitude':
          latitude,

      'longitude':
          longitude,

      'locationLabel':
          locationLabel.trim(),

      'isRead':
          false,

      'createdAt':
          FieldValue.serverTimestamp(),
    });

    await conversation.set(
      {
        'lastMessage':
            '📍 Lokasi',

        'lastMessageType':
            'location',

        'lastMessageAt':
            FieldValue.serverTimestamp(),

        'updatedAt':
            FieldValue.serverTimestamp(),

        'unreadForStaff':
            FieldValue.increment(1),

        'unreadForCitizen':
            0,
      },
      SetOptions(
        merge: true,
      ),
    );
  }

  // ============================================================
  // SEND CALL MESSAGE
  // ============================================================
  //
  // Ini belum melakukan video/voice call secara langsung.
  //
  // Fungsinya adalah membuat event panggilan di Firestore.
  // Nantinya bisa kita sambungkan ke:
  //
  // - Agora
  // - ZEGOCLOUD
  // - WebRTC
  //
  // ============================================================

  Future<void> sendCallMessage({
    required String institutionId,
    required String callId,
    required String callType,
    String institutionName = '',
    String category = '',
  }) async {
    final String userId =
        await getOrCreateUserId();

    final DocumentReference<
            Map<String, dynamic>>
        conversation =
        await createConversation(
      institutionId:
          institutionId,
      institutionName:
          institutionName,
      category:
          category,
    );

    final String normalizedCallType =
        callType.toLowerCase() ==
                'video'
            ? 'video'
            : 'voice';

    final String message =
        normalizedCallType == 'video'
            ? '📹 Panggilan video'
            : '📞 Panggilan suara';

    await conversation
        .collection('messages')
        .add({
      'senderId':
          userId,

      'senderType':
          'citizen',

      'senderName':
          currentUser
                  ?.displayName ??
              'Pengguna',

      'message':
          message,

      'type':
          'call',

      'callId':
          callId,

      'callType':
          normalizedCallType,

      'callStatus':
          'calling',

      'imageUrl':
          '',

      'latitude':
          null,

      'longitude':
          null,

      'isRead':
          false,

      'createdAt':
          FieldValue.serverTimestamp(),
    });

    await conversation.set(
      {
        'lastMessage':
            message,

        'lastMessageType':
            'call',

        'lastMessageAt':
            FieldValue.serverTimestamp(),

        'updatedAt':
            FieldValue.serverTimestamp(),

        'unreadForStaff':
            FieldValue.increment(1),

        'unreadForCitizen':
            0,

        'activeCallId':
            callId,

        'activeCallType':
            normalizedCallType,

        'activeCallStatus':
            'calling',
      },
      SetOptions(
        merge: true,
      ),
    );
  }

  // ============================================================
  // UPDATE CALL STATUS
  // ============================================================

  Future<void> updateCallStatus({
    required String institutionId,
    required String callId,
    required String status,
  }) async {
    final DocumentReference<
            Map<String, dynamic>>
        conversation =
        conversationReference(
      institutionId,
    );

    await conversation.set(
      {
        'activeCallId':
            callId,

        'activeCallStatus':
            status,

        'updatedAt':
            FieldValue.serverTimestamp(),
      },
      SetOptions(
        merge: true,
      ),
    );
  }

  // ============================================================
  // MESSAGE STREAM - WARGA
  // ============================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      messagesStream(
    String institutionId,
  ) {
    final String? userId =
        currentUserId;

    if (userId == null) {
      return const Stream.empty();
    }

    final String normalizedInstitution =
        normalizeInstitutionId(
      institutionId,
    );

    return _firestore
        .collection('conversations')
        .doc(
          conversationId(
            userId: userId,
            institutionId:
                normalizedInstitution,
          ),
        )
        .collection('messages')
        .orderBy(
          'createdAt',
          descending: false,
        )
        .snapshots();
  }

  // ============================================================
  // CONVERSATION STREAM - WARGA
  // ============================================================

  Stream<
      DocumentSnapshot<Map<String, dynamic>>>
      conversationStream(
    String institutionId,
  ) {
    final String? userId =
        currentUserId;

    if (userId == null) {
      return const Stream.empty();
    }

    final String normalizedInstitution =
        normalizeInstitutionId(
      institutionId,
    );

    return _firestore
        .collection('conversations')
        .doc(
          conversationId(
            userId: userId,
            institutionId:
                normalizedInstitution,
          ),
        )
        .snapshots();
  }

  // ============================================================
  // GET CONVERSATION - WARGA
  // ============================================================

  Future<
      DocumentSnapshot<Map<String, dynamic>>>
      getConversation(
    String institutionId,
  ) async {
    final String? userId =
        currentUserId;

    if (userId == null) {
      throw Exception(
        'Pengguna belum login.',
      );
    }

    final String normalizedInstitution =
        normalizeInstitutionId(
      institutionId,
    );

    return _firestore
        .collection('conversations')
        .doc(
          conversationId(
            userId: userId,
            institutionId:
                normalizedInstitution,
          ),
        )
        .get();
  }

  // ============================================================
  // MARK WARGA MESSAGES AS READ
  // ============================================================

  Future<void> markMessagesAsRead(
    String institutionId,
  ) async {
    final String? userId =
        currentUserId;

    if (userId == null) {
      return;
    }

    final String normalizedInstitution =
        normalizeInstitutionId(
      institutionId,
    );

    final DocumentReference<
            Map<String, dynamic>>
        conversation =
        _firestore
            .collection('conversations')
            .doc(
              conversationId(
                userId: userId,
                institutionId:
                    normalizedInstitution,
              ),
            );

    final QuerySnapshot<
            Map<String, dynamic>>
        snapshot =
        await conversation
            .collection('messages')
            .where(
              'senderType',
              isEqualTo:
                  'institution',
            )
            .where(
              'isRead',
              isEqualTo:
                  false,
            )
            .get();

    if (snapshot.docs.isNotEmpty) {
      final WriteBatch batch =
          _firestore.batch();

      for (final QueryDocumentSnapshot<
              Map<String, dynamic>>
          doc in snapshot.docs) {
        batch.update(
          doc.reference,
          {
            'isRead': true,
          },
        );
      }

      await batch.commit();
    }

    await conversation.set(
      {
        'unreadForCitizen':
            0,
      },
      SetOptions(
        merge: true,
      ),
    );
  }

  // ============================================================
  // MARK CONVERSATION AS READ
  // ============================================================

  Future<void> markConversationAsRead({
    required String institutionId,
  }) async {
    await markMessagesAsRead(
      institutionId,
    );
  }

  // ============================================================
  // UNREAD COUNT - WARGA
  // ============================================================

  Stream<int> unreadCountStream(
    String institutionId,
  ) {
    final String? userId =
        currentUserId;

    if (userId == null) {
      return Stream.value(0);
    }

    final String normalizedInstitution =
        normalizeInstitutionId(
      institutionId,
    );

    return _firestore
        .collection('conversations')
        .doc(
          conversationId(
            userId: userId,
            institutionId:
                normalizedInstitution,
          ),
        )
        .collection('messages')
        .where(
          'senderType',
          isEqualTo:
              'institution',
        )
        .where(
          'isRead',
          isEqualTo:
              false,
        )
        .snapshots()
        .map(
          (
            QuerySnapshot<
                    Map<String, dynamic>>
                snapshot,
          ) {
            return snapshot.docs.length;
          },
        );
  }

  // ============================================================
  // ALL USER CONVERSATIONS
  // ============================================================
  //
  // Digunakan ChatPage warga.
  //
  // Tidak menggunakan orderBy supaya tidak bergantung pada
  // composite index Firestore.
  //
  // Sorting dilakukan di Flutter.
  //
  // ============================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      userConversationsStream() {
    final String? userId =
        currentUserId;

    if (userId == null) {
      return const Stream.empty();
    }

    return _firestore
        .collection('conversations')
        .where(
          'userId',
          isEqualTo: userId,
        )
        .snapshots();
  }

  // ============================================================
  // STAFF / INSTITUTION CONVERSATIONS
  // ============================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      institutionConversationsStream(
    String institutionId,
  ) {
    if (institutionId.trim().isEmpty) {
      return const Stream.empty();
    }

    final String normalizedInstitution =
        normalizeInstitutionId(
      institutionId,
    );

    return _firestore
        .collection('conversations')
        .where(
          'institutionId',
          isEqualTo:
              normalizedInstitution,
        )
        .snapshots();
  }

  // ============================================================
  // STAFF / INSTITUTION UNREAD COUNT
  // ============================================================

  Stream<int> institutionUnreadCountStream(
    String institutionId,
  ) {
    if (institutionId.trim().isEmpty) {
      return Stream.value(0);
    }

    final String normalizedInstitution =
        normalizeInstitutionId(
      institutionId,
    );

    return _firestore
        .collection('conversations')
        .where(
          'institutionId',
          isEqualTo:
              normalizedInstitution,
        )
        .snapshots()
        .map(
          (
            QuerySnapshot<
                    Map<String, dynamic>>
                snapshot,
          ) {
            int total = 0;

            for (final QueryDocumentSnapshot<
                    Map<String, dynamic>>
                doc in snapshot.docs) {
              final Map<String, dynamic>
                  data =
                  doc.data();

              final dynamic unread =
                  data[
                      'unreadForStaff'];

              if (unread is num) {
                total +=
                    unread.toInt();
              }
            }

            return total;
          },
        );
  }

  // ============================================================
  // GET INSTITUTION CONVERSATION
  // ============================================================

  Future<
      DocumentSnapshot<Map<String, dynamic>>>
      getInstitutionConversation(
    String conversationId,
  ) async {
    return _firestore
        .collection('conversations')
        .doc(conversationId)
        .get();
  }

  // ============================================================
  // MARK STAFF CONVERSATION AS READ
  // ============================================================

  Future<void> markStaffConversationAsRead({
    required String conversationId,
  }) async {
    final DocumentReference<
            Map<String, dynamic>>
        conversation =
        _firestore
            .collection('conversations')
            .doc(conversationId);

    await conversation.set(
      {
        'unreadForStaff': 0,
      },
      SetOptions(
        merge: true,
      ),
    );

    final QuerySnapshot<
            Map<String, dynamic>>
        messages =
        await conversation
            .collection('messages')
            .where(
              'senderType',
              isEqualTo:
                  'citizen',
            )
            .where(
              'isRead',
              isEqualTo:
                  false,
            )
            .get();

    if (messages.docs.isEmpty) {
      return;
    }

    final WriteBatch batch =
        _firestore.batch();

    for (final QueryDocumentSnapshot<
            Map<String, dynamic>>
        doc in messages.docs) {
      batch.update(
        doc.reference,
        {
          'isRead': true,
        },
      );
    }

    await batch.commit();
  }

  // ============================================================
  // SEND STAFF MESSAGE
  // ============================================================
  //
  // Ini penting agar balasan PoliceStaffPage menggunakan
  // format yang sama dengan warga.
  //
  // ============================================================

  Future<void> sendStaffMessage({
    required String conversationId,
    required String message,
    String staffName =
        'Petugas Polisi',
  }) async {
    final User? user =
        _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Petugas belum login.',
      );
    }

    final String cleanMessage =
        message.trim();

    if (cleanMessage.isEmpty) {
      return;
    }

    final DocumentReference<
            Map<String, dynamic>>
        conversation =
        _firestore
            .collection('conversations')
            .doc(conversationId);

    await conversation
        .collection('messages')
        .add({
      'senderId':
          user.uid,

      'senderType':
          'institution',

      'senderName':
          staffName,

      'message':
          cleanMessage,

      'type':
          'text',

      'imageUrl':
          '',

      'latitude':
          null,

      'longitude':
          null,

      'isRead':
          false,

      'createdAt':
          FieldValue.serverTimestamp(),
    });

    await conversation.set(
      {
        'lastMessage':
            cleanMessage,

        'lastMessageType':
            'text',

        'lastMessageAt':
            FieldValue.serverTimestamp(),

        'updatedAt':
            FieldValue.serverTimestamp(),

        'unreadForCitizen':
            FieldValue.increment(1),

        'unreadForStaff':
            0,

        'staffId':
            user.uid,

        'staffName':
            staffName,
      },
      SetOptions(
        merge: true,
      ),
    );
  }

  // ============================================================
  // SEND STAFF IMAGE
  // ============================================================

  Future<void> sendStaffImage({
    required String conversationId,
    required File imageFile,
    String staffName =
        'Petugas Polisi',
    String caption = '',
  }) async {
    final User? user =
        _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Petugas belum login.',
      );
    }

    if (!await imageFile.exists()) {
      throw Exception(
        'File gambar tidak ditemukan.',
      );
    }

    final String imageUrl =
        await uploadImageToCloudinary(
      imageFile,
    );

    final DocumentReference<
            Map<String, dynamic>>
        conversation =
        _firestore
            .collection('conversations')
            .doc(conversationId);

    final String cleanCaption =
        caption.trim();

    await conversation
        .collection('messages')
        .add({
      'senderId':
          user.uid,

      'senderType':
          'institution',

      'senderName':
          staffName,

      'message':
          cleanCaption,

      'type':
          'image',

      'imageUrl':
          imageUrl,

      'latitude':
          null,

      'longitude':
          null,

      'isRead':
          false,

      'createdAt':
          FieldValue.serverTimestamp(),
    });

    await conversation.set(
      {
        'lastMessage':
            cleanCaption.isEmpty
                ? '📷 Foto'
                : '📷 $cleanCaption',

        'lastMessageType':
            'image',

        'lastMessageAt':
            FieldValue.serverTimestamp(),

        'updatedAt':
            FieldValue.serverTimestamp(),

        'unreadForCitizen':
            FieldValue.increment(1),

        'unreadForStaff':
            0,

        'staffId':
            user.uid,

        'staffName':
            staffName,
      },
      SetOptions(
        merge: true,
      ),
    );
  }

  // ============================================================
  // SEND STAFF LOCATION
  // ============================================================

  Future<void> sendStaffLocation({
    required String conversationId,
    required double latitude,
    required double longitude,
    String staffName =
        'Petugas Polisi',
    String locationLabel = '',
  }) async {
    final User? user =
        _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Petugas belum login.',
      );
    }

    final DocumentReference<
            Map<String, dynamic>>
        conversation =
        _firestore
            .collection('conversations')
            .doc(conversationId);

    final String message =
        locationLabel.trim().isEmpty
            ? '📍 Lokasi petugas'
            : '📍 ${locationLabel.trim()}';

    await conversation
        .collection('messages')
        .add({
      'senderId':
          user.uid,

      'senderType':
          'institution',

      'senderName':
          staffName,

      'message':
          message,

      'type':
          'location',

      'imageUrl':
          '',

      'latitude':
          latitude,

      'longitude':
          longitude,

      'locationLabel':
          locationLabel.trim(),

      'isRead':
          false,

      'createdAt':
          FieldValue.serverTimestamp(),
    });

    await conversation.set(
      {
        'lastMessage':
            '📍 Lokasi petugas',

        'lastMessageType':
            'location',

        'lastMessageAt':
            FieldValue.serverTimestamp(),

        'updatedAt':
            FieldValue.serverTimestamp(),

        'unreadForCitizen':
            FieldValue.increment(1),

        'unreadForStaff':
            0,

        'staffId':
            user.uid,

        'staffName':
            staffName,
      },
      SetOptions(
        merge: true,
      ),
    );
  }
}