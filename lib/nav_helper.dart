import 'package:flutter/material.dart';
import 'chat_list.dart';
import 'halaman_dashboard.dart';
import 'halaman_ulasan.dart';
import 'informasi_riwayat_booking.dart';
import 'profil.dart';

/// Navigasi bersama untuk 5 tab Bottom Navigation Bar:
/// 0 = Booking, 1 = Ulasan, 2 = Beranda, 3 = Chat, 4 = Profil
void navigateBottomTab(
  BuildContext context,
  int targetIndex, {
  int? currentIndex,
  VoidCallback? onBerandaReload,
}) {
  if (currentIndex != null && targetIndex == currentIndex) {
    if (targetIndex == 2 && onBerandaReload != null) {
      onBerandaReload();
    }
    return;
  }

  if (targetIndex == 2) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const Dashboard()),
      (route) => false,
    );
    return;
  }

  final Widget destination;
  switch (targetIndex) {
    case 0:
      destination = const InformasiRiwayatBookingPage();
    case 1:
      destination = const HalamanUlasan();
    case 3:
      destination = const ChatListPage();
    case 4:
      destination = const ProfilPage();
    default:
      destination = const Dashboard();
  }

  // Jika sedang di Beranda (index 2), push agar tombol back tetap bisa kembali ke Beranda.
  // Jika berpindah antar tab/sub-halaman lain, ganti halaman saat ini agar stack tidak menumpuk.
  if (currentIndex == 2) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => destination))
        .then((_) {
      if (onBerandaReload != null) onBerandaReload();
    });
  } else {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => destination),
    );
  }
}
