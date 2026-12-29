import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'app_style.dart';
import 'chat_model.dart';
import 'services/api_service.dart';

class _Pesan {
  final String? teks;
  final bool dariSaya;
  final String? imagePath;
  final int? durasiVoice;
  final List<double> gelombang;

  const _Pesan({
    this.teks,
    required this.dariSaya,
    this.imagePath,
    this.durasiVoice,
    this.gelombang = const [],
  });

  bool get isVoice => durasiVoice != null;
  bool get isImage => imagePath != null && imagePath!.isNotEmpty;
}

class HubungiCsPage extends StatefulWidget {
  const HubungiCsPage({super.key});

  @override
  State<HubungiCsPage> createState() => _HubungiCsPageState();
}

class _HubungiCsPageState extends State<HubungiCsPage> {
  final _isi = TextEditingController();
  final _scroll = ScrollController();

  // State rekaman voice note
  final Stopwatch _sw = Stopwatch();
  Timer? _timerRekam;
  bool _merekam = false;
  int get _detikRekam => _sw.elapsed.inSeconds;

  final List<_Pesan> _pesan = [
    const _Pesan(
      teks: 'Halo Min, bagaimana cara menarik saldo dari aplikasi Ayokost?',
      dariSaya: true,
    ),
    const _Pesan(
      teks: 'Halo Kak! Untuk menarik saldo, silahkan buka halaman Pendapatan, lalu '
          'pilih Tarik saldo. Setelah itu, pilih rekening tujuan dan masukkan '
          'nominal yang ingin di tarik.',
      dariSaya: false,
    ),
    const _Pesan(
      teks: 'Apakah saldo bisa langsung masuk ke rekening, Min?',
      dariSaya: true,
    ),
    const _Pesan(
      teks: 'Proses pencairan membutuhkan waktu sesuai ketentuan Ayokost. Kakak bisa '
          'melihat status dan riwayat penarikan.',
      dariSaya: false,
    ),
  ];

  @override
  void dispose() {
    _timerRekam?.cancel();
    _isi.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _gulirKeBawah() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  void _kirim() {
    final teks = _isi.text.trim();
    if (teks.isEmpty) return;
    setState(() => _pesan.add(_Pesan(teks: teks, dariSaya: true)));
    _isi.clear();
    _gulirKeBawah();
    ApiService.sendChatMessage(
      tenantName: 'Customer Service',
      message: teks,
    ).catchError((_) => <String, dynamic>{});
  }

  // ==================== EMOJI ====================

  void _tampilPilihanEmoji() {
    const emojis = [
      '😊', '👍', '🙏', '🏠', '🔑', '💰', '📍', '📅',
      '⭐', '🕒', '👋', '🎉', '✅', '❤️', '🤝', '📋',
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final e in emojis)
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Navigator.pop(ctx);
                        setState(() {
                          _isi.text = '${_isi.text}$e';
                          _isi.selection = TextSelection.fromPosition(
                            TextPosition(offset: _isi.text.length),
                          );
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Text(e, style: const TextStyle(fontSize: 28)),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== LAMPIRAN (DOKUMEN, KAMERA, GALERI) ====================

  Future<void> _pilihDokumen() async {
    try {
      final files = await FilePicker.pickFiles();
      if (files.isEmpty) return;
      final nama = files.first.name;
      final teks = '📄 $nama';
      if (!mounted) return;
      setState(() => _pesan.add(_Pesan(teks: teks, dariSaya: true)));
      _gulirKeBawah();
      ApiService.sendChatMessage(
        tenantName: 'Customer Service',
        message: teks,
      ).catchError((_) => <String, dynamic>{});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuka file: $e')),
      );
    }
  }

  Future<void> _ambilFoto(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source, imageQuality: 80);
      if (picked == null) return;
      final label = source == ImageSource.camera
          ? '📷 ${picked.name}'
          : '🖼️ ${picked.name}';
      if (!mounted) return;
      setState(() {
        _pesan.add(_Pesan(
          teks: label,
          dariSaya: true,
          imagePath: picked.path,
        ));
      });
      _gulirKeBawah();
      ApiService.sendChatMessage(
        tenantName: 'Customer Service',
        message: label,
      ).catchError((_) => <String, dynamic>{});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuka kamera/galeri: $e')),
      );
    }
  }

