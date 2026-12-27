import 'package:flutter/material.dart';
import 'app_style.dart';
import 'data_penyewa.dart';
import 'nav_helper.dart';

class StrukBuktiPembayaranPage extends StatelessWidget {
  final Penyewa penyewa;

  const StrukBuktiPembayaranPage({super.key, required this.penyewa});

  String get _waktuTampil {
    if (penyewa.waktuTransaksi.isNotEmpty) return penyewa.waktuTransaksi;
    final tgl = penyewa.mulai.isNotEmpty && penyewa.mulai != '-'
        ? penyewa.mulai
        : '13 Oktober 2025';
    return '$tgl, 07:25 WIB';
  }

  bool get _isLunas =>
      penyewa.statusPembayaran.toLowerCase() == 'lunas' ||
      penyewa.statusPembayaran.toLowerCase() == 'active';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F8F8),
      body: Column(
        children: [
          // Header teal melengkung sesuai Figma
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: kTeal,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
              boxShadow: kCardShadow,
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 16, 18),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(
                        Icons.arrow_back_ios_new,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Struk Bukti Pembayaran',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: poppins(
                          size: 19,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ).copyWith(
                          shadows: const [
                            Shadow(
                              offset: Offset(0, 3),
                              blurRadius: 4,
                              color: Color(0x33000000),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Konten utama Struk
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 28, 18, 24),
              child: Column(
                children: [
                  // Ikon centang lingkaran teal
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6F8F8),
                      shape: BoxShape.circle,
                      border: Border.all(color: kTeal, width: 3.5),
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: kTeal,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Pembayaran Berhasil',
                    style: poppins(
                      size: 17,
                      weight: FontWeight.w700,
                      color: const Color(0xFF1E1E1E),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _waktuTampil,
                    style: poppins(
                      size: 12,
                      weight: FontWeight.w500,
                      color: kGreyText,
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Kartu detail struk putih
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1F000000),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _StrukRow(
                          label: 'ID Transaksi',
                          value: penyewa.noBooking,
                        ),
                        const SizedBox(height: 12),
                        _StrukRow(
                          label: 'Metode Pembayaran',
                          value: penyewa.metodeBayar,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Status',
                              style: poppins(
                                size: 13,
                                weight: FontWeight.w500,
                                color: kGreyText,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _isLunas
                                    ? const Color(0xFFDFF7E6)
                                    : const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                penyewa.statusPembayaran,
                                style: poppins(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: _isLunas
                                      ? const Color(0xFF1E8E3E)
                                      : const Color(0xFFB45309),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Divider(
                            height: 1,
                            thickness: 1,
                            color: Color(0xFFE5E7EB),
                          ),
                        ),
                        _StrukRow(label: 'Nama Kos', value: penyewa.kost),
                        const SizedBox(height: 12),
                        _StrukRow(label: 'Penyewa', value: penyewa.nama),
                        const SizedBox(height: 12),
                        _StrukRow(label: 'Lokasi', value: penyewa.lokasi),
                        const SizedBox(height: 12),
                        const _StrukRow(label: 'Tipe sewa', value: 'Bulanan'),
                        const SizedBox(height: 12),
                        const _StrukRow(
                            label: 'Biaya layanan', value: 'Gratis'),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Divider(
                            height: 1,
                            thickness: 1,
                            color: Color(0xFFE5E7EB),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total Bayar',
                              style: poppins(
                                size: 14,
                                weight: FontWeight.w700,
                                color: const Color(0xFF1E1E1E),
                              ),
                            ),
                            Text(
                              penyewa.total,
                              style: poppins(
                                size: 15,
                                weight: FontWeight.w700,
                                color: const Color(0xFF1E1E1E),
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
          ),
        ],
      ),

      // Tombol Kembali ke Beranda di bawah
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () => navigateBottomTab(context, 2),
              style: ElevatedButton.styleFrom(
                backgroundColor: kTeal,
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Kembali ke Beranda',
                style: poppins(
                  size: 15,
                  weight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StrukRow extends StatelessWidget {
  final String label;
  final String value;

  const _StrukRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: poppins(
            size: 13,
            weight: FontWeight.w500,
            color: kGreyText,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: poppins(
              size: 13,
              weight: FontWeight.w600,
              color: const Color(0xFF1F2937),
            ),
          ),
        ),
      ],
    );
  }
}
