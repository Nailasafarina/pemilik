import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'chat_model.dart';
import 'chat_room.dart';
import 'data_penyewa.dart';
import 'receipt_export_helper.dart';
import 'struk_bukti_pembayaran.dart';

const _teal = Color(0xFF0F9D9D);
const _tealDark = Color(0xFF156D6D);
const _tealLight = Color(0xFFD0ECEC);
const _background = Color(0xFFE6F8F8);
const _greyText = Color(0xFF6B7280);
const _redPdf = Color(0xFFE52424);

const _cardShadow = [
  BoxShadow(color: Color(0x26000000), blurRadius: 8, offset: Offset(0, 4)),
];

TextStyle _poppins({
  required double size,
  FontWeight weight = FontWeight.w500,
  Color color = Colors.black,
}) {
  return TextStyle(
    fontFamily: 'Poppins',
    fontSize: size,
    fontWeight: weight,
    color: color,
  );
}

class DetailPenyewaPage extends StatefulWidget {
  final Penyewa penyewa;

  const DetailPenyewaPage({super.key, required this.penyewa});

  @override
  State<DetailPenyewaPage> createState() => _DetailPenyewaPageState();
}

class _DetailPenyewaPageState extends State<DetailPenyewaPage> {
  bool _isExporting = false;

  Penyewa get penyewa => widget.penyewa;

  void _chatPenyewa() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatRoomPage(
          percakapan: cariAtauBuatPercakapan(penyewa.nama),
        ),
      ),
    );
  }

  void _bukaStruk() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StrukBuktiPembayaranPage(penyewa: penyewa),
      ),
    );
  }

  Future<void> _unduhStruk() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final res = await ReceiptExportHelper.downloadStruk(penyewa);
      if (!mounted) return;
      _showExportFeedback(
        judul: 'Struk Berhasil Diunduh',
        fileName: res.fileName,
        savedPath: res.savedPath,
        isPdf: false,
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportPdf() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final res = await ReceiptExportHelper.exportPdf(penyewa);
      if (!mounted) return;
      _showExportFeedback(
        judul: 'Berhasil Export ke PDF',
        fileName: res.fileName,
        savedPath: res.savedPath,
        isPdf: true,
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  void _showExportFeedback({
    required String judul,
    required String fileName,
    required String? savedPath,
    required bool isPdf,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              isPdf ? Icons.picture_as_pdf_rounded : Icons.download_done_rounded,
              color: isPdf ? _redPdf : _teal,
              size: 26,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                judul,
                style: _poppins(size: 16, weight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'File: $fileName',
              style: _poppins(size: 13, weight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              savedPath != null
                  ? 'Tersimpan di:\n$savedPath'
                  : 'Struk siap disalin atau dilihat langsung.',
              style: _poppins(size: 12, color: _greyText),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(
                ClipboardData(
                  text: ReceiptExportHelper.buildReceiptText(penyewa),
                ),
              );
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Isi struk disalin ke clipboard'),
                  backgroundColor: _teal,
                ),
              );
            },
            child: Text(
              'Salin Teks',
              style: _poppins(size: 13, weight: FontWeight.w600, color: _greyText),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _teal,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _bukaStruk();
            },
            child: Text(
              'Lihat Struk',
              style: _poppins(size: 13, weight: FontWeight.w700, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: _background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          children: [
            // Header teal melengkung + Kartu Profil yang overlap persis Figma
            SizedBox(
              height: top + 162,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: double.infinity,
                    height: top + 116,
                    decoration: const BoxDecoration(
                      color: _teal,
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(24),
                      ),
                      boxShadow: _cardShadow,
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(8, top + 10, 20, 0),
                      child: Align(
                        alignment: Alignment.topLeft,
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
                                'Detail Data Penyewa',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _poppins(
                                  size: 20,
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
                  Positioned(
                    top: top + 66,
                    left: 16,
                    right: 16,
                    child: _ProfilCard(penyewa: penyewa),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Kartu detail informasi booking & pembayaran
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  _InfoCard(
                    rows: [
                      _InfoRow('Nomor booking', penyewa.noBooking),
                      _InfoRow('Kost', penyewa.kost),
                      _InfoRow('Mulai', penyewa.mulai),
                      _InfoRow('Periode', penyewa.periode),
                      _InfoRow('Metode bayar', penyewa.metodeBayar),
                      _InfoRow('Total', penyewa.total, tebal: true),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Kartu Catatan penyewa
                  _CatatanCard(catatan: penyewa.catatan),
                  const SizedBox(height: 18),

                  // Tombol pill "Lihat Struk" (tengah, sesuai Figma 1)
                  Center(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: _cardShadow,
                      ),
                      child: ElevatedButton(
                        onPressed: _bukaStruk,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _teal,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 30,
                            vertical: 11,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        child: Text(
                          'Lihat Struk',
                          style: _poppins(
                            size: 14,
                            weight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Tombol "Unduh" (teal) & "Export ke PDF" (merah) berdampingan (sesuai Figma 2)
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: _cardShadow,
                          ),
                          child: ElevatedButton(
                            onPressed: _isExporting ? null : _unduhStruk,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _teal,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              'Unduh',
                              style: _poppins(
                                size: 15,
                                weight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: _cardShadow,
                          ),
                          child: ElevatedButton(
                            onPressed: _isExporting ? null : _exportPdf,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _redPdf,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              'Export ke PDF',
                              style: _poppins(
                                size: 15,
                                weight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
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

      // Area bawah putih melengkung dengan tombol "Chat Penyewa" (sesuai Figma 1)
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 10,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: SizedBox(
              height: 48,
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _chatPenyewa,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _teal,
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  'Chat Penyewa',
                  style: _poppins(
                    size: 16,
                    weight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfilCard extends StatelessWidget {
  final Penyewa penyewa;
  const _ProfilCard({required this.penyewa});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: _cardShadow,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: _tealLight,
            child: Text(
              penyewa.inisialDua,
              style: _poppins(
                size: 20,
                weight: FontWeight.w700,
                color: _tealDark,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  penyewa.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _poppins(size: 17, weight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  penyewa.noHp,
                  style: _poppins(size: 13, color: _greyText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow {
  final String label;
  final String nilai;
  final bool tebal;
  const _InfoRow(this.label, this.nilai, {this.tebal = false});
}

class _InfoCard extends StatelessWidget {
  final List<_InfoRow> rows;
  const _InfoCard({required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: _cardShadow,
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: Color(0xFFEEEEEE)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    rows[i].label,
                    style: _poppins(size: 13, color: _greyText),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      rows[i].nilai,
                      textAlign: TextAlign.right,
                      style: _poppins(
                        size: rows[i].tebal ? 14 : 13,
                        weight: FontWeight.w700,
                        color: const Color(0xFF1E1E1E),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CatatanCard extends StatelessWidget {
  final String catatan;
  const _CatatanCard({required this.catatan});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: _cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Catatan penyewa', style: _poppins(size: 12, color: _greyText)),
          const SizedBox(height: 5),
          Text(
            catatan.isEmpty ? '-' : catatan,
            style: _poppins(
              size: 13,
              weight: FontWeight.w700,
              color: const Color(0xFF1E1E1E),
            ),
          ),
        ],
      ),
    );
  }
}
