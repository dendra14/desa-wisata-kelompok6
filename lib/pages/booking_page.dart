import 'package:flutter/material.dart';

import '../controllers/wisata_controller.dart';
import '../models/wisata_models.dart';
import '../utils/format.dart';
import '../widgets/komponen.dart';

// ==================== MODUL 2: BOOKING & REFUND ====================
class BookingPage extends StatefulWidget {
  const BookingPage({super.key, required this.controller});
  final WisataController controller;

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  final _namaCtrl = TextEditingController();
  final _dewasaCtrl = TextEditingController(text: '1');
  final _anakCtrl = TextEditingController(text: '0');
  String? _sesiId;

  @override
  void dispose() {
    _namaCtrl.dispose();
    _dewasaCtrl.dispose();
    _anakCtrl.dispose();
    super.dispose();
  }

  int get _dewasa => int.tryParse(_dewasaCtrl.text) ?? 0;
  int get _anak => int.tryParse(_anakCtrl.text) ?? 0;

  Future<void> _booking() async {
    final err = await widget.controller.buatBooking(
      sesiId: _sesiId!,
      namaPemesan: _namaCtrl.text,
      dewasa: _dewasa,
      anak: _anak,
    );
    if (!mounted) return;
    if (err != null) {
      tampilkanPesan(context, err, error: true);
      return;
    }
    final booking = widget.controller.bookingList.first;
    _namaCtrl.clear();
    setState(() {
      _dewasaCtrl.text = '1';
      _anakCtrl.text = '0';
    });
    tampilkanPesan(
      context,
      'Booking ${booking.namaPemesan} berhasil! Total ${formatRupiah(booking.totalBayar)}',
    );
  }

