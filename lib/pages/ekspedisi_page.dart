import 'package:flutter/material.dart';
import '../services/api_service.dart';

class EkspedisiPage extends StatefulWidget {
  const EkspedisiPage({super.key});

  @override
  State<EkspedisiPage> createState() => _EkspedisiPageState();
}

class _EkspedisiPageState extends State<EkspedisiPage> {
  List<dynamic> _cities = [];
  List<dynamic> _orders = [];
  List<dynamic> _costResults = [];
  String _originId = '350';
  String _destinationId = '152';
  String _courier = 'jne';
  final _weightCtrl = TextEditingController(text: '1000');
  final _recipientCtrl = TextEditingController(text: 'Lidya');
  bool _loading = true;
  bool _checkingCost = false;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([ApiService.getShippingCities(), ApiService.getShippingOrders()]);
      if (mounted) {
        setState(() {
          _cities = results[0];
          _orders = results[1];
          if (_cities.isNotEmpty) {
            _originId = _cities.first['city_id'].toString();
            _destinationId = _cities.last['city_id'].toString();
          }
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cekOngkir() async {
    setState(() => _checkingCost = true);
    try {
      final res = await ApiService.calculateShippingCost(
        origin: _originId,
        destination: _destinationId,
        weight: int.tryParse(_weightCtrl.text.trim()) ?? 1000,
        courier: _courier,
      );
      final results = res['data'] as List<dynamic>? ?? [];
      if (mounted) {
        setState(() {
          _costResults = results.isNotEmpty ? (results.first['costs'] as List<dynamic>? ?? []) : [];
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal cek ongkir: $e')));
    } finally {
      if (mounted) setState(() => _checkingCost = false);
    }
  }

  String _cityNameById(String id) {
    final found = _cities.where((c) => c['city_id'].toString() == id);
    return found.isNotEmpty ? found.first['city_name'].toString() : id;
  }

  Future<void> _buatOrder(Map<String, dynamic> serviceItem) async {
    final costObj = (serviceItem['cost'] as List<dynamic>).first as Map<String, dynamic>;
    await ApiService.createShippingOrder({
      'sender_name': 'Hakim (Pemilik)',
      'recipient_name': _recipientCtrl.text.trim().isEmpty ? 'Penyewa' : _recipientCtrl.text.trim(),
      'item_description': 'Kunci Cadangan & Dokumen Sewa Kost',
      'origin_city': _cityNameById(_originId),
      'destination_city': _cityNameById(_destinationId),
      'courier': _courier,
      'service': serviceItem['service'].toString(),
      'weight_gram': int.tryParse(_weightCtrl.text.trim()) ?? 1000,
      'cost': (costObj['value'] as num).toInt(),
      'etd': costObj['etd']?.toString() ?? '2-3 hari',
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Order ekspedisi berhasil disimpan!'), backgroundColor: Color(0xFF0F9D9D)),
    );
    _loadInitial();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE6F8F8),
      appBar: AppBar(
        title: const Text('Ekspedisi (RajaOngkir)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0F9D9D),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF0F9D9D)))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Cek Ongkir Kirim Kunci / Paket Pindahan', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _originId,
                        decoration: const InputDecoration(labelText: 'Kota Asal'),
                        items: _cities
                            .map((c) => DropdownMenuItem(value: c['city_id'].toString(), child: Text('${c['city_name']} (${c['province']})')))
                            .toList(),
                        onChanged: (v) => setState(() => _originId = v ?? _originId),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: _destinationId,
                        decoration: const InputDecoration(labelText: 'Kota Tujuan'),
                        items: _cities
                            .map((c) => DropdownMenuItem(value: c['city_id'].toString(), child: Text('${c['city_name']} (${c['province']})')))
                            .toList(),
                        onChanged: (v) => setState(() => _destinationId = v ?? _destinationId),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _courier,
                              decoration: const InputDecoration(labelText: 'Kurir'),
                              items: const [
                                DropdownMenuItem(value: 'jne', child: Text('JNE')),
                                DropdownMenuItem(value: 'pos', child: Text('POS')),
                                DropdownMenuItem(value: 'tiki', child: Text('TIKI')),
                              ],
                              onChanged: (v) => setState(() => _courier = v ?? 'jne'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _weightCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Berat (gram)'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _recipientCtrl,
                        decoration: const InputDecoration(labelText: 'Nama Penerima'),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _checkingCost ? null : _cekOngkir,
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F9D9D)),
                          child: _checkingCost
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text('CEK ONGKIR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_costResults.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text('Pilihan Layanan Kurir', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ..._costResults.map((item) {
                    final s = item as Map<String, dynamic>;
                    final cost = (s['cost'] as List<dynamic>).first as Map<String, dynamic>;
                    return Card(
                      child: ListTile(
                        title: Text('${_courier.toUpperCase()} ${s['service']} - Rp ${cost['value']}'),
                        subtitle: Text('${s['description']} • Estimasi ${cost['etd']}'),
                        trailing: ElevatedButton(
                          onPressed: () => _buatOrder(s),
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F9D9D)),
                          child: const Text('Kirim', style: TextStyle(color: Colors.white)),
                        ),
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 18),
                const Text('Riwayat Pengiriman Ekspedisi', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ..._orders.map((o) {
                  final ord = o as Map<String, dynamic>;
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.local_shipping, color: Color(0xFF0F9D9D)),
                      title: Text('${ord['tracking_number']} (${ord['courier'].toString().toUpperCase()})'),
                      subtitle: Text('${ord['origin_city']} → ${ord['destination_city']} • Rp ${ord['cost']}'),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}
