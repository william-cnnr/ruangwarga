import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PoliceReportPage extends StatefulWidget {
  const PoliceReportPage({super.key});

  @override
  State<PoliceReportPage> createState() => _PoliceReportPageState();
}

class _PoliceReportPageState extends State<PoliceReportPage> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _dateController = TextEditingController();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String _category = 'Pengaduan Umum';
  DateTime? _incidentDate;
  bool _isSubmitting = false;

  final List<String> _categories = [
    'Pengaduan Umum',
    'Kehilangan Barang',
    'Gangguan Keamanan',
    'Kecelakaan Lalu Lintas',
    'Tindak Kriminal',
    'Penipuan',
    'Kekerasan',
    'Lainnya',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2000),
      lastDate: now,
    );

    if (picked != null) {
      setState(() {
        _incidentDate = picked;
        _dateController.text =
            '${picked.day.toString().padLeft(2, '0')}/'
            '${picked.month.toString().padLeft(2, '0')}/'
            '${picked.year}';
      });
    }
  }

  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_incidentDate == null) {
      _showMessage('Silakan pilih tanggal kejadian.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final userSnapshot =
          await _firestore.collection('users').doc(user.uid).get();

      final userData = userSnapshot.data() ?? {};

      final userName =
          (userData['name'] ??
                  userData['displayName'] ??
                  user.displayName ??
                  'Warga')
              .toString();

      final reportRef = _firestore.collection('police_reports').doc();

      final reportId = reportRef.id;

      await reportRef.set({
        'reportId': reportId,
        'userId': user.uid,
        'userName': userName,
        'userEmail': user.email ?? '',
        'title': _titleController.text.trim(),
        'category': _category,
        'description': _descriptionController.text.trim(),
        'location': _locationController.text.trim(),
        'incidentDate': Timestamp.fromDate(_incidentDate!),
        'status': 'pending',
        'statusLabel': 'Menunggu',
        'institutionId': 'police',
        'institutionName': 'Kepolisian',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'processedBy': null,
        'processedByName': null,
        'staffNotes': '',
      });

      await _firestore.collection('notifications').add({
        'userId': user.uid,
        'title': 'Pengaduan berhasil dikirim',
        'message':
            'Pengaduan kamu sudah diterima dan sedang menunggu pemeriksaan petugas.',
        'type': 'police_report',
        'referenceId': reportId,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      await showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            title: const Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFFDC2626),
                  size: 30,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text('Pengaduan Terkirim'),
                ),
              ],
            ),
            content: const Text(
              'Pengaduan berhasil dikirim kepada pihak kepolisian. '
              'Kamu dapat melihat perkembangannya setelah fitur status laporan diaktifkan.',
            ),
            actions: [
              FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                ),
                child: const Text('Selesai'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (mounted) {
        _showMessage('Gagal mengirim pengaduan.\n$e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: Color(0xFFDC2626),
            width: 1.5,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'Pengaduan Kepolisian',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: const Color(0xFFDC2626),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFDC2626),
                    Color(0xFF991B1B),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.report_problem_rounded,
                    color: Colors.white,
                    size: 40,
                  ),
                  SizedBox(height: 14),
                  Text(
                    'Buat Pengaduan',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 7),
                  Text(
                    'Sampaikan pengaduan atau laporan kepada pihak kepolisian.',
                    style: TextStyle(
                      color: Colors.white70,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Detail Pengaduan',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 14),

            _field(
              controller: _titleController,
              label: 'Judul Pengaduan',
              icon: Icons.title_rounded,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Judul pengaduan wajib diisi';
                }
                return null;
              },
            ),

            const SizedBox(height: 14),

            DropdownButtonFormField<String>(
              value: _category,
              decoration: InputDecoration(
                labelText: 'Kategori',
                prefixIcon: const Icon(Icons.category_outlined),
                filled: true,
                fillColor: Colors.grey.shade50,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              items: _categories
                  .map(
                    (category) => DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _category = value;
                  });
                }
              },
            ),

            const SizedBox(height: 14),

            _field(
              controller: _descriptionController,
              label: 'Isi Pengaduan',
              icon: Icons.description_outlined,
              maxLines: 6,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Isi pengaduan wajib diisi';
                }

                if (value.trim().length < 10) {
                  return 'Jelaskan pengaduan dengan lebih lengkap';
                }

                return null;
              },
            ),

            const SizedBox(height: 14),

            _field(
              controller: _locationController,
              label: 'Lokasi Kejadian',
              icon: Icons.location_on_outlined,
              maxLines: 2,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Lokasi kejadian wajib diisi';
                }
                return null;
              },
            ),

            const SizedBox(height: 14),

            TextFormField(
              controller: _dateController,
              readOnly: true,
              onTap: _selectDate,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Tanggal kejadian wajib dipilih';
                }
                return null;
              },
              decoration: InputDecoration(
                labelText: 'Tanggal Kejadian',
                prefixIcon: const Icon(
                  Icons.calendar_month_outlined,
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),

            const SizedBox(height: 26),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.orange.shade100,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: Colors.orange.shade800,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Untuk keadaan darurat atau kejadian yang membutuhkan '
                      'pertolongan segera, gunakan jalur layanan darurat resmi.',
                      style: TextStyle(height: 1.5),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              height: 56,
              child: FilledButton.icon(
                onPressed: _isSubmitting ? null : _submitReport,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(
                  _isSubmitting ? 'Mengirim...' : 'Kirim Pengaduan',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}