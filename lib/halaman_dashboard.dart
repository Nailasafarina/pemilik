import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'app_style.dart';
import 'chat_list.dart';
import 'data_penyewa.dart';
import 'halaman_ulasan.dart';
import 'informasi_riwayat_booking.dart';
import 'informasi_saldo_page.dart';
import 'kos_saya.dart';
import 'notifikasi.dart';
import 'pages/tambah_kos_page.dart';
import 'profil.dart';
import 'saldo_model.dart';
import 'services/api_service.dart';
import 'services/firebase_service.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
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
          backgroundColor: kTeal,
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

  Future<void> _openPage(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    _loadDashboard();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final initial = _ownerName.isNotEmpty ? _ownerName[0].toUpperCase() : 'H';

    return Scaffold(
      backgroundColor: kBackground,
      body: RefreshIndicator(
        onRefresh: _loadDashboard,
        color: kTeal,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Stack(
            children: [
              // Header teal melengkung sesuai Figma
              Container(
                height: top + 155,
                decoration: const BoxDecoration(
                  color: kTeal,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(28),
                    bottomRight: Radius.circular(28),
                  ),
                  boxShadow: kCardShadow,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sapaan, notifikasi, avatar profil
                  Padding(
                    padding: EdgeInsets.fromLTRB(20, top + 16, 20, 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Halo, $_ownerName! 👋',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: poppins(
                              size: 22,
                              weight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => _openPage(const NotifikasiPage()),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF34BABA),
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x20000000),
                                      blurRadius: 4,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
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
                              borderRadius: BorderRadius.circular(22),
                              onTap: () => _openPage(const ProfilPage()),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Color(0x1F000000),
                                      blurRadius: 4,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  initial,
                                  style: poppins(
                                    size: 19,
                                    weight: FontWeight.w700,
                                    color: kTealDark,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Grid menu 4 kartu (2x2) persis Figma
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _KartuMenu(
                                icon: Icons.add,
                                judul: 'Tambah Kos',
                                subjudul: 'Daftarkan kost baru',
                                onTap: () => _openPage(const TambahKosPage()),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _KartuMenu(
                                icon: Icons.people_alt,
                                judul: 'Data Penyewa',
                                subjudul: '$_activeTenants penyewa aktif',
                                onTap: () => _openPage(const DataPenyewaPage()),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _KartuMenu(
                                icon: Icons.account_balance_wallet,
                                judul: 'Informasi Saldo',
                                subjudul: '${rupiah(_totalBalance)}\nPenarikan & Midtrans',
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      settings: const RouteSettings(name: kRouteSaldo),
                                      builder: (_) => const InformasiSaldoPage(),
                                    ),
                                  );
                                  _loadDashboard();
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _KartuMenu(
                                icon: Icons.home_rounded,
                                judul: 'Kos Saya',
                                subjudul: 'Lihat & atur kamar kost',
                                onTap: () => _openPage(const KosSayaPage()),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Section Penyewa Terbaru
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'Penyewa Terbaru',
                      style: poppins(size: 16, weight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: kCardShadow,
                    ),
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator(color: kTeal))
                        : _latestTenants.isEmpty
                            ? Center(
                                child: Text(
                                  'Belum ada data penyewa dari server.\nPastikan php artisan serve berjalan.',
                                  textAlign: TextAlign.center,
                                  style: poppins(size: 12, color: kGreyText),
                                ),
                              )
                            : Column(
                                children: [
                                  for (int i = 0; i < _latestTenants.length; i++) ...[
                                    if (i > 0) const SizedBox(height: 18),
                                    Builder(builder: (_) {
                                      final t = _latestTenants[i] as Map<String, dynamic>;
                                      final name = t['tenant_name']?.toString() ?? '-';
                                      final kostName = (t['kost'] as Map<String, dynamic>?)?['name'] ?? '';
                                      return _BarisPenyewa(
                                        nama: name,
                                        kamar: '${t['room_number']} • $kostName',
                                        tanggal: _formatDate(t['start_date']?.toString() ?? ''),
                                      );
                                    }),
                                  ],
                                ],
                              ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        index: 2,
        onTap: (i) {
          if (i == 2) {
            _loadDashboard();
          } else if (i == 0) {
            _openPage(const InformasiRiwayatBookingPage());
          } else if (i == 1) {
            _openPage(const HalamanUlasan());
          } else if (i == 3) {
            _openPage(const ChatListPage());
          } else if (i == 4) {
            _openPage(const ProfilPage());
          }
        },
      ),
    );
  }
}

class _KartuMenu extends StatelessWidget {
  final IconData icon;
  final String judul;
  final String subjudul;
  final VoidCallback onTap;

  const _KartuMenu({
    required this.icon,
    required this.judul,
    required this.subjudul,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 138,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: kCardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: kTeal,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: Colors.white, size: 24),
                ),
                const Spacer(),
                Text(
                  judul,
                  style: poppins(size: 14, weight: FontWeight.w700, color: const Color(0xFF1E1E1E)),
                ),
                const SizedBox(height: 3),
                Text(
                  subjudul,
                  style: poppins(size: 11, color: Colors.black45),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BarisPenyewa extends StatelessWidget {
  final String nama;
  final String kamar;
  final String tanggal;

  const _BarisPenyewa({
    required this.nama,
    required this.kamar,
    required this.tanggal,
  });

  @override
  Widget build(BuildContext context) {
    final inisial = nama.isNotEmpty ? nama[0].toUpperCase() : '?';
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(color: Color(0xFFC5E7E7), shape: BoxShape.circle),
          alignment: Alignment.center,
          child: Text(
            inisial,
            style: poppins(size: 18, weight: FontWeight.w700, color: kTealDark),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nama, style: poppins(size: 14, weight: FontWeight.w700, color: const Color(0xFF1E1E1E))),
              const SizedBox(height: 3),
              Text(kamar, style: poppins(size: 11, color: Colors.black45)),
            ],
          ),
        ),
        Text(tanggal, style: poppins(size: 11, weight: FontWeight.w500, color: Colors.black54)),
      ],
    );
  }
}