  void _tampilPilihanLampiran() {
    FocusScope.of(context).unfocus();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _ItemLampiran(
                    icon: Icons.insert_drive_file,
                    label: 'Dokumen',
                    color: Colors.indigo,
                    onTap: () {
                      Navigator.pop(ctx);
                      _pilihDokumen();
                    },
                  ),
                  _ItemLampiran(
                    icon: Icons.camera_alt,
                    label: 'Kamera',
                    color: Colors.pink,
                    onTap: () {
                      Navigator.pop(ctx);
                      _ambilFoto(ImageSource.camera);
                    },
                  ),
                  _ItemLampiran(
                    icon: Icons.photo,
                    label: 'Galeri',
                    color: Colors.purple,
                    onTap: () {
                      Navigator.pop(ctx);
                      _ambilFoto(ImageSource.gallery);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== VOICE NOTE (TAP / TAHAN) ====================

  void _mulaiRekam() {
    FocusScope.of(context).unfocus();
    HapticFeedback.mediumImpact();
    _timerRekam?.cancel();
    _sw
      ..reset()
      ..start();
    setState(() => _merekam = true);
    _timerRekam = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mounted) setState(() {});
    });
  }

  void _batalRekam() {
    HapticFeedback.lightImpact();
    _timerRekam?.cancel();
    _sw.stop();
    setState(() => _merekam = false);
  }

  void _kirimVoice() {
    final detik = max(1, (_sw.elapsedMilliseconds / 1000).round());
    _timerRekam?.cancel();
    _sw.stop();
    final rng = Random();
    setState(() {
      _merekam = false;
      _pesan.add(_Pesan(
        dariSaya: true,
        durasiVoice: detik,
        gelombang: List.generate(24, (_) => 0.25 + rng.nextDouble() * 0.75),
      ));
    });
    _gulirKeBawah();
    ApiService.sendChatMessage(
      tenantName: 'Customer Service',
      voiceDuration: detik,
    ).catchError((_) => <String, dynamic>{});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: Column(
        children: [
          const _HeaderCs(),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(13, 16, 14, 16),
              itemCount: _pesan.length,
              itemBuilder: (_, i) => _Gelembung(pesan: _pesan[i]),
            ),
          ),
          _merekam
              ? _BarRekamVoice(
                  durasi: formatDurasi(_detikRekam),
                  onBatal: _batalRekam,
                  onKirim: _kirimVoice,
                )
              : _KolomKetik(
                  controller: _isi,
                  onKirim: _kirim,
                  onChanged: () => setState(() {}),
                  onEmoji: _tampilPilihanEmoji,
                  onLampiran: _tampilPilihanLampiran,
                  onMulaiRekam: _mulaiRekam,
                ),
        ],
      ),
    );
  }
}

class _HeaderCs extends StatelessWidget {
  const _HeaderCs();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: kTeal,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
        boxShadow: kCardShadow,
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 8, 16, 12),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(Icons.arrow_back_ios_new,
                    color: Colors.white, size: 22),
              ),
              const CircleAvatar(
                radius: 15,
                backgroundColor: Colors.white,
                child: Icon(Icons.headset_mic, size: 18, color: kTeal),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Customer Service',
                    style: poppins(
                        size: 16, weight: FontWeight.w700, color: Colors.white),
                  ),
                  Text(
                    'Online',
                    style: poppins(
                        size: 10, weight: FontWeight.w600, color: Colors.white),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Gelembung extends StatefulWidget {
  final _Pesan pesan;
  const _Gelembung({required this.pesan});

  @override
  State<_Gelembung> createState() => _GelembungState();
}

class _GelembungState extends State<_Gelembung> {
  bool _diputar = false;
  Timer? _timerPutar;

  @override
  void dispose() {
    _timerPutar?.cancel();
    super.dispose();
  }

  void _togglePutar() {
    if (_diputar) {
      _timerPutar?.cancel();
      setState(() => _diputar = false);
      return;
    }
    setState(() => _diputar = true);
    final detik = widget.pesan.durasiVoice ?? 2;
    _timerPutar = Timer(Duration(seconds: detik), () {
      if (mounted) setState(() => _diputar = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pesan;
    final saya = p.dariSaya;
    final lebarMax = MediaQuery.of(context).size.width * 0.72;

    return Align(
      alignment: saya ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        constraints: BoxConstraints(maxWidth: lebarMax),
        decoration: BoxDecoration(
          color: saya ? kTeal : Colors.white,
          borderRadius: saya
              ? const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                )
              : BorderRadius.circular(12),
          boxShadow: kCardShadow,
        ),
        child: p.isVoice
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: _togglePutar,
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: Colors.white.withValues(alpha: 0.25),
                      child: Icon(
                        _diputar ? Icons.pause : Icons.play_arrow,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      for (final v in p.gelombang)
                        Container(
                          width: 2.5,
                          height: 6 + v * 16,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(
                              alpha: _diputar ? 1.0 : 0.75,
                            ),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatDurasi(p.durasiVoice ?? 1),
                    style: poppins(
                      size: 11,
                      weight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              )
            : p.isImage
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          File(p.imagePath!),
                          width: 190,
                          height: 150,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.broken_image,
                            color: Colors.white70,
                            size: 40,
                          ),
                        ),
                      ),
                      if (p.teks != null && p.teks!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          p.teks!,
                          style: poppins(
                            size: 11,
                            weight: FontWeight.w400,
                            color: saya ? Colors.white : kGreyNav,
                          ),
                        ),
                      ],
                    ],
                  )
                : Text(
                    p.teks ?? '',
                    style: poppins(
                      size: 12,
                      weight: FontWeight.w400,
                      color: saya ? Colors.white : kGreyNav,
                    ),
                  ),
      ),
    );
  }
}

