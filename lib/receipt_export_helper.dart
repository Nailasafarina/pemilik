import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'data_penyewa.dart';

class ReceiptExportResult {
  final String fileName;
  final String? savedPath;
  const ReceiptExportResult({required this.fileName, this.savedPath});
}

/// Helper tanpa dependensi tambahan untuk mengunduh struk (.txt) dan
/// membuat file PDF valid (.pdf) dari data penyewa.
class ReceiptExportHelper {
  static String _sanitizeFileName(String raw) {
    return raw.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
  }

  static String buildReceiptText(Penyewa p) {
    final waktu = p.waktuTransaksi.isNotEmpty
        ? p.waktuTransaksi
        : '${p.mulai}, 07:25 WIB';
    return [
      '========================================',
      '        AYOKOST - STRUK PEMBAYARAN      ',
      '========================================',
      'Status            : ${p.statusPembayaran} (Pembayaran Berhasil)',
      'Waktu             : $waktu',
      '----------------------------------------',
      'ID Transaksi      : ${p.noBooking}',
      'Metode Pembayaran : ${p.metodeBayar}',
      '----------------------------------------',
      'Nama Kos          : ${p.kost}',
      'Kamar             : ${p.kamar}',
      'Penyewa           : ${p.nama}',
      'No. HP            : ${p.noHp}',
      'Lokasi            : ${p.lokasi}',
      'Mulai             : ${p.mulai}',
      'Periode           : ${p.periode}',
      'Tipe Sewa         : Bulanan',
      'Biaya Layanan     : Gratis',
      '----------------------------------------',
      'Total Bayar       : ${p.total}',
      'Catatan           : ${p.catatan.isEmpty ? '-' : p.catatan}',
      '========================================',
    ].join('\n');
  }

  /// Membuat dokumen PDF 1.4 valid berisi detail struk pembayaran.
  static List<int> buildPdfBytes(Penyewa p) {
    String esc(String s) {
      final ascii = s.replaceAll(RegExp(r'[^\x20-\x7E]'), ' ');
      return ascii
          .replaceAll(r'\', r'\\')
          .replaceAll('(', r'\(')
          .replaceAll(')', r'\)');
    }

    final waktu = p.waktuTransaksi.isNotEmpty
        ? p.waktuTransaksi
        : '${p.mulai}, 07:25 WIB';

    final content = StringBuffer()
      // Header teal bar
      ..writeln('0.059 0.616 0.616 rg')
      ..writeln('0 755 595 87 re f')
      ..writeln('1 1 1 rg')
      ..writeln('BT /F2 20 Tf 48 800 Td (AyoKost - Struk Bukti Pembayaran) Tj ET')
      ..writeln('BT /F1 11 Tf 48 776 Td (Pembayaran Berhasil  |  ${esc(waktu)}) Tj ET')
      // Body text
      ..writeln('0 0 0 rg');

    final rows = <(String, String)>[
      ('ID Transaksi', p.noBooking),
      ('Metode Pembayaran', p.metodeBayar),
      ('Status', p.statusPembayaran),
      ('Nama Kos', p.kost),
      ('Kamar', p.kamar),
      ('Penyewa', p.nama),
      ('No. HP', p.noHp),
      ('Lokasi', p.lokasi),
      ('Mulai Sewa', p.mulai),
      ('Periode', p.periode),
      ('Tipe Sewa', 'Bulanan'),
      ('Biaya Layanan', 'Gratis'),
      ('Catatan', p.catatan.isEmpty ? '-' : p.catatan),
    ];

    var y = 710;
    for (final row in rows) {
      content
        ..writeln('0.42 0.45 0.50 rg')
        ..writeln('BT /F1 11 Tf 48 $y Td (${esc(row.$1)}) Tj ET')
        ..writeln('0.10 0.12 0.15 rg')
        ..writeln('BT /F2 11 Tf 220 $y Td (${esc(row.$2)}) Tj ET')
        ..writeln('0.90 0.91 0.92 RG 0.6 w 48 ${y - 10} m 547 ${y - 10} l S');
      y -= 30;
    }

    // Total box
    y -= 10;
    content
      ..writeln('0.90 0.97 0.97 rg')
      ..writeln('48 ${y - 12} 499 36 re f')
      ..writeln('0.06 0.43 0.43 rg')
      ..writeln('BT /F2 14 Tf 62 $y Td (Total Bayar) Tj ET')
      ..writeln('BT /F2 14 Tf 380 $y Td (${esc(p.total)}) Tj ET');

    final streamStr = content.toString();
    final streamLen = utf8.encode(streamStr).length;

    final objects = <String>[
      '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n',
      '2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n',
      '3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 4 0 R /F2 5 0 R >> >> /Contents 6 0 R >>\nendobj\n',
      '4 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n',
      '5 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>\nendobj\n',
      '6 0 obj\n<< /Length $streamLen >>\nstream\n$streamStr\nendstream\nendobj\n',
    ];

    final out = StringBuffer('%PDF-1.4\n');
    final offsets = <int>[0];
    for (final obj in objects) {
      offsets.add(utf8.encode(out.toString()).length);
      out.write(obj);
    }

    final xrefPos = utf8.encode(out.toString()).length;
    out.writeln('xref');
    out.writeln('0 ${objects.length + 1}');
    out.writeln('0000000000 65535 f ');
    for (var i = 1; i < offsets.length; i++) {
      out.writeln('${offsets[i].toString().padLeft(10, '0')} 00000 n ');
    }
    out
      ..writeln('trailer')
      ..writeln('<< /Size ${objects.length + 1} /Root 1 0 R >>')
      ..writeln('startxref')
      ..writeln('$xrefPos')
      ..writeln('%%EOF');

    return utf8.encode(out.toString());
  }

  static Future<String?> _saveBytes(String fileName, List<int> bytes) async {
    if (kIsWeb) return null;

    final candidates = <String>[
      if (Platform.isAndroid) '/storage/emulated/0/Download',
      Directory.systemTemp.path,
    ];

    for (final dirPath in candidates) {
      try {
        final dir = Directory(dirPath);
        if (!await dir.exists()) continue;
        final file = File('${dir.path}${Platform.pathSeparator}$fileName');
        await file.writeAsBytes(bytes, flush: true);
        return file.path;
      } catch (_) {
        // Coba folder berikutnya jika tidak punya izin tulis
      }
    }
    return null;
  }

  static Future<ReceiptExportResult> downloadStruk(Penyewa p) async {
    final fileName = 'Struk_${_sanitizeFileName(p.noBooking)}.txt';
    final saved = await _saveBytes(fileName, utf8.encode(buildReceiptText(p)));
    return ReceiptExportResult(fileName: fileName, savedPath: saved);
  }

  static Future<ReceiptExportResult> exportPdf(Penyewa p) async {
    final fileName = 'Struk_${_sanitizeFileName(p.noBooking)}.pdf';
    final saved = await _saveBytes(fileName, buildPdfBytes(p));
    return ReceiptExportResult(fileName: fileName, savedPath: saved);
  }
}
