import 'package:flutter/material.dart';

class PoliceInformationPage extends StatelessWidget {
  const PoliceInformationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FA),
      appBar: AppBar(
        title: const Text(
          'Informasi Kepolisian',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF1E3A8A),
                  Color(0xFF172554),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.local_police_rounded,
                  color: Colors.white,
                  size: 42,
                ),
                SizedBox(height: 14),
                Text(
                  'Informasi Kepolisian',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Informasi umum mengenai layanan kepolisian yang tersedia melalui RuangWarga.',
                  style: TextStyle(
                    color: Colors.white70,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          _InfoCard(
            icon: Icons.badge_rounded,
            title: 'SKCK',
            description:
                'Surat Keterangan Catatan Kepolisian dapat diajukan melalui RuangWarga. Lengkapi data pemohon dan pilih lokasi pelayanan.',
            color: const Color(0xFF0F766E),
          ),

          _InfoCard(
            icon: Icons.credit_card_rounded,
            title: 'SIM',
            description:
                'RuangWarga menyediakan layanan pengajuan dan informasi terkait proses pelayanan SIM.',
            color: const Color(0xFF2563EB),
          ),

          _InfoCard(
            icon: Icons.calendar_month_rounded,
            title: 'Janji Pelayanan',
            description:
                'Warga dapat mengajukan jadwal pelayanan kepolisian sesuai kebutuhan dan lokasi pelayanan yang tersedia.',
            color: const Color(0xFF7C3AED),
          ),

          _InfoCard(
            icon: Icons.report_problem_rounded,
            title: 'Pengaduan',
            description:
                'Warga dapat menyampaikan pengaduan atau laporan kepada petugas melalui sistem RuangWarga.',
            color: const Color(0xFFDC2626),
          ),

          _InfoCard(
            icon: Icons.chat_rounded,
            title: 'Chat Kepolisian',
            description:
                'Gunakan fitur chat untuk berkomunikasi dengan petugas kepolisian yang tersedia di sistem.',
            color: const Color(0xFF0891B2),
          ),

          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.grey.shade200,
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      color: Color(0xFF1E3A8A),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Jam Pelayanan',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14),
                Text(
                  'Senin - Jumat',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4),
                Text('08.00 - 15.00 WIB'),
                SizedBox(height: 12),
                Text(
                  'Sabtu - Minggu',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4),
                Text('Menyesuaikan layanan dan kebijakan kantor kepolisian.'),
              ],
            ),
          ),

          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.amber.shade200,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.amber.shade800,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Informasi jadwal dan persyaratan dapat berubah mengikuti '
                    'kebijakan instansi. Pastikan memeriksa informasi terbaru '
                    'sebelum datang ke lokasi pelayanan.',
                    style: TextStyle(height: 1.5),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color color;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              icon,
              color: color,
              size: 27,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}