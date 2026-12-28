import 'package:desa_wisata_app/controllers/wisata_controller.dart';
import 'package:desa_wisata_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late WisataController controller;
  late DateTime sekarang;

  const menuBooking = 'Booking';
  const menuPemandu = 'Pemandu & Ulasan';

  Future<void> bukaAplikasi(
    WidgetTester tester, {
    String? menu,
    Size ukuran = const Size(412, 2400),
  }) async {
    // Klik yang meleset dari sasaran dianggap gagal
    WidgetController.hitTestWarningShouldBeFatal = true;
    tester.view.physicalSize = ukuran;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    // Sesi contoh: 1 sesi tanggal 5/1/2027 dan 4 sesi tanggal 8/1/2027
    sekarang = DateTime(2027, 1, 4, 7);
    controller = WisataController(jam: () => sekarang);
    await controller.load();
    await tester.pumpWidget(DesaWisataApp(controller: controller));
    if (menu != null) {
      await tester.tap(find.text(menu).last);
      await tester.pumpAndSettle();
    }
  }

  Future<void> tekan(WidgetTester tester, String teks) async {
    await tester.tap(find.text(teks).last);
    await tester.pumpAndSettle();
  }

  Future<void> tekanIkon(WidgetTester tester, String tooltip) async {
    await tester.tap(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
  }

  Future<void> isi(WidgetTester tester, String label, String teks) async {
    await tester.enterText(find.widgetWithText(TextField, label), teks);
    await tester.pump();
  }

  Future<void> pilih<T>(WidgetTester tester, String label, String teks) async {
    await tester.tap(find.widgetWithText(DropdownButtonFormField<T>, label));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining(teks).last);
    await tester.pumpAndSettle();
  }

  Future<void> isiPaket(WidgetTester tester, String nama) async {
    await isi(tester, 'Nama Paket Tur', nama);
    await isi(tester, 'Harga (Rp)', '100000');
    await isi(tester, 'Durasi (menit)', '90');
    await tekan(tester, 'Simpan Paket Tur');
  }

  group('Paket & Sesi', () {
    testWidgets('paket baru langsung tampil dan terpilih untuk sesi', (
      tester,
    ) async {
      await bukaAplikasi(tester);
      await isiPaket(tester, 'Tur Kopi');
      expect(find.text('Rp100.000 per dewasa • 90 menit'), findsOneWidget);

      await tekan(tester, 'Tambah Sesi (Kuota 20)');
      expect(controller.sesiList.last.namaPaket, 'Tur Kopi');
      expect(find.text('08:00 - 09:30'), findsOneWidget);
      expect(find.text('Sisa kuota 20 dari 20'), findsNWidgets(6));
    });

    testWidgets('sesi dibuat di tanggal dan jam yang dipilih', (tester) async {
      await bukaAplikasi(tester);
      await tekan(tester, 'Selasa, 5 Jan 2027');
      await tekan(tester, '6');
      await tekan(tester, 'OKE');
      await pilih<int>(tester, 'Jam Mulai', '10:00');
      await tekan(tester, 'Tambah Sesi (Kuota 20)');

      final sesi = controller.sesiList.last;
      expect(sesi.labelTanggal, 'Rabu, 6 Jan 2027');
      expect(sesi.labelJam, '10:00 - 12:00');
      await tekan(tester, menuBooking);
      await pilih<String>(tester, 'Pilih Sesi Tur', '6 Jan • 10:00');
      expect(find.textContaining('6 Jan • 10:00 - 12:00'), findsOneWidget);
    });

    testWidgets('paket tanpa harga ditolak dengan pesan', (tester) async {
      await bukaAplikasi(tester);
      await isi(tester, 'Nama Paket Tur', 'Tur Kopi');
      await tekan(tester, 'Simpan Paket Tur');
      expect(find.text('Harga paket harus lebih dari 0'), findsOneWidget);
      expect(controller.paketList.length, 1);
    });

    testWidgets('hapus sesi meminta konfirmasi dulu', (tester) async {
      await bukaAplikasi(tester);
      const tombol = 'Hapus sesi 5 Jan • 09:00 - 11:00';
      await tekanIkon(tester, tombol);
      await tekan(tester, 'Tidak jadi');
      expect(controller.sesiList.length, 5);

      await tekanIkon(tester, tombol);
      await tekan(tester, 'Ya, hapus');
      expect(controller.sesiList.length, 4);
      expect(find.byTooltip(tombol), findsNothing);

      await tekanIkon(tester, 'Hapus Tur Subak & Sawah Terasering');
      await tekan(tester, 'Ya, hapus');
      expect(find.textContaining('sudah punya sesi'), findsOneWidget);
    });

    testWidgets('sesi yang sudah lewat diberi tanda', (tester) async {
      await bukaAplikasi(tester);
      sekarang = DateTime(2027, 1, 6);
      await controller.lepasPemandu('sesi-1'); // memicu tampilan diperbarui
      await tester.pumpAndSettle();
      expect(find.text('Sudah lewat'), findsOneWidget);
    });
  });

  group('Booking', () {
    testWidgets('rincian harga mengikuti isian', (tester) async {
      await bukaAplikasi(tester, menu: menuBooking);
      expect(find.text('Rp250.000'), findsNWidgets(2)); // 1 dewasa dan total

      await isi(tester, 'Dewasa', '10');
      expect(find.text('Diskon rombongan 10%'), findsOneWidget);
      expect(find.text('-Rp250.000'), findsOneWidget);
      expect(find.text('Rp2.250.000'), findsOneWidget);

      await isi(tester, 'Dewasa', '2');
      await isi(tester, 'Anak < 12 tahun', '-1');
      expect(find.text('1 anak × 50%'), findsOneWidget);
      expect(find.text('Rp625.000'), findsOneWidget);
      expect(find.text('Diskon rombongan 10%'), findsNothing);
    });

    testWidgets('booking lalu batal, refund mengikuti tanggal tur', (
      tester,
    ) async {
      await bukaAplikasi(tester, menu: menuBooking);
      await pilih<String>(tester, 'Pilih Sesi Tur', '8 Jan • 08:00');
      await isi(tester, 'Nama Pemesan', 'Budi');
      await isi(tester, 'Dewasa', '4');
      await tekan(tester, 'Konfirmasi Booking');
      expect(find.text('Budi (4 orang)'), findsOneWidget);
      expect(find.text('Total Rp1.000.000'), findsOneWidget);
      expect(find.textContaining('Sisa 16'), findsOneWidget);

      await tekan(tester, 'Batalkan');
      expect(find.text('Turnya 4 hari lagi'), findsOneWidget);
      expect(find.text('Refund 100%: Rp1.000.000'), findsOneWidget);
      await tekan(tester, 'Tidak jadi');
      expect(controller.bookingList.single.status, 'AKTIF');

      sekarang = DateTime(2027, 1, 8, 7);
      await tekan(tester, 'Batalkan');
      expect(find.text('Turnya hari ini'), findsOneWidget);
      expect(find.text('Refund 0%: Rp0'), findsOneWidget);
      await tekan(tester, 'Tidak jadi');

      sekarang = DateTime(2027, 1, 7, 12);
      await tekan(tester, 'Batalkan');
      expect(find.text('Turnya 1 hari lagi'), findsOneWidget);
      await tekan(tester, 'Ya, batalkan');
      expect(find.text('BATAL'), findsOneWidget);
      expect(find.text('Refund 50%: Rp500.000'), findsOneWidget);
      expect(find.textContaining('Sisa 16'), findsNothing);
    });

    testWidgets('melebihi kuota ditolak dengan pesan', (tester) async {
      await bukaAplikasi(tester, menu: menuBooking);
      await isi(tester, 'Nama Pemesan', 'Rombongan');
      await isi(tester, 'Dewasa', '15');
      await tekan(tester, 'Konfirmasi Booking');
      await isi(tester, 'Nama Pemesan', 'Sari');
      await isi(tester, 'Dewasa', '6');
      await tekan(tester, 'Konfirmasi Booking');
      expect(
        find.text('Booking ditolak! Sisa kuota sesi ini tinggal 5 orang.'),
        findsOneWidget,
      );
      expect(controller.bookingList.length, 1);
    });

    testWidgets('tur yang sudah selesai tidak bisa dibatalkan', (tester) async {
      await bukaAplikasi(tester, menu: menuBooking);
      await isi(tester, 'Nama Pemesan', 'Budi');
      await tekan(tester, 'Konfirmasi Booking');
      expect(find.text('AKTIF'), findsOneWidget);

      sekarang = DateTime(2027, 1, 20);
      await controller.lepasPemandu('sesi-1'); // memicu tampilan diperbarui
      await tester.pumpAndSettle();
      expect(find.text('SELESAI'), findsOneWidget);
      expect(find.text('Batalkan'), findsNothing);
      expect(find.textContaining('Belum ada sesi'), findsOneWidget);
    });

    testWidgets('isian tidak hilang saat pindah menu', (tester) async {
      await bukaAplikasi(tester, menu: menuBooking);
      await isi(tester, 'Nama Pemesan', 'Budi');
      await tekan(tester, menuPemandu);
      await tekan(tester, menuBooking);
      expect(find.text('Budi'), findsOneWidget);
    });
  });

  group('Pemandu & Ulasan', () {
    testWidgets('jadwal terisi, jam bertumpuk ditolak, bisa dilepas', (
      tester,
    ) async {
      await bukaAplikasi(tester, menu: menuPemandu);
      await pilih<String>(tester, 'Pilih Sesi Tur', '8 Jan • 08:00');
      await tekan(tester, 'Tugaskan');
      expect(find.text('Jumat, 8 Jan 2027 (1/2 sesi)'), findsOneWidget);

      await pilih<String>(tester, 'Pilih Sesi Tur', '8 Jan • 09:00');
      await tekan(tester, 'Tugaskan');
      expect(find.textContaining('Jam bertumpuk'), findsOneWidget);

      await tekanIkon(tester, 'Lepas Bli Wayan dari sesi 08:00 - 10:00');
      expect(find.text('Belum ada tugas'), findsNWidgets(2));
    });

    testWidgets('pemandu baru bisa ditambah dan langsung ditugaskan', (
      tester,
    ) async {
      await bukaAplikasi(tester, menu: menuPemandu);
      await tekan(tester, 'Tambah');
      await isi(tester, 'Nama Pemandu', 'Bli Wayan');
      await tekan(tester, 'Simpan Pemandu');
      expect(find.text('Pemandu "Bli Wayan" sudah terdaftar'), findsOneWidget);

      await isi(tester, 'Nama Pemandu', 'Kadek Ayu');
      await isi(tester, 'Spesialisasi', 'Alam');
      await tekan(tester, 'Simpan Pemandu');
      await tekan(tester, 'Tugaskan');
      expect(controller.sesiById('sesi-5')!.pemanduId, isNotNull);
      expect(find.text('Selasa, 5 Jan 2027 (1/2 sesi)'), findsOneWidget);
    });

    testWidgets('ulasan tersimpan untuk paket dan bintang yang dipilih', (
      tester,
    ) async {
      await bukaAplikasi(tester);
      await isiPaket(tester, 'Tur Kopi');
      await tekan(tester, menuPemandu);

      await isi(tester, 'Nama Wisatawan', 'Sari');
      await pilih<String>(tester, 'Paket yang Diulas', 'Tur Kopi');
      await tekanIkon(tester, '4 bintang');
      await isi(tester, 'Komentar', 'Kopinya enak');
      await tekan(tester, 'Kirim Ulasan');

      expect(controller.ulasanList.single.namaPaket, 'Tur Kopi');
      expect(controller.ulasanList.single.rating, 4);
      expect(find.text('Kopinya enak'), findsOneWidget);
      expect(find.text('4,0 dari 1 ulasan'), findsOneWidget);
    });
  });

  testWidgets('reset meminta konfirmasi, lalu kembali ke data contoh', (
    tester,
  ) async {
    await bukaAplikasi(tester);
    await isiPaket(tester, 'Tur Kopi');
    await tekanIkon(tester, 'Reset Data Demo');
    await tekan(tester, 'Tidak jadi');
    expect(controller.paketList.length, 2);

    // Paket yang sedang dipilih ikut terhapus oleh reset
    await tekanIkon(tester, 'Reset Data Demo');
    await tekan(tester, 'Ya, reset');
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Tur Kopi'), findsNothing);
    await tekan(tester, 'Tambah Sesi (Kuota 20)');
    expect(controller.sesiList.last.paketId, 'pkt-1');
  });

  // Isi data sebanyak mungkin supaya semua bagian tampil, lalu pastikan
  // tidak ada yang meluber di HP kecil, HP biasa, tablet, dan laptop
  for (final ukuran in const [
    Size(320, 640),
    Size(360, 800),
    Size(412, 915),
    Size(800, 1280),
    Size(1280, 720),
    Size(1920, 1080),
  ]) {
    testWidgets('tidak meluber di layar ${ukuran.width.toInt()}', (
      tester,
    ) async {
      await bukaAplikasi(tester, ukuran: ukuran);
      const panjang = 'Nama Yang Sangat Panjang Sekali Untuk Menguji Tampilan';
      await controller.tambahPaket(
        namaPaket: panjang,
        hargaDewasa: 999999999,
        durasiMenit: 600,
      );
      await controller.tambahPemandu(panjang, panjang);
      await controller.tugaskanPemandu(sesiId: 'sesi-1', pemanduId: 'pmd-1');
      for (final anak in [0, 6]) {
        await controller.buatBooking(
          sesiId: 'sesi-1',
          namaPemesan: panjang,
          dewasa: 4,
          anak: anak,
        );
      }
      await controller.batalkanBooking(controller.bookingList.last.id);
      await controller.tambahUlasan(
        namaWisatawan: panjang,
        namaPaket: panjang,
        rating: 5,
        komentar: panjang,
      );
      await tester.pumpAndSettle();

      for (final menu in ['Paket & Sesi', menuBooking, menuPemandu]) {
        await tekan(tester, menu);
        expect(tester.takeException(), isNull, reason: menu);
        // Gulir sampai bawah supaya semua bagian ikut digambar
        for (final daftar in find.byType(ListView).evaluate().toList()) {
          await tester.drag(
            find.byWidget(daftar.widget),
            const Offset(0, -5000),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: menu);
        }
      }
    });
  }
}
