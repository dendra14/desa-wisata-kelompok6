import 'package:flutter/material.dart';

import '../controllers/wisata_controller.dart';
import '../models/wisata_models.dart';
import '../widgets/komponen.dart';

// ==================== MODUL 3: PEMANDU & ULASAN ====================
class PemanduUlasanPage extends StatefulWidget {
  const PemanduUlasanPage({super.key, required this.controller});
  final WisataController controller;

  @override
  State<PemanduUlasanPage> createState() => _PemanduUlasanPageState();
}

class _PemanduUlasanPageState extends State<PemanduUlasanPage> {
  final _wisatawanCtrl = TextEditingController();
  final _komentarCtrl = TextEditingController();
  String? _sesiId;
  String? _pemanduId;
  String? _namaPaket;
  int _rating = 5;

  @override
  void dispose() {
    _wisatawanCtrl.dispose();
    _komentarCtrl.dispose();
    super.dispose();
  }

  Future<void> _tugaskan() async {
    final err = await widget.controller.tugaskanPemandu(
      sesiId: _sesiId!,
      pemanduId: _pemanduId!,
    );
    if (!mounted) return;
    final nama = widget.controller.namaPemanduById(_pemanduId);
    tampilkanPesan(
      context,
      err ?? '$nama berhasil ditugaskan!',
      error: err != null,
    );
  }

  Future<void> _tambahPemandu() async {
    final berhasil = await showDialog<bool>(
      context: context,
      builder: (_) => _DialogPemandu(controller: widget.controller),
    );
    if (berhasil != true || !mounted) return;
    // Pemandu baru langsung terpilih di formulir penugasan
    final baru = widget.controller.pemanduList.last;
    setState(() => _pemanduId = baru.id);
    tampilkanPesan(context, 'Pemandu ${baru.nama} berhasil ditambahkan!');
  }

  Future<void> _kirimUlasan() async {
    final err = await widget.controller.tambahUlasan(
      namaWisatawan: _wisatawanCtrl.text,
      namaPaket: _namaPaket!,
      rating: _rating,
      komentar: _komentarCtrl.text,
    );
    if (!mounted) return;
    if (err != null) {
      tampilkanPesan(context, err, error: true);
      return;
    }
    _wisatawanCtrl.clear();
    _komentarCtrl.clear();
    setState(() => _rating = 5);
    tampilkanPesan(context, 'Ulasan berhasil dikirim!');
  }

  @override
  Widget build(BuildContext context) {
    final sesi = widget.controller.sesiMendatang;
    final pemandu = widget.controller.pemanduList;
    final pakets = widget.controller.paketList;

    // Kalau pilihan lama sudah tidak ada, kembali ke pilihan pertama
    if (!sesi.any((s) => s.id == _sesiId)) {
      _sesiId = sesi.isEmpty ? null : sesi.first.id;
    }
    if (!pemandu.any((p) => p.id == _pemanduId)) {
      _pemanduId = pemandu.isEmpty ? null : pemandu.first.id;
    }
    if (!pakets.any((p) => p.namaPaket == _namaPaket)) {
      _namaPaket = pakets.isEmpty ? null : pakets.first.namaPaket;
    }

    return DuaKolom(
      bagian: [
        (formulir: _formulirTugas(sesi, pemandu), daftar: _jadwal(pemandu)),
        (formulir: _formulirUlasan(pakets), daftar: _daftarUlasan()),
      ],
    );
  }

