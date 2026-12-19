import 'package:flutter/material.dart';
import '../services/api_service.dart';

class DataPenyewaPage extends StatefulWidget {
  const DataPenyewaPage({super.key});

  @override
  State<DataPenyewaPage> createState() => _DataPenyewaPageState();
}

class _DataPenyewaPageState extends State<DataPenyewaPage> {
  List<dynamic> _bookings = [];
  List<dynamic> _kosts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([ApiService.getBookings(), ApiService.getKosts()]);
      if (mounted) {
        setState(() {
          _bookings = results[0];
          _kosts = results[1];
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memuat data: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showTambahDialog() {
    if (_kosts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tambahkan data kost dulu')));
      return;
    }

    int selectedKostId = _kosts.first['id'] as int;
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
                  items: _kosts
                      .map((k) => DropdownMenuItem<int>(value: k['id'] as int, child: Text(k['name'].toString())))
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
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F9D9D)),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final now = DateTime.now();
                final nextMonth = now.add(const Duration(days: 30));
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
                _loadData();
              },
              child: const Text('Simpan', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE6F8F8),
      appBar: AppBar(
        title: const Text('Data Penyewa', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0F9D9D),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF0F9D9D),
        onPressed: _showTambahDialog,
        child: const Icon(Icons.person_add, color: Colors.white),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF0F9D9D)))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _bookings.length,
                itemBuilder: (context, index) {
                  final b = _bookings[index] as Map<String, dynamic>;
                  final kostName = (b['kost'] as Map<String, dynamic>?)?['name'] ?? '-';
                  final name = b['tenant_name']?.toString() ?? '-';
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: const Color(0xFFC5E7E7),
                          child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?', style: const TextStyle(color: Color(0xFF166E6E), fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              Text('${b['room_number']} • $kostName', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                              Text('${b['start_date']} s/d ${b['end_date']}', style: const TextStyle(fontSize: 11, color: Colors.black45)),
                            ],
                          ),
                        ),
                        Chip(
                          label: Text((b['status'] ?? 'active').toString().toUpperCase(), style: const TextStyle(fontSize: 10, color: Colors.white)),
                          backgroundColor: const Color(0xFF0F9D9D),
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
