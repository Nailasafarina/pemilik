import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'login.dart';
import 'pages/data_penyewa_page.dart';
import 'pages/ekspedisi_page.dart';
import 'pages/kos_saya_page.dart';
import 'pages/pembayaran_saldo_page.dart';
import 'pages/tambah_kos_page.dart';
import 'services/api_service.dart';
import 'services/firebase_service.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  int _selectedIndex = 2; // Beranda aktif secara default
  String _ownerName = 'Hakim';
  int _activeTenants = 0;
  int _totalBalance = 0;
  int _unreadNotifications = 0;
  List<dynamic> _latestTenants = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
    _listenPushNotifications();
  }

  void _listenPushNotifications() {
    if (!FirebaseService.isInitialized) return;
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (!mounted) return;
      final title = message.notification?.title ?? 'Notifikasi AyoKost';
      final body = message.notification?.body ?? '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$title: $body'),
          backgroundColor: const Color(0xFF0F9D9D),
        ),
      );
      _loadDashboard();
    });
  }

  Future<void> _loadDashboard() async {
    setState(() => _isLoading = true);
    try {
      final savedName = await ApiService.getSavedUserName();
      final data = await ApiService.getDashboard();
      if (mounted) {
        setState(() {
          _ownerName = data['owner_name']?.toString() ?? savedName;
          _activeTenants = (data['active_tenants'] as num?)?.toInt() ?? 0;
          _totalBalance = (data['total_balance'] as num?)?.toInt() ?? 0;
          _unreadNotifications = (data['unread_notifications'] as num?)?.toInt() ?? 0;
          _latestTenants = data['latest_tenants'] as List<dynamic>? ?? [];
        });
      }
    } catch (_) {
      // Tetap tampilkan UI meskipun server lokal belum dinyalakan
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showNotificationsDialog() async {
    try {
      final notifs = await ApiService.getNotifications();
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Notifikasi Terbaru', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              if (notifs.isEmpty)
                const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Text('Belum ada notifikasi.'))
              else
                ...notifs.take(5).map((n) {
                  final item = n as Map<String, dynamic>;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFDFF5F5),
                      child: Icon(Icons.notifications, color: Color(0xFF0F9D9D)),
                    ),
                    title: Text(item['title']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: Text(item['body']?.toString() ?? '', style: const TextStyle(fontSize: 12)),
                  );
                }),
            ],
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal muat notifikasi: $e')));
    }
  }

  Future<void> _showProfileSheet() async {
    final email = await ApiService.getSavedUserEmail();
    if (!mounted) return;
    final initial = _ownerName.isNotEmpty ? _ownerName[0].toUpperCase() : 'H';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black12,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 20),
            CircleAvatar(
              radius: 34,
              backgroundColor: const Color(0xFFDFF5F5),
              child: Text(
                initial,
                style: const TextStyle(
                  color: Color(0xFF0F9D9D),
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _ownerName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              email,
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFDFF5F5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Pemilik Kos',
                style: TextStyle(
                  color: Color(0xFF0F9D9D),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.logout),
                label: const Text(
                  'Keluar (Logout)',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                onPressed: () async {
                  Navigator.pop(ctx);
                  await FirebaseService.signOut();
                  if (!mounted) return;
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const Login()),
                    (_) => false,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openPage(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) {
      setState(() => _selectedIndex = 2);
    }
    _loadDashboard();
  }

  @override
  Widget build(BuildContext context) {
    final initial = _ownerName.isNotEmpty ? _ownerName[0].toUpperCase() : 'H';

    return Scaffold(
      backgroundColor: const Color(0xFFE6F8F8),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadDashboard,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Stack(
              children: [
                Container(
                  height: 180,
                  decoration: const BoxDecoration(
                    color: Color(0xFF0F9D9D),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(28),
                      bottomRight: Radius.circular(28),
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Halo, $_ownerName! 👋',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Row(
                            children: [
                              InkWell(
                                onTap: _showNotificationsDialog,
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF34BABA),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      const Icon(Icons.notifications_none, color: Colors.white, size: 26),
                                      if (_unreadNotifications > 0)
                                        Positioned(
                                          right: 9,
                                          top: 8,
                                          child: Container(
                                            width: 8,
                                            height: 8,
                                            decoration: const BoxDecoration(
                                              color: Color(0xFFE21818),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              InkWell(
                                onTap: _showProfileSheet,
                                borderRadius: BorderRadius.circular(22),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                  alignment: Alignment.center,
                                  child: Text(
                                    initial,
                                    style: const TextStyle(
                                      color: Color(0xFF166E6E),
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _buildMenuCard(
                                  icon: Icons.add_location_alt,
                                  title: 'Tambah Kos',
                                  subtitle: 'Daftarkan kost + Google Maps',
                                  onTap: () => _openPage(const TambahKosPage()),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildMenuCard(
                                  icon: Icons.people_alt,
                                  title: 'Data Penyewa',
                                  subtitle: '$_activeTenants penyewa aktif',
                                  onTap: () => _openPage(const DataPenyewaPage()),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _buildMenuCard(
                                  icon: Icons.account_balance_wallet,
                                  title: 'Informasi Saldo',
                                  subtitle: 'Rp $_totalBalance • Midtrans',
                                  onTap: () => _openPage(const PembayaranSaldoPage()),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildMenuCard(
                                  icon: Icons.home,
                                  title: 'Kos Saya',
                                  subtitle: 'Lihat & atur kamar kost',
                                  onTap: () => _openPage(const KosSayaPage()),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          // Banner Layanan Ekspedisi (RajaOngkir)
                          InkWell(
                            onTap: () => _openPage(const EkspedisiPage()),
                            borderRadius: BorderRadius.circular(18),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: const [
                                  BoxShadow(color: Color(0x0F000000), blurRadius: 10, offset: Offset(0, 4)),
                                ],
                              ),
                              child: const Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: Color(0xFFDFF5F5),
                                    child: Icon(Icons.local_shipping, color: Color(0xFF0F9D9D)),
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Layanan Ekspedisi (RajaOngkir)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                        Text('Cek ongkir kirim kunci & paket pindahan', style: TextStyle(fontSize: 11, color: Colors.black54)),
                                      ],
                                    ),
                                  ),
                                  Icon(Icons.chevron_right, color: Color(0xFF0F9D9D)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        'Penyewa Terbaru',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E1E1E)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(color: Color(0x0F000000), blurRadius: 15, offset: Offset(0, 6)),
                        ],
                      ),
                      child: _isLoading
                          ? const Center(child: CircularProgressIndicator(color: Color(0xFF0F9D9D)))
                          : _latestTenants.isEmpty
                              ? const Center(
                                  child: Text(
                                    'Belum ada data penyewa dari server.\nPastikan php artisan serve berjalan.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 12, color: Colors.black54),
                                  ),
                                )
                              : Column(
                                  children: _latestTenants.map((item) {
                                    final t = item as Map<String, dynamic>;
                                    final name = t['tenant_name']?.toString() ?? '-';
                                    final kostName = (t['kost'] as Map<String, dynamic>?)?['name'] ?? '';
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 16),
                                      child: _buildTenantItem(
                                        name: name,
                                        room: '${t['room_number']} • $kostName',
                                        date: '${t['start_date']}',
                                        initial: name.isNotEmpty ? name[0].toUpperCase() : '?',
                                      ),
                                    );
                                  }).toList(),
                                ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
          boxShadow: [BoxShadow(color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, -4))],
        ),
        child: SafeArea(
          top: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(0, Icons.receipt_long_outlined, 'Booking', () => _openPage(const DataPenyewaPage())),
              _buildNavItem(1, Icons.local_shipping_outlined, 'Ekspedisi', () => _openPage(const EkspedisiPage())),
              _buildNavItem(2, Icons.home_outlined, 'Beranda', _loadDashboard),
              _buildNavItem(3, Icons.account_balance_wallet_outlined, 'Saldo', () => _openPage(const PembayaranSaldoPage())),
              _buildNavItem(4, Icons.apartment_outlined, 'Kos', () => _openPage(const KosSayaPage())),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 138,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 15, offset: Offset(0, 6))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: const Color(0xFF0F9D9D), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const Spacer(),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E1E1E))),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 11, color: Colors.black45, height: 1.2),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTenantItem({
    required String name,
    required String room,
    required String date,
    required String initial,
  }) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(color: Color(0xFFC5E7E7), shape: BoxShape.circle),
          alignment: Alignment.center,
          child: Text(initial, style: const TextStyle(color: Color(0xFF166E6E), fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E1E1E))),
              const SizedBox(height: 4),
              Text(room, style: const TextStyle(fontSize: 11, color: Colors.black45)),
            ],
          ),
        ),
        Text(date, style: const TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label, VoidCallback onTap) {
    final bool isSelected = _selectedIndex == index;
    return InkWell(
      onTap: () {
        setState(() => _selectedIndex = index);
        onTap();
      },
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFFDFF5F5), borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: const Color(0xFF0F9D9D), size: 24),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Icon(icon, color: const Color(0xFF757575), size: 24),
              ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? const Color(0xFF0F9D9D) : const Color(0xFF757575),
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
