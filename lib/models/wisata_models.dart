import '../utils/format.dart';

class PaketTur {
  const PaketTur({
    required this.id,
    required this.namaPaket,
    required this.hargaDewasa,
    required this.durasiMenit,
  });

  final String id;
  final String namaPaket;
  final int hargaDewasa;
  final int durasiMenit;

  Map<String, dynamic> toJson() => {
    'id': id,
    'namaPaket': namaPaket,
    'hargaDewasa': hargaDewasa,
    'durasiMenit': durasiMenit,
  };

  factory PaketTur.fromJson(Map<String, dynamic> json) => PaketTur(
    id: json['id'] as String,
    namaPaket: json['namaPaket'] as String,
    hargaDewasa: json['hargaDewasa'] as int,
    durasiMenit: json['durasiMenit'] as int,
  );
}

class SesiTur {
  const SesiTur({
    required this.id,
    required this.paketId,
    required this.namaPaket,
    required this.hargaDewasa,
    required this.tanggal,
    required this.jamMulaiMenit,
    required this.jamSelesaiMenit,
    this.kuotaMaks = 20,
    this.sisaKuota = 20,
    this.pemanduId,
  });

  final String id;
  final String paketId;
  final String namaPaket;
  final int hargaDewasa;
  final DateTime tanggal;
  final int
  jamMulaiMenit; // disimpan dalam menit dari 00:00 (misal 08:00 = 480)
  final int jamSelesaiMenit;
  final int kuotaMaks;
  final int sisaKuota;
  final String? pemanduId;

  String get labelJam =>
      '${formatJam(jamMulaiMenit)} - ${formatJam(jamSelesaiMenit)}';
  String get labelTanggal => formatTanggal(tanggal);
  String get labelTanggalJam => '${formatTanggalPendek(tanggal)} • $labelJam';

  // Tanggal sesi digabung dengan jam mulainya
  DateTime get waktuMulai => DateTime(
    tanggal.year,
    tanggal.month,
    tanggal.day,
    jamMulaiMenit ~/ 60,
    jamMulaiMenit % 60,
  );

  // Selisih tanggal kalender, jamnya diabaikan. Hari H = 0, besok = 1.
  // Pakai UTC supaya setiap hari pasti dihitung 24 jam.
  int hariMenujuTur(DateTime sekarang) =>
      DateTime.utc(tanggal.year, tanggal.month, tanggal.day)
          .difference(DateTime.utc(sekarang.year, sekarang.month, sekarang.day))
          .inDays;

  bool sudahMulai(DateTime sekarang) => !waktuMulai.isAfter(sekarang);

  SesiTur copyWith({
    int? sisaKuota,
    String? pemanduId,
    bool clearPemandu = false,
  }) {
    return SesiTur(
      id: id,
      paketId: paketId,
      namaPaket: namaPaket,
      hargaDewasa: hargaDewasa,
      tanggal: tanggal,
      jamMulaiMenit: jamMulaiMenit,
      jamSelesaiMenit: jamSelesaiMenit,
      kuotaMaks: kuotaMaks,
      sisaKuota: sisaKuota ?? this.sisaKuota,
      pemanduId: clearPemandu ? null : (pemanduId ?? this.pemanduId),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'paketId': paketId,
    'namaPaket': namaPaket,
    'hargaDewasa': hargaDewasa,
    'tanggal': tanggal.toIso8601String(),
    'jamMulaiMenit': jamMulaiMenit,
    'jamSelesaiMenit': jamSelesaiMenit,
    'kuotaMaks': kuotaMaks,
    'sisaKuota': sisaKuota,
    'pemanduId': pemanduId,
  };

  factory SesiTur.fromJson(Map<String, dynamic> json) => SesiTur(
    id: json['id'] as String,
    paketId: json['paketId'] as String,
    namaPaket: json['namaPaket'] as String,
    hargaDewasa: json['hargaDewasa'] as int,
    tanggal: DateTime.parse(json['tanggal'] as String),
    jamMulaiMenit: json['jamMulaiMenit'] as int,
    jamSelesaiMenit: json['jamSelesaiMenit'] as int,
    kuotaMaks: (json['kuotaMaks'] as int?) ?? 20,
    sisaKuota: (json['sisaKuota'] as int?) ?? 20,
    pemanduId: json['pemanduId'] as String?,
  );
}

class RincianHarga {
  const RincianHarga({
    required this.biayaDewasa,
    required this.biayaAnak,
    required this.diskon,
  });

