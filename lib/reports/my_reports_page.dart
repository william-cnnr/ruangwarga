import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class MyReportsPage extends StatelessWidget {
  const MyReportsPage({super.key});

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) {
      return '-';
    }

    final date = timestamp.toDate();

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/$year • $hour:$minute';
  }

  String _statusText(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Menunggu';

      case 'diproses':
        return 'Diproses';

      case 'ditindaklanjuti':
        return 'Ditindaklanjuti';

      case 'selesai':
        return 'Selesai';

      case 'ditolak':
        return 'Ditolak';

      default:
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return const Color(0xFFF59E0B);

      case 'diproses':
        return const Color(0xFF2563EB);

      case 'ditindaklanjuti':
        return const Color(0xFF7C3AED);

      case 'selesai':
        return const Color(0xFF16A34A);

      case 'ditolak':
        return const Color(0xFFDC2626);

      default:
        return const Color(0xFF64748B);
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Icons.schedule_rounded;

      case 'diproses':
        return Icons.autorenew_rounded;

      case 'ditindaklanjuti':
        return Icons.engineering_rounded;

      case 'selesai':
        return Icons.check_circle_rounded;

      case 'ditolak':
        return Icons.cancel_rounded;

      default:
        return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final User? currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: const IconThemeData(
            color: Color(0xFF0F172A),
          ),
          title: const Text(
            'Laporan Saya',
            style: TextStyle(
              color: Color(0xFF0F172A),
              fontWeight: FontWeight.bold,
              fontSize: 19,
            ),
          ),
        ),
        body: const Center(
          child: Text(
            'Silakan login terlebih dahulu.',
            style: TextStyle(
              color: Color(0xFF64748B),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Color(0xFF0F172A),
        ),
        titleSpacing: 20,
        title: const Text(
          'Laporan Saya',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('reports')
            .where(
              'userId',
              isEqualTo: currentUser.uid,
            )
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _ErrorState(
              message: 'Gagal memuat laporan.',
              onRetry: () {
                // StreamBuilder akan mencoba kembali
                // ketika widget dibangun ulang.
              },
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF2563EB),
              ),
            );
          }

          final documents = snapshot.data?.docs ?? [];

          documents.sort((a, b) {
            final Timestamp? dateA = a.data()['createdAt'] as Timestamp?;
            final Timestamp? dateB = b.data()['createdAt'] as Timestamp?;

            if (dateA == null && dateB == null) {
              return 0;
            }

            if (dateA == null) {
              return 1;
            }

            if (dateB == null) {
              return -1;
            }

            return dateB.compareTo(dateA);
          });

          if (documents.isEmpty) {
            return _EmptyReportsState(
              onCreateReport: () {
                Navigator.pop(context);
              },
            );
          }

          return RefreshIndicator(
            color: const Color(0xFF2563EB),
            onRefresh: () async {
              await Future.delayed(
                const Duration(milliseconds: 500),
              );
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
              children: [
                _SummaryCard(
                  totalReports: documents.length,
                  pendingReports: documents.where((doc) {
                    final status =
                        (doc.data()['status'] ?? 'pending').toString();

                    return status.toLowerCase() == 'pending';
                  }).length,
                  finishedReports: documents.where((doc) {
                    final status =
                        (doc.data()['status'] ?? '').toString();

                    return status.toLowerCase() == 'selesai';
                  }).length,
                ),

                const SizedBox(height: 24),

                const Text(
                  'Riwayat Pengaduan',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),

                const SizedBox(height: 12),

                ...documents.map((document) {
                  final data = document.data();

                  final String reportNumber =
                      (data['reportNumber'] ?? '-').toString();

                  final String title =
                      (data['title'] ?? 'Tanpa judul').toString();

                  final String category =
                      (data['category'] ?? 'Lainnya').toString();

                  final String institution =
                      (data['institutionName'] ?? '-').toString();

                  final String status =
                      (data['status'] ?? 'pending').toString();

                  final Timestamp? createdAt =
                      data['createdAt'] as Timestamp?;

                  final String description =
                      (data['description'] ?? '').toString();

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ReportCard(
                      reportNumber: reportNumber,
                      title: title,
                      category: category,
                      institution: institution,
                      status: status,
                      date: _formatDate(createdAt),
                      description: description,
                      statusText: _statusText(status),
                      statusColor: _statusColor(status),
                      statusIcon: _statusIcon(status),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ReportDetailPage(
                              reportId: document.id,
                              data: data,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final int totalReports;
  final int pendingReports;
  final int finishedReports;

  const _SummaryCard({
    required this.totalReports,
    required this.pendingReports,
    required this.finishedReports,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF2563EB),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.analytics_rounded,
                color: Colors.white,
                size: 23,
              ),
              SizedBox(width: 9),
              Text(
                'Ringkasan Pengaduan',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: _SummaryItem(
                  value: totalReports.toString(),
                  label: 'Total',
                ),
              ),
              Expanded(
                child: _SummaryItem(
                  value: pendingReports.toString(),
                  label: 'Menunggu',
                ),
              ),
              Expanded(
                child: _SummaryItem(
                  value: finishedReports.toString(),
                  label: 'Selesai',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String value;
  final String label;

  const _SummaryItem({
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _ReportCard extends StatelessWidget {
  final String reportNumber;
  final String title;
  final String category;
  final String institution;
  final String status;
  final String date;
  final String description;
  final String statusText;
  final Color statusColor;
  final IconData statusIcon;
  final VoidCallback onTap;

  const _ReportCard({
    required this.reportNumber,
    required this.title,
    required this.category,
    required this.institution,
    required this.status,
    required this.date,
    required this.description,
    required this.statusText,
    required this.statusColor,
    required this.statusIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFE2E8F0),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.campaign_rounded,
                      color: Color(0xFF2563EB),
                      size: 25,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          reportNumber,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          statusIcon,
                          size: 14,
                          color: statusColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          statusText,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              Wrap(
                spacing: 8,
                runSpacing: 7,
                children: [
                  _SmallInfo(
                    icon: Icons.category_outlined,
                    text: category,
                  ),
                  _SmallInfo(
                    icon: Icons.account_balance_outlined,
                    text: institution,
                  ),
                ],
              ),

              const SizedBox(height: 12),

              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 13),

              Row(
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    size: 15,
                    color: Color(0xFF94A3B8),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    date,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'Lihat detail',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF2563EB),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 12,
                    color: Color(0xFF2563EB),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmallInfo extends StatelessWidget {
  final IconData icon;
  final String text;

  const _SmallInfo({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: const Color(0xFF64748B),
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 10,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyReportsState extends StatelessWidget {
  final VoidCallback onCreateReport;

  const _EmptyReportsState({
    required this.onCreateReport,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Icon(
                Icons.inbox_rounded,
                color: Color(0xFF2563EB),
                size: 48,
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Belum Ada Pengaduan',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Kamu belum memiliki laporan pengaduan.\n'
              'Sampaikan masalah yang kamu temui kepada '
              'instansi terkait.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF64748B),
                height: 1.5,
              ),
            ),

            const SizedBox(height: 22),

            ElevatedButton.icon(
              onPressed: onCreateReport,
              icon: const Icon(
                Icons.add_rounded,
                size: 19,
              ),
              label: const Text(
                'Buat Pengaduan',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFDC2626),
              size: 50,
            ),
            const SizedBox(height: 15),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF475569),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 15),
            OutlinedButton(
              onPressed: onRetry,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class ReportDetailPage extends StatelessWidget {
  final String reportId;
  final Map<String, dynamic> data;

  const ReportDetailPage({
    super.key,
    required this.reportId,
    required this.data,
  });

  String _formatDate(dynamic value) {
    if (value is! Timestamp) {
      return '-';
    }

    final date = value.toDate();

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/$year • $hour:$minute';
  }

  String _statusText(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Menunggu';

      case 'diproses':
        return 'Diproses';

      case 'ditindaklanjuti':
        return 'Ditindaklanjuti';

      case 'selesai':
        return 'Selesai';

      case 'ditolak':
        return 'Ditolak';

      default:
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return const Color(0xFFF59E0B);

      case 'diproses':
        return const Color(0xFF2563EB);

      case 'ditindaklanjuti':
        return const Color(0xFF7C3AED);

      case 'selesai':
        return const Color(0xFF16A34A);

      case 'ditolak':
        return const Color(0xFFDC2626);

      default:
        return const Color(0xFF64748B);
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Icons.schedule_rounded;

      case 'diproses':
        return Icons.autorenew_rounded;

      case 'ditindaklanjuti':
        return Icons.engineering_rounded;

      case 'selesai':
        return Icons.check_circle_rounded;

      case 'ditolak':
        return Icons.cancel_rounded;

      default:
        return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final String reportNumber =
        (data['reportNumber'] ?? '-').toString();

    final String title =
        (data['title'] ?? 'Tanpa judul').toString();

    final String description =
        (data['description'] ?? '-').toString();

    final String category =
        (data['category'] ?? 'Lainnya').toString();

    final String institution =
        (data['institutionName'] ?? '-').toString();

    final String status =
        (data['status'] ?? 'pending').toString();

    final String response =
        (data['response'] ?? '').toString();

    final String location =
        (data['location'] ?? '').toString();

    final String date =
        _formatDate(data['createdAt']);

    final Color statusColor = _statusColor(status);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Color(0xFF0F172A),
        ),
        title: const Text(
          'Detail Pengaduan',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.campaign_rounded,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.confirmation_number_outlined,
                          size: 18,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Nomor:',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            reportNumber,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 15),

                  Row(
                    children: [
                      Expanded(
                        child: _DetailInfo(
                          title: 'Kategori',
                          value: category,
                          icon: Icons.category_outlined,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _DetailInfo(
                          title: 'Instansi',
                          value: institution,
                          icon: Icons.account_balance_outlined,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 15),

            _SectionCard(
              title: 'Status Pengaduan',
              icon: Icons.timeline_rounded,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _statusIcon(status),
                          size: 17,
                          color: statusColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _statusText(status),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    date,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 15),

            _SectionCard(
              title: 'Isi Pengaduan',
              icon: Icons.description_outlined,
              child: Text(
                description,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF475569),
                  height: 1.6,
                ),
              ),
            ),

            if (location.isNotEmpty) ...[
              const SizedBox(height: 15),
              _SectionCard(
                title: 'Lokasi',
                icon: Icons.location_on_outlined,
                child: Text(
                  location,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 15),

            _SectionCard(
              title: 'Tanggapan Petugas',
              icon: Icons.support_agent_rounded,
              child: response.isEmpty
                  ? const Row(
                      children: [
                        Icon(
                          Icons.hourglass_empty_rounded,
                          size: 20,
                          color: Color(0xFF94A3B8),
                        ),
                        SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'Belum ada tanggapan dari petugas.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Text(
                      response,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF475569),
                        height: 1.5,
                      ),
                    ),
            ),

            const SizedBox(height: 20),

            _StatusTimeline(status: status),
          ],
        ),
      ),
    );
  }
}

class _DetailInfo extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _DetailInfo({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 15,
                color: const Color(0xFF64748B),
              ),
              const SizedBox(width: 5),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 10,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 19,
                color: const Color(0xFF2563EB),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          child,
        ],
      ),
    );
  }
}

class _StatusTimeline extends StatelessWidget {
  final String status;

  const _StatusTimeline({
    required this.status,
  });

  bool _active(String target) {
    const order = [
      'pending',
      'diproses',
      'ditindaklanjuti',
      'selesai',
    ];

    final currentIndex = order.indexOf(status.toLowerCase());
    final targetIndex = order.indexOf(target);

    if (currentIndex == -1) {
      return target == 'pending';
    }

    return targetIndex <= currentIndex;
  }

  String _label(String value) {
    switch (value) {
      case 'pending':
        return 'Laporan Dikirim';

      case 'diproses':
        return 'Sedang Diproses';

      case 'ditindaklanjuti':
        return 'Ditindaklanjuti';

      case 'selesai':
        return 'Selesai';

      default:
        return value;
    }
  }

  @override
  Widget build(BuildContext context) {
    const steps = [
      'pending',
      'diproses',
      'ditindaklanjuti',
      'selesai',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.timeline_rounded,
                size: 19,
                color: Color(0xFF2563EB),
              ),
              SizedBox(width: 8),
              Text(
                'Perjalanan Pengaduan',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          ...List.generate(
            steps.length,
            (index) {
              final step = steps[index];
              final active = _active(step);
              final isLast = index == steps.length - 1;

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: active
                              ? const Color(0xFF2563EB)
                              : const Color(0xFFE2E8F0),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          active
                              ? Icons.check_rounded
                              : Icons.circle,
                          size: active ? 17 : 7,
                          color: active
                              ? Colors.white
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                      if (!isLast)
                        Container(
                          width: 2,
                          height: 34,
                          color: active
                              ? const Color(0xFF93C5FD)
                              : const Color(0xFFE2E8F0),
                        ),
                    ],
                  ),

                  const SizedBox(width: 12),

                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      _label(step),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: active
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: active
                            ? const Color(0xFF0F172A)
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}