class _BarRekamVoice extends StatelessWidget {
  final String durasi;
  final VoidCallback onBatal;
  final VoidCallback onKirim;

  const _BarRekamVoice({
    required this.durasi,
    required this.onBatal,
    required this.onKirim,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 14, 10),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: kTeal),
            boxShadow: kCardShadow,
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: onBatal,
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                tooltip: 'Batal',
              ),
              const Icon(Icons.fiber_manual_record,
                  color: Colors.red, size: 14),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Merekam... $durasi',
                  style: poppins(
                    size: 13,
                    weight: FontWeight.w600,
                    color: kTextDark,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onKirim,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: kTeal,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.send_rounded,
                    color: Colors.white,
                    size: 19,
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

class _KolomKetik extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onKirim;
  final VoidCallback onChanged;
  final VoidCallback onEmoji;
  final VoidCallback onLampiran;
  final VoidCallback onMulaiRekam;

  const _KolomKetik({
    required this.controller,
    required this.onKirim,
    required this.onChanged,
    required this.onEmoji,
    required this.onLampiran,
    required this.onMulaiRekam,
  });

  @override
  Widget build(BuildContext context) {
    final adaTeks = controller.text.trim().isNotEmpty;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 14, 10),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFD9D9D9)),
            boxShadow: kCardShadow,
          ),
          child: Row(
            children: [
              InkWell(
                onTap: onEmoji,
                borderRadius: BorderRadius.circular(18),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.sentiment_satisfied_alt_outlined,
                    size: 24,
                    color: Color(0xFF9CA3AF),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: controller,
                  onChanged: (_) => onChanged(),
                  onSubmitted: (_) => onKirim(),
                  textInputAction: TextInputAction.send,
                  cursorColor: kTeal,
                  style: poppins(size: 14, weight: FontWeight.w400),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: 'Ketik Pesan.....',
                    hintStyle: poppins(
                      size: 14,
                      weight: FontWeight.w400,
                      color: Colors.black45,
                    ),
                  ),
                ),
              ),
              if (adaTeks)
                InkWell(
                  onTap: onKirim,
                  borderRadius: BorderRadius.circular(18),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.send_rounded, size: 24, color: kTeal),
                  ),
                )
              else ...[
                InkWell(
                  onTap: onLampiran,
                  borderRadius: BorderRadius.circular(18),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.attach_file,
                      size: 24,
                      color: Color(0xFF9CA3AF),
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                GestureDetector(
                  onTap: onMulaiRekam,
                  onLongPress: onMulaiRekam,
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.mic_none,
                      size: 24,
                      color: Color(0xFF9CA3AF),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemLampiran extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ItemLampiran({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: poppins(size: 12, weight: FontWeight.w500, color: kTextDark),
            ),
          ],
        ),
      ),
    );
  }
}