  final int biayaDewasa;
  final int biayaAnak;
  final int diskon;

  int get total => biayaDewasa + biayaAnak - diskon;
}

class Booking {
  const Booking({
    required this.id,
    required this.sesiId,
    required this.namaPaket,
    required this.namaPemesan,
    required this.jumlahDewasa,
    required this.jumlahAnak,
    required this.totalBayar,
    this.status = 'AKTIF',
    this.persenRefund = 0,
    this.nominalRefund = 0,
  });

  final String id;
  final String sesiId;
  final String namaPaket;
  final String namaPemesan;
  final int jumlahDewasa;
  final int jumlahAnak;
  final int totalBayar;
  final String status;
  final int persenRefund;
  final int nominalRefund;

  int get totalPeserta => jumlahDewasa + jumlahAnak;

  Booking copyWith({String? status, int? persenRefund, int? nominalRefund}) {
    return Booking(
      id: id,
      sesiId: sesiId,
      namaPaket: namaPaket,
      namaPemesan: namaPemesan,
      jumlahDewasa: jumlahDewasa,
      jumlahAnak: jumlahAnak,
      totalBayar: totalBayar,
      status: status ?? this.status,
      persenRefund: persenRefund ?? this.persenRefund,
      nominalRefund: nominalRefund ?? this.nominalRefund,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'sesiId': sesiId,
    'namaPaket': namaPaket,
    'namaPemesan': namaPemesan,
    'jumlahDewasa': jumlahDewasa,
    'jumlahAnak': jumlahAnak,
    'totalBayar': totalBayar,
    'status': status,
    'persenRefund': persenRefund,
    'nominalRefund': nominalRefund,
  };

  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
    id: json['id'] as String,
    sesiId: json['sesiId'] as String,
    namaPaket: json['namaPaket'] as String,
    namaPemesan: json['namaPemesan'] as String,
    jumlahDewasa: json['jumlahDewasa'] as int,
    jumlahAnak: json['jumlahAnak'] as int,
    totalBayar: json['totalBayar'] as int,
    status: (json['status'] as String?) ?? 'AKTIF',
    persenRefund: (json['persenRefund'] as int?) ?? 0,
    nominalRefund: (json['nominalRefund'] as int?) ?? 0,
  );
}

class Pemandu {
  const Pemandu({
    required this.id,
    required this.nama,
    required this.spesialisasi,
  });

  final String id;
  final String nama;
  final String spesialisasi;

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'spesialisasi': spesialisasi,
  };

  factory Pemandu.fromJson(Map<String, dynamic> json) => Pemandu(
    id: json['id'] as String,
    nama: json['nama'] as String,
    spesialisasi: json['spesialisasi'] as String,
  );
}

class Ulasan {
  const Ulasan({
    required this.id,
    required this.namaWisatawan,
    required this.namaPaket,
    required this.rating,
    required this.komentar,
  });

  final String id;
  final String namaWisatawan;
  final String namaPaket;
  final int rating;
  final String komentar;

  Map<String, dynamic> toJson() => {
    'id': id,
    'namaWisatawan': namaWisatawan,
    'namaPaket': namaPaket,
    'rating': rating,
    'komentar': komentar,
  };

  factory Ulasan.fromJson(Map<String, dynamic> json) => Ulasan(
    id: json['id'] as String,
    namaWisatawan: json['namaWisatawan'] as String,
    namaPaket: json['namaPaket'] as String,
    rating: json['rating'] as int,
    komentar: json['komentar'] as String,
  );
}
