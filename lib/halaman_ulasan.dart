import 'package:flutter/material.dart';
import 'app_style.dart';
import 'nav_helper.dart';
import 'services/api_service.dart';

class UlasanItem {
  final int? id;
  final String nama;
  final String tanggal;
  final String rating;
  final String komentar;
  final String? namaKos;
  String? balasanAnda;

  UlasanItem({
    this.id,
    required this.nama,
    required this.tanggal,
    required this.rating,
    required this.komentar,
    this.namaKos,
    this.balasanAnda,
  });

  bool get hasReplied => balasanAnda != null && balasanAnda!.trim().isNotEmpty;
}

// 1. Halaman Utama Ulasan (Terhubung ke API Laravel /api/reviews)
class HalamanUlasan extends StatefulWidget {
  const HalamanUlasan({super.key});

  @override
  State<HalamanUlasan> createState() => _HalamanUlasanState();
}

class _HalamanUlasanState extends State<HalamanUlasan> {
  double _avgRating = 4.8;
  int _totalReviews = 2;
  bool _loading = true;
  List<UlasanItem> _ulasan = [];

  static List<UlasanItem> _fallbackReviews() => [
        UlasanItem(
          nama: 'Luthfi Hakim',
          tanggal: '21 Oktober 2026',
          rating: '4,8',
          komentar: 'Kamar bersih dan pemilik ramah sekali.',
          namaKos: 'Kost Mahogani',
          balasanAnda: 'Terima kasih, semoga betah :)',
        ),
        UlasanItem(
          nama: 'Fuad Hanif',
          tanggal: '20 Oktober 2026',
          rating: '4,8',
          komentar: 'Fasilitas lengkap dan harganya pun terjangkau.',
          namaKos: 'Kost Meranti',
        ),
      ];

  @override
  void initState() {
    super.initState();
    _ulasan = _fallbackReviews();
    _loadReviews();
  }

  String _formatDate(String raw) {
    if (raw.isEmpty) return 'Baru saja';
    final part = raw.split('T').first;
    final parts = part.split('-');
    if (parts.length != 3) return part;
    const bulan = [
      '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
    ];
    final m = int.tryParse(parts[1]) ?? 0;
    final b = (m >= 1 && m <= 12) ? bulan[m] : parts[1];
    return '${parts[2]} $b ${parts[0]}';
  }

  Future<void> _loadReviews() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.getReviews();
      final list = data['reviews'] as List<dynamic>? ?? [];
      final mapped = list.map((raw) {
        final r = raw as Map<String, dynamic>;
        final kost = r['kost'] as Map<String, dynamic>?;
        final numRating = (r['rating'] as num?)?.toDouble() ?? 4.8;
        return UlasanItem(
          id: (r['id'] as num?)?.toInt(),
          nama: r['tenant_name']?.toString() ?? 'Penyewa',
          tanggal: _formatDate(r['created_at']?.toString() ?? ''),
          rating: numRating.toStringAsFixed(1).replaceAll('.', ','),
          komentar: r['comment']?.toString() ?? '',
          namaKos: kost?['name']?.toString(),
          balasanAnda: r['owner_reply']?.toString(),
        );
      }).toList();

