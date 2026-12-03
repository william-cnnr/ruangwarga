
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PoliceAppointmentPage extends StatefulWidget {
  const PoliceAppointmentPage({super.key});

  @override
  State<PoliceAppointmentPage> createState() =>
      _PoliceAppointmentPageState();
}

class _PoliceAppointmentPageState extends State<PoliceAppointmentPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _nikController = TextEditingController();
  final _phoneController = TextEditingController();
  final _reasonController = TextEditingController();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String _serviceType = 'Konsultasi / Pelayanan Polisi';
  String _location = 'Polres Toba';
  String _selectedTime = '09:00';

  DateTime? _selectedDate;
  bool _isSubmitting = false;
  bool _isLoadingUser = true;

  final List<String> _serviceTypes = [
    'Konsultasi / Pelayanan Polisi',
    'Pembuatan SIM',
    'Perpanjangan SIM',
    'Pengaduan / Laporan',
    'Surat Keterangan',
    'Pelayanan SKCK',
    'Pelayanan Lalu Lintas',
    'Layanan Kepolisian Lainnya',
  ];

  final List<String> _locations = [
    'Polres Toba',
    'Polres Samosir',
    'Polres Humbang Hasundutan',
  ];

  final List<String> _timeSlots = [
    '08:00',
    '08:30',
    '09:00',
    '09:30',
    '10:00',
    '10:30',
    '11:00',
    '11:30',
    '13:00',
    '13:30',
    '14:00',
    '14:30',
    '15:00',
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
    _reasonController.dispose();
    super.dispose();
  }

  // ============================================================
  // PILIH TANGGAL
  // ============================================================

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final date = await showDatePicker(
      context: context,
      initialDate: today,
      firstDate: today,
      lastDate: DateTime(now.year + 1),
      helpText: 'Pilih tanggal janji',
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
  // KIRIM JANJI PELAYANAN
  // ============================================================

  Future<void> _submitAppointment() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedDate == null) {
      _showMessage(
        'Silakan pilih tanggal janji.',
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
      final appointmentDateTime = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        int.parse(_selectedTime.split(':')[0]),
        int.parse(_selectedTime.split(':')[1]),
      );

      final appointmentRef =
          _firestore.collection('police_appointments').doc();

      final notificationRef =
          _firestore.collection('notifications').doc();

      final appointmentId = appointmentRef.id;

      final batch = _firestore.batch();

      batch.set(appointmentRef, {
        'appointmentId': appointmentId,
        'userId': user.uid,
        'userName': _nameController.text.trim(),
        'userEmail': user.email ?? '',
        'nik': _nikController.text.trim(),
        'phone': _phoneController.text.trim(),
        'serviceType': _serviceType,
        'location': _location,
        'appointmentDate': Timestamp.fromDate(appointmentDateTime),
        'appointmentTime': _selectedTime,
        'reason': _reasonController.text.trim(),
        'institutionId': 'police',
        'institutionName': 'Kepolisian',
        'status': 'pending',
        'statusLabel': 'Menunggu',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'processedBy': null,
        'processedByName': null,
        'staffNotes': '',
      });

      batch.set(notificationRef, {
        'userId': user.uid,
        'title': 'Janji Polisi berhasil dibuat',
        'message':
            'Janji untuk $_serviceType pada $_selectedTime berhasil dikirim dan sedang menunggu konfirmasi.',
        'type': 'police_appointment',
        'referenceId': appointmentId,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      if (!mounted) return;

      _showSuccessDialog(appointmentId);
    } on FirebaseException catch (e) {
      debugPrint('Firestore error: ${e.code} - ${e.message}');

      if (!mounted) return;

      _showMessage(
        'Gagal membuat janji.\n'
        'Kode: ${e.code}\n'
        '${e.message ?? ''}',
        isError: true,
      );
    } catch (e) {
      debugPrint('Gagal membuat janji: $e');

      if (!mounted) return;

      _showMessage(
        'Terjadi kesalahan saat membuat janji.',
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
  // DIALOG BERHASIL - PERBAIKAN OVERFLOW
  // ============================================================

  void _showSuccessDialog(String appointmentId) {
    final date = _selectedDate;

    final formattedDate = date == null
        ? '-'
        : '${date.day.toString().padLeft(2, '0')}/'
            '${date.month.toString().padLeft(2, '0')}/'
            '${date.year}';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          scrollable: true,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          title: const Row(
            children: [
              Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 27,
              ),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Janji Berhasil',
                  style: TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Permintaan janji kamu berhasil dikirim ke pihak Kepolisian.',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 16),
                _detailRow(
                  Icons.calendar_month_outlined,
                  'Tanggal',
                  formattedDate,
                ),
                const SizedBox(height: 10),
                _detailRow(
                  Icons.access_time_outlined,
                  'Jam',
                  _selectedTime,
                ),
                const SizedBox(height: 10),
                _detailRow(
                  Icons.location_on_outlined,
                  'Lokasi',
                  _location,
                ),
                const SizedBox(height: 15),

                // ID JANJI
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
                        'ID Janji',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 6),
                      SelectableText(
                        appointmentId,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Simpan ID ini untuk melihat status janji pelayanan.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          actions: [
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  Navigator.pop(context);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Selesai'),
              ),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // DETAIL DIALOG
  // ============================================================

  static Widget _detailRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 19,
          color: const Color(0xFF2563EB),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // PESAN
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
  // INPUT DECORATION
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
  // PEMILIH TANGGAL
  // ============================================================

  Widget _buildDateSelector() {
    final date = _selectedDate;

    final text = date == null
        ? 'Pilih tanggal janji'
        : '${date.day.toString().padLeft(2, '0')}/'
            '${date.month.toString().padLeft(2, '0')}/'
            '${date.year}';

    return InkWell(
      onTap: _selectDate,
      borderRadius: BorderRadius.circular(13),
      child: InputDecorator(
        decoration: _inputDecoration(
          label: 'Tanggal Janji',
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
  // JUDUL BAGIAN
  // ============================================================

  Widget _buildSectionHeader(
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
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        elevation: 0,
        title: const Text(
          'Janji Polisi',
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
                              Icons.event_available_outlined,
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
                                  'Buat Janji',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Pilih layanan, tanggal, dan waktu yang sesuai.',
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

                    _buildSectionHeader(
                      'Detail Layanan',
                      'Pilih layanan Kepolisian yang ingin kamu gunakan.',
                      Icons.local_police_outlined,
                    ),

                    const SizedBox(height: 12),

                    _buildDropdown<String>(
                      label: 'Jenis Layanan',
                      icon: Icons.miscellaneous_services_outlined,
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

                    const SizedBox(height: 11),

                    _buildDropdown<String>(
                      label: 'Jam Pelayanan',
                      icon: Icons.access_time_outlined,
                      value: _selectedTime,
                      items: _timeSlots,
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedTime = value);
                        }
                      },
                    ),

                    const SizedBox(height: 23),

                    _buildSectionHeader(
                      'Data Pemohon',
                      'Data akan diambil dari akun kamu.',
                      Icons.person_outline,
                    ),

                    const SizedBox(height: 12),

                    // NAMA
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

                    // NIK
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

                    // TELEPON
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

                    // KEPERLUAN
                    TextFormField(
                      controller: _reasonController,
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(fontSize: 14),
                      decoration: _inputDecoration(
                        label: 'Keperluan',
                        icon: Icons.notes_outlined,
                        hint: 'Jelaskan keperluan kamu',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Keperluan wajib diisi';
                        }

                        if (value.trim().length < 5) {
                          return 'Keperluan terlalu singkat';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 19),

                    // INFORMASI
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: Colors.blue.shade100,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.blue.shade700,
                            size: 21,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Setelah dikirim, permintaan janji akan diperiksa oleh petugas. '
                              'Status awal adalah Menunggu dan dapat berubah setelah petugas melakukan konfirmasi.',
                              style: TextStyle(
                                fontSize: 11,
                                height: 1.45,
                                color: Colors.blue.shade900,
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
                        onPressed:
                            _isSubmitting ? null : _submitAppointment,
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
                                    Icons.event_available_outlined,
                                    size: 19,
                                  ),
                                  SizedBox(width: 9),
                                  Text(
                                    'Ajukan Janji',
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
                        'Pastikan tanggal dan waktu yang dipilih sudah sesuai.',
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
