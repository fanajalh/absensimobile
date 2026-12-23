import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/widgets.dart';
import 'onboarding_screen.dart';

class AppGuideScreen extends StatelessWidget {
  const AppGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;

    final guides = <_GuideSection>[
      const _GuideSection(
        title: 'Absen Masuk & Pulang',
        icon: Icons.fingerprint_rounded,
        accent: AppColors.primary,
        steps: [
          'Buka tab Home lalu tekan tombol Absen Masuk Sekarang atau Absen Pulang Sekarang.',
          'Pastikan GPS aktif dan berada dalam radius kantor (kecuali saat Admin menonaktifkan wajib GPS untuk shift atau WFH).',
          'Ambil foto selfie secara langsung, lalu kirim hingga muncul layar konfirmasi berhasil.',
        ],
      ),
      const _GuideSection(
        title: 'Jam Kerja & Hari Libur Griyasoft',
        icon: Icons.calendar_month_rounded,
        accent: AppColors.charcoal,
        steps: [
          'Jam masuk, batas terlambat, dan jam pulang mengikuti jadwal aktif yang tampil di Dashboard.',
          'Aplikasi mengirim pengingat otomatis 10 menit sebelum batas absen masuk dan jam pulang.',
          'Hari libur operasional Griyasoft adalah setiap hari Senin dan Selasa (Sabtu & Minggu tetap masuk seperti biasa).',
        ],
      ),
      const _GuideSection(
        title: 'Jurnal & Logbook Harian',
        icon: Icons.menu_book_rounded,
        accent: AppColors.emerald,
        steps: [
          'Buka tab Jurnal di menu navigasi bawah, lalu tekan tombol + Buat Jurnal.',
          'Tuliskan aktivitas hari ini, kendala bila ada, progres pengerjaan, dan foto dokumentasi.',
          'Simpan jurnal hingga muncul konfirmasi berhasil agar mentor dapat memverifikasi.',
        ],
      ),
      const _GuideSection(
        title: 'Pengajuan Izin & Sakit',
        icon: Icons.event_busy_rounded,
        accent: AppColors.amber,
        steps: [
          'Pilih tab Izin di navigasi bawah (sebelah kanan tombol kamera).',
          'Tentukan jenis pengajuan (Izin atau Sakit), rentang tanggal, serta alasan yang jelas.',
          'Lampirkan foto surat dokter atau bukti pendukung agar pengajuan cepat diproses Admin.',
        ],
      ),
      const _GuideSection(
        title: 'Tagihan Bulanan & Kwitansi',
        icon: Icons.receipt_long_rounded,
        accent: AppColors.primary,
        steps: [
          'Buka menu Tagihan untuk melihat rincian biaya PKL per bulan (Kos atau PP).',
          'Tekan Upload Bukti pada bulan terkait, pilih foto bukti transfer, lalu kirim.',
          'Setelah Admin memverifikasi menjadi LUNAS, kwitansi resmi siap diunduh langsung.',
        ],
      ),
      const _GuideSection(
        title: 'Status Alumni & Keamanan',
        icon: Icons.verified_user_rounded,
        accent: AppColors.rose,
        steps: [
          'Dilarang menggunakan Fake GPS atau Mock Location karena sistem otomatis menolak presensi.',
          'Saat masa PKL berakhir, akun otomatis berpindah ke status Alumni (akses absen ditutup, namun Riwayat, Jurnal, Tagihan & Testimoni tetap dapat dibuka).',
        ],
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: MobileMaxWidth(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(16, topPad + 10, 16, 22),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: AppColors.primaryChip,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Panduan Aplikasi',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Panduan lengkap penggunaan presensi, jadwal libur, jurnal harian, izin, dan pembayaran PKL Griyasoft.',
                    style: TextStyle(
                      color: Color(0xFFDCEBFF),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
              child: Column(
                children: [
                  ...guides.map(
                    (g) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _GuideCard(section: g),
                    ),
                  ),
                  const SizedBox(height: 6),
                  BouncyTap(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const OnboardingScreen(hasSession: true, isReplay: true),
                      ),
                    ),
                    child: Container(
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppColors.charcoal,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'Putar Ulang Intro Awal',
                        style: TextStyle(
                          color: AppColors.lime,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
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
}

class _GuideSection {
  const _GuideSection({
    required this.title,
    required this.icon,
    required this.accent,
    required this.steps,
  });

  final String title;
  final IconData icon;
  final Color accent;
  final List<String> steps;
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({required this.section});

  final _GuideSection section;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(section.icon, color: section.accent, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  section.title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.25,
                    color: AppColors.charcoal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, thickness: 1, color: AppColors.hairline),
          const SizedBox(height: 12),
          ...section.steps.asMap().entries.map((entry) {
            final idx = entry.key + 1;
            final isLast = entry.key == section.steps.length - 1;
            return Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 22,
                    child: Text(
                      '$idx.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: section.accent,
                        height: 1.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      entry.value,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF334155),
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
