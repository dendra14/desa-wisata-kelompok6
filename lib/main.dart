import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'controllers/wisata_controller.dart';
import 'models/wisata_models.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = WisataController()..load();
  runApp(DesaWisataApp(controller: controller));
}

// Pesan baru langsung menggantikan pesan lama, tidak antre
void tampilkanPesan(BuildContext context, String pesan, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(pesan),
        backgroundColor: error ? Colors.red : null,
      ),
    );
}

class DesaWisataApp extends StatelessWidget {
  const DesaWisataApp({super.key, required this.controller});
  final WisataController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Desa Wisata Kelompok 6',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: MainShellPage(controller: controller),
    );
  }
}

class MainShellPage extends StatefulWidget {
  const MainShellPage({super.key, required this.controller});
  final WisataController controller;

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        // Dibuat di dalam builder supaya isi tab ikut diperbarui
        // setiap kali data di controller berubah
        final pages = [
          PaketSesiTab(controller: widget.controller),
          BookingTab(controller: widget.controller),
          PemanduUlasanTab(controller: widget.controller),
        ];

        return Scaffold(
          appBar: AppBar(
            title: const Text('Desa Wisata - Kelompok 6'),
            actions: [
              IconButton(
                tooltip: 'Reset Data Demo',
                icon: const Icon(Icons.refresh),
                onPressed: widget.controller.resetSemuaData,
              ),
            ],
          ),
          body: pages[_tabIndex],
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            onDestinationSelected: (i) => setState(() => _tabIndex = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.map_outlined),
                selectedIcon: Icon(Icons.map),
                label: 'Paket & Sesi',
              ),
              NavigationDestination(
                icon: Icon(Icons.confirmation_number_outlined),
                selectedIcon: Icon(Icons.confirmation_number),
                label: 'Booking',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_pin_outlined),
                selectedIcon: Icon(Icons.person_pin),
                label: 'Pemandu & Ulasan',
              ),
            ],
          ),
        );
      },
    );
  }
}

// ==================== TAB 1: MODUL PAKET & SESI ====================
class PaketSesiTab extends StatefulWidget {
  const PaketSesiTab({super.key, required this.controller});
  final WisataController controller;

  @override
  State<PaketSesiTab> createState() => _PaketSesiTabState();
}

class _PaketSesiTabState extends State<PaketSesiTab> {
  final _namaPaketCtrl = TextEditingController();
  final _hargaCtrl = TextEditingController(text: '250000');
  final _durasiCtrl = TextEditingController(text: '120');
  String? _selectedPaketId;
  int _jamMulai = 8;