  Widget _formulirTugas(List<SesiTur> sesi, List<Pemandu> pemandu) {
    return Kartu(
      judul: 'Tugaskan Pemandu',
      ikon: Icons.assignment_ind_outlined,
      isi: [
        if (sesi.isEmpty)
          const DaftarKosong(
            ikon: Icons.event_busy_outlined,
            pesan:
                'Belum ada sesi yang akan datang. '
                'Buka sesi baru di menu Paket & Sesi.',
          )
        else ...[
          DropdownButtonFormField<String>(
            initialValue: _sesiId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Pilih Sesi Tur'),
            items: [
              for (final s in sesi)
                DropdownMenuItem(
                  value: s.id,
                  child: Text(
                    '${s.labelTanggalJam} • ${s.namaPaket}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _sesiId = v),
          ),
          DropdownButtonFormField<String>(
            initialValue: _pemanduId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Pilih Pemandu'),
            items: [
              for (final p in pemandu)
                DropdownMenuItem(
                  value: p.id,
                  child: Text(p.nama, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => setState(() => _pemanduId = v),
          ),
          FilledButton.icon(
            onPressed: _tugaskan,
            icon: const Icon(Icons.how_to_reg_outlined),
            label: const Text('Tugaskan'),
          ),
        ],
      ],
    );
  }

  Widget _jadwal(List<Pemandu> pemandu) {
    return Kartu(
      judul: 'Jadwal Pemandu',
      ikon: Icons.badge_outlined,
      aksi: TextButton.icon(
        onPressed: _tambahPemandu,
        icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
        label: const Text('Tambah'),
      ),
      isi: [
        for (final (i, p) in pemandu.indexed) ...[
          if (i > 0) const Divider(height: 8),
          _itemPemandu(p),
        ],
      ],
    );
  }

  Widget _itemPemandu(Pemandu p) {
    final warna = Theme.of(context).colorScheme;
    final jadwal = widget.controller.jadwalPemandu(p.id);

    // Dikelompokkan per tanggal supaya batas 2 sesi per hari terlihat
    final perTanggal = <String, List<SesiTur>>{};
    for (final s in jadwal) {
      perTanggal.putIfAbsent(s.labelTanggal, () => []).add(s);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        CircleAvatar(
          backgroundColor: warna.primaryContainer,
          foregroundColor: warna.onPrimaryContainer,
          child: Text(p.nama.characters.first.toUpperCase()),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 3,
            children: [
              Text(p.nama, style: const TextStyle(fontWeight: FontWeight.w600)),
              if (p.spesialisasi.isNotEmpty)
                InfoKecil(ikon: Icons.interests_outlined, teks: p.spesialisasi),
              if (jadwal.isEmpty)
                Text(
                  'Belum ada tugas',
                  style: TextStyle(color: warna.onSurfaceVariant),
                ),
              for (final hari in perTanggal.entries) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${hari.key} (${hari.value.length}/${WisataController.maksSesiPemanduPerHari} sesi)',
                    style: TextStyle(
                      color: warna.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                for (final s in hari.value) _barisTugas(p, s),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _barisTugas(Pemandu p, SesiTur s) {
    return Row(
      children: [
        Expanded(
          child: InfoKecil(
            ikon: Icons.schedule,
            teks: '${s.labelJam} • ${s.namaPaket}',
          ),
        ),
        IconButton(
          tooltip: 'Lepas ${p.nama} dari sesi ${s.labelJam}',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.close, size: 18),
          onPressed: () => widget.controller.lepasPemandu(s.id),
        ),
      ],
    );
  }

  Widget _formulirUlasan(List<PaketTur> pakets) {
    return Kartu(
      judul: 'Tulis Ulasan',
      ikon: Icons.rate_review_outlined,
      isi: [
        if (pakets.isEmpty)
          const DaftarKosong(
            ikon: Icons.map_outlined,
            pesan: 'Belum ada paket yang bisa diulas.',
          )
        else ...[
          TextField(
            controller: _wisatawanCtrl,
            maxLength: 60,
            decoration: const InputDecoration(
              labelText: 'Nama Wisatawan',
              counterText: '',
            ),
          ),
          DropdownButtonFormField<String>(
            initialValue: _namaPaket,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Paket yang Diulas'),
            items: [
              for (final p in pakets)
                DropdownMenuItem(
                  value: p.namaPaket,
                  child: Text(p.namaPaket, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => setState(() => _namaPaket = v),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: '$i bintang',
                  iconSize: 32,
                  visualDensity: VisualDensity.compact,
                  color: warnaBintang,
                  icon: Icon(
                    i <= _rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                  ),
                  onPressed: () => setState(() => _rating = i),
                ),
            ],
          ),
          TextField(
            controller: _komentarCtrl,
            maxLength: 200,
            decoration: const InputDecoration(
              labelText: 'Komentar',
              counterText: '',
            ),
          ),
          FilledButton.icon(
            onPressed: _kirimUlasan,
            icon: const Icon(Icons.send_outlined),
            label: const Text('Kirim Ulasan'),
          ),
        ],
      ],
    );
  }

  Widget _daftarUlasan() {
    final ulasan = widget.controller.ulasanList;
    final rata = widget.controller.rataRating.toStringAsFixed(1);
    return Kartu(
      judul: 'Ulasan Wisatawan',
      ikon: Icons.reviews_outlined,
      isi: [
        if (ulasan.isEmpty)
          const DaftarKosong(
            ikon: Icons.chat_bubble_outline,
            pesan: 'Belum ada ulasan.',
          )
        else
          Row(
            spacing: 6,
            children: [
              const Icon(Icons.star_rounded, color: warnaBintang),
              Expanded(
                child: Text(
                  '${rata.replaceAll('.', ',')} dari ${ulasan.length} ulasan',
                  style: gayaJudul(context),
                ),
              ),
            ],
          ),
        for (final (i, u) in ulasan.indexed) ...[
          if (i > 0) const Divider(height: 8),
          _itemUlasan(u),
        ],
      ],
    );
  }

  Widget _itemUlasan(Ulasan u) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 3,
      children: [
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: Text(
                u.namaWisatawan,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Semantics(
              label: '${u.rating} dari 5 bintang',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 1; i <= 5; i++)
                    Icon(
                      i <= u.rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 18,
                      color: warnaBintang,
                    ),
                ],
              ),
            ),
          ],
        ),
        InfoKecil(ikon: Icons.landscape_outlined, teks: u.namaPaket),
        if (u.komentar.isNotEmpty) Text(u.komentar),
      ],
    );
  }
}

class _DialogPemandu extends StatefulWidget {
  const _DialogPemandu({required this.controller});
  final WisataController controller;

  @override
  State<_DialogPemandu> createState() => _DialogPemanduState();
}

class _DialogPemanduState extends State<_DialogPemandu> {
  final _namaCtrl = TextEditingController();
  final _spesialisasiCtrl = TextEditingController();
  String? _pesanError;

  @override
  void dispose() {
    _namaCtrl.dispose();
    _spesialisasiCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final err = await widget.controller.tambahPemandu(
      _namaCtrl.text,
      _spesialisasiCtrl.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() => _pesanError = err);
    } else {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Pemandu'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            // Jarak supaya label kolom pertama tidak terpotong
            const SizedBox.shrink(),
            TextField(
              controller: _namaCtrl,
              autofocus: true,
              maxLength: 40,
              decoration: InputDecoration(
                labelText: 'Nama Pemandu',
                errorText: _pesanError,
                counterText: '',
              ),
            ),
            TextField(
              controller: _spesialisasiCtrl,
              maxLength: 40,
              decoration: const InputDecoration(
                labelText: 'Spesialisasi',
                counterText: '',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tidak jadi'),
        ),
        FilledButton(onPressed: _simpan, child: const Text('Simpan Pemandu')),
      ],
    );
  }
}
