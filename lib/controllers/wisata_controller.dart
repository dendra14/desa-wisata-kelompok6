import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/wisata_models.dart';

class WisataController extends ChangeNotifier {
  // jam bisa diganti di tes untuk mencoba tanggal tertentu
  WisataController({DateTime Function()? jam}) : _jam = jam ?? DateTime.now;

  // Angka aturan bisnis dikumpulkan di sini supaya mudah dicari dan diubah
  static const kuotaPerSesi = 20;
  static const persenBayarAnak = 50;
  static const minimalRombongan = 10;
  static const persenDiskonRombongan = 10;
  static const maksSesiPemanduPerHari = 2;

  static const _storageKey = 'desa_wisata_all_v1';

  final DateTime Function() _jam;
  DateTime get sekarang => _jam();

  final List<PaketTur> _paketList = [];
  final List<SesiTur> _sesiList = [];
  final List<Booking> _bookingList = [];
  final List<Pemandu> _pemanduList = [];
  final List<Ulasan> _ulasanList = [];
  int _counter = 0;

  List<PaketTur> get paketList => List.unmodifiable(_paketList);
  List<SesiTur> get sesiList => List.unmodifiable(_sesiList);
  List<Booking> get bookingList => List.unmodifiable(_bookingList);
  List<Pemandu> get pemanduList => List.unmodifiable(_pemanduList);
  List<Ulasan> get ulasanList => List.unmodifiable(_ulasanList);

  /// Sesi yang belum mulai, diurutkan dari yang paling dekat
  List<SesiTur> get sesiMendatang =>
      _urutkan(_sesiList.where((s) => !s.sudahMulai(sekarang)));

  /// Sesi yang jam mulainya sudah lewat
  List<SesiTur> get sesiLewat =>
      _urutkan(_sesiList.where((s) => s.sudahMulai(sekarang)));

  List<SesiTur> _urutkan(Iterable<SesiTur> sesi) =>
      sesi.toList()..sort((a, b) => a.waktuMulai.compareTo(b.waktuMulai));

  SesiTur? sesiById(String id) {
    for (final s in _sesiList) {
      if (s.id == id) return s;
    }
    return null;
  }

