import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/wisata_models.dart';

class WisataController extends ChangeNotifier {
  static const _storageKey = 'desa_wisata_all_v1';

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

  String _genId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_counter++}';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) {
      _isiDataAwal();
      await _simpan();
      return;
    }

    final data = jsonDecode(raw) as Map<String, dynamic>;
    _paketList
      ..clear()
      ..addAll((data['paket'] as List).map((e) => PaketTur.fromJson(e)));
    _sesiList
      ..clear()
      ..addAll((data['sesi'] as List).map((e) => SesiTur.fromJson(e)));
    _bookingList
      ..clear()
      ..addAll((data['booking'] as List).map((e) => Booking.fromJson(e)));
    _pemanduList
      ..clear()
      ..addAll((data['pemandu'] as List).map((e) => Pemandu.fromJson(e)));
    _ulasanList
      ..clear()
      ..addAll((data['ulasan'] as List).map((e) => Ulasan.fromJson(e)));
    notifyListeners();
  }

  void _isiDataAwal() {
    final besok = DateTime.now().add(const Duration(days: 4));
    const paket1 = PaketTur(
      id: 'pkt-1',
      namaPaket: 'Tur Subak & Sawah Terasering',
      hargaDewasa: 250000,
      durasiMenit: 120,
    );
    _paketList.add(paket1);

    // 3 sesi di hari yang sama untuk memudahkan uji jadwal pemandu
    _sesiList.addAll([
      SesiTur(
        id: 'sesi-1',
        paketId: paket1.id,
        namaPaket: paket1.namaPaket,
        hargaDewasa: paket1.hargaDewasa,
        tanggal: besok,
        jamMulaiMenit: 8 * 60, // 08:00 - 10:00
        jamSelesaiMenit: 10 * 60,
      ),
      SesiTur(
        id: 'sesi-2',
        paketId: paket1.id,
        namaPaket: paket1.namaPaket,
        hargaDewasa: paket1.hargaDewasa,
        tanggal: besok,
        jamMulaiMenit: 9 * 60, // 09:00 - 11:00 (bentrok dengan sesi 1!)
        jamSelesaiMenit: 11 * 60,
      ),
      SesiTur(
        id: 'sesi-3',
        paketId: paket1.id,
        namaPaket: paket1.namaPaket,
        hargaDewasa: paket1.hargaDewasa,
        tanggal: besok,
        jamMulaiMenit: 13 * 60, // 13:00 - 15:00 (aman)
        jamSelesaiMenit: 15 * 60,
      ),
      SesiTur(
        id: 'sesi-4',
        paketId: paket1.id,
        namaPaket: paket1.namaPaket,
        hargaDewasa: paket1.hargaDewasa,
        tanggal: besok,
        jamMulaiMenit: 16 * 60, // 16:00 - 18:00 (sesi ke-3 dalam 1 hari)
        jamSelesaiMenit: 18 * 60,
      ),
    ]);

    _pemanduList.addAll([
      const Pemandu(
        id: 'pmd-1',
        nama: 'Bli Wayan',
        spesialisasi: 'Budaya & Sejarah',
      ),
      const Pemandu(
        id: 'pmd-2',
        nama: 'Mbok Luh',
        spesialisasi: 'Kuliner & Kerajinan',
      ),
    ]);
  }

  Future<void> resetSemuaData() async {
    _paketList.clear();
    _sesiList.clear();
    _bookingList.clear();
    _pemanduList.clear();
    _ulasanList.clear();
    _isiDataAwal();
    await _simpan();
  }

  // ==================== MODUL 1: PAKET & SESI ====================
  Future<String?> tambahPaket({
    required String namaPaket,
    required int hargaDewasa,
    required int durasiMenit,
  }) async {
    if (namaPaket.trim().isEmpty) return 'Nama paket wajib diisi';
    if (hargaDewasa <= 0) return 'Harga paket harus lebih dari 0';
    if (durasiMenit <= 0) return 'Durasi paket harus lebih dari 0 menit';

    _paketList.add(
      PaketTur(
        id: _genId('pkt'),
        namaPaket: namaPaket.trim(),
        hargaDewasa: hargaDewasa,
        durasiMenit: durasiMenit,
      ),
    );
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
    _sesiList.add(
      SesiTur(
        id: _genId('sesi'),
        paketId: paket.id,
        namaPaket: paket.namaPaket,
        hargaDewasa: paket.hargaDewasa,
        tanggal: tanggal,
        jamMulaiMenit: mulai,
        jamSelesaiMenit: selesai,
        kuotaMaks: 20,
        sisaKuota: 20,
      ),
    );
    await _simpan();
    return null;
  }

  // ==================== MODUL 2: BOOKING & REFUND ====================
  int hitungTotalBayar({
    required int hargaDewasa,
    required int dewasa,
    required int anak,
  }) {
    final totalOrang = dewasa + anak;
    if (dewasa < 0 || anak < 0 || totalOrang <= 0) return 0;
    final subtotal =
        (dewasa * hargaDewasa) + (anak * (hargaDewasa * 0.5)).round();
    return totalOrang >= 10 ? (subtotal * 0.9).round() : subtotal;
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
    if (!sesi.waktuMulai.isAfter(DateTime.now())) {
      return 'Booking ditolak! Sesi tanggal ${sesi.labelTanggal} sudah lewat.';
    }
    if (totalOrang > sesi.sisaKuota) {
      return 'Booking ditolak! Sisa kuota sesi ini tinggal ${sesi.sisaKuota} orang.';
    }

    final totalBayar = hitungTotalBayar(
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
        totalBayar: totalBayar,
      ),
    );

    _sesiList[idx] = sesi.copyWith(sisaKuota: sesi.sisaKuota - totalOrang);
    await _simpan();
    return null;
  }

  Future<void> batalkanBooking(String bookingId, int hariSebelumTur) async {
    final idx = _bookingList.indexWhere((b) => b.id == bookingId);
    if (idx == -1) return;
    final item = _bookingList[idx];
    if (item.status == 'BATAL') return;

    int persen = 0;
    if (hariSebelumTur >= 3) {
      persen = 100;
    } else if (hariSebelumTur >= 1) {
      persen = 50;
    }

    final nominal = ((item.totalBayar * persen) / 100).round();
    _bookingList[idx] = item.copyWith(
      status: 'BATAL',
      persenRefund: persen,
      nominalRefund: nominal,
    );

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
  }

  // ==================== MODUL 3: PEMANDU & ULASAN ====================
  Future<void> tambahPemandu(String nama, String spesialisasi) async {
    _pemanduList.add(
      Pemandu(
        id: _genId('pmd'),
        nama: nama.trim(),
        spesialisasi: spesialisasi.trim(),
      ),
    );
    await _simpan();
  }

  String namaPemanduById(String? id) {
    if (id == null) return 'Belum ada pemandu';
    for (final p in _pemanduList) {
      if (p.id == id) return p.nama;
    }
    return 'Belum ada pemandu';
  }

  /// Aturan Modul 3:
  /// - Satu pemandu maksimal 2 sesi per hari
  /// - Jam sesi tidak boleh bertumpuk (overlap)
  Future<String?> tugaskanPemandu({
    required String sesiId,
    required String pemanduId,
  }) async {
    final targetIdx = _sesiList.indexWhere((s) => s.id == sesiId);
    if (targetIdx == -1) return 'Sesi tidak ditemukan';
    final target = _sesiList[targetIdx];

    final sesiPemanduHariIni = _sesiList.where((s) {
      final tanggalSama =
          s.tanggal.year == target.tanggal.year &&
          s.tanggal.month == target.tanggal.month &&
          s.tanggal.day == target.tanggal.day;
      return s.pemanduId == pemanduId && tanggalSama && s.id != target.id;
    }).toList();

    if (sesiPemanduHariIni.length >= 2) {
      return 'Ditolak! Pemandu sudah memegang maksimal 2 sesi di tanggal ini.';
    }

    for (final s in sesiPemanduHariIni) {
      final bentrok =
          target.jamMulaiMenit < s.jamSelesaiMenit &&
          s.jamMulaiMenit < target.jamSelesaiMenit;
      if (bentrok) {
        return 'Ditolak! Jam bertumpuk dengan sesi "${s.namaPaket}" (${s.labelJam}).';
      }
    }

    _sesiList[targetIdx] = target.copyWith(pemanduId: pemanduId);
    await _simpan();
    return null;
  }

  Future<String?> tambahUlasan({
    required String namaWisatawan,
    required String namaPaket,
    required int rating,
    required String komentar,
  }) async {
    if (namaWisatawan.trim().isEmpty) return 'Nama wisatawan wajib diisi';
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
}