  @override
  void dispose() {
    _namaPaketCtrl.dispose();
    _hargaCtrl.dispose();
    _durasiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pakets = widget.controller.paketList;
    if ((_selectedPaketId == null ||
            !pakets.any((p) => p.id == _selectedPaketId)) &&
        pakets.isNotEmpty) {
      _selectedPaketId = pakets.first.id;
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          '1. Tambah Paket Tur',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _namaPaketCtrl,
          decoration: const InputDecoration(
            labelText: 'Nama Paket Tur',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _hargaCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Harga (Rp)',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _durasiCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Durasi (menit)',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: () async {
            final err = await widget.controller.tambahPaket(
              namaPaket: _namaPaketCtrl.text,
              hargaDewasa: int.tryParse(_hargaCtrl.text) ?? 0,
              durasiMenit: int.tryParse(_durasiCtrl.text) ?? 0,
            );
            if (!context.mounted) return;
            if (err != null) {
              tampilkanPesan(context, err, error: true);
            } else {
              _namaPaketCtrl.clear();
              tampilkanPesan(context, 'Paket berhasil disimpan!');
            }
          },
          child: const Text('Simpan Paket Tur'),
        ),
        const Divider(height: 28),
        const Text(
          '2. Buka Sesi Tur Baru (Kuota Otomatis 20)',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        if (pakets.isNotEmpty) ...[
          DropdownButtonFormField<String>(
            initialValue: _selectedPaketId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Pilih Paket',
              border: OutlineInputBorder(),
            ),
            items: pakets
                .map(
                  (p) => DropdownMenuItem(
                    value: p.id,
                    child: Text(
                      '${p.namaPaket} (Rp${p.hargaDewasa})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _selectedPaketId = v),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<int>(
            initialValue: _jamMulai,
            decoration: const InputDecoration(
              labelText: 'Jam Mulai Sesi',
              border: OutlineInputBorder(),
            ),
            items: [7, 8, 9, 10, 11, 13, 14, 15, 16]
                .map(
                  (j) => DropdownMenuItem(
                    value: j,
                    child: Text('${j.toString().padLeft(2, '0')}:00'),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _jamMulai = v ?? 8),
          ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: () async {
              final pkt = pakets.firstWhere((p) => p.id == _selectedPaketId);
              final err = await widget.controller.tambahSesi(
                paket: pkt,
                tanggal: DateTime.now().add(const Duration(days: 4)),
                jamMulai: _jamMulai,
                menitMulai: 0,
              );
              if (!context.mounted) return;
              tampilkanPesan(
                context,
                err ?? 'Sesi berhasil ditambahkan!',
                error: err != null,
              );
            },
            child: const Text('Tambah Sesi (Kuota 20)'),
          ),
        ],
        const Divider(height: 28),
        const Text(
          'Daftar Sesi Tersedia:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...widget.controller.sesiList.map(
          (s) => Card(
            child: ListTile(
              title: Text('${s.namaPaket} (${s.labelJam})'),
              subtitle: Text(
                'Tgl: ${s.labelTanggal} • Rp${s.hargaDewasa}\nPemandu: ${widget.controller.namaPemanduById(s.pemanduId)}',
              ),
              trailing: Chip(
                label: Text('Kuota: ${s.sisaKuota}/${s.kuotaMaks}'),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ==================== TAB 2: MODUL BOOKING & REFUND ====================
class BookingTab extends StatefulWidget {
  const BookingTab({super.key, required this.controller});
  final WisataController controller;

  @override
  State<BookingTab> createState() => _BookingTabState();
}

class _BookingTabState extends State<BookingTab> {
  final _namaCtrl = TextEditingController();
  final _dewasaCtrl = TextEditingController(text: '4');
  final _anakCtrl = TextEditingController(text: '0');
  String? _selectedSesiId;

  @override
  void dispose() {
    _namaCtrl.dispose();
    _dewasaCtrl.dispose();
    _anakCtrl.dispose();
    super.dispose();
  }

  int get _dewasa => int.tryParse(_dewasaCtrl.text) ?? 0;
  int get _anak => int.tryParse(_anakCtrl.text) ?? 0;

  @override
  Widget build(BuildContext context) {
    final sesiList = widget.controller.sesiList;
    if ((_selectedSesiId == null ||
            !sesiList.any((s) => s.id == _selectedSesiId)) &&
        sesiList.isNotEmpty) {
      _selectedSesiId = sesiList.first.id;
    }

    final sesiAktif = sesiList.isEmpty
        ? null
        : sesiList.firstWhere((s) => s.id == _selectedSesiId);

    final estimasi = sesiAktif == null
        ? 0
        : widget.controller.hitungTotalBayar(
            hargaDewasa: sesiAktif.hargaDewasa,
            dewasa: _dewasa,
            anak: _anak,
          );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (sesiList.isNotEmpty)
          DropdownButtonFormField<String>(
            initialValue: _selectedSesiId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Pilih Sesi Tur',
              border: OutlineInputBorder(),
            ),
            items: sesiList
                .map(
                  (s) => DropdownMenuItem(
                    value: s.id,
                    child: Text(
                      '${s.labelJam} • Sisa: ${s.sisaKuota} • ${s.namaPaket}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _selectedSesiId = v),
          ),
        const SizedBox(height: 10),
        TextField(
          controller: _namaCtrl,
          decoration: const InputDecoration(
            labelText: 'Nama Wisatawan / Pemesan',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _dewasaCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Dewasa (100%)',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _anakCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Anak < 12 th (50%)',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Total Bayar: Rp$estimasi ${(_dewasa + _anak) >= 10 ? "(Diskon Rombongan 10%)" : ""}',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: () async {
            if (_selectedSesiId == null) return;
            final err = await widget.controller.buatBooking(
              sesiId: _selectedSesiId!,
              namaPemesan: _namaCtrl.text,
              dewasa: _dewasa,
              anak: _anak,
            );
            if (!context.mounted) return;
            if (err != null) {
              tampilkanPesan(context, err, error: true);
            } else {
              _namaCtrl.clear();
              tampilkanPesan(context, 'Booking berhasil!');
            }
          },
          child: const Text('Konfirmasi Booking'),
        ),
        const Divider(height: 28),
        const Text(
          'Riwayat Booking & Pembatalan:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...widget.controller.bookingList.map(
          (b) => Card(
            child: ListTile(
              title: Text('${b.namaPemesan} (${b.totalPeserta} org)'),
              subtitle: Text(
                b.status == 'AKTIF'
                    ? 'Total: Rp${b.totalBayar} • AKTIF'
                    : 'BATAL • Refund ${b.persenRefund}% (Rp${b.nominalRefund})',
              ),
              trailing: b.status == 'AKTIF'
                  ? TextButton(
                      onPressed: () => _bukaDialogRefund(context, b),
                      child: const Text('Batalkan'),
                    )
                  : const Icon(Icons.cancel, color: Colors.red),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _bukaDialogRefund(BuildContext context, Booking item) async {
    final hari = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Simulasi Waktu Pembatalan'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 3),
            child: const Text('3 hari atau lebih sebelum tur (Refund 100%)'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 1),
            child: const Text('1 - 2 hari sebelum tur (Refund 50%)'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 0),
            child: const Text('Hari H tur (Refund 0%)'),
          ),
        ],
      ),
    );
    if (hari != null) {
      await widget.controller.batalkanBooking(item.id, hari);
    }
  }
}

// ==================== TAB 3: MODUL PEMANDU & ULASAN ====================
class PemanduUlasanTab extends StatefulWidget {
  const PemanduUlasanTab({super.key, required this.controller});
  final WisataController controller;

  @override
  State<PemanduUlasanTab> createState() => _PemanduUlasanTabState();
}

class _PemanduUlasanTabState extends State<PemanduUlasanTab> {
  String? _selectedSesiId;
  String? _selectedPemanduId;
  String? _selectedNamaPaket;

  final _reviewerCtrl = TextEditingController();
  final _komentarCtrl = TextEditingController();
  int _rating = 5;

  @override
  void dispose() {
    _reviewerCtrl.dispose();
    _komentarCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sesiList = widget.controller.sesiList;
    final pemanduList = widget.controller.pemanduList;
    // toSet() supaya paket bernama sama tidak muncul dua kali di pilihan
    final namaPakets = widget.controller.paketList
        .map((p) => p.namaPaket)
        .toSet();

    if ((_selectedSesiId == null ||
            !sesiList.any((s) => s.id == _selectedSesiId)) &&
        sesiList.isNotEmpty) {
      _selectedSesiId = sesiList.first.id;
    }
    if ((_selectedPemanduId == null ||
            !pemanduList.any((p) => p.id == _selectedPemanduId)) &&
        pemanduList.isNotEmpty) {
      _selectedPemanduId = pemanduList.first.id;
    }
    if (!namaPakets.contains(_selectedNamaPaket) && namaPakets.isNotEmpty) {
      _selectedNamaPaket = namaPakets.first;
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          '1. Penugasan Pemandu (Maks 2 Sesi/Hari & Anti-Bentrok)',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        if (sesiList.isNotEmpty && pemanduList.isNotEmpty) ...[
          DropdownButtonFormField<String>(
            initialValue: _selectedSesiId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Pilih Sesi Tur',
              border: OutlineInputBorder(),
            ),
            items: sesiList
                .map(
                  (s) => DropdownMenuItem(
                    value: s.id,
                    child: Text(
                      '${s.labelJam} • ${widget.controller.namaPemanduById(s.pemanduId)}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _selectedSesiId = v),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _selectedPemanduId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Pilih Pemandu Lokal',
              border: OutlineInputBorder(),
            ),
            items: pemanduList
                .map(
                  (p) => DropdownMenuItem(
                    value: p.id,
                    child: Text(
                      '${p.nama} (${p.spesialisasi})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _selectedPemanduId = v),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () async {
              final err = await widget.controller.tugaskanPemandu(
                sesiId: _selectedSesiId!,
                pemanduId: _selectedPemanduId!,
              );
              if (!context.mounted) return;
              tampilkanPesan(
                context,
                err ?? 'Pemandu berhasil ditugaskan!',
                error: err != null,
              );
            },
            child: const Text('Tugaskan Pemandu'),
          ),
        ],
        const Divider(height: 28),
        const Text(
          '2. Ulasan Wisatawan',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _reviewerCtrl,
          decoration: const InputDecoration(
            labelText: 'Nama Wisatawan',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        if (namaPakets.isNotEmpty) ...[
          DropdownButtonFormField<String>(
            initialValue: _selectedNamaPaket,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Paket yang Diulas',
              border: OutlineInputBorder(),
            ),
            items: namaPakets
                .map(
                  (nama) => DropdownMenuItem(
                    value: nama,
                    child: Text(nama, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _selectedNamaPaket = v),
          ),
          const SizedBox(height: 8),
        ],
        DropdownButtonFormField<int>(
          initialValue: _rating,
          decoration: const InputDecoration(
            labelText: 'Rating (1 - 5 Bintang)',
            border: OutlineInputBorder(),
          ),
          items: [5, 4, 3, 2, 1]
              .map((r) => DropdownMenuItem(value: r, child: Text('$r Bintang')))
              .toList(),
          onChanged: (v) => setState(() => _rating = v ?? 5),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _komentarCtrl,
          decoration: const InputDecoration(
            labelText: 'Komentar Pengalaman Tur',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton.tonal(
          onPressed: () async {
            final err = await widget.controller.tambahUlasan(
              namaWisatawan: _reviewerCtrl.text,
              namaPaket: _selectedNamaPaket ?? 'Paket Tur Desa Wisata',
              rating: _rating,
              komentar: _komentarCtrl.text,
            );
            if (!context.mounted) return;
            if (err != null) {
              tampilkanPesan(context, err, error: true);
            } else {
              _reviewerCtrl.clear();
              _komentarCtrl.clear();
              tampilkanPesan(context, 'Ulasan berhasil dikirim!');
            }
          },
          child: const Text('Kirim Ulasan'),
        ),
        const SizedBox(height: 12),
        ...widget.controller.ulasanList.map(
          (u) => Card(
            child: ListTile(
              leading: CircleAvatar(child: Text('${u.rating}★')),
              title: Text(u.namaWisatawan),
              subtitle: Text('${u.namaPaket}\n"${u.komentar}"'),
            ),
          ),
        ),
      ],
    );
  }
}
