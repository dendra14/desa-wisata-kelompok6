import 'package:desa_wisata_app/controllers/wisata_controller.dart';
import 'package:desa_wisata_app/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late WisataController controller;
  late DateTime sekarang;

  // Data awal: 1 paket Rp250.000, 2 pemandu, dan 5 sesi.
  // "Hari ini" di tes adalah Senin 4/1/2027 jam 07:00, jadi:
  // - sesi-1 sampai sesi-4 tanggal 8/1/2027 (08-10, 09-11, 13-15, 16-18)
  // - sesi-5 besok, 5/1/2027 (09-11)
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sekarang = DateTime(2027, 1, 4, 7);
    controller = WisataController(jam: () => sekarang);
    await controller.load();
  });

  int sisaKuota(String id) =>
      controller.sesiList.firstWhere((s) => s.id == id).sisaKuota;

  Future<String?> booking(int dewasa, {int anak = 0, String sesi = 'sesi-1'}) =>
      controller.buatBooking(
        sesiId: sesi,
        namaPemesan: 'Budi',
        dewasa: dewasa,
        anak: anak,
      );

  group('Contoh uji dari soal', () {
    test('4 dewasa, paket Rp250.000: Rp1.000.000', () async {
      expect(await booking(4), isNull);
      expect(controller.bookingList.first.totalBayar, 1000000);
    });

    test('10 dewasa, paket Rp250.000: Rp2.250.000', () async {
      expect(await booking(10), isNull);
      expect(controller.bookingList.first.totalBayar, 2250000);
    });

    test('sisa kuota 5, booking 6 orang: ditolak', () async {
      await booking(15);
      expect(sisaKuota('sesi-1'), 5);

      expect(await booking(6), contains('ditolak'));
      expect(sisaKuota('sesi-1'), 5);
      expect(controller.bookingList.length, 1);
    });
  });

  group('Harga', () {
    int total(int dewasa, int anak) => controller
        .hitungHarga(hargaDewasa: 250000, dewasa: dewasa, anak: anak)
        .total;

    test('anak di bawah 12 tahun membayar 50%', () {
      expect(total(2, 2), 750000);
      expect(total(0, 1), 125000);
    });

    test('9 orang belum dapat diskon', () => expect(total(9, 0), 2250000));

    test('anak ikut dihitung untuk rombongan 10 orang', () {
      // (8 x 250.000 + 2 x 125.000) x 90%
      expect(total(8, 2), 2025000);
    });

    test('rincian memisahkan dewasa, anak, dan diskon', () {
      final harga = controller.hitungHarga(
        hargaDewasa: 250000,
        dewasa: 8,
        anak: 2,
      );
      expect(harga.biayaDewasa, 2000000);
      expect(harga.biayaAnak, 250000);
      expect(harga.diskon, 225000);
    });
  });

  group('Kuota', () {
    test('sesi baru punya kuota 20', () async {
      final err = await controller.tambahSesi(
        paket: controller.paketList.first,
        tanggal: sekarang.add(const Duration(days: 4)),
        jamMulai: 10,
        menitMulai: 0,
      );
      expect(err, isNull);
      expect(controller.sesiList.last.kuotaMaks, 20);
      expect(controller.sesiList.last.sisaKuota, 20);
    });

    test('20 orang diterima, 21 orang ditolak', () async {
      expect(await booking(21), isNotNull);
      expect(await booking(20), isNull);
      expect(sisaKuota('sesi-1'), 0);
      expect(await booking(1), isNotNull);
    });

    test('kuota tiap sesi terpisah', () async {
      await booking(20);
      expect(sisaKuota('sesi-2'), 20);
    });
  });

  group('Booking ditolak', () {
    test('nama kosong', () async {
      final err = await controller.buatBooking(
        sesiId: 'sesi-1',
        namaPemesan: '  ',
        dewasa: 1,
        anak: 0,
      );
      expect(err, isNotNull);
    });

    test('0 orang', () async => expect(await booking(0), isNotNull));

    test('jumlah minus, walau totalnya masih positif', () async {
      expect(await booking(5, anak: -3), isNotNull);
      expect(await booking(-1, anak: 4), isNotNull);
      expect(controller.bookingList, isEmpty);
      expect(sisaKuota('sesi-1'), 20);
    });

    test('sesi yang sudah lewat', () async {
      sekarang = DateTime(2027, 1, 8, 7, 59);
      expect(await booking(1), isNull);
      sekarang = DateTime(2027, 1, 8, 8);
      expect(await booking(1), contains('sudah lewat'));
    });
  });

  group('Refund', () {
    // hari sebelum tur: persen refund
    const aturan = {4: 100, 3: 100, 2: 50, 1: 50, 0: 0};

    aturan.forEach((hari, persen) {
      test('batal $hari hari sebelum tur: $persen%', () async {
        await booking(4);
        sekarang = DateTime(2027, 1, 8 - hari, 12);
        final id = controller.bookingList.first.id;
        expect(await controller.batalkanBooking(id), isNull);

        final hasil = controller.bookingList.first;
        expect(hasil.status, 'BATAL');
        expect(hasil.persenRefund, persen);
        expect(hasil.nominalRefund, 1000000 * persen ~/ 100);
        expect(sisaKuota('sesi-1'), 20);
      });
    });

    test('tur yang sudah selesai tidak bisa dibatalkan', () async {
      await booking(4);
      sekarang = DateTime(2027, 1, 9);
      final id = controller.bookingList.first.id;
      expect(await controller.batalkanBooking(id), contains('sudah selesai'));
      expect(controller.bookingList.first.status, 'AKTIF');
    });

    test('dihitung per tanggal, jam pembatalan tidak berpengaruh', () {
      final sesi = controller.sesiList.first; // 8/1/2027 jam 08:00
      expect(sesi.hariMenujuTur(DateTime(2027, 1, 5, 23, 59)), 3);
      expect(sesi.hariMenujuTur(DateTime(2027, 1, 6)), 2);
      expect(sesi.hariMenujuTur(DateTime(2027, 1, 7, 23, 59)), 1);
      expect(sesi.hariMenujuTur(DateTime(2027, 1, 8)), 0);
    });

    test('batal dua kali tidak menambah kuota dua kali', () async {
      await booking(4);
      await booking(6);
      final id = controller.bookingList.last.id;
      expect(await controller.batalkanBooking(id), isNull);
      sekarang = DateTime(2027, 1, 8, 7);
      expect(await controller.batalkanBooking(id), isNotNull);

      expect(controller.bookingList.last.persenRefund, 100);
      expect(sisaKuota('sesi-1'), 14);
    });
  });

  group('Pemandu', () {
    Future<String?> tugaskan(String sesi, [String pemandu = 'pmd-1']) =>
        controller.tugaskanPemandu(sesiId: sesi, pemanduId: pemandu);

    test('jam bertumpuk ditolak', () async {
      expect(await tugaskan('sesi-1'), isNull);
      expect(await tugaskan('sesi-2'), contains('bertumpuk'));
      expect(await tugaskan('sesi-2', 'pmd-2'), isNull);
    });

    test('maksimal 2 sesi per hari', () async {
      expect(await tugaskan('sesi-1'), isNull);
      expect(await tugaskan('sesi-3'), isNull);
      expect(await tugaskan('sesi-4'), contains('maksimal 2 sesi'));
    });

    test('hari lain dihitung terpisah', () async {
      await tugaskan('sesi-1');
      await tugaskan('sesi-3');
      await controller.tambahSesi(
        paket: controller.paketList.first,
        tanggal: sekarang.add(const Duration(days: 9)),
        jamMulai: 8,
        menitMulai: 0,
      );
      expect(await tugaskan(controller.sesiList.last.id), isNull);
    });

    test('sesi yang bersambungan tidak dianggap bertumpuk', () async {
      await controller.tambahSesi(
        paket: controller.paketList.first,
        tanggal: controller.sesiList.first.tanggal,
        jamMulai: 10, // tepat setelah sesi 08:00 - 10:00
        menitMulai: 0,
      );
      expect(await tugaskan('sesi-1'), isNull);
      expect(await tugaskan(controller.sesiList.last.id), isNull);
    });

    test('dilepas dari sesi, lalu bisa ditugaskan ke sesi lain', () async {
      await tugaskan('sesi-1');
      expect(await tugaskan('sesi-2'), contains('bertumpuk'));
      await controller.lepasPemandu('sesi-1');
      expect(controller.sesiById('sesi-1')!.pemanduId, isNull);
      expect(await tugaskan('sesi-2'), isNull);
    });

    test('jadwal berisi sesi miliknya, urut dari yang terdekat', () async {
      await tugaskan('sesi-3');
      await tugaskan('sesi-1');
      await tugaskan('sesi-5');
      await tugaskan('sesi-4', 'pmd-2');
      expect(controller.jadwalPemandu('pmd-1').map((s) => s.id), [
        'sesi-5',
        'sesi-1',
        'sesi-3',
      ]);
    });

    test('pemandu baru butuh nama yang belum terdaftar', () async {
      expect(await controller.tambahPemandu(' ', 'Alam'), isNotNull);
      expect(await controller.tambahPemandu('bli wayan', 'Alam'), isNotNull);
      expect(await controller.tambahPemandu('Kadek Ayu', 'Alam'), isNull);
      expect(controller.pemanduList.last.nama, 'Kadek Ayu');
    });
  });

  group('Paket, sesi, dan ulasan', () {
    test('paket tidak valid ditolak', () async {
      Future<String?> tambah(String nama, int harga, int durasi) =>
          controller.tambahPaket(
            namaPaket: nama,
            hargaDewasa: harga,
            durasiMenit: durasi,
          );

      expect(await tambah(' ', 1000, 60), isNotNull);
      expect(await tambah('Tur', 0, 60), isNotNull);
      expect(await tambah('Tur', -1000, 60), isNotNull);
      expect(await tambah('Tur', 1000, 0), isNotNull);
      expect(controller.paketList.length, 1);
      expect(await tambah('Tur', 1000, 60), isNull);
      expect(await tambah(' TUR ', 1000, 60), contains('sudah ada'));
      expect(controller.paketList.length, 2);
    });

    test('paket yang punya sesi tidak bisa dihapus', () async {
      expect(await controller.hapusPaket('pkt-1'), isNotNull);
      for (final s in controller.sesiList) {
        expect(await controller.hapusSesi(s.id), isNull);
      }
      expect(await controller.hapusPaket('pkt-1'), isNull);
      expect(controller.paketList, isEmpty);
    });

    test('sesi yang punya booking tidak bisa dihapus', () async {
      await booking(1);
      expect(await controller.hapusSesi('sesi-1'), isNotNull);
      expect(await controller.hapusSesi('sesi-2'), isNull);
      expect(controller.sesiById('sesi-1'), isNotNull);
      expect(controller.sesiById('sesi-2'), isNull);
    });

    test('sesi mendatang urut waktu, yang sudah mulai dipisah', () {
      expect(controller.sesiMendatang.map((s) => s.id), [
        'sesi-5',
        'sesi-1',
        'sesi-2',
        'sesi-3',
        'sesi-4',
      ]);
      sekarang = DateTime(2027, 1, 8, 9);
      expect(controller.sesiMendatang.map((s) => s.id), ['sesi-3', 'sesi-4']);
      expect(controller.sesiLewat.map((s) => s.id), [
        'sesi-5',
        'sesi-1',
        'sesi-2',
      ]);
    });

    test('sesi yang melewati tengah malam ditolak', () async {
      await controller.tambahPaket(
        namaPaket: 'Tur Panjang',
        hargaDewasa: 1000,
        durasiMenit: 8 * 60,
      );
      Future<String?> tambah(int jam) => controller.tambahSesi(
        paket: controller.paketList.last,
        tanggal: sekarang.add(const Duration(days: 4)),
        jamMulai: jam,
        menitMulai: 0,
      );

      expect(await tambah(16), isNull); // selesai tepat 24:00
      expect(await tambah(17), contains('tengah malam'));
    });

    test('sesi yang jam mulainya sudah lewat ditolak', () async {
      Future<String?> tambah(DateTime tanggal, int jam) =>
          controller.tambahSesi(
            paket: controller.paketList.first,
            tanggal: tanggal,
            jamMulai: jam,
            menitMulai: 0,
          );

      expect(await tambah(DateTime(2027, 1, 3), 8), contains('sudah lewat'));
      expect(await tambah(DateTime(2027, 1, 4), 7), contains('sudah lewat'));
      expect(controller.sesiList.length, 5);
      expect(await tambah(DateTime(2027, 1, 4), 8), isNull);
    });

    test('ulasan tanpa nama ditolak', () async {
      Future<String?> tambah(String nama) => controller.tambahUlasan(
        namaWisatawan: nama,
        namaPaket: 'Tur',
        rating: 5,
        komentar: 'Bagus',
      );

      expect(await tambah(' '), isNotNull);
      expect(await tambah('Budi'), isNull);
      expect(controller.ulasanList.length, 1);
    });

    test('rata-rata rating', () async {
      expect(controller.rataRating, 0);
      for (final rating in [5, 4]) {
        await controller.tambahUlasan(
          namaWisatawan: 'Budi',
          namaPaket: 'Tur',
          rating: rating,
          komentar: '',
        );
      }
      expect(controller.rataRating, 4.5);
    });
  });

  test('data tetap ada setelah aplikasi dibuka ulang', () async {
    await booking(4, anak: 1);
    await controller.tugaskanPemandu(sesiId: 'sesi-1', pemanduId: 'pmd-2');
    await controller.tambahUlasan(
      namaWisatawan: 'Sari',
      namaPaket: 'Tur',
      rating: 4,
      komentar: 'Seru',
    );

    final dibukaUlang = WisataController();
    await dibukaUlang.load();
    expect(dibukaUlang.bookingList.first.totalBayar, 1125000);
    expect(dibukaUlang.sesiList.first.sisaKuota, 15);
    expect(dibukaUlang.sesiList.first.pemanduId, 'pmd-2');
    expect(dibukaUlang.ulasanList.first.namaWisatawan, 'Sari');
  });

  test('data tersimpan yang rusak diganti data contoh', () async {
    for (final rusak in ['bukan json', '{"paket": []}', '[]']) {
      SharedPreferences.setMockInitialValues({'desa_wisata_all_v1': rusak});
      final baru = WisataController(jam: () => sekarang);
      await baru.load();
      expect(baru.paketList.length, 1, reason: rusak);
      expect(baru.sesiList.length, 5, reason: rusak);
    }
  });

  test('format rupiah dan tanggal', () {
    expect(formatRupiah(0), 'Rp0');
    expect(formatRupiah(500), 'Rp500');
    expect(formatRupiah(250000), 'Rp250.000');
    expect(formatRupiah(1000000), 'Rp1.000.000');
    expect(formatTanggal(DateTime(2027, 1, 8)), 'Jumat, 8 Jan 2027');
    expect(formatTanggal(DateTime(2026, 12, 27)), 'Minggu, 27 Des 2026');
    expect(formatJam(485), '08:05');
  });
}
