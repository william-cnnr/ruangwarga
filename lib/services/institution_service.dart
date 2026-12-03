import 'package:cloud_firestore/cloud_firestore.dart';

class InstitutionService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>>
      get _collection =>
          _firestore.collection('institutions');

  // ============================================================
  // GET ACTIVE INSTITUTIONS
  // ============================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getActiveInstitutions() {
    return _collection
        .where(
          'isActive',
          isEqualTo: true,
        )
        .snapshots();
  }

  // ============================================================
  // GET ALL INSTITUTIONS
  // ============================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getAllInstitutions() {
    return _collection.snapshots();
  }

  // ============================================================
  // GET ONE INSTITUTION
  // ============================================================

  Future<DocumentSnapshot<Map<String, dynamic>>>
      getInstitution(
    String id,
  ) {
    return _collection.doc(id).get();
  }

  // ============================================================
  // ADD INSTITUTION
  // ============================================================

  Future<String> addInstitution({
    required String name,
    required String category,
    required String description,
    required String phone,
    required String whatsapp,
    required String email,
    required String address,
    required String serviceHours,
    double? latitude,
    double? longitude,
    String imageUrl = '',
    bool isActive = true,
  }) async {
    final now =
        FieldValue.serverTimestamp();

    final doc =
        await _collection.add({
      'name': name.trim(),
      'category': category.trim(),
      'description': description.trim(),
      'phone': phone.trim(),
      'whatsapp': whatsapp.trim(),
      'email': email.trim(),
      'address': address.trim(),
      'serviceHours': serviceHours.trim(),
      'latitude': latitude,
      'longitude': longitude,
      'imageUrl': imageUrl.trim(),
      'isActive': isActive,

      // Status petugas.
      // 0 = tidak ada petugas aktif.
      // > 0 = ada petugas aktif.
      'activeStaffCount': 0,

      'createdAt': now,
      'updatedAt': now,
    });

    return doc.id;
  }

  // ============================================================
  // UPDATE INSTITUTION
  // ============================================================

  Future<void> updateInstitution({
    required String id,
    required String name,
    required String category,
    required String description,
    required String phone,
    required String whatsapp,
    required String email,
    required String address,
    required String serviceHours,
    double? latitude,
    double? longitude,
    String imageUrl = '',
    bool isActive = true,
  }) async {
    await _collection.doc(id).update({
      'name': name.trim(),
      'category': category.trim(),
      'description': description.trim(),
      'phone': phone.trim(),
      'whatsapp': whatsapp.trim(),
      'email': email.trim(),
      'address': address.trim(),
      'serviceHours': serviceHours.trim(),
      'latitude': latitude,
      'longitude': longitude,
      'imageUrl': imageUrl.trim(),
      'isActive': isActive,
      'updatedAt':
          FieldValue.serverTimestamp(),
    });
  }

  // ============================================================
  // DELETE INSTITUTION
  // ============================================================

  Future<void> deleteInstitution(
    String id,
  ) async {
    await _collection.doc(id).delete();
  }

  // ============================================================
  // SET INSTITUTION STATUS
  // ============================================================

  Future<void> setInstitutionStatus(
    String id,
    bool isActive,
  ) async {
    await _collection.doc(id).update({
      'isActive': isActive,
      'updatedAt':
          FieldValue.serverTimestamp(),
    });
  }

  // ============================================================
  // GET INSTITUTION PHONE
  // ============================================================
  //
  // Satu instansi = satu nomor telepon.
  //
  // Field utama:
  // phone
  //
  // Beberapa nama field alternatif juga didukung
  // supaya data Firestore lama tidak langsung rusak.
  // ============================================================

  Future<String?> getInstitutionPhone(
    String institutionId,
  ) async {
    try {
      final doc =
          await _collection
              .doc(institutionId)
              .get();

      if (!doc.exists) {
        return null;
      }

      final data = doc.data();

      if (data == null) {
        return null;
      }

      final dynamic phoneValue =
          data['phone'] ??
          data['phoneNumber'] ??
          data['nomorTelepon'] ??
          data['telephone'] ??
          data['telepon'];

      if (phoneValue == null) {
        return null;
      }

      final phone =
          phoneValue.toString().trim();

      if (phone.isEmpty) {
        return null;
      }

      return phone;
    } catch (e) {
      print(
        'Gagal mengambil nomor telepon instansi: $e',
      );

      return null;
    }
  }

  // ============================================================
  // CHECK ACTIVE STAFF
  // ============================================================
  //
  // Untuk sementara status petugas menggunakan:
  //
  // activeStaffCount > 0
  //
  // atau:
  //
  // hasActiveStaff == true
  //
  // Nanti bisa kita upgrade agar otomatis berdasarkan
  // login/logout akun petugas.
  // ============================================================

  Future<bool> hasActiveStaff(
    String institutionId,
  ) async {
    try {
      final doc =
          await _collection
              .doc(institutionId)
              .get();

      if (!doc.exists) {
        return false;
      }

      final data = doc.data();

      if (data == null) {
        return false;
      }

      // --------------------------------------------------------
      // PRIORITAS 1
      // activeStaffCount
      // --------------------------------------------------------

      final activeStaffCount =
          data['activeStaffCount'];

      if (activeStaffCount is num) {
        return activeStaffCount > 0;
      }

      if (activeStaffCount is String) {
        final count =
            int.tryParse(activeStaffCount);

        if (count != null) {
          return count > 0;
        }
      }

      // --------------------------------------------------------
      // PRIORITAS 2
      // hasActiveStaff
      // --------------------------------------------------------

      final hasActive =
          data['hasActiveStaff'];

      if (hasActive is bool) {
        return hasActive;
      }

      return false;
    } catch (e) {
      print(
        'Gagal mengecek petugas aktif: $e',
      );

      return false;
    }
  }

  // ============================================================
  // SET ACTIVE STAFF COUNT
  // ============================================================
  //
  // Method ini kita siapkan untuk pengembangan berikutnya.
  //
  // Contoh:
  // 0 = tidak ada petugas
  // 1 = satu petugas aktif
  // 2 = dua petugas aktif
  //
  // Nanti login/logout petugas bisa otomatis
  // memanggil method ini.
  // ============================================================

  Future<void> setActiveStaffCount(
    String institutionId,
    int count,
  ) async {
    await _collection
        .doc(institutionId)
        .update({
      'activeStaffCount':
          count < 0 ? 0 : count,
      'hasActiveStaff':
          count > 0,
      'updatedAt':
          FieldValue.serverTimestamp(),
    });
  }
}