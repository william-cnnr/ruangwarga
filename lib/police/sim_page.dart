
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class SimPage extends StatefulWidget {
  const SimPage({super.key});

  @override
  State<SimPage> createState() => _SimPageState();
}

class _SimPageState extends State<SimPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _nikController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String _simType = 'SIM C';
  String _serviceType = 'Pembuatan Baru';
  String _location = 'Satpas Polres Toba';

  DateTime? _selectedDate;
  bool _isSubmitting = false;
  bool _isLoadingUser = true;

  final List<String> _simTypes = [
    'SIM A',
    'SIM C',
    'SIM B1',
    'SIM B2',
    'SIM D',
  ];

  final List<String> _serviceTypes = [
    'Pembuatan Baru',
    'Perpanjangan',
  ];

  final List<String> _locations = [
    'Satpas Polres Toba',
    'Satpas Polres Samosir',
    'Satpas Polres Humbang Hasundutan',
  ];

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  // ============================================================
  // LOAD DATA WARGA
  // ============================================================

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (mounted) {
        setState(() => _isLoadingUser = false);
      }
      return;
    }

    try {
      final doc = await _firestore
          .collection('users')
          .doc(user.uid)
          .get();

      if (!mounted) return;

      if (doc.exists) {
        final data = doc.data() ?? {};

        setState(() {
          _nameController.text =
              (data['name'] ?? data['displayName'] ?? '').toString();

          _nikController.text =
              (data['nik'] ?? data['NIK'] ?? '').toString();

          _phoneController.text =
              (data['phone'] ??
                      data['phoneNumber'] ??
                      data['nomorTelepon'] ??
                      '')
                  .toString();

          _addressController.text =
              (data['address'] ?? data['alamat'] ?? '').toString();
        });
      }
    } catch (e) {
      debugPrint('Gagal mengambil data pengguna: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingUser = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nikController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // ============================================================
  // PILIH TANGGAL
  // ============================================================

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);

    final date = await showDatePicker(
      context: context,
      initialDate: tomorrow,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 1),
      helpText: 'Pilih tanggal kedatangan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );

    if (date != null && mounted) {
      setState(() {
        _selectedDate = date;
      });
    }
  }

  // ============================================================
  // KIRIM PENGAJUAN SIM
  // ============================================================

  Future<void> _submitApplication() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedDate == null) {
      _showMessage(
        'Silakan pilih tanggal kedatangan.',
        isError: true,
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage(
        'Silakan login terlebih dahulu.',
        isError: true,
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final userDoc = await _firestore
          .collection('users')
          .doc(user.uid)
          .get();

      final userData = userDoc.data() ?? {};

      final applicationRef =
          _firestore.collection('sim_applications').doc();

      final notificationRef =
          _firestore.collection('notifications').doc();

      final applicationId = applicationRef.id;

      // Simpan pengajuan dan notifikasi dalam satu batch.
      // Keduanya berhasil bersama-sama atau dibatalkan bersama-sama.
      final batch = _firestore.batch();

      batch.set(applicationRef, {
        'applicationId': applicationId,
        'userId': user.uid,
        'userName': _nameController.text.trim(),
        'userEmail': user.email ?? '',
        'nik': _nikController.text.trim(),
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'simType': _simType,
        'serviceType': _serviceType,
        'location': _location,
        'appointmentDate': Timestamp.fromDate(_selectedDate!),
        'notes': _notesController.text.trim(),
        'status': 'pending',
        'statusLabel': 'Menunggu',
        'institutionId': 'police',
        'institutionName': 'Kepolisian',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'processedBy': null,
        'processedByName': null,
        'staffNotes': '',
        'userPhotoUrl': userData['photoUrl'] ?? '',
      });

      batch.set(notificationRef, {
        'userId': user.uid,
        'title': 'Pengajuan SIM berhasil',
        'message':
            'Pengajuan $_simType kamu berhasil dikirim dan sedang menunggu diproses.',
        'type': 'sim_application',
        'referenceId': applicationId,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      if (!mounted) return;

      _showSuccessDialog(applicationId);
    } on FirebaseException catch (e) {
      debugPrint(
        'Firestore error: ${e.code} - ${e.message}',
      );

      if (!mounted) return;

      _showMessage(
        'Gagal mengirim pengajuan SIM.\n'
        'Kode: ${e.code}\n'
        '${e.message ?? ''}',
        isError: true,
      );
    } catch (e) {
      debugPrint('Gagal mengirim pengajuan SIM: $e');

      if (!mounted) return;

      _showMessage(
        'Terjadi kesalahan saat mengirim pengajuan SIM.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  // ============================================================
  // DIALOG BERHASIL
  // ============================================================

  void _showSuccessDialog(String applicationId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 28,
              ),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Pengajuan Berhasil',
                  style: TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pengajuan SIM kamu berhasil dikirim ke pihak Kepolisian.',
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nomor Pengajuan',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 5),
                    SelectableText(
                      applicationId,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Simpan nomor pengajuan untuk melihat statusnya.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                Navigator.pop(context);
              },
              child: const Text('Selesai'),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // SNACKBAR
  // ============================================================

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  // ============================================================
  // INPUT DECORATION - LEBIH RINGKAS
  // ============================================================

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 21),
      prefixIconConstraints: const BoxConstraints(
        minWidth: 48,
        minHeight: 42,
      ),
      filled: true,
      isDense: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 13,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(
          color: Color(0xFF2563EB),
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Colors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Colors.red),
      ),
    );
  }

  // ============================================================
  // JUDUL BAGIAN
  // ============================================================

  Widget _buildSectionTitle(
    String title,
    String subtitle,
    IconData icon,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: const Color(0xFF2563EB).withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            color: const Color(0xFF2563EB),
            size: 22,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // DROPDOWN
  // ============================================================

  Widget _buildDropdown<T>({
    required String label,
    required IconData icon,
    required T value,
    required List<T> items,
    required ValueChanged<T?> onChanged,
  }) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      decoration: _inputDecoration(
        label: label,
        icon: icon,
      ),
      borderRadius: BorderRadius.circular(13),
      items: items.map((item) {
        return DropdownMenuItem<T>(
          value: item,
          child: Text(
            item.toString(),
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13),
          ),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }

  // ============================================================
  // DATE SELECTOR
  // ============================================================

  Widget _buildDateSelector() {
    final date = _selectedDate;

    String text = 'Pilih tanggal kedatangan';

    if (date != null) {
      text =
          '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    }

    return InkWell(
      onTap: _selectDate,
      borderRadius: BorderRadius.circular(13),
      child: InputDecorator(
        decoration: _inputDecoration(
          label: 'Tanggal Kedatangan',
          icon: Icons.calendar_month_outlined,
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13,
            color: date == null
                ? Colors.grey.shade600
                : Colors.black87,
          ),
        ),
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
        elevation: 0,
        title: const Text(
          'Pengajuan SIM',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoadingUser
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                  children: [
                    // HEADER
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF1D4ED8),
                            Color(0xFF2563EB),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: const Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: Colors.white24,
                            child: Icon(
                              Icons.badge_outlined,
                              color: Colors.white,
                              size: 25,
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Layanan SIM',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Pembuatan dan perpanjangan SIM melalui RuangWarga.',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 21),

                    // JENIS LAYANAN
                    _buildSectionTitle(
                      'Jenis Layanan',
                      'Tentukan kebutuhan SIM kamu.',
                      Icons.badge_outlined,
                    ),

                    const SizedBox(height: 12),

                    _buildDropdown<String>(
                      label: 'Jenis SIM',
                      icon: Icons.credit_card_outlined,
                      value: _simType,
                      items: _simTypes,
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _simType = value);
                        }
                      },
                    ),

                    const SizedBox(height: 11),

                    _buildDropdown<String>(
                      label: 'Jenis Pengurusan',
                      icon: Icons.assignment_outlined,
                      value: _serviceType,
                      items: _serviceTypes,
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _serviceType = value);
                        }
                      },
                    ),

                    const SizedBox(height: 11),

                    _buildDropdown<String>(
                      label: 'Lokasi Pelayanan',
                      icon: Icons.location_on_outlined,
                      value: _location,
                      items: _locations,
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _location = value);
                        }
                      },
                    ),

                    const SizedBox(height: 11),

                    _buildDateSelector(),

                    const SizedBox(height: 23),

                    // DATA PEMOHON
                    _buildSectionTitle(
                      'Data Pemohon',
                      'Pastikan data yang kamu masukkan benar.',
                      Icons.person_outline,
                    ),

                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      style: const TextStyle(fontSize: 14),
                      decoration: _inputDecoration(
                        label: 'Nama Lengkap',
                        icon: Icons.person_outline,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama lengkap wajib diisi';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 11),

                    TextFormField(
                      controller: _nikController,
                      keyboardType: TextInputType.number,
                      maxLength: 16,
                      style: const TextStyle(fontSize: 14),
                      decoration: _inputDecoration(
                        label: 'NIK',
                        icon: Icons.badge_outlined,
                        hint: '16 digit NIK',
                      ).copyWith(counterText: ''),
                      validator: (value) {
                        final nik = value?.trim() ?? '';

                        if (nik.isEmpty) {
                          return 'NIK wajib diisi';
                        }

                        if (nik.length != 16) {
                          return 'NIK harus terdiri dari 16 digit';
                        }

                        if (int.tryParse(nik) == null) {
                          return 'NIK hanya boleh berisi angka';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 11),

                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(fontSize: 14),
                      decoration: _inputDecoration(
                        label: 'Nomor Telepon',
                        icon: Icons.phone_outlined,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nomor telepon wajib diisi';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 11),

                    TextFormField(
                      controller: _addressController,
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(fontSize: 14),
                      decoration: _inputDecoration(
                        label: 'Alamat',
                        icon: Icons.home_outlined,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Alamat wajib diisi';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 11),

                    TextFormField(
                      controller: _notesController,
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(fontSize: 14),
                      decoration: _inputDecoration(
                        label: 'Catatan Tambahan',
                        icon: Icons.notes_outlined,
                        hint: 'Opsional',
                      ),
                    ),

                    const SizedBox(height: 19),

                    // INFORMASI
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: Colors.amber.shade200,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.amber.shade800,
                            size: 21,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Pastikan data pemohon sudah benar sebelum mengirim pengajuan. '
                              'Tanggal yang dipilih merupakan tanggal kedatangan yang kamu ajukan.',
                              style: TextStyle(
                                fontSize: 11,
                                height: 1.45,
                                color: Colors.amber.shade900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // TOMBOL KIRIM
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: _isSubmitting
                            ? null
                            : _submitApplication,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 21,
                                height: 21,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.send_outlined,
                                    size: 19,
                                  ),
                                  SizedBox(width: 9),
                                  Text(
                                    'Kirim Pengajuan SIM',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    Center(
                      child: Text(
                        'Pengajuan akan diteruskan ke petugas Kepolisian.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
