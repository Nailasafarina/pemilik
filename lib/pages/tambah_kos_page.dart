import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../services/api_service.dart';

class TambahKosPage extends StatefulWidget {
  const TambahKosPage({super.key});

  @override
  State<TambahKosPage> createState() => _TambahKosPageState();
}

class _TambahKosPageState extends State<TambahKosPage> {
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController(text: 'Pekanbaru');
  final _priceController = TextEditingController(text: '1000000');
  final _totalRoomsController = TextEditingController(text: '10');
  final _facilitiesController = TextEditingController(text: 'AC, WiFi, Parkir');
  final _descriptionController = TextEditingController();
  final _imageUrlController = TextEditingController();

  static const _categories = ['Laki-laki', 'Perempuan', 'Campur'];
  String _selectedCategory = 'Campur';
  LatLng _selectedLatLng = const LatLng(0.5071, 101.4478);
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _priceController.dispose();
    _totalRoomsController.dispose();
    _facilitiesController.dispose();
    _descriptionController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_nameController.text.trim().isEmpty || _addressController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama kost dan alamat wajib diisi')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ApiService.createKost({
        'name': _nameController.text.trim(),
        'address': _addressController.text.trim(),
        'city': _cityController.text.trim(),
        'category': _selectedCategory,
        'price_per_month': int.tryParse(_priceController.text.trim()) ?? 1000000,
        'total_rooms': int.tryParse(_totalRoomsController.text.trim()) ?? 10,
        'facilities': _facilitiesController.text.trim(),
        'description': _descriptionController.text.trim(),
        if (_imageUrlController.text.trim().isNotEmpty)
          'image_url': _imageUrlController.text.trim(),
        'latitude': _selectedLatLng.latitude,
        'longitude': _selectedLatLng.longitude,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kost berhasil disimpan ke MySQL!'),
          backgroundColor: Color(0xFF0F9D9D),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE6F8F8),
      appBar: AppBar(
        title: const Text('Tambah Kos + Google Maps', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0F9D9D),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildField('Nama Kost', _nameController, 'Contoh: Kost Cendana'),
            const Text('Kategori Kost', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < _categories.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: Center(
                        child: Text(
                          _categories[i],
                          style: TextStyle(
                            color: _selectedCategory == _categories[i]
                                ? Colors.white
                                : Colors.black87,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      selected: _selectedCategory == _categories[i],
                      selectedColor: const Color(0xFF0F9D9D),
                      backgroundColor: Colors.white,
                      showCheckmark: false,
                      onSelected: (_) =>
                          setState(() => _selectedCategory = _categories[i]),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            _buildField('Alamat Lengkap', _addressController, 'Jl. ...'),
            _buildField('Kota', _cityController, 'Pekanbaru'),
            Row(
              children: [
                Expanded(child: _buildField('Harga / Bulan (Rp)', _priceController, '1000000', isNumber: true)),
                const SizedBox(width: 12),
                Expanded(child: _buildField('Total Kamar', _totalRoomsController, '10', isNumber: true)),
              ],
            ),
            _buildField('Fasilitas', _facilitiesController, 'AC, WiFi, Parkir'),
            _buildField(
              'Deskripsi Kost',
              _descriptionController,
              'Deskripsikan keunggulan dan aturan kos anda...',
              maxLines: 3,
            ),
            _buildField(
              'Link Foto Kost (Opsional)',
              _imageUrlController,
              'https://... (kosongkan jika pakai foto default)',
            ),
            const SizedBox(height: 8),
            const Text(
              'Pilih Titik Lokasi Kost (Tap di Google Maps)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 6),
            Text(
              'Koordinat: ${_selectedLatLng.latitude.toStringAsFixed(5)}, ${_selectedLatLng.longitude.toStringAsFixed(5)}',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 220,
                child: GoogleMap(
                  initialCameraPosition: CameraPosition(target: _selectedLatLng, zoom: 13),
                  onTap: (pos) => setState(() => _selectedLatLng = pos),
                  markers: {
                    Marker(
                      markerId: const MarkerId('kost_location'),
                      position: _selectedLatLng,
                      infoWindow: const InfoWindow(title: 'Lokasi Kost'),
                    ),
                  },
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F9D9D),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _isSaving
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('SIMPAN KOST', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(
    String label,
    TextEditingController controller,
    String hint, {
    bool isNumber = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: isNumber ? TextInputType.number : TextInputType.text,
            decoration: InputDecoration(
              hintText: hint,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
        ],
      ),
    );
  }
}