  Future<void> _batalkan(Booking item) async {
    // Persen refund dihitung dari tanggal tur, bukan dipilih sendiri
    final hari = widget.controller.hariSebelumTur(item);
    final persen = widget.controller.hitungPersenRefund(hari);
    final nominal = widget.controller.hitungNominalRefund(
      item.totalBayar,
      persen,
    );

    final yakin = await konfirmasi(
      context,
      judul: 'Batalkan booking ${item.namaPemesan}?',
      tombolSetuju: 'Ya, batalkan',
      isi: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(hari == 0 ? 'Turnya hari ini' : 'Turnya $hari hari lagi'),
          Text(
            'Refund $persen%: ${formatRupiah(nominal)}',
            style: gayaJudul(context),
          ),
          const SizedBox(height: 8),
          const Text(
            'Aturan: 3 hari atau lebih sebelum tur 100%, '
            '1 - 2 hari 50%, hari H 0%.',
          ),
        ],
      ),
    );
    if (!yakin) return;

    final err = await widget.controller.batalkanBooking(item.id);
    if (!mounted) return;
    tampilkanPesan(
      context,
      err ?? 'Booking ${item.namaPemesan} dibatalkan',
      error: err != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sesi = widget.controller.sesiMendatang;
    if (!sesi.any((s) => s.id == _sesiId)) {
      _sesiId = sesi.isEmpty ? null : sesi.first.id;
    }

    return DuaKolom(
      bagian: [(formulir: _formulirBooking(sesi), daftar: _riwayat())],
    );
  }

  Widget _formulirBooking(List<SesiTur> sesi) {
    if (sesi.isEmpty) {
      return const Kartu(
        judul: 'Booking Baru',
        ikon: Icons.confirmation_number_outlined,
        isi: [
          DaftarKosong(
            ikon: Icons.event_busy_outlined,
            pesan:
                'Belum ada sesi yang akan datang. '
                'Buka sesi baru di menu Paket & Sesi.',
          ),
        ],
      );
    }

    final dipilih = sesi.firstWhere((s) => s.id == _sesiId);
    return Kartu(
      judul: 'Booking Baru',
      ikon: Icons.confirmation_number_outlined,
      isi: [
        DropdownButtonFormField<String>(
          initialValue: _sesiId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Pilih Sesi Tur'),
          items: [
            for (final s in sesi)
              DropdownMenuItem(
                value: s.id,
                child: Text(
                  '${s.labelTanggalJam} • '
                  '${s.sisaKuota == 0 ? 'Penuh' : 'Sisa ${s.sisaKuota}'} • '
                  '${s.namaPaket}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (v) => setState(() => _sesiId = v),
        ),
        TextField(
          controller: _namaCtrl,
          maxLength: 60,
          decoration: const InputDecoration(
            labelText: 'Nama Pemesan',
            counterText: '',
          ),
        ),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: KolomAngka(
                controller: _dewasaCtrl,
                label: 'Dewasa',
                maksDigit: 3,
                onChanged: (_) => setState(() {}),
              ),
            ),
            Expanded(
              child: KolomAngka(
                controller: _anakCtrl,
                label: 'Anak < 12 tahun',
                maksDigit: 3,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        _rincianHarga(dipilih),
        FilledButton.icon(
          onPressed: _booking,
          icon: const Icon(Icons.check),
          label: const Text('Konfirmasi Booking'),
        ),
      ],
    );
  }

  Widget _rincianHarga(SesiTur sesi) {
    final tema = Theme.of(context);
    final harga = widget.controller.hitungHarga(
      hargaDewasa: sesi.hargaDewasa,
      dewasa: _dewasa,
      anak: _anak,
    );

    Widget baris(String label, String nilai, [TextStyle? gaya]) => Row(
      spacing: 12,
      children: [
        Expanded(child: Text(label, style: gaya)),
        Text(nilai, style: gaya),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tema.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        spacing: 6,
        children: [
          baris(
            '$_dewasa dewasa × ${formatRupiah(sesi.hargaDewasa)}',
            formatRupiah(harga.biayaDewasa),
          ),
          if (_anak > 0)
            baris(
              '$_anak anak × ${WisataController.persenBayarAnak}%',
              formatRupiah(harga.biayaAnak),
            ),
          if (harga.diskon > 0)
            baris(
              'Diskon rombongan ${WisataController.persenDiskonRombongan}%',
              '-${formatRupiah(harga.diskon)}',
              TextStyle(
                color: tema.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          const Divider(height: 8),
          baris('Total Bayar', formatRupiah(harga.total), gayaJudul(context)),
        ],
      ),
    );
  }

  Widget _riwayat() {
    final bookings = widget.controller.bookingList;
    return Kartu(
      judul: 'Riwayat Booking',
      ikon: Icons.receipt_long_outlined,
      isi: [
        if (bookings.isEmpty)
          const DaftarKosong(
            ikon: Icons.inbox_outlined,
            pesan: 'Belum ada booking.',
          ),
        for (final (i, b) in bookings.indexed) ...[
          if (i > 0) const Divider(height: 8),
          _itemBooking(b),
        ],
      ],
    );
  }

  Widget _itemBooking(Booking b) {
    final tema = Theme.of(context);
    final warna = tema.colorScheme;
    final sesi = widget.controller.sesiById(b.sesiId);
    final batal = b.status == 'BATAL';
    final selesai = !batal && widget.controller.hariSebelumTur(b) < 0;

    final label = switch ((batal, selesai)) {
      (true, _) => LabelStatus(
        teks: 'BATAL',
        latar: warna.errorContainer,
        warnaTeks: warna.onErrorContainer,
      ),
      (_, true) => LabelStatus(
        teks: 'SELESAI',
        latar: warna.surfaceContainerHighest,
        warnaTeks: warna.onSurfaceVariant,
      ),
      _ => LabelStatus(
        teks: 'AKTIF',
        latar: warna.primaryContainer,
        warnaTeks: warna.onPrimaryContainer,
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 3,
      children: [
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: Text(
                '${b.namaPemesan} (${b.totalPeserta} orang)',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            label,
          ],
        ),
        InfoKecil(ikon: Icons.landscape_outlined, teks: b.namaPaket),
        if (sesi != null)
          InfoKecil(
            ikon: Icons.schedule,
            teks: '${sesi.labelTanggal} • ${sesi.labelJam}',
          ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  batal
                      ? 'Refund ${b.persenRefund}%: ${formatRupiah(b.nominalRefund)}'
                      : 'Total ${formatRupiah(b.totalBayar)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (!batal && !selesai)
                TextButton(
                  onPressed: () => _batalkan(b),
                  style: TextButton.styleFrom(foregroundColor: warna.error),
                  child: const Text('Batalkan'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
