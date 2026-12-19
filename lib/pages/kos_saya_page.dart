import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import 'tambah_kos_page.dart';

class KosSayaPage extends StatefulWidget {
  const KosSayaPage({super.key});

  @override
  State<KosSayaPage> createState() => _KosSayaPageState();
}

class _KosSayaPageState extends State<KosSayaPage> {
  List<dynamic> _kosts = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadKosts();
  }

  Future<void> _loadKosts() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiService.getKosts();
      if (mounted) setState(() => _kosts = data);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openMaps(dynamic lat, dynamic lng) async {
    if (lat == null || lng == null) return;
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _deleteKost(int id) async {
    try {
      await ApiService.deleteKost(id);
      await _loadKosts();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal hapus: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE6F8F8),
      appBar: AppBar(
        title: const Text('Kos Saya', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0F9D9D),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF0F9D9D),
        onPressed: () async {
          final created = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const TambahKosPage()),
          );
          if (created == true) _loadKosts();
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: RefreshIndicator(
        onRefresh: _loadKosts,
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF0F9D9D)))
            : _error != null
                ? Center(child: Padding(padding: const EdgeInsets.all(20), child: Text('Error koneksi API:\n$_error', textAlign: TextAlign.center)))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _kosts.length,
                    itemBuilder: (context, index) {
                      final kost = _kosts[index] as Map<String, dynamic>;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 10, offset: Offset(0, 4))],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    kost['name']?.toString() ?? '-',
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  onPressed: () => _deleteKost(kost['id'] as int),
                                ),
                              ],
                            ),
                            Text('${kost['address'] ?? ''}, ${kost['city'] ?? ''}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Rp ${kost['price_per_month']} / bulan',
                                  style: const TextStyle(color: Color(0xFF0F9D9D), fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  'Kosong: ${kost['available_rooms']}/${kost['total_rooms']} kamar',
                                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (kost['latitude'] != null && kost['longitude'] != null)
                              OutlinedButton.icon(
                                onPressed: () => _openMaps(kost['latitude'], kost['longitude']),
                                icon: const Icon(Icons.map_outlined, size: 18, color: Color(0xFF0F9D9D)),
                                label: const Text('Lihat di Google Maps', style: TextStyle(color: Color(0xFF0F9D9D))),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