  String _genId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_counter++}';

  int _persenDari(int nilai, int persen) => (nilai * persen / 100).round();

  // ==================== PENYIMPANAN DATA ====================
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) {
      await resetSemuaData();
      return;
    }

    try {
      _bacaData(jsonDecode(raw) as Map<String, dynamic>);
      notifyListeners();
    } catch (_) {
      // Data tersimpan rusak: mulai lagi dari data contoh, jangan macet
      await resetSemuaData();
    }
  }

  void _bacaData(Map<String, dynamic> data) {
    _kosongkan();
    _paketList.addAll((data['paket'] as List).map((e) => PaketTur.fromJson(e)));
    _sesiList.addAll((data['sesi'] as List).map((e) => SesiTur.fromJson(e)));
    _bookingList.addAll(
      (data['booking'] as List).map((e) => Booking.fromJson(e)),
    );
    _pemanduList.addAll(
      (data['pemandu'] as List).map((e) => Pemandu.fromJson(e)),
    );
    _ulasanList.addAll((data['ulasan'] as List).map((e) => Ulasan.fromJson(e)));
  }

  Future<void> _simpan() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'paket': _paketList.map((e) => e.toJson()).toList(),
      'sesi': _sesiList.map((e) => e.toJson()).toList(),
      'booking': _bookingList.map((e) => e.toJson()).toList(),
      'pemandu': _pemanduList.map((e) => e.toJson()).toList(),
      'ulasan': _ulasanList.map((e) => e.toJson()).toList(),
    };
    await prefs.setString(_storageKey, jsonEncode(payload));
  }

  Future<void> resetSemuaData() async {
    _kosongkan();
    _isiDataAwal();
    await _simpan();
  }

  void _kosongkan() {
    _paketList.clear();
    _sesiList.clear();
    _bookingList.clear();
    _pemanduList.clear();
    _ulasanList.clear();
  }

  void _isiDataAwal() {
    const paket = PaketTur(
      id: 'pkt-1',
      namaPaket: 'Tur Subak & Sawah Terasering',
      hargaDewasa: 250000,
      durasiMenit: 120,
    );
    _paketList.add(paket);

    final hariIni = sekarang;
    SesiTur sesi(String id, int hariLagi, int jamMulai) => SesiTur(
      id: id,
      paketId: paket.id,
      namaPaket: paket.namaPaket,
      hargaDewasa: paket.hargaDewasa,
      tanggal: DateTime(hariIni.year, hariIni.month, hariIni.day + hariLagi),
      jamMulaiMenit: jamMulai * 60,
      jamSelesaiMenit: jamMulai * 60 + paket.durasiMenit,
    );

    _sesiList.addAll([
      // Empat sesi di hari yang sama untuk mencoba aturan pemandu
      sesi('sesi-1', 4, 8), // 08:00 - 10:00
      sesi('sesi-2', 4, 9), // 09:00 - 11:00, bertumpuk dengan sesi-1
      sesi('sesi-3', 4, 13), // 13:00 - 15:00
      sesi('sesi-4', 4, 16), // 16:00 - 18:00
      // Satu sesi besok untuk mencoba refund 50%
      sesi('sesi-5', 1, 9),
    ]);

    _pemanduList.addAll(const [
      Pemandu(id: 'pmd-1', nama: 'Bli Wayan', spesialisasi: 'Budaya & Sejarah'),
      Pemandu(
        id: 'pmd-2',
        nama: 'Mbok Luh',
        spesialisasi: 'Kuliner & Kerajinan',
      ),
    ]);
  }

  // ==================== MODUL 1: PAKET & SESI ====================
  // Semua fungsi aksi mengembalikan null kalau berhasil,
  // atau pesan alasan kalau ditolak.

  Future<String?> tambahPaket({
    required String namaPaket,
    required int hargaDewasa,
    required int durasiMenit,
  }) async {
    final nama = namaPaket.trim();
    if (nama.isEmpty) return 'Nama paket wajib diisi';
    if (hargaDewasa <= 0) return 'Harga paket harus lebih dari 0';
    if (durasiMenit <= 0) return 'Durasi paket harus lebih dari 0 menit';
    if (_paketList.any((p) => _namaSama(p.namaPaket, nama))) {
      return 'Paket "$nama" sudah ada';
    }

    _paketList.add(
      PaketTur(
        id: _genId('pkt'),
        namaPaket: nama,
        hargaDewasa: hargaDewasa,
        durasiMenit: durasiMenit,
      ),
    );
    await _simpan();
    return null;
  }

  Future<String?> hapusPaket(String paketId) async {
    if (_sesiList.any((s) => s.paketId == paketId)) {
      return 'Paket tidak bisa dihapus karena sudah punya sesi';
    }
    _paketList.removeWhere((p) => p.id == paketId);
    await _simpan();
    return null;
  }

  Future<String?> tambahSesi({
    required PaketTur paket,
    required DateTime tanggal,
    required int jamMulai,
    required int menitMulai,
  }) async {
    final mulai = (jamMulai * 60) + menitMulai;
    final selesai = mulai + paket.durasiMenit;
    // Sesi harus selesai di hari yang sama supaya cek bentrok pemandu benar
    if (selesai > 24 * 60) {
      return 'Sesi ditolak! Durasi ${paket.durasiMenit} menit melewati tengah malam.';
    }

    final sesi = SesiTur(
      id: _genId('sesi'),
      paketId: paket.id,
      namaPaket: paket.namaPaket,
      hargaDewasa: paket.hargaDewasa,
      tanggal: tanggal,
      jamMulaiMenit: mulai,
      jamSelesaiMenit: selesai,
      kuotaMaks: kuotaPerSesi,
      sisaKuota: kuotaPerSesi,
    );
    if (sesi.sudahMulai(sekarang)) {
      return 'Sesi ditolak! Tanggal dan jam mulainya sudah lewat.';
    }
    _sesiList.add(sesi);
    await _simpan();
    return null;
  }

  Future<String?> hapusSesi(String sesiId) async {
    if (_bookingList.any((b) => b.sesiId == sesiId)) {
      return 'Sesi tidak bisa dihapus karena sudah punya booking';
    }
    _sesiList.removeWhere((s) => s.id == sesiId);
    await _simpan();
    return null;
  }

  bool _namaSama(String a, String b) => a.toLowerCase() == b.toLowerCase();

  // ==================== MODUL 2: BOOKING & REFUND ====================

  /// Anak di bawah 12 tahun membayar 50%.
  /// Rombongan 10 orang atau lebih (anak ikut dihitung) mendapat diskon 10%.
  RincianHarga hitungHarga({
    required int hargaDewasa,
    required int dewasa,
    required int anak,
  }) {
    if (dewasa < 0 || anak < 0) {
      return const RincianHarga(biayaDewasa: 0, biayaAnak: 0, diskon: 0);
    }
    final biayaDewasa = dewasa * hargaDewasa;
    final biayaAnak = _persenDari(anak * hargaDewasa, persenBayarAnak);
    final dapatDiskon = dewasa + anak >= minimalRombongan;
    return RincianHarga(
      biayaDewasa: biayaDewasa,
      biayaAnak: biayaAnak,
      diskon: dapatDiskon
          ? _persenDari(biayaDewasa + biayaAnak, persenDiskonRombongan)
          : 0,
    );
  }

  Future<String?> buatBooking({
    required String sesiId,
    required String namaPemesan,
    required int dewasa,
    required int anak,
  }) async {
    if (namaPemesan.trim().isEmpty) return 'Nama pemesan wajib diisi';
    if (dewasa < 0 || anak < 0) return 'Jumlah peserta tidak boleh minus';
    final totalOrang = dewasa + anak;
    if (totalOrang <= 0) return 'Minimal pesan untuk 1 orang';

    final idx = _sesiList.indexWhere((s) => s.id == sesiId);
    if (idx == -1) return 'Sesi tur tidak ditemukan';

    final sesi = _sesiList[idx];
    if (sesi.sudahMulai(sekarang)) {
      return 'Booking ditolak! Sesi ${sesi.labelTanggal} sudah lewat.';
    }
    if (totalOrang > sesi.sisaKuota) {
      return 'Booking ditolak! Sisa kuota sesi ini tinggal ${sesi.sisaKuota} orang.';
    }

    final harga = hitungHarga(
      hargaDewasa: sesi.hargaDewasa,
      dewasa: dewasa,
      anak: anak,
    );
    _bookingList.insert(
      0,
      Booking(
        id: _genId('bkg'),
        sesiId: sesi.id,
        namaPaket: sesi.namaPaket,
        namaPemesan: namaPemesan.trim(),
        jumlahDewasa: dewasa,
        jumlahAnak: anak,
        totalBayar: harga.total,
      ),
    );

    _sesiList[idx] = sesi.copyWith(sisaKuota: sesi.sisaKuota - totalOrang);
    await _simpan();
    return null;
  }

  /// Aturan refund: 3 hari atau lebih sebelum tur 100%, 1-2 hari 50%, hari H 0%
  int hitungPersenRefund(int hariSebelumTur) {
    if (hariSebelumTur >= 3) return 100;
    if (hariSebelumTur >= 1) return 50;
    return 0;
  }

  int hitungNominalRefund(int totalBayar, int persen) =>
      _persenDari(totalBayar, persen);

  /// Selisih hari dari hari ini ke tanggal tur milik booking
  int hariSebelumTur(Booking booking) =>
      sesiById(booking.sesiId)?.hariMenujuTur(sekarang) ?? 0;

  Future<String?> batalkanBooking(String bookingId) async {
    final idx = _bookingList.indexWhere((b) => b.id == bookingId);
    if (idx == -1) return 'Booking tidak ditemukan';
    final item = _bookingList[idx];
    if (item.status == 'BATAL') return 'Booking ini sudah dibatalkan';

    final hari = hariSebelumTur(item);
    if (hari < 0) return 'Tur sudah selesai, booking tidak bisa dibatalkan';

    final persen = hitungPersenRefund(hari);
    _bookingList[idx] = item.copyWith(
      status: 'BATAL',
      persenRefund: persen,
      nominalRefund: hitungNominalRefund(item.totalBayar, persen),
    );

    // Kursi yang batal dikembalikan ke kuota sesi
    final sesiIdx = _sesiList.indexWhere((s) => s.id == item.sesiId);
    if (sesiIdx != -1) {
      final sesi = _sesiList[sesiIdx];
      final kuotaKembali = (sesi.sisaKuota + item.totalPeserta).clamp(
        0,
        sesi.kuotaMaks,
      );
      _sesiList[sesiIdx] = sesi.copyWith(sisaKuota: kuotaKembali);
    }

    await _simpan();
    return null;
  }

  // ==================== MODUL 3: PEMANDU & ULASAN ====================

  Future<String?> tambahPemandu(String nama, String spesialisasi) async {
    final namaBersih = nama.trim();
    if (namaBersih.isEmpty) return 'Nama pemandu wajib diisi';
    if (_pemanduList.any((p) => _namaSama(p.nama, namaBersih))) {
      return 'Pemandu "$namaBersih" sudah terdaftar';
    }
    _pemanduList.add(
      Pemandu(
        id: _genId('pmd'),
        nama: namaBersih,
        spesialisasi: spesialisasi.trim(),
      ),
    );
    await _simpan();
    return null;
  }

  String namaPemanduById(String? id) {
    for (final p in _pemanduList) {
      if (p.id == id) return p.nama;
    }
    return 'Belum ada pemandu';
  }

  /// Sesi mendatang milik satu pemandu
  List<SesiTur> jadwalPemandu(String pemanduId) =>
      sesiMendatang.where((s) => s.pemanduId == pemanduId).toList();

  /// Satu pemandu maksimal 2 sesi per hari, dan jamnya tidak boleh bertumpuk
  Future<String?> tugaskanPemandu({
    required String sesiId,
    required String pemanduId,
  }) async {
    final targetIdx = _sesiList.indexWhere((s) => s.id == sesiId);
    if (targetIdx == -1) return 'Sesi tidak ditemukan';
    final target = _sesiList[targetIdx];

    final sesiPemanduHariItu = _sesiList.where((s) {
      final tanggalSama =
          s.tanggal.year == target.tanggal.year &&
          s.tanggal.month == target.tanggal.month &&
          s.tanggal.day == target.tanggal.day;
      return s.pemanduId == pemanduId && tanggalSama && s.id != target.id;
    }).toList();

    if (sesiPemanduHariItu.length >= maksSesiPemanduPerHari) {
      return 'Ditolak! Pemandu sudah memegang maksimal $maksSesiPemanduPerHari sesi di tanggal ini.';
    }

    for (final s in sesiPemanduHariItu) {
      // Bertumpuk kalau masing-masing mulai sebelum yang lain selesai
      final bertumpuk =
          target.jamMulaiMenit < s.jamSelesaiMenit &&
          s.jamMulaiMenit < target.jamSelesaiMenit;
      if (bertumpuk) {
        return 'Ditolak! Jam bertumpuk dengan sesi "${s.namaPaket}" (${s.labelJam}).';
      }
    }

    _sesiList[targetIdx] = target.copyWith(pemanduId: pemanduId);
    await _simpan();
    return null;
  }

  Future<void> lepasPemandu(String sesiId) async {
    final idx = _sesiList.indexWhere((s) => s.id == sesiId);
    if (idx == -1) return;
    _sesiList[idx] = _sesiList[idx].copyWith(clearPemandu: true);
    await _simpan();
  }

  Future<String?> tambahUlasan({
    required String namaWisatawan,
    required String namaPaket,
    required int rating,
    required String komentar,
  }) async {
    if (namaWisatawan.trim().isEmpty) return 'Nama wisatawan wajib diisi';
    if (rating < 1 || rating > 5) return 'Rating harus 1 sampai 5 bintang';
    _ulasanList.insert(
      0,
      Ulasan(
        id: _genId('uls'),
        namaWisatawan: namaWisatawan.trim(),
        namaPaket: namaPaket,
        rating: rating,
        komentar: komentar.trim(),
      ),
    );
    await _simpan();
    return null;
  }

  /// Rata-rata bintang semua ulasan, 0 kalau belum ada ulasan
  double get rataRating {
    if (_ulasanList.isEmpty) return 0;
    final jumlah = _ulasanList.fold(0, (total, u) => total + u.rating);
    return jumlah / _ulasanList.length;
  }
}
