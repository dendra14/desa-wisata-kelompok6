import 'package:desa_wisata_app/controllers/wisata_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late WisataController controller;

  // Data awal: 1 paket Rp250.000, 4 sesi di hari yang sama
  // (08-10, 09-11, 13-15, 16-18), dan 2 pemandu.
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    controller = WisataController();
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
    int total(int dewasa, int anak) => controller.hitungTotalBayar(
      hargaDewasa: 250000,
      dewasa: dewasa,
      anak: anak,
    );

    test('anak di bawah 12 tahun membayar 50%', () {
      expect(total(2, 2), 750000);
      expect(total(0, 1), 125000);
    });

    test('9 orang belum dapat diskon', () => expect(total(9, 0), 2250000));

    test('anak ikut dihitung untuk rombongan 10 orang', () {
      // (8 x 250.000 + 2 x 125.000) x 90%
      expect(total(8, 2), 2025000);
    });
  });

  group('Kuota', () {
    test('sesi baru punya kuota 20', () async {
      final err = await controller.tambahSesi(
        paket: controller.paketList.first,
        tanggal: DateTime.now().add(const Duration(days: 4)),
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
      await controller.tambahSesi(
        paket: controller.paketList.first,
        tanggal: DateTime.now().subtract(const Duration(days: 1)),
        jamMulai: 8,
        menitMulai: 0,
      );
      final err = await booking(1, sesi: controller.sesiList.last.id);
      expect(err, contains('sudah lewat'));
    });
  });

  group('Refund', () {
    // hari sebelum tur: persen refund
    const aturan = {10: 100, 3: 100, 2: 50, 1: 50, 0: 0};

    aturan.forEach((hari, persen) {
      test('batal $hari hari sebelum tur: $persen%', () async {
        await booking(4);
        await controller.batalkanBooking(controller.bookingList.first.id, hari);

        final hasil = controller.bookingList.first;
        expect(hasil.status, 'BATAL');
        expect(hasil.persenRefund, persen);
        expect(hasil.nominalRefund, 1000000 * persen ~/ 100);
        expect(sisaKuota('sesi-1'), 20);
      });
    });

    test('batal dua kali tidak menambah kuota dua kali', () async {
      await booking(4);
      await booking(6);
      final id = controller.bookingList.last.id;
      await controller.batalkanBooking(id, 3);
      await controller.batalkanBooking(id, 0);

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
        tanggal: DateTime.now().add(const Duration(days: 9)),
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
      expect(controller.paketList.length, 2);
    });

    test('sesi yang melewati tengah malam ditolak', () async {
      await controller.tambahPaket(
        namaPaket: 'Tur Panjang',
        hargaDewasa: 1000,
        durasiMenit: 8 * 60,
      );
      Future<String?> tambah(int jam) => controller.tambahSesi(
        paket: controller.paketList.last,
        tanggal: DateTime.now().add(const Duration(days: 4)),
        jamMulai: jam,
        menitMulai: 0,
      );

      expect(await tambah(16), isNull); // selesai tepat 24:00
      expect(await tambah(17), contains('tengah malam'));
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
}
