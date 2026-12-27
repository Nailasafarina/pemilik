import 'package:flutter/material.dart';
import 'app_style.dart';
import 'kos_model.dart';
import 'detail_kos.dart';
import 'edit_kos.dart';
import 'nav_helper.dart';
import 'pages/tambah_kos_page.dart';
import 'services/api_service.dart';

class KosSayaPage extends StatefulWidget {
  const KosSayaPage({super.key});

  @override
  State<KosSayaPage> createState() => _KosSayaPageState();
}

class _KosSayaPageState extends State<KosSayaPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  List<Kos> _daftarKos = List.of(kosContoh);
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadKosts();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Kos> get _kosTampil {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _daftarKos;
    return _daftarKos
        .where((k) =>
            k.nama.toLowerCase().contains(q) ||
            k.kawasan.toLowerCase().contains(q) ||
            k.alamat.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _loadKosts() async {
    setState(() => _loading = true);
    try {
      final list = await ApiService.getKosts();
      final mapped = list.map((item) {
        final k = item as Map<String, dynamic>;
        final rawFac = k['facilities']?.toString() ?? '';
        final facList = rawFac
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        final totalRooms = (k['total_rooms'] as num?)?.toInt() ?? 10;
        final availRooms = (k['available_rooms'] as num?)?.toInt() ?? totalRooms;
        return Kos(
          id: k['id'].toString(),
          nama: k['name']?.toString() ?? '-',
          kawasan: k['city']?.toString() ?? 'Pekanbaru',
          alamat: k['address']?.toString() ?? '-',
          harga: (k['price_per_month'] as num?)?.toInt() ?? 0,
          jumlahKamar: totalRooms,
          kamarTersedia: availRooms,
          fasilitas: facList.isEmpty ? ['AC', 'WiFi', 'Parkir'] : facList,
          deskripsi: k['description']?.toString() ?? '',
          aktif: (k['status']?.toString() ?? 'active') == 'active',
        );
      }).toList();

      if (mounted) {
        setState(() => _daftarKos = mapped);
      }
    } catch (_) {
      // Fallback ke data contoh jika server offline
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _perbarui(Kos baru) async {
    setState(() {
      final i = _daftarKos.indexWhere((k) => k.id == baru.id);
      if (i != -1) _daftarKos[i] = baru;
    });
    final idInt = int.tryParse(baru.id);
    if (idInt != null) {
      try {
        await ApiService.updateKost(idInt, {
          'name': baru.nama,
          'address': baru.alamat,
          'city': baru.kawasan,
          'price_per_month': baru.harga,
          'total_rooms': baru.jumlahKamar,
          'facilities': baru.fasilitas.join(', '),
        });
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal simpan ke server: $e')),
        );
      }
    }
  }

  Future<void> _hapus(Kos kos) async {
    final idInt = int.tryParse(kos.id);
    if (idInt != null) {
      try {
        await ApiService.deleteKost(idInt);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal hapus dari server: $e')),
        );
        return;
      }
    }
    if (!mounted) return;
    setState(() => _daftarKos.removeWhere((k) => k.id == kos.id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${kos.nama} dihapus')),
    );
  }

  void _bukaDetail(Kos kos) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailKosPage(
          kos: kos,
          onUpdate: _perbarui,
          onHapus: () => _hapus(kos),
        ),
      ),
    );
  }

  Future<void> _bukaEdit(Kos kos) async {
    final hasil = await Navigator.push<Kos>(
      context,
      MaterialPageRoute(builder: (_) => EditKosPage(kos: kos)),
    );
    if (hasil != null && mounted) {
      _perbarui(hasil);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perubahan disimpan')),
      );
    }
  }

  // Pilih kost mana yang mau diedit
  void _pilihKosUntukEdit() {
    if (_daftarKos.isEmpty) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Pilih kost yang ingin diedit',
                style: poppins(size: 14, weight: FontWeight.w700),
              ),
            ),
            for (final kos in _daftarKos)
              ListTile(
                leading: const Icon(Icons.home_work_outlined, color: kTeal),
                title: Text(kos.nama,
                    style: poppins(size: 14, weight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _bukaEdit(kos);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      floatingActionButton: FloatingActionButton(
        backgroundColor: kTeal,
        onPressed: () async {
          final created = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const TambahKosPage()),
          );
          if (created == true) _loadKosts();
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          const AppHeader(title: 'Kost Saya', radius: 16),
          Expanded(
            child: _loading && _daftarKos.isEmpty
                ? const Center(child: CircularProgressIndicator(color: kTeal))
                : RefreshIndicator(
                    onRefresh: _loadKosts,
                    color: kTeal,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(13, 14, 13, 80),
                      children: [
                        TextField(
                          controller: _searchCtrl,
                          onChanged: (v) => setState(() => _query = v),
                          decoration: InputDecoration(
                            hintText: 'Cari nama kost atau lokasi...',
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
                        const SizedBox(height: 14),
                        _BannerJumlah(jumlah: _kosTampil.length),
                        const SizedBox(height: 20),
                        if (_kosTampil.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 32),
                            child: Center(
                              child: Text(
                                'Belum ada kost terdaftar',
                                style: poppins(size: 14, color: kGreyText),
                              ),
                            ),
                          )
                        else
                          for (final kos in _kosTampil) ...[
                            _KosCard(kos: kos, onTap: () => _bukaDetail(kos)),
                            const SizedBox(height: 13),
                          ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const SizedBox(width: 6),
                            const Icon(Icons.settings, size: 22, color: kTealDark),
                            const SizedBox(width: 12),
                            Text(
                              'Kelola Kost',
                              style: poppins(
                                size: 14,
                                weight: FontWeight.w700,
                                color: kTealDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _MenuKelola(
                          icon: Icons.edit_outlined,
                          label: 'Edit Informasi Kost',
                          onTap: _pilihKosUntukEdit,
                        ),
                      ],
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

class _BannerJumlah extends StatelessWidget {
  final int jumlah;
  const _BannerJumlah({required this.jumlah});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 61,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: kBannerTeal,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.home, color: kTealDark, size: 36),
          const SizedBox(width: 12),
          Text(
            '$jumlah Kost Terdaftar',
            style: poppins(size: 14, weight: FontWeight.w600, color: kTealDark),
          ),
        ],
      ),
    );
  }
}

class _KosCard extends StatelessWidget {
  final Kos kos;
  final VoidCallback onTap;

  const _KosCard({required this.kos, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
          child: Row(
            children: [
              KosFoto(
                asset: kos.fotoUtama,
                width: 120,
                height: 99,
                radius: 15,
                shadow: true,
              ),
              const SizedBox(width: 18),
              Expanded(
                child: SizedBox(
                  height: 99,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        kos.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: poppins(
                          size: 14,
                          weight: FontWeight.w700,
                          color: kTextDark,
                        ),
                      ),
                      Text(
                        '${rupiah(kos.harga)}/bulan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: poppins(
                          size: 13,
                          weight: FontWeight.w600,
                          color: kTealDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined,
                              size: 18, color: kGreyNav),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              kos.kawasan,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: poppins(size: 12, color: kGreyNav),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 3),
                        decoration: BoxDecoration(
                          color: kBadgeTeal,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.circle,
                                size: 8,
                                color: kos.aktif ? kTealDark : kGreyNav),
                            const SizedBox(width: 6),
                            Text(
                              kos.aktif ? 'Aktif' : 'Nonaktif',
                              style: poppins(
                                size: 11,
                                color: kos.aktif ? kTealDark : kGreyNav,
                              ),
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
        ),
      ),
    );
  }
}

class _MenuKelola extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MenuKelola({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: kIconCircle,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 22, color: kTealDark),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Text(
                  label,
                  style: poppins(
                    size: 14,
                    weight: FontWeight.w600,
                    color: kTextDark,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.black, size: 26),
            ],
          ),
        ),
      ),
    );
  }
}