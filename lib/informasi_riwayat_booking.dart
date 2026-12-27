import 'package:flutter/material.dart';
import 'app_style.dart';
import 'detail_booking_page.dart';
import 'nav_helper.dart';
import 'services/api_service.dart';

class _BookingItem {
  final int? id;
  final String noBooking;
  final String namaKos;
  final String alamat;
  final String namaPenyewa;
  final String noHp;
  final String kamar;
  final String mulai;
  final String selesai;
  final int harga;
  String status; // pending | active | completed | cancelled

  _BookingItem({
    this.id,
    required this.noBooking,
    required this.namaKos,
    required this.alamat,
    required this.namaPenyewa,
    required this.noHp,
    required this.kamar,
    required this.mulai,
    required this.selesai,
    required this.harga,
    required this.status,
  });

  String get statusLabel {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Menunggu';
      case 'active':
        return 'Aktif';
      case 'completed':
        return 'Selesai';
      case 'cancelled':
        return 'Ditolak';
      default:
        return status;
    }
  }
}

class InformasiRiwayatBookingPage extends StatefulWidget {
  const InformasiRiwayatBookingPage({super.key});

  @override
  State<InformasiRiwayatBookingPage> createState() =>
      _InformasiRiwayatBookingPageState();
}

class _InformasiRiwayatBookingPageState
    extends State<InformasiRiwayatBookingPage> {
  int _selectedTab = 0; // 0 = Riwayat Booking, 1 = Informasi Booking
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  bool _loading = true;
  List<_BookingItem> _items = [];

  static List<_BookingItem> _fallbackItems() => [
        _BookingItem(
          noBooking: 'BK20251010',
          namaKos: 'Kost Mahogani',
          alamat: 'Jl. Hr. Soebrantas No. 45, Pekanbaru',
          namaPenyewa: 'Luthfi Hakim',
          noHp: '0812 3456 7890',
          kamar: 'Kamar 1',
          mulai: '20 Okt 2026',
          selesai: '20 Apr 2027',
          harga: 1200000,
          status: 'completed',
        ),
        _BookingItem(
          noBooking: 'BK20251011',
          namaKos: 'Kost Mahogani',
          alamat: 'Jl. Hr. Soebrantas No. 45, Pekanbaru',
          namaPenyewa: 'Fuad Hanif',
          noHp: '0821 9876 5432',
          kamar: 'Kamar 3',
          mulai: '20 Okt 2026',
          selesai: '20 Apr 2027',
          harga: 1200000,
          status: 'active',
        ),
        _BookingItem(
          noBooking: 'BK20251012',
          namaKos: 'Kost Meranti',
          alamat: 'Jl. Sudirman No. 88, Pekanbaru',
          namaPenyewa: 'Rina',
          noHp: '0812 3456 7890',
          kamar: 'Kamar 2',
          mulai: '20 Okt 2026',
          selesai: '20 Apr 2027',
          harga: 950000,
          status: 'pending',
        ),
      ];

  @override
  void initState() {
    super.initState();
    _items = _fallbackItems();
    _loadBookings();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _formatDate(String raw) {
    if (raw.isEmpty) return '-';
    final part = raw.split('T').first;
    final parts = part.split('-');
    if (parts.length != 3) return part;
    const bulan = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final m = int.tryParse(parts[1]) ?? 0;
    final b = (m >= 1 && m <= 12) ? bulan[m] : parts[1];
    return '${parts[2]} $b ${parts[0]}';
  }

  Future<void> _loadBookings() async {
    setState(() => _loading = true);
    try {
      final list = await ApiService.getBookings();
      final mapped = list.map((raw) {
        final b = raw as Map<String, dynamic>;
        final kost = b['kost'] as Map<String, dynamic>?;
        final id = (b['id'] as num?)?.toInt();
        final idStr = (id ?? 0).toString().padLeft(4, '0');
        return _BookingItem(
          id: id,
          noBooking: 'BK2026$idStr',
          namaKos: kost?['name']?.toString() ?? 'Kost',
          alamat: kost?['city']?.toString() ?? 'Pekanbaru',
          namaPenyewa: b['tenant_name']?.toString() ?? '-',
          noHp: (b['tenant_phone']?.toString().isNotEmpty ?? false)
              ? b['tenant_phone'].toString()
              : '0812 0000 0000',
          kamar: b['room_number']?.toString() ?? 'Kamar 1',
          mulai: _formatDate(b['start_date']?.toString() ?? ''),
          selesai: _formatDate(b['end_date']?.toString() ?? ''),
          harga: (b['monthly_price'] as num?)?.toInt() ?? 0,
          status: (b['status']?.toString() ?? 'active').toLowerCase(),
        );
      }).toList();

      if (mounted) {
        setState(() {
          _items = mapped;
        });
      }
    } catch (_) {
      // Fallback ke data contoh jika server offline
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _ubahStatus(_BookingItem item, String newStatus) async {
    final prev = item.status;
    setState(() => item.status = newStatus);
    try {
      if (item.id != null) {
        await ApiService.updateBookingStatus(item.id!, newStatus);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Status booking ${item.namaPenyewa} diubah menjadi ${item.statusLabel}',
          ),
          backgroundColor: kTeal,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => item.status = prev);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengubah status: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _bukaDetailBooking(_BookingItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DetailBookingPage(
          noBooking: item.noBooking,
          tanggalBooking: item.mulai,
          durasiSewa: '1 bulan',
          statusPembayaran: item.status == 'cancelled'
              ? 'Ditolak'
              : item.status == 'pending'
                  ? 'Menunggu'
                  : 'Lunas',
          tanggalMulaiSewa: item.mulai,
          tanggalBerakhirSewa: item.selesai,
          namaKos: item.namaKos,
          alamat: item.alamat,
          namaPenyewa: item.namaPenyewa,
          noHp: item.noHp,
          kamar: item.kamar,
        ),
      ),
    );
  }

  List<_BookingItem> get _filteredItems {
    final q = _query.trim().toLowerCase();
    return _items.where((item) {
      final tabMatch = _selectedTab == 0
          ? true
          : (item.status == 'pending' || item.status == 'active');
      if (!tabMatch) return false;
      if (q.isEmpty) return true;
      return item.namaPenyewa.toLowerCase().contains(q) ||
          item.namaKos.toLowerCase().contains(q) ||
          item.kamar.toLowerCase().contains(q) ||
          item.noBooking.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final tampil = _filteredItems;

    return Scaffold(
      backgroundColor: const Color(0xFFE6F8F8),
      body: SafeArea(
        child: Column(
          children: [
            // 1. Header Custom
            Container(
              width: double.infinity,
              height: 82,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: const ShapeDecoration(
                color: Color(0xFF0F9D9D),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(18),
                    bottomRight: Radius.circular(18),
                  ),
                ),
                shadows: [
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
                  const Text(
                    'Booking',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w700,
                      shadows: [
                        Shadow(
                          offset: Offset(0, 4),
                          blurRadius: 4,
                          color: Color(0x40000000),
                        )
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // 2. Kolom Pencarian
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Cari nama penyewa, kost, atau kamar...',
                  hintStyle: poppins(size: 13, color: kGreyText),
                  prefixIcon: const Icon(Icons.search, color: kTeal),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            // 3. Tombol Toggle Tab (Riwayat Booking & Informasi Booking)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Container(
                height: 52,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x26000000),
                      blurRadius: 4,
                      offset: Offset(0, 3),
                    )
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedTab = 0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: _selectedTab == 0
                                ? const Color(0xFF0F9D9D)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Riwayat Booking',
                            style: TextStyle(
                              color: _selectedTab == 0
                                  ? Colors.white
                                  : const Color(0xFF374151),
                              fontSize: 14,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedTab = 1),
                        child: Container(
                          decoration: BoxDecoration(
                            color: _selectedTab == 1
                                ? const Color(0xFF0F9D9D)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Informasi Booking',
                            style: TextStyle(
                              color: _selectedTab == 1
                                  ? Colors.white
                                  : const Color(0xFF374151),
                              fontSize: 14,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 4. Daftar Konten Berdasarkan Tab
            Expanded(
              child: _loading && tampil.isEmpty
                  ? const Center(child: CircularProgressIndicator(color: kTeal))
                  : RefreshIndicator(
                      onRefresh: _loadBookings,
                      color: kTeal,
                      child: tampil.isEmpty
                          ? ListView(
                              children: [
                                const SizedBox(height: 100),
                                Center(
                                  child: Text(
                                    'Belum ada data booking',
                                    style: poppins(size: 14, color: kGreyText),
                                  ),
                                ),
                              ],
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                              itemCount: tampil.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 14),
                              itemBuilder: (context, i) =>
                                  _buildCardBooking(tampil[i]),
                            ),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        index: 0,
        onTap: (i) => navigateBottomTab(context, i, currentIndex: 0),
      ),
    );
  }

  Widget _buildCardBooking(_BookingItem item) {
    final isPending = item.status == 'pending';
    final isActive = item.status == 'active';
    final isCancelled = item.status == 'cancelled';

    final badgeBg = isCancelled
        ? const Color(0xFFFEE2E2)
        : isPending
            ? const Color(0xFFFEF3C7)
            : const Color(0x5B15B0B0);
    final badgeFg = isCancelled
        ? const Color(0xFFB91C1C)
        : isPending
            ? const Color(0xFFB45309)
            : const Color(0xFF156D6D);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: ShapeDecoration(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        shadows: const [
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.namaKos,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 16,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.namaPenyewa,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 15,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: ShapeDecoration(
                  color: badgeBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: Text(
                  item.statusLabel,
                  style: TextStyle(
                    color: badgeFg,
                    fontSize: 12,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${item.mulai} - ${item.selesai}',
            style: const TextStyle(
              color: Color(0xFF797979),
              fontSize: 12,
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                item.kamar,
                style: const TextStyle(
                  color: Color(0xFF6B7280),
                  fontSize: 14,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${rupiah(item.harga)}/bln',
                style: const TextStyle(
                  color: Color(0xFF156D6D),
                  fontSize: 14,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Tombol Terima / Tolak untuk booking Menunggu, atau Selesaikan untuk booking Aktif
          if (isPending) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _ubahStatus(item, 'cancelled'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Tolak',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _ubahStatus(item, 'active'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kTeal,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Terima',
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ] else if (isActive && _selectedTab == 1) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _ubahStatus(item, 'completed'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kTealDark,
                      side: const BorderSide(color: kTeal),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Tandai Selesai',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],

          SizedBox(
            width: double.infinity,
            height: 38,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0x3F15B0B0),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              onPressed: () => _bukaDetailBooking(item),
              child: const Text(
                'Lihat Detail',
                style: TextStyle(
                  color: Color(0xFF035555),
                  fontSize: 14,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
