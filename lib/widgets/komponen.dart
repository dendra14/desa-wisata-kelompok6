import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/format.dart';

const warnaBintang = Color(0xFFE09F1F);

TextStyle? gayaJudul(BuildContext context) =>
    Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w700);

/// Pesan baru langsung menggantikan pesan lama, tidak antre
void tampilkanPesan(BuildContext context, String pesan, {bool error = false}) {
  final warna = Theme.of(context).colorScheme;
  final layarLebar = MediaQuery.sizeOf(context).width > 640;
  final warnaTeks = error ? warna.onError : warna.onInverseSurface;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        width: layarLebar ? 560 : null,
        // Pesan penolakan tampil lebih lama supaya sempat dibaca
        duration: Duration(seconds: error ? 7 : 4),
        backgroundColor: error ? warna.error : null,
        content: Row(
          spacing: 12,
          children: [
            Icon(
              error ? Icons.error_outline : Icons.check_circle_outline,
              color: warnaTeks,
            ),
            Expanded(
              child: Text(pesan, style: TextStyle(color: warnaTeks)),
            ),
          ],
        ),
      ),
    );
}

/// Dialog ya/tidak. Hasilnya true hanya kalau tombol setuju ditekan.
Future<bool> konfirmasi(
  BuildContext context, {
  required String judul,
  required Widget isi,
  required String tombolSetuju,
}) async {
  final hasil = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(judul),
      content: isi,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Tidak jadi'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(tombolSetuju),
        ),
      ],
    ),
  );
  return hasil ?? false;
}

/// Layar lebar: formulir di kiri, daftar hasilnya di kanan.
/// Layar HP: satu kolom, daftar tampil tepat di bawah formulirnya.
class DuaKolom extends StatelessWidget {
  const DuaKolom({super.key, required this.bagian});
  final List<({Widget formulir, Widget daftar})> bagian;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, batas) {
        if (batas.maxWidth < 760) {
          return _kolom(const EdgeInsets.all(16), [
            for (final b in bagian) ...[b.formulir, b.daftar],
          ]);
        }
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1240),
            child: Row(
              children: [
                Expanded(
                  child: _kolom(const EdgeInsets.fromLTRB(20, 20, 10, 20), [
                    for (final b in bagian) b.formulir,
                  ]),
                ),
                Expanded(
                  child: _kolom(const EdgeInsets.fromLTRB(10, 20, 20, 20), [
                    for (final b in bagian) b.daftar,
                  ]),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _kolom(EdgeInsets jarak, List<Widget> isi) => ListView.separated(
    primary: false,
    padding: jarak,
    itemCount: isi.length,
    itemBuilder: (_, i) => isi[i],
    separatorBuilder: (_, _) => const SizedBox(height: 16),
  );
}

/// Kotak putih berjudul, dipakai semua formulir dan daftar
class Kartu extends StatelessWidget {
  const Kartu({
    super.key,
    required this.judul,
    required this.ikon,
    required this.isi,
    this.aksi,
  });

  final String judul;
  final IconData ikon;
  final List<Widget> isi;
  final Widget? aksi;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 32),
              child: Row(
                spacing: 10,
                children: [
                  Icon(ikon, size: 22, color: tema.colorScheme.primary),
                  Expanded(child: Text(judul, style: gayaJudul(context))),
                  ?aksi,
                ],
              ),
            ),
            ...isi,
          ],
        ),
      ),
    );
  }
}

/// Tulisan pengganti saat sebuah daftar belum ada isinya
class DaftarKosong extends StatelessWidget {
  const DaftarKosong({super.key, required this.ikon, required this.pesan});
  final IconData ikon;
  final String pesan;

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        spacing: 8,
        children: [
          Icon(ikon, size: 36, color: warna.outline),
          Text(
            pesan,
            textAlign: TextAlign.center,
            style: TextStyle(color: warna.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Ikon kecil diikuti teks, misalnya jam atau nama pemandu
class InfoKecil extends StatelessWidget {
  const InfoKecil({super.key, required this.ikon, required this.teks});
  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final warna = tema.colorScheme.onSurfaceVariant;
    return Row(
      spacing: 6,
      children: [
        Icon(ikon, size: 16, color: warna),
        Expanded(
          child: Text(
            teks,
            style: tema.textTheme.bodyMedium?.copyWith(color: warna),
          ),
        ),
      ],
    );
  }
}

/// Label status berwarna, misalnya AKTIF atau BATAL
class LabelStatus extends StatelessWidget {
  const LabelStatus({
    super.key,
    required this.teks,
    required this.latar,
    required this.warnaTeks,
  });

  final String teks;
  final Color latar;
  final Color warnaTeks;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        teks,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: warnaTeks, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Kotak kecil berisi tanggal, seperti sobekan kalender
class KotakTanggal extends StatelessWidget {
  const KotakTanggal({super.key, required this.tanggal});
  final DateTime tanggal;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final warna = tema.colorScheme;
    return Container(
      width: 52,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: warna.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            '${tanggal.day}',
            style: tema.textTheme.titleLarge?.copyWith(
              color: warna.onPrimaryContainer,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
          Text(
            namaBulan[tanggal.month - 1],
            style: tema.textTheme.labelMedium?.copyWith(
              color: warna.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kolom isian yang hanya menerima angka. Isinya otomatis terpilih saat
/// disentuh, jadi angka lama langsung tergantikan.
class KolomAngka extends StatelessWidget {
  const KolomAngka({
    super.key,
    required this.controller,
    required this.label,
    required this.maksDigit,
    this.contoh,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final int maksDigit;
  final String? contoh;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      selectAllOnFocus: true,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(maksDigit),
      ],
      decoration: InputDecoration(labelText: label, hintText: contoh),
      onChanged: onChanged,
    );
  }
}
