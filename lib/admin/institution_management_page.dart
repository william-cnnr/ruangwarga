import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/institution_service.dart';

class InstitutionManagementPage extends StatefulWidget {
  const InstitutionManagementPage({
    super.key,
  });

  @override
  State<InstitutionManagementPage> createState() =>
      _InstitutionManagementPageState();
}

class _InstitutionManagementPageState
    extends State<InstitutionManagementPage> {
  final InstitutionService _service = InstitutionService();

  final TextEditingController _searchController =
      TextEditingController();

  String _search = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _filter(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final query = _search.toLowerCase().trim();

    if (query.isEmpty) {
      return docs;
    }

    return docs.where((doc) {
      final data = doc.data();

      final name = (data['name'] ?? '').toString().toLowerCase();

      final category =
          (data['category'] ?? '').toString().toLowerCase();

      return name.contains(query) || category.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Color(0xFF0F172A),
        ),
        title: const Text(
          'Manajemen Instansi',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          _showInstitutionForm();
        },
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Instansi'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _service.getAllInstitutions(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Gagal memuat data instansi.',
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          final filtered = _filter(docs);

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              20,
              20,
              20,
              100,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSummary(docs),
                const SizedBox(height: 20),
                TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _search = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Cari nama instansi...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: Color(0xFFE2E8F0),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: Color(0xFFE2E8F0),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                if (filtered.isEmpty)
                  _buildEmpty()
                else
                  ...filtered.map(
                    (doc) => _buildInstitutionCard(doc),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummary(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    int active = 0;
    int inactive = 0;

    for (final doc in docs) {
      final isActive = doc.data()['isActive'] == true;

      if (isActive) {
        active++;
      } else {
        inactive++;
      }
    }

    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            'Total',
            docs.length.toString(),
            Icons.business_outlined,
            const Color(0xFF2563EB),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildSummaryCard(
            'Aktif',
            active.toString(),
            Icons.check_circle_outline,
            const Color(0xFF059669),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildSummaryCard(
            'Nonaktif',
            inactive.toString(),
            Icons.pause_circle_outline,
            const Color(0xFFDC2626),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: color,
            size: 24,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstitutionCard(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    final name = (data['name'] ?? 'Tanpa nama').toString();

    final category =
        (data['category'] ?? 'Lainnya').toString();

    final address =
        (data['address'] ?? '').toString();

    final isActive = data['isActive'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.business_outlined,
              color: Color(0xFF2563EB),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  category,
                  style: const TextStyle(
                    color: Color(0xFF2563EB),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (address.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 11,
                    ),
                  ),
                ],
                const SizedBox(height: 7),
                _statusBadge(isActive),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                _showInstitutionForm(
                  id: doc.id,
                  data: data,
                );
              }

              if (value == 'status') {
                _changeStatus(
                  doc.id,
                  isActive,
                );
              }

              if (value == 'delete') {
                _deleteInstitution(
                  doc.id,
                  name,
                );
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(
                      Icons.edit_outlined,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Text('Edit'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'status',
                child: Row(
                  children: [
                    Icon(
                      isActive
                          ? Icons.pause_circle_outline
                          : Icons.play_circle_outline,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      isActive
                          ? 'Nonaktifkan'
                          : 'Aktifkan',
                    ),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: Colors.red,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Hapus',
                      style: TextStyle(
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: active
            ? const Color(0xFF059669).withValues(alpha: 0.10)
            : const Color(0xFFDC2626).withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        active ? 'Aktif' : 'Nonaktif',
        style: TextStyle(
          color: active
              ? const Color(0xFF059669)
              : const Color(0xFFDC2626),
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(35),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.business_outlined,
            size: 50,
            color: Color(0xFF94A3B8),
          ),
          SizedBox(height: 10),
          Text(
            'Belum ada instansi',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Tambahkan instansi layanan publik pertama.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _changeStatus(
    String id,
    bool currentStatus,
  ) async {
    try {
      await _service.setInstitutionStatus(
        id,
        !currentStatus,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            !currentStatus
                ? 'Instansi berhasil diaktifkan.'
                : 'Instansi berhasil dinonaktifkan.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gagal mengubah status instansi.',
          ),
        ),
      );
    }
  }

  Future<void> _deleteInstitution(
    String id,
    String name,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Hapus Instansi?',
          ),
          content: Text(
            'Data "$name" akan dihapus secara permanen.',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await _service.deleteInstitution(id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Instansi berhasil dihapus.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gagal menghapus instansi.',
          ),
        ),
      );
    }
  }

  Future<void> _showInstitutionForm({
    String? id,
    Map<String, dynamic>? data,
  }) async {
    final nameController = TextEditingController(
      text: data?['name']?.toString() ?? '',
    );

    final descriptionController = TextEditingController(
      text: data?['description']?.toString() ?? '',
    );

    final phoneController = TextEditingController(
      text: data?['phone']?.toString() ?? '',
    );

    final whatsappController = TextEditingController(
      text: data?['whatsapp']?.toString() ?? '',
    );

    final emailController = TextEditingController(
      text: data?['email']?.toString() ?? '',
    );

    final addressController = TextEditingController(
      text: data?['address']?.toString() ?? '',
    );

    final serviceHoursController = TextEditingController(
      text: data?['serviceHours']?.toString() ?? '',
    );

    final latitudeController = TextEditingController(
      text: data?['latitude']?.toString() ?? '',
    );

    final longitudeController = TextEditingController(
      text: data?['longitude']?.toString() ?? '',
    );

    final imageController = TextEditingController(
      text: data?['imageUrl']?.toString() ?? '',
    );

    String category =
        data?['category']?.toString() ?? 'Dukcapil';

    bool isActive = data?['isActive'] != false;

    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        bool saving = false;

        return StatefulBuilder(
          builder: (
            context,
            setDialogState,
          ) {
            return AlertDialog(
              title: Text(
                id == null
                    ? 'Tambah Instansi'
                    : 'Edit Instansi',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SizedBox(
                width: 500,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _field(
                          nameController,
                          'Nama Instansi',
                          Icons.business_outlined,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: category,
                          decoration: InputDecoration(
                            labelText: 'Kategori',
                            prefixIcon: const Icon(
                              Icons.category_outlined,
                            ),
                            border: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(12),
                            ),
                          ),
                          items: const [
                            'Dukcapil',
                            'Kepolisian',
                            'Kesehatan',
                            'Desa',
                            'Kecamatan',
                            'Pemerintahan',
                            'Lainnya',
                          ]
                              .map(
                                (item) =>
                                    DropdownMenuItem<String>(
                                  value: item,
                                  child: Text(item),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setDialogState(() {
                                category = value;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        _field(
                          descriptionController,
                          'Deskripsi',
                          Icons.description_outlined,
                          maxLines: 3,
                        ),
                        const SizedBox(height: 12),
                        _field(
                          phoneController,
                          'Nomor Telepon',
                          Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 12),
                        _field(
                          whatsappController,
                          'WhatsApp',
                          Icons.chat_outlined,
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 12),
                        _field(
                          emailController,
                          'Email',
                          Icons.email_outlined,
                          keyboardType:
                              TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 12),
                        _field(
                          addressController,
                          'Alamat',
                          Icons.location_on_outlined,
                          maxLines: 2,
                        ),
                        const SizedBox(height: 12),
                        _field(
                          serviceHoursController,
                          'Jam Pelayanan',
                          Icons.access_time_outlined,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _field(
                                latitudeController,
                                'Latitude',
                                Icons.location_searching,
                                keyboardType:
                                    const TextInputType
                                        .numberWithOptions(
                                  decimal: true,
                                  signed: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _field(
                                longitudeController,
                                'Longitude',
                                Icons.location_searching,
                                keyboardType:
                                    const TextInputType
                                        .numberWithOptions(
                                  decimal: true,
                                  signed: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _field(
                          imageController,
                          'URL Foto',
                          Icons.image_outlined,
                        ),
                        const SizedBox(height: 5),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Instansi Aktif',
                          ),
                          value: isActive,
                          onChanged: (value) {
                            setDialogState(() {
                              isActive = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) {
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          // Ambil ScaffoldMessenger sebelum await.
                          // Ini menghindari penggunaan BuildContext
                          // secara langsung setelah asynchronous gap.
                          final messenger =
                              ScaffoldMessenger.of(this.context);

                          try {
                            final latitude = double.tryParse(
                              latitudeController.text.trim(),
                            );

                            final longitude = double.tryParse(
                              longitudeController.text.trim(),
                            );

                            if (id == null) {
                              await _service.addInstitution(
                                name: nameController.text,
                                category: category,
                                description:
                                    descriptionController.text,
                                phone: phoneController.text,
                                whatsapp:
                                    whatsappController.text,
                                email: emailController.text,
                                address:
                                    addressController.text,
                                serviceHours:
                                    serviceHoursController.text,
                                latitude: latitude,
                                longitude: longitude,
                                imageUrl:
                                    imageController.text,
                                isActive: isActive,
                              );
                            } else {
                              await _service.updateInstitution(
                                id: id,
                                name: nameController.text,
                                category: category,
                                description:
                                    descriptionController.text,
                                phone: phoneController.text,
                                whatsapp:
                                    whatsappController.text,
                                email: emailController.text,
                                address:
                                    addressController.text,
                                serviceHours:
                                    serviceHoursController.text,
                                latitude: latitude,
                                longitude: longitude,
                                imageUrl:
                                    imageController.text,
                                isActive: isActive,
                              );
                            }

                            if (!mounted) return;

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }

                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  id == null
                                      ? 'Instansi berhasil ditambahkan.'
                                      : 'Instansi berhasil diperbarui.',
                                ),
                              ),
                            );
                          } catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                saving = false;
                              });
                            }

                            if (!mounted) return;

                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Gagal menyimpan data instansi.',
                                ),
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                  ),
                  child: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          id == null ? 'Simpan' : 'Update',
                        ),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    descriptionController.dispose();
    phoneController.dispose();
    whatsappController.dispose();
    emailController.dispose();
    addressController.dispose();
    serviceHoursController.dispose();
    latitudeController.dispose();
    longitudeController.dispose();
    imageController.dispose();
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: (value) {
        if (label == 'Nama Instansi' &&
            (value == null || value.trim().isEmpty)) {
          return 'Nama instansi wajib diisi.';
        }

        return null;
      },
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}