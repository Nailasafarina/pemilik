import 'dart:math';
import 'package:flutter/material.dart';
import 'app_style.dart';
import 'chat_model.dart';
import 'chat_room.dart';
import 'nav_helper.dart';
import 'services/api_service.dart';

const _abu = Color(0xFFAAAAAA);

class ChatListPage extends StatefulWidget {
  const ChatListPage({super.key});

  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadChats();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadChats() async {
    setState(() => _loading = true);
    try {
      final list = await ApiService.getChats();
      final rng = Random(42);
      final loaded = list.map((item) {
        final map = item as Map<String, dynamic>;
        final msgs = (map['messages'] as List<dynamic>? ?? []).map((m) {
          final mm = m as Map<String, dynamic>;
          final dur = (mm['voice_duration'] as num?)?.toInt();
          return Pesan(
            teks: mm['message']?.toString(),
            dariSaya: mm['sender_role']?.toString() == 'owner',
            waktu: mm['time']?.toString() ?? '',
            durasiVoice: dur,
            gelombang: dur != null
                ? List.generate(28, (_) => 0.2 + rng.nextDouble() * 0.8)
                : const [],
          );
        }).toList();
        return Percakapan(
          nama: map['tenant_name']?.toString() ?? 'Penyewa',
          pesan: msgs,
        );
      }).toList();

      if (mounted) {
        setState(() {
          daftarPercakapan
            ..clear()
            ..addAll(loaded);
        });
      }
    } catch (_) {
      // Fallback ke daftar lokal jika server offline
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _bukaChat(Percakapan p) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChatRoomPage(percakapan: p)),
    );
    await _loadChats();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final data = q.isEmpty
        ? daftarPercakapan
        : daftarPercakapan
            .where((p) =>
                p.nama.toLowerCase().contains(q) ||
                (p.terakhir?.teks?.toLowerCase().contains(q) ?? false))
            .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const _ChatHeader(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Cari nama penyewa atau pesan...',
                hintStyle: poppins(size: 13, color: _abu),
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
                fillColor: const Color(0xFFF3F8F8),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: _loading && data.isEmpty
                ? const Center(child: CircularProgressIndicator(color: kTeal))
                : RefreshIndicator(
                    onRefresh: _loadChats,
                    color: kTeal,
                    child: data.isEmpty
                        ? ListView(
                            children: [
                              const SizedBox(height: 120),
                              Center(
                                child: Text(
                                  'Belum ada percakapan',
                                  style: poppins(size: 14, color: _abu),
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.only(top: 12, bottom: 12),
                            itemCount: data.length,
                            separatorBuilder: (_, _) => const Divider(
                              height: 1,
                              indent: 23,
                              endIndent: 23,
                              color: Color(0x4DD9D9D9),
                            ),
                            itemBuilder: (context, i) => _BarisChat(
                              percakapan: data[i],
                              onTap: () => _bukaChat(data[i]),
                            ),
                          ),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        index: 3,
        onTap: (i) => navigateBottomTab(context, i, currentIndex: 3),
      ),
    );
  }
}

class _ChatHeader extends StatelessWidget {
  const _ChatHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
      decoration: const BoxDecoration(
        color: kTeal,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
        boxShadow: kCardShadow,
      ),
      child: Container(
        height: 72,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 12, right: 20),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 22),
              onPressed: () {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else {
                  navigateBottomTab(context, 2);
                }
              },
            ),
            Text(
              'Chat',
              style: poppins(
                size: 28,
                weight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarisChat extends StatelessWidget {
  final Percakapan percakapan;
  final VoidCallback onTap;

  const _BarisChat({required this.percakapan, required this.onTap});

  String get _preview {
    final t = percakapan.terakhir;
    if (t == null) return 'Belum ada pesan';
    final isi = t.voiceNote ? 'Pesan suara' : (t.teks ?? '');
    return t.dariSaya ? 'Anda: $isi' : isi;
  }

  @override
  Widget build(BuildContext context) {
    final waktu = percakapan.terakhir?.waktu ?? '';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        child: Row(
          children: [
            Container(
              width: 55,
              height: 55,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: kTealLight,
                shape: BoxShape.circle,
                boxShadow: kCardShadow,
              ),
              child: Text(
                percakapan.inisial,
                style: poppins(
                  size: 22,
                  weight: FontWeight.w700,
                  color: kTealDark,
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          percakapan.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: poppins(size: 16, weight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(waktu, style: poppins(size: 13, color: _abu)),
                    ],
                  ),
                  Text(
                    _preview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: poppins(
                      size: 14,
                      weight: FontWeight.w400,
                      color: _abu,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}