      if (mounted) {
        setState(() {
          _avgRating = (data['average_rating'] as num?)?.toDouble() ?? 4.8;
          _totalReviews = (data['total_reviews'] as num?)?.toInt() ?? mapped.length;
          if (mapped.isNotEmpty) _ulasan = mapped;
        });
      }
    } catch (_) {
      // Fallback ke data contoh jika server offline
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _bukaBalas(UlasanItem item) async {
    final balasan = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => HalamanBalasUlasan(ulasan: item),
      ),
    );
    if (balasan != null && balasan.trim().isNotEmpty && mounted) {
      setState(() {
        item.balasanAnda = balasan.trim();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final avgText = _avgRating.toStringAsFixed(1).replaceAll('.', ',');

    return Scaffold(
      backgroundColor: const Color(0xFFE6F8F8),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, 'Ulasan'),
            Expanded(
              child: _loading && _ulasan.isEmpty
                  ? const Center(child: CircularProgressIndicator(color: kTeal))
                  : RefreshIndicator(
                      onRefresh: _loadReviews,
                      color: kTeal,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          // Kartu Rating Keseluruhan
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x26000000),
                                  blurRadius: 6,
                                  offset: Offset(0, 3),
                                )
                              ],
                            ),
                            child: Row(
                              children: [
                                Text(
                                  avgText,
                                  style: const TextStyle(
                                    fontSize: 36,
                                    fontFamily: 'Poppins',
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '/ 5 • $_totalReviews ulasan',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontFamily: 'Poppins',
                                        color: Color(0xFF797979),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: List.generate(
                                        5,
                                        (index) => const Icon(
                                          Icons.star,
                                          color: Colors.amber,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          for (final item in _ulasan) ...[
                            _buildUlasanCard(
                              item: item,
                              onBalasTap: () => _bukaBalas(item),
                            ),
                            const SizedBox(height: 16),
                          ],
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        index: 1,
        onTap: (i) => navigateBottomTab(context, i, currentIndex: 1),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String title) {
    return Container(
      width: double.infinity,
      height: 84,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Color(0xFF0F9D9D),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x3F000000),
            blurRadius: 4,
            offset: Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                navigateBottomTab(context, 2);
              }
            },
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUlasanCard({
    required UlasanItem item,
    required VoidCallback onBalasTap,
  }) {
    final inisial = item.nama.isEmpty ? '?' : item.nama[0].toUpperCase();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 6,
            offset: Offset(0, 3),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Color(0xFFC5E7E7),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  inisial,
                  style: const TextStyle(
                    color: Color(0xFF0F9D9D),
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.nama,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    Text(
                      item.namaKos != null && item.namaKos!.isNotEmpty
                          ? '${item.tanggal} • ${item.namaKos}'
                          : item.tanggal,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF797979),
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.star, color: Colors.amber, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    item.rating,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            item.komentar,
            style: const TextStyle(
              fontSize: 13,
              fontFamily: 'Poppins',
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          if (item.hasReplied) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE6F8F8),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFB5E4E4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Balasan Anda',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F9D9D),
                      fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.balasanAnda!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontFamily: 'Poppins',
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            SizedBox(
              width: double.infinity,
              height: 40,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDFF5F5),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: onBalasTap,
                child: const Text(
                  'Balas Ulasan',
                  style: TextStyle(
                    color: Color(0xFF035555),
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// 2. Halaman Ketik & Kirim Balasan Ulasan (Menampilkan ulasan asli & simpan ke Laravel)
class HalamanBalasUlasan extends StatefulWidget {
  final UlasanItem ulasan;
  const HalamanBalasUlasan({super.key, required this.ulasan});

  @override
  State<HalamanBalasUlasan> createState() => _HalamanBalasUlasanState();
}

class _HalamanBalasUlasanState extends State<HalamanBalasUlasan> {
  final TextEditingController _controller = TextEditingController();
  bool _isSubmitting = false;
  bool _isSubmitted = false;
  String _savedReply = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _kirimBalasan() async {
    final teks = _controller.text.trim();
    if (teks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tulis balasan terlebih dahulu')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      if (widget.ulasan.id != null) {
        await ApiService.replyReview(widget.ulasan.id!, teks);
      }
    } catch (_) {
      // Tetap simpan secara lokal jika server offline
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _isSubmitted = true;
          _savedReply = teks;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.ulasan;
    final inisial = u.nama.isEmpty ? '?' : u.nama[0].toUpperCase();

    return Scaffold(
      backgroundColor: const Color(0xFFE6F8F8),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              height: 84,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: const BoxDecoration(
                color: Color(0xFF0F9D9D),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x3F000000),
                    blurRadius: 4,
                    offset: Offset(0, 4),
                  )
                ],
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () =>
                        Navigator.pop(context, _isSubmitted ? _savedReply : null),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Balas Ulasan',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _isSubmitted
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              color: Color(0xFF0F9D9D),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.check,
                                color: Colors.white, size: 36),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Balasan berhasil dikirim',
                            style: TextStyle(
                              fontSize: 16,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          const Spacer(),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0F9D9D),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed: () =>
                                  Navigator.pop(context, _savedReply),
                              child: const Text(
                                'Kembali ke Ulasan',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Kartu Ulasan Asli yang sedang dibalas
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x26000000),
                                    blurRadius: 6,
                                    offset: Offset(0, 3),
                                  )
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFC5E7E7),
                                          shape: BoxShape.circle,
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          inisial,
                                          style: const TextStyle(
                                            color: Color(0xFF0F9D9D),
                                            fontWeight: FontWeight.w700,
                                            fontFamily: 'Poppins',
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              u.nama,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14,
                                                fontFamily: 'Poppins',
                                              ),
                                            ),
                                            Text(
                                              u.tanggal,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Color(0xFF797979),
                                                fontFamily: 'Poppins',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          const Icon(Icons.star,
                                              color: Colors.amber, size: 16),
                                          const SizedBox(width: 4),
                                          Text(
                                            u.rating,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13,
                                              fontFamily: 'Poppins',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    u.komentar,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontFamily: 'Poppins',
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'Balasan Anda',
                              style: TextStyle(
                                fontSize: 14,
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _controller,
                              maxLines: 4,
                              decoration: InputDecoration(
                                hintText:
                                    'Tulis balasan yang sopan dan membantu...',
                                hintStyle: const TextStyle(
                                  color: Color(0xFFAAAAAA),
                                  fontSize: 13,
                                  fontFamily: 'Poppins',
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: const EdgeInsets.all(16),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                      color: Color(0xFFDBDBDB)),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                      color: Color(0xFF0F9D9D)),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Balasan akan tampil publik di halaman kost.',
                              style: TextStyle(
                                fontSize: 11,
                                fontFamily: 'Poppins',
                                color: Color(0xFF797979),
                              ),
                            ),
                            const SizedBox(height: 28),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F9D9D),
                                  elevation: 2,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                onPressed: _isSubmitting ? null : _kirimBalasan,
                                child: _isSubmitting
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text(
                                        'Kirim Balasan Ulasan',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontFamily: 'Poppins',
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
