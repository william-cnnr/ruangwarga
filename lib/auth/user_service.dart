import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  /// Membuat / memperbarui data profil pengguna di Firestore.
  Future<void> createUserProfile({
    required User user,
    required String name,
    String role = 'citizen',
    String status = 'active',
    String? institutionId,
    String? institutionName,
  }) async {
    final userRef = _users.doc(user.uid);

    final data = <String, dynamic>{
      'uid': user.uid,
      'name': name.trim(),
      'email': user.email ?? '',
      'role': role,
      'status': status,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (institutionId != null && institutionId.trim().isNotEmpty) {
      data['institutionId'] = institutionId.trim();
    }

    if (institutionName != null && institutionName.trim().isNotEmpty) {
      data['institutionName'] = institutionName.trim();
    }

    await userRef.set(
      data,
      SetOptions(merge: true),
    );
  }

  /// Mengambil data profil berdasarkan UID.
  Future<DocumentSnapshot<Map<String, dynamic>>> getUserProfile(
    String uid,
  ) async {
    return await _users.doc(uid).get();
  }

  /// Stream profil pengguna yang sedang login.
  Stream<DocumentSnapshot<Map<String, dynamic>>> currentUserProfileStream() {
    final user = _auth.currentUser;

    if (user == null) {
      return const Stream.empty();
    }

    return _users.doc(user.uid).snapshots();
  }

  /// Mengambil role pengguna yang sedang login.
  Future<String?> getCurrentUserRole() async {
    final user = _auth.currentUser;

    if (user == null) return null;

    final snapshot = await _users.doc(user.uid).get();

    if (!snapshot.exists) return null;

    final data = snapshot.data();

    return data?['role']?.toString();
  }

  /// Mengambil status pengguna yang sedang login.
  Future<String?> getCurrentUserStatus() async {
    final user = _auth.currentUser;

    if (user == null) return null;

    final snapshot = await _users.doc(user.uid).get();

    if (!snapshot.exists) return null;

    final data = snapshot.data();

    return data?['status']?.toString();
  }

  /// Mengecek apakah pengguna adalah Super Admin.
  Future<bool> isSuperAdmin() async {
    final role = await getCurrentUserRole();
    final status = await getCurrentUserStatus();

    return role == 'super_admin' && status == 'active';
  }

  /// Mengubah status akun pengguna.
  Future<void> updateUserStatus({
    required String uid,
    required String status,
  }) async {
    await _users.doc(uid).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Mengubah role pengguna.
  Future<void> updateUserRole({
    required String uid,
    required String role,
  }) async {
    await _users.doc(uid).update({
      'role': role,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}