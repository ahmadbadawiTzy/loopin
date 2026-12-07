import '../../../core/widgets/loopin_brand.dart';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/public_release_config.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/responsive_layout.dart';

class LegalPage extends StatelessWidget {
  final bool isPrivacyPolicy;

  const LegalPage({super.key, required this.isPrivacyPolicy});

  @override
  Widget build(BuildContext context) {
    final title = isPrivacyPolicy
        ? AppStrings.privacyPolicy
        : AppStrings.termsOfService;

    return Scaffold(
      appBar: LoopinAppBar(title: Text(title)),
      body: ResponsiveContainer(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSizes.s8),
              const Text(
                'Terakhir diperbarui: 29 Oktober 2026',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSizes.s16),
              const Divider(),
              const SizedBox(height: AppSizes.s16),

              if (isPrivacyPolicy) ...[
                const Text(
                  '1. Informasi yang Kami Kumpulkan',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSizes.s6),
                const Text(
                  'Loopin mengumpulkan informasi yang Anda berikan secara langsung saat mendaftar akun dan menggunakan layanan kami, termasuk nama lengkap, alamat email, nomor telepon WhatsApp (khusus penjual), dan kota domisili opsional. Kami juga mengumpulkan data produk pakaian yang Anda unggah.',
                  style: TextStyle(fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: AppSizes.s16),

                const Text(
                  '2. Penggunaan Informasi & Perlindungan Nomor Kontak',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSizes.s6),
                const Text(
                  'Informasi nomor telepon WhatsApp penjual dilindungi secara ketat dan HANYA dapat diakses oleh pengguna terdaftar yang sedang masuk di aplikasi untuk keperluan menghubungi penjual. Kami tidak pernah membagikan atau menjual data pribadi Anda kepada pihak ketiga untuk keperluan iklan.',
                  style: TextStyle(fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: AppSizes.s16),

                const Text(
                  '3. Penghapusan Akun & Hak Privasi',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSizes.s6),
                const Text(
                  'Anda dapat memperbarui informasi atau mengajukan penghapusan akun permanen langsung melalui menu Profil (selama tidak ada transaksi aktif yang sedang berjalan).',
                  style: TextStyle(fontSize: 13, height: 1.5),
                ),
                const _PublicPrivacyLinks(),
              ] else ...[
                const Text(
                  '1. Peran Platform Loopin',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSizes.s6),
                const Text(
                  'Loopin adalah platform marketplace pakaian pre-loved yang menyediakan katalog, keranjang, pencatatan pesanan, chat internal, dan pelaporan sengketa. Loopin BUKAN penyedia layanan escrow atau payment gateway.',
                  style: TextStyle(fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: AppSizes.s16),

                const Text(
                  '2. Pembayaran Langsung & Pengiriman',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSizes.s6),
                const Text(
                  'Pembayaran dilakukan langsung oleh pembeli ke metode pembayaran milik penjual (QRIS atau rekening bank) yang ditampilkan saat pesanan dibuat, disertai unggah bukti pembayaran. Penjual wajib memeriksa mutasi dana masuk sebelum mengonfirmasi dan mengirim barang beserta nomor resi dan bukti pengiriman.',
                  style: TextStyle(fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: AppSizes.s16),

                const Text(
                  '3. Kebijakan Konten, Pelaporan, & Moderasi',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSizes.s6),
                const Text(
                  'Seluruh pakaian yang dijual wajib melalui peninjauan moderasi admin sebelum tayang di katalog publik. Pakaian curian, barang tiruan ilegal, senjata, obat-obatan terlarang, penipuan, atau konten asusila dilarang keras. Pengguna dapat melaporkan listing maupun penjual yang melanggar melalui tombol lapor, serta memblokir penjual untuk langsung menyembunyikan seluruh produknya dari katalog. Konten yang terbukti melanggar akan dihapus dan akun pelanggar akan ditangguhkan.',
                  style: TextStyle(fontSize: 13, height: 1.5),
                ),
              ],
              const SizedBox(height: AppSizes.s32),
            ],
          ),
        ),
      ),
    );
  }
}

class _PublicPrivacyLinks extends StatelessWidget {
  const _PublicPrivacyLinks();

  @override
  Widget build(BuildContext context) {
    const config = PublicReleaseConfig.current;
    final links = <(String, Uri?)>[
      ('Buka kebijakan privasi di web', config.privacyPolicy),
      ('Permintaan penghapusan akun', config.accountDeletion),
      ('Laporkan penyalahgunaan', config.reportAbuse),
      ('Hubungi pengelola privasi', config.privacyContact),
      ('Kontak penghapusan akun', config.accountDeletionContact),
      ('Kontak laporan penyalahgunaan', config.abuseContact),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (config.operatorName case final name?)
          Padding(
            padding: const EdgeInsets.only(top: AppSizes.s16),
            child: Text('Pengelola Loopin: $name'),
          ),
        for (final (label, url) in links)
          if (url != null)
            TextButton(
              onPressed: () => _open(context, url),
              child: Text(label),
            ),
      ],
    );
  }

  Future<void> _open(BuildContext context, Uri url) async {
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Some devices have no app registered for mailto links.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Tautan tidak dapat dibuka.')));
  }
}
