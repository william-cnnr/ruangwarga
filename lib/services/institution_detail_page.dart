import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class InstitutionDetailPage extends StatelessWidget {
  final String institutionId;
  final Map<String, dynamic> data;

  const InstitutionDetailPage({
    super.key,
    required this.institutionId,
    required this.data,
  });

  Future<void> _launchUrl(
    BuildContext context,
    Uri uri,
  ) async {
    try {
      final success = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!success && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Tidak dapat membuka aplikasi.',
            ),
          ),
        );
      }
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Terjadi kesalahan saat membuka layanan.',
          ),
        ),
      );
    }
  }

  String _cleanPhone(String phone) {
    String result =
        phone.replaceAll(RegExp(r'[^0-9+]'), '');

    if (result.startsWith('+62')) {
      result = result.substring(1);
    }

    if (result.startsWith('0')) {
      result = '62${result.substring(1)}';
    }

    return result;
  }

  Future<void> _call(
    BuildContext context,
    String phone,
  ) async {
    if (phone.isEmpty) {
      _showMessage(
        context,
        'Nomor telepon belum tersedia.',
      );
      return;
    }

    final uri = Uri.parse(
      'tel:$phone',
    );

    await _launchUrl(context, uri);
  }

  Future<void> _whatsapp(
    BuildContext context,
    String whatsapp,
  ) async {
    if (whatsapp.isEmpty) {
      _showMessage(
        context,
        'Nomor WhatsApp belum tersedia.',
      );
      return;
    }

    final number = _cleanPhone(whatsapp);

    final uri = Uri.parse(
      'https://wa.me/$number',
    );

    await _launchUrl(context, uri);
  }

  Future<void> _email(
    BuildContext context,
    String email,
  ) async {
    if (email.isEmpty) {
      _showMessage(
        context,
        'Email belum tersedia.',
      );
      return;
    }

    final uri = Uri(
      scheme: 'mailto',
      path: email,
    );

    await _launchUrl(context, uri);
  }

  Future<void> _maps(
    BuildContext context,
    String address,
    dynamic latitude,
    dynamic longitude,
  ) async {
    Uri uri;

    if (latitude != null && longitude != null) {
      final lat = double.tryParse(
        latitude.toString(),
      );

      final lng = double.tryParse(
        longitude.toString(),
      );

      if (lat != null && lng != null) {
        uri = Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
        );

        await _launchUrl(context, uri);
        return;
      }
    }

    if (address.isEmpty) {
      _showMessage(
        context,
        'Lokasi belum tersedia.',
      );
      return;
    }

    final encoded =
        Uri.encodeComponent(address);

    uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$encoded',
    );

    await _launchUrl(context, uri);
  }

  void _showMessage(
    BuildContext context,
    String message,
  ) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final name =
        (data['name'] ?? 'Tanpa nama').toString();

    final category =
        (data['category'] ?? 'Lainnya').toString();

    final description =
        (data['description'] ?? '').toString();

    final phone =
        (data['phone'] ?? '').toString();

    final whatsapp =
        (data['whatsapp'] ?? '').toString();

    final email =
        (data['email'] ?? '').toString();

    final address =
        (data['address'] ?? '').toString();

    final serviceHours =
        (data['serviceHours'] ?? '').toString();

    final imageUrl =
        (data['imageUrl'] ?? '').toString();

    final latitude =
        data['latitude'];

    final longitude =
        data['longitude'];

    return Scaffold(
      backgroundColor:
          const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Color(0xFF0F172A),
        ),
        title: const Text(
          'Detail Layanan',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(
          bottom: 30,
        ),
        child: Column(
          children: [
            _buildImage(
              imageUrl,
              category,
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB)
                          .withValues(alpha: 0.10),
                      borderRadius:
                          BorderRadius.circular(8),
                    ),
                    child: Text(
                      category,
                      style: const TextStyle(
                        color: Color(0xFF2563EB),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF64748B),
                        height: 1.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 25),
                  const Text(
                    'Informasi Instansi',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildInfoCard(
                    icon: Icons.location_on_outlined,
                    title: 'Alamat',
                    value: address.isEmpty
                        ? 'Belum tersedia'
                        : address,
                  ),
                  _buildInfoCard(
                    icon: Icons.access_time_outlined,
                    title: 'Jam Pelayanan',
                    value: serviceHours.isEmpty
                        ? 'Belum tersedia'
                        : serviceHours,
                  ),
                  _buildInfoCard(
                    icon: Icons.phone_outlined,
                    title: 'Telepon',
                    value: phone.isEmpty
                        ? 'Belum tersedia'
                        : phone,
                  ),
                  _buildInfoCard(
                    icon: Icons.email_outlined,
                    title: 'Email',
                    value: email.isEmpty
                        ? 'Belum tersedia'
                        : email,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Hubungi Instansi',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildActionButton(
                          icon: Icons.phone,
                          label: 'Telepon',
                          onTap: () => _call(
                            context,
                            phone,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildActionButton(
                          icon: Icons.chat,
                          label: 'WhatsApp',
                          onTap: () => _whatsapp(
                            context,
                            whatsapp,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _buildActionButton(
                          icon: Icons.email_outlined,
                          label: 'Email',
                          onTap: () => _email(
                            context,
                            email,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildActionButton(
                          icon: Icons.map_outlined,
                          label: 'Lokasi',
                          onTap: () => _maps(
                            context,
                            address,
                            latitude,
                            longitude,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage(
    String imageUrl,
    String category,
  ) {
    if (imageUrl.isNotEmpty) {
      return SizedBox(
        width: double.infinity,
        height: 220,
        child: Image.network(
          imageUrl,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) =>
              _buildImagePlaceholder(category),
        ),
      );
    }

    return _buildImagePlaceholder(category);
  }

  Widget _buildImagePlaceholder(
    String category,
  ) {
    return Container(
      width: double.infinity,
      height: 220,
      color: const Color(0xFFEFF6FF),
      child: const Icon(
        Icons.account_balance_outlined,
        size: 75,
        color: Color(0xFF2563EB),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB)
                  .withValues(alpha: 0.10),
              borderRadius:
                  BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.info_outline,
              color: Color(0xFF2563EB),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: 50,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(
          icon,
          size: 19,
        ),
        label: Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor:
              const Color(0xFF2563EB),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(13),
          ),
        ),
      ),
    );
  }
}