import 'package:flutter/material.dart';
import '../utils/constants.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kebijakan Privasi')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spacingM),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kebijakan Privasi',
              style: TextStyle(
                fontSize: AppConstants.fontXL,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: AppConstants.spacingS),
            Text(
              'Terakhir diperbarui: ${DateTime.now().year}',
              style: TextStyle(
                fontSize: AppConstants.fontS,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: AppConstants.spacingL),

            _buildSection(
              context,
              title: '1. Pengumpulan Data',
              content:
                  'Aplikasi SOP Karyawan adalah aplikasi offline yang menyimpan semua data secara lokal di perangkat Anda. Kami tidak mengumpulkan, mengirim, atau menyimpan data Anda di server eksternal.',
            ),

            _buildSection(
              context,
              title: '2. Penyimpanan Data',
              content:
                  'Semua data SOP, checklist, dan riwayat eksekusi disimpan secara lokal di database perangkat Anda. Data ini hanya dapat diakses oleh aplikasi ini dan tidak dibagikan dengan pihak ketiga.',
            ),

            _buildSection(
              context,
              title: '3. Keamanan Data',
              content:
                  'Karena aplikasi ini bersifat offline, keamanan data Anda bergantung pada keamanan perangkat Anda. Kami merekomendasikan untuk:\n• Menggunakan kunci layar pada perangkat Anda\n• Melakukan backup data secara berkala menggunakan fitur export\n• Menjaga perangkat Anda dari akses yang tidak sah',
            ),

            _buildSection(
              context,
              title: '4. Export dan Import Data',
              content:
                  'Fitur export dan import memungkinkan Anda untuk membuat backup data dalam format JSON. File backup ini berisi semua data SOP Anda. Pastikan untuk menyimpan file backup di lokasi yang aman dan tidak membagikannya dengan pihak yang tidak berwenang.',
            ),

            _buildSection(
              context,
              title: '5. Izin Aplikasi',
              content:
                  'Aplikasi ini memerlukan izin berikut:\n• Penyimpanan: Untuk menyimpan dan membaca file backup saat export/import data\n• Tidak ada izin internet yang diperlukan karena aplikasi bersifat offline',
            ),

            _buildSection(
              context,
              title: '6. Penghapusan Data',
              content:
                  'Anda dapat menghapus semua data kapan saja melalui fitur "Hapus Semua Data" di pengaturan. Anda juga dapat menghapus aplikasi untuk menghapus semua data yang tersimpan.',
            ),

            _buildSection(
              context,
              title: '7. Perubahan Kebijakan',
              content:
                  'Kami dapat memperbarui kebijakan privasi ini dari waktu ke waktu. Perubahan akan diinformasikan melalui pembaruan aplikasi.',
            ),

            _buildSection(
              context,
              title: '8. Kontak',
              content:
                  'Jika Anda memiliki pertanyaan tentang kebijakan privasi ini, silakan hubungi pengembang aplikasi.',
            ),

            const SizedBox(height: AppConstants.spacingL),

            Container(
              padding: const EdgeInsets.all(AppConstants.spacingM),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(AppConstants.radiusM),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: AppConstants.spacingM),
                  Expanded(
                    child: Text(
                      'Aplikasi ini sepenuhnya offline dan tidak mengirim data Anda ke internet.',
                      style: TextStyle(
                        fontSize: AppConstants.fontS,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required String content,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppConstants.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: AppConstants.fontL,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: AppConstants.spacingS),
          Text(
            content,
            style: TextStyle(
              fontSize: AppConstants.fontM,
              color: Colors.grey[700],
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
