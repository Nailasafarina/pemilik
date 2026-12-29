import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app_style.dart';
import '../saldo_model.dart';
import '../services/api_service.dart';

class PembayaranSaldoPage extends StatefulWidget {
  const PembayaranSaldoPage({super.key});

  @override
  State<PembayaranSaldoPage> createState() => _PembayaranSaldoPageState();
}

class _PembayaranSaldoPageState extends State<PembayaranSaldoPage> {
  List<dynamic> _transactions = [];
  List<dynamic> _bookings = [];
  int _totalPaid = 0;
  int _totalPending = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final trxRes = await ApiService.getTransactions();
      final bookings = await ApiService.getBookings();
      final withdrawn = await SaldoStore.getTotalWithdrawn();
      final summary = trxRes['summary'] as Map<String, dynamic>? ?? {};
      if (mounted) {
        final rawPaid = (summary['total_paid'] as num?)?.toInt() ?? 0;
        setState(() {
          _transactions = trxRes['data'] as List<dynamic>? ?? [];
          _totalPaid = (rawPaid - withdrawn).clamp(0, rawPaid);
          _totalPending = (summary['total_pending'] as num?)?.toInt() ?? 0;
          _bookings = bookings;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _buatTagihanMidtrans() async {
    if (_bookings.isEmpty) return;
    final firstBooking = _bookings.first as Map<String, dynamic>;
    try {
      final res = await ApiService.createPayment(
        bookingId: firstBooking['id'] as int,
        amount: (firstBooking['monthly_price'] as num?)?.toInt() ?? 1000000,
      );
      if (!mounted) return;
      final data = res['data'] as Map<String, dynamic>;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tagihan ${data['order_id']} dibuat (${res['mode']})'),
          backgroundColor: const Color(0xFF0F9D9D),
        ),
      );
      _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  Future<void> _bayarOtomatis(Map<String, dynamic> trx) async {
    final paymentUrl = trx['payment_url']?.toString();
    if (paymentUrl != null && paymentUrl.contains('midtrans.com')) {
      await launchUrl(Uri.parse(paymentUrl), mode: LaunchMode.externalApplication);
      return;
    }
    await ApiService.simulatePay(trx['order_id'].toString());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pembayaran otomatis berhasil (LUNAS)!'), backgroundColor: Color(0xFF0F9D9D)),
    );
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE6F8F8),
      appBar: AppBar(
        title: const Text('Saldo & Pembayaran Midtrans', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0F9D9D),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF0F9D9D),
        onPressed: _buatTagihanMidtrans,
        icon: const Icon(Icons.qr_code_2, color: Colors.white),
        label: const Text('Buat Tagihan Midtrans', style: TextStyle(color: Colors.white)),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF0F9D9D)))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F9D9D),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Saldo Masuk (Lunas)', style: TextStyle(color: Colors.white70)),
                        const SizedBox(height: 6),
                        Text(rupiah(_totalPaid), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text('Menunggu Pembayaran: ${rupiah(_totalPending)}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Riwayat Transaksi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 10),
                  ..._transactions.map((item) {
                    final trx = item as Map<String, dynamic>;
                    final isPaid = trx['status'] == 'paid';
                    final amountInt = (trx['amount'] as num?)?.toInt() ?? 0;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(trx['order_id']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                Text('${rupiah(amountInt)} • ${trx['payment_method']}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                              ],
                            ),
                          ),
                          if (isPaid)
                            const Chip(label: Text('PAID', style: TextStyle(color: Colors.white, fontSize: 11)), backgroundColor: Colors.green)
                          else
                            ElevatedButton(
                              onPressed: () => _bayarOtomatis(trx),
                              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F9D9D)),
                              child: const Text('Bayar', style: TextStyle(color: Colors.white, fontSize: 12)),
                            ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
      ),
    );
  }
}
