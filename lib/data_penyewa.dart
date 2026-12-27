import 'package:flutter/material.dart';
import 'app_style.dart';
import 'detail_penyewa.dart';
import 'nav_helper.dart';
import 'services/api_service.dart';

const _teal = Color(0xFF0F9D9D);
const _tealDark = Color(0xFF156D6D);
const _tealLight = Color(0xFFD9F1F1);
const _background = Color(0xFFE6F8F8);
const _greyText = Color(0xFF374151);

const _cardShadow = [
  BoxShadow(color: Color(0x3F000000), blurRadius: 4, offset: Offset(0, 4)),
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

class Penyewa {
  final String nama;
  final String kost;
  final String kamar;
  final String noHp;
  final String noBooking;
  final String mulai;
  final String periode;
  final String metodeBayar;
  final String total;
  final String catatan;
  final String lokasi;
  final String statusPembayaran;
  final String waktuTransaksi;

  const Penyewa({
    required this.nama,
    required this.kost,
    required this.kamar,
    required this.noHp,
    required this.noBooking,
    required this.mulai,
    required this.periode,
    required this.metodeBayar,
    required this.total,
    required this.catatan,
    this.lokasi = 'Pekanbaru',
    this.statusPembayaran = 'Lunas',
    this.waktuTransaksi = '',
  });

  String get inisial => nama.isEmpty ? '?' : nama[0].toUpperCase();

  String get inisialDua {
    final parts = nama
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }
}

// Data contoh (sesuaikan dengan isi Figma / ganti dengan data dari API nanti)
const _daftarPenyewa = [
  Penyewa(
    nama: 'Luthfi Hakim',
    kost: 'Kost Mahogani',
    kamar: 'Kamar 1',
    noHp: '+62 813 3456 7890',
    noBooking: 'BK20251011',
    mulai: '27 Okt 2026',
    periode: '6 bulan',
    metodeBayar: 'Transfer bank',
    total: 'Rp 4.800.000',
    catatan: 'Mohon kamar lantai 1 jika tersedia.',
  ),
  Penyewa(
    nama: 'Fuad Hanif',
    kost: 'Kost Mahogani',
    kamar: 'Kamar 2',
    noHp: '+62 813 3456 7890',
    noBooking: 'BK20251012',
    mulai: '27 Okt 2026',
    periode: '6 bulan',
    metodeBayar: 'Transfer bank',
    total: 'Rp 4.800.000',
    catatan: 'Mohon kamar lantai 1 jika tersedia.',
  ),
  Penyewa(
    nama: 'Naila Lidya',
    kost: 'Kost Meranti',
    kamar: 'Kamar 1',
    noHp: '+62 813 3456 7890',
    noBooking: 'BK20251013',
    mulai: '27 Okt 2026',
    periode: '6 bulan',
    metodeBayar: 'Transfer bank',
    total: 'Rp 4.800.000',
    catatan: 'Mohon kamar lantai 1 jika tersedia.',
  ),
  Penyewa(
    nama: 'Ashwa Arfika',
    kost: 'Kost Meranti',
    kamar: 'Kamar 2',
    noHp: '+62 813 3456 7890',
    noBooking: 'BK20251014',
    mulai: '27 Okt 2026',
    periode: '6 bulan',
    metodeBayar: 'Transfer bank',
    total: 'Rp 4.800.000',
    catatan: 'Mohon kamar lantai 1 jika tersedia.',
  ),
];

const _pilihanFilter = ['Semua', 'Kost Mahogani', 'Kost Meranti'];

class DataPenyewaPage extends StatefulWidget {
  const DataPenyewaPage({super.key});

  @override
  State<DataPenyewaPage> createState() => _DataPenyewaPageState();
}

class _DataPenyewaPageState extends State<DataPenyewaPage> {
  String _filterTerpilih = 'Semua';
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  List<Penyewa> _listPenyewa = List.of(_daftarPenyewa);
  List<dynamic> _kostsRaw = [];
  List<String> _pilihanFilterDinamis = List.of(_pilihanFilter);
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadFromApi();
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

  Future<void> _loadFromApi() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        ApiService.getBookings(),
        ApiService.getKosts(),
      ]);
      final bookings = results[0];
      final kosts = results[1];

      final mapped = bookings.map((item) {
        final b = item as Map<String, dynamic>;
        final kostObj = b['kost'] as Map<String, dynamic>?;
        final kostName = kostObj?['name']?.toString() ?? 'Kost';
        final price = (b['monthly_price'] as num?)?.toInt() ??
            (kostObj?['price_per_month'] as num?)?.toInt() ??
            0;
        final id = b['id']?.toString() ?? '0';
        final kostCity = kostObj?['city']?.toString() ?? 'Pekanbaru';
        final rawStatus = (b['status'] ?? 'active').toString().toLowerCase();
        final statusBayar = rawStatus == 'cancelled'
            ? 'Dibatalkan'
            : rawStatus == 'pending'
                ? 'Menunggu'
                : 'Lunas';
        return Penyewa(
          nama: b['tenant_name']?.toString() ?? '-',
          kost: kostName,
          kamar: b['room_number']?.toString() ?? 'Kamar 1',
          noHp: (b['tenant_phone']?.toString().isNotEmpty ?? false)
              ? b['tenant_phone'].toString()
              : '+62 812 0000 0000',
          noBooking: 'BK2026${id.padLeft(4, '0')}',
          mulai: _formatDate(b['start_date']?.toString() ?? ''),
          periode: '1 bulan',
          metodeBayar: 'Transfer Bank',
          total: rupiah(price),
          catatan: 'Status sewa: ${(b['status'] ?? 'active').toString().toUpperCase()}',
          lokasi: kostCity.isNotEmpty ? kostCity : 'Pekanbaru',
          statusPembayaran: statusBayar,
        );
      }).toList();

      final filterNames = <String>{'Semua'};
      for (final k in kosts) {
        final name = (k as Map<String, dynamic>)['name']?.toString();
        if (name != null && name.isNotEmpty) filterNames.add(name);
      }
      for (final p in mapped) {
        if (p.kost.isNotEmpty) filterNames.add(p.kost);
      }

      if (mounted) {
        setState(() {
          _kostsRaw = kosts;
          _listPenyewa = mapped;
          _pilihanFilterDinamis = filterNames.toList();
          if (!_pilihanFilterDinamis.contains(_filterTerpilih)) {
            _filterTerpilih = 'Semua';
          }
        });
      }
    } catch (_) {
      // Fallback ke data contoh jika server offline
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showTambahDialog() {
    if (_kostsRaw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan data kost terlebih dahulu')),
      );
      return;
    }

    int selectedKostId = _kostsRaw.first['id'] as int;
    final nameCtrl = TextEditingController();
    final roomCtrl = TextEditingController(text: 'Kamar 1');
    final phoneCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Tambah Penyewa Baru'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: selectedKostId,
                  decoration: const InputDecoration(labelText: 'Pilih Kost'),
                  items: _kostsRaw
                      .map((k) => DropdownMenuItem<int>(
                            value: k['id'] as int,
                            child: Text(k['name'].toString()),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDlgState(() => selectedKostId = v);
                  },
                ),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Penyewa')),
                TextField(controller: roomCtrl, decoration: const InputDecoration(labelText: 'Nomor Kamar')),
                TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'No. HP')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _teal),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final now = DateTime.now();
                final nextMonth = now.add(const Duration(days: 30));
                try {
                  await ApiService.createBooking({
                    'kost_id': selectedKostId,
                    'tenant_name': nameCtrl.text.trim(),
                    'tenant_phone': phoneCtrl.text.trim(),
                    'room_number': roomCtrl.text.trim(),
                    'start_date': now.toIso8601String().split('T').first,
                    'end_date': nextMonth.toIso8601String().split('T').first,
                  });
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  _loadFromApi();
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Gagal menambah penyewa: $e')),
                  );
                }
              },
              child: const Text('Simpan', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  List<Penyewa> get _penyewaTampil {
    final q = _query.trim().toLowerCase();
    return _listPenyewa.where((p) {
      final filterOk =
          _filterTerpilih == 'Semua' || p.kost == _filterTerpilih;
      if (!filterOk) return false;
      if (q.isEmpty) return true;
      return p.nama.toLowerCase().contains(q) ||
          p.kost.toLowerCase().contains(q) ||
          p.kamar.toLowerCase().contains(q);
    }).toList();
  }

  void _bukaDetail(Penyewa penyewa) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DetailPenyewaPage(penyewa: penyewa)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _penyewaTampil;

    return Scaffold(
      backgroundColor: _background,
      floatingActionButton: FloatingActionButton(
        backgroundColor: _teal,
        onPressed: _showTambahDialog,
        child: const Icon(Icons.person_add, color: Colors.white),
      ),
      body: Column(
        children: [
          const _Header(title: 'Data Penyewa'),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Cari nama penyewa, kost, atau kamar...',
                hintStyle: _poppins(size: 13, color: _greyText),
                prefixIcon: const Icon(Icons.search, color: _teal),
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
          Align(
            alignment: Alignment.centerLeft,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
              child: _FilterTabs(
                pilihan: _pilihanFilterDinamis,
                terpilih: _filterTerpilih,
                onChanged: (v) => setState(() => _filterTerpilih = v),
              ),
            ),
          ),
          Expanded(
            child: _loading && data.isEmpty
                ? const Center(child: CircularProgressIndicator(color: _teal))
                : RefreshIndicator(
                    onRefresh: _loadFromApi,
                    color: _teal,
                    child: data.isEmpty
                        ? ListView(
                            children: [
                              const SizedBox(height: 120),
                              Center(
                                child: Text(
                                  'Belum ada penyewa',
                                  style: _poppins(size: 14, color: _greyText),
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(12, 16, 12, 80),
                            itemCount: data.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 14),
                            itemBuilder: (context, i) => _PenyewaCard(
                              penyewa: data[i],
                              onLihatDetail: () => _bukaDetail(data[i]),
                            ),
                          ),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        index: null,
        onTap: (i) => navigateBottomTab(context, i),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String title;
  const _Header({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: _teal,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
        boxShadow: _cardShadow,
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 20, 16),
          child: Row(
            children: [
              IconButton(
                onPressed: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  } else {
                    navigateBottomTab(context, 2);
                  }
                },
                icon: const Icon(Icons.arrow_back_ios_new,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _poppins(
                    size: 20,
                    weight: FontWeight.w700,
                    color: Colors.white,
                  ).copyWith(
                    shadows: const [
                      Shadow(
                        offset: Offset(0, 4),
                        blurRadius: 4,
                        color: Color(0x40000000),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterTabs extends StatelessWidget {
  final List<String> pilihan;
  final String terpilih;
  final ValueChanged<String> onChanged;

  const _FilterTabs({
    required this.pilihan,
    required this.terpilih,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < pilihan.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          _FilterChipItem(
            label: pilihan[i],
            aktif: pilihan[i] == terpilih,
            onTap: () => onChanged(pilihan[i]),
          ),
        ],
      ],
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;

  const _FilterChipItem({
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        constraints: const BoxConstraints(minWidth: 96),
        height: 46,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: aktif ? _teal : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _teal),
          boxShadow: _cardShadow,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _poppins(
            size: aktif ? 14 : 12,
            weight: FontWeight.w600,
            color: aktif ? Colors.white : Colors.black,
          ),
        ),
      ),
    );
  }
}

class _PenyewaCard extends StatelessWidget {
  final Penyewa penyewa;
  final VoidCallback onLihatDetail;

  const _PenyewaCard({required this.penyewa, required this.onLihatDetail});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: _cardShadow,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: _tealLight,
            child: Text(
              penyewa.inisial,
              style: _poppins(
                size: 24,
                weight: FontWeight.w700,
                color: _tealDark,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  penyewa.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _poppins(size: 16, weight: FontWeight.w600),
                ),
                Text(
                  '${penyewa.kost} ·\n${penyewa.kamar}',
                  style: _poppins(size: 14, color: _greyText),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: _tealLight,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onLihatDetail,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                child: Text(
                  'Lihat Detail',
                  style: _poppins(
                    size: 14,
                    weight: FontWeight.w700,
                    color: _tealDark,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}