import 'package:flutter/material.dart';

import '../controllers/wisata_controller.dart';
import '../models/wisata_models.dart';
import '../utils/format.dart';
import '../widgets/komponen.dart';

// ==================== MODUL 1: PAKET TUR & SESI ====================
class PaketSesiPage extends StatefulWidget {
  const PaketSesiPage({super.key, required this.controller});
  final WisataController controller;

  @override
  State<PaketSesiPage> createState() => _PaketSesiPageState();
}

class _PaketSesiPageState extends State<PaketSesiPage> {
  final _namaCtrl = TextEditingController();
  final _hargaCtrl = TextEditingController();
  final _durasiCtrl = TextEditingController();

  String? _paketId;
  int _jamMulai = 8;
  late DateTime _tanggal = widget.controller.sekarang.add(
    const Duration(days: 1),
  );

  @override
  void dispose() {
    _namaCtrl.dispose();
    _hargaCtrl.dispose();
    _durasiCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpanPaket() async {
    final nama = _namaCtrl.text.trim();
    final err = await widget.controller.tambahPaket(
      namaPaket: nama,
      hargaDewasa: int.tryParse(_hargaCtrl.text) ?? 0,
      durasiMenit: int.tryParse(_durasiCtrl.text) ?? 0,
    );
    if (!mounted) return;
    if (err != null) {
      tampilkanPesan(context, err, error: true);
      return;
    }
    _namaCtrl.clear();
    _hargaCtrl.clear();
    _durasiCtrl.clear();
    // Paket baru langsung terpilih di formulir sesi
    setState(() => _paketId = widget.controller.paketList.last.id);
    tampilkanPesan(context, 'Paket "$nama" berhasil disimpan!');
  }

  Future<void> _pilihTanggal() async {
    final hariIni = widget.controller.sekarang;
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tanggal.isBefore(hariIni) ? hariIni : _tanggal,
      firstDate: hariIni,
      lastDate: hariIni.add(const Duration(days: 365)),
      helpText: 'Pilih tanggal sesi',
    );
    if (hasil != null && mounted) setState(() => _tanggal = hasil);
  }

  Future<void> _tambahSesi() async {
    final paket = widget.controller.paketList.firstWhere(
      (p) => p.id == _paketId,
    );
    final err = await widget.controller.tambahSesi(
      paket: paket,
      tanggal: _tanggal,
      jamMulai: _jamMulai,
      menitMulai: 0,
    );
    if (!mounted) return;
    tampilkanPesan(
      context,
      err ?? 'Sesi ${formatTanggal(_tanggal)} berhasil dibuka!',
      error: err != null,
    );
  }

  Future<void> _hapus({
    required String nama,
    required Future<String?> Function() aksi,
  }) async {
    final yakin = await konfirmasi(
      context,
      judul: 'Hapus $nama?',
      isi: const Text('Data yang sudah dihapus tidak bisa dikembalikan.'),
      tombolSetuju: 'Ya, hapus',
    );
    if (!yakin) return;
    final err = await aksi();
    if (!mounted) return;
    tampilkanPesan(
      context,
      err ?? 'Berhasil menghapus $nama',
      error: err != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pakets = widget.controller.paketList;
    if (!pakets.any((p) => p.id == _paketId)) {
      _paketId = pakets.isEmpty ? null : pakets.first.id;
    }

    return DuaKolom(
      bagian: [
        (formulir: _formulirPaket(), daftar: _daftarPaket()),
        (formulir: _formulirSesi(), daftar: _daftarSesi()),
      ],
    );
  }

  Widget _formulirPaket() {
    return Kartu(
      judul: 'Tambah Paket Tur',
      ikon: Icons.add_location_alt_outlined,
      isi: [
        TextField(
          controller: _namaCtrl,
          maxLength: 60,
          decoration: const InputDecoration(
            labelText: 'Nama Paket Tur',
            counterText: '',
          ),
        ),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: KolomAngka(
                controller: _hargaCtrl,
                label: 'Harga (Rp)',
                contoh: '250000',
                maksDigit: 9,
              ),
            ),
            Expanded(
              child: KolomAngka(
                controller: _durasiCtrl,
                label: 'Durasi (menit)',
                contoh: '120',
                maksDigit: 4,
              ),
            ),
          ],
        ),
        FilledButton.icon(
          onPressed: _simpanPaket,
          icon: const Icon(Icons.save_outlined),
          label: const Text('Simpan Paket Tur'),
        ),
      ],
    );
  }

  Widget _formulirSesi() {
    final pakets = widget.controller.paketList;
    return Kartu(
      judul: 'Buka Sesi Tur',
      ikon: Icons.event_available_outlined,
      isi: [
        if (pakets.isEmpty)
          const DaftarKosong(
            ikon: Icons.map_outlined,
            pesan: 'Tambah paket tur dulu sebelum membuka sesi.',
          )
        else ...[
          DropdownButtonFormField<String>(
            initialValue: _paketId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Pilih Paket'),
            items: [
              for (final p in pakets)
                DropdownMenuItem(
                  value: p.id,
                  child: Text(p.namaPaket, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => setState(() => _paketId = v),
          ),
          Row(
            spacing: 12,
            children: [
              Expanded(
                flex: 3,
                child: InkWell(
                  onTap: _pilihTanggal,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Tanggal Sesi',
                    ),
                    child: Text(
                      formatTanggal(_tanggal),
                      style: Theme.of(context).textTheme.bodyLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<int>(
                  initialValue: _jamMulai,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Jam Mulai'),
                  items: [
                    for (var jam = 6; jam <= 20; jam++)
                      DropdownMenuItem(
                        value: jam,
                        child: Text(
                          formatJam(jam * 60),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() => _jamMulai = v ?? 8),
                ),
              ),
            ],
          ),
          FilledButton.icon(
            onPressed: _tambahSesi,
            icon: const Icon(Icons.add),
            label: const Text(
              'Tambah Sesi (Kuota ${WisataController.kuotaPerSesi})',
            ),
          ),
        ],
      ],
    );
  }

  Widget _daftarPaket() {
    final pakets = widget.controller.paketList;
    return Kartu(
      judul: 'Daftar Paket',
      ikon: Icons.landscape_outlined,
      isi: [
        if (pakets.isEmpty)
          const DaftarKosong(
            ikon: Icons.map_outlined,
            pesan: 'Belum ada paket tur.',
          ),
        for (final p in pakets)
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      p.namaPaket,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    InfoKecil(
                      ikon: Icons.sell_outlined,
                      teks:
                          '${formatRupiah(p.hargaDewasa)} per dewasa • ${p.durasiMenit} menit',
                    ),
                  ],
                ),
              ),
              _tombolHapus(
                nama: p.namaPaket,
                aksi: () => widget.controller.hapusPaket(p.id),
              ),
            ],
          ),
      ],
    );
  }

  Widget _daftarSesi() {
    final mendatang = widget.controller.sesiMendatang;
    final lewat = widget.controller.sesiLewat;
    return Kartu(
      judul: 'Daftar Sesi',
      ikon: Icons.calendar_month_outlined,
      isi: [
        if (mendatang.isEmpty && lewat.isEmpty)
          const DaftarKosong(
            ikon: Icons.event_busy_outlined,
            pesan: 'Belum ada sesi. Buka sesi baru lewat formulir.',
          ),
        for (final s in mendatang) _itemSesi(s),
        for (final s in lewat) Opacity(opacity: 0.55, child: _itemSesi(s)),
      ],
    );
  }

  Widget _itemSesi(SesiTur s) {
    final tema = Theme.of(context);
    final lewat = s.sudahMulai(widget.controller.sekarang);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        KotakTanggal(tanggal: s.tanggal),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 3,
            children: [
              Text(
                s.namaPaket,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              InfoKecil(ikon: Icons.schedule, teks: s.labelJam),
              InfoKecil(
                ikon: Icons.person_outline,
                teks: widget.controller.namaPemanduById(s.pemanduId),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: LinearProgressIndicator(
                  value: (s.kuotaMaks - s.sisaKuota) / s.kuotaMaks,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                  backgroundColor: tema.colorScheme.surfaceContainerHighest,
                ),
              ),
              Text(
                lewat
                    ? 'Sudah lewat'
                    : 'Sisa kuota ${s.sisaKuota} dari ${s.kuotaMaks}',
                style: tema.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        _tombolHapus(
          nama: 'sesi ${s.labelTanggalJam}',
          aksi: () => widget.controller.hapusSesi(s.id),
        ),
      ],
    );
  }

  Widget _tombolHapus({
    required String nama,
    required Future<String?> Function() aksi,
  }) {
    return IconButton(
      tooltip: 'Hapus $nama',
      icon: const Icon(Icons.delete_outline, size: 20),
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      onPressed: () => _hapus(nama: nama, aksi: aksi),
    );
  }
}
