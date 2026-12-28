import 'package:desa_wisata_app/controllers/wisata_controller.dart';
import 'package:desa_wisata_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late WisataController controller;

  Future<void> bukaAplikasi(
    WidgetTester tester, {
    String? tab,
    Size ukuran = const Size(412, 2400),
  }) async {
    tester.view.physicalSize = ukuran;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    controller = WisataController();
    await controller.load();
    await tester.pumpWidget(DesaWisataApp(controller: controller));
    if (tab != null) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
    }
  }

  Future<void> tekan(WidgetTester tester, String teks) async {
    await tester.tap(find.text(teks).last);
    await tester.pumpAndSettle();
  }

  Finder kolom(String label) => find.widgetWithText(TextField, label);

  Future<void> pilih(WidgetTester tester, String label, String isi) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining(isi).last);
    await tester.pumpAndSettle();
  }

  // Layar harus berubah langsung, tanpa pindah tab dulu
  group('Layar langsung diperbarui', () {
    testWidgets('setelah menambah paket dan sesi', (tester) async {
      await bukaAplikasi(tester);
      expect(find.text('Kuota: 20/20'), findsNWidgets(4));

      await tester.enterText(kolom('Nama Paket Tur'), 'Tur Kopi');
      await tester.enterText(kolom('Harga (Rp)'), '100000');
      await tekan(tester, 'Simpan Paket Tur');
      await pilih(tester, 'Pilih Paket', 'Tur Kopi');
      await tekan(tester, 'Tambah Sesi (Kuota 20)');

      expect(find.text('Kuota: 20/20'), findsNWidgets(5));
      expect(find.text('Tur Kopi (08:00 - 10:00)'), findsOneWidget);
    });

    testWidgets('setelah booking lalu dibatalkan', (tester) async {
      await bukaAplikasi(tester, tab: 'Booking');
      expect(find.textContaining('Total Bayar: Rp1000000'), findsOneWidget);

      await tester.enterText(kolom('Nama Wisatawan / Pemesan'), 'Budi');
      await tekan(tester, 'Konfirmasi Booking');
      expect(find.text('Budi (4 org)'), findsOneWidget);
      expect(find.textContaining('Sisa: 16'), findsOneWidget);

      await tekan(tester, 'Batalkan');
      await tekan(tester, '1 - 2 hari sebelum tur (Refund 50%)');
      expect(find.text('BATAL • Refund 50% (Rp500000)'), findsOneWidget);
      expect(find.textContaining('Sisa: 16'), findsNothing);
    });

    testWidgets('setelah menugaskan pemandu', (tester) async {
      await bukaAplikasi(tester, tab: 'Pemandu & Ulasan');
      await tekan(tester, 'Tugaskan Pemandu');
      expect(find.text('08:00 - 10:00 • Bli Wayan'), findsOneWidget);

      await pilih(tester, 'Pilih Sesi Tur', '09:00 - 11:00');
      await tekan(tester, 'Tugaskan Pemandu');
      expect(find.textContaining('Jam bertumpuk'), findsOneWidget);
    });

    testWidgets('setelah reset data', (tester) async {
      await bukaAplikasi(tester);
      await tester.enterText(kolom('Nama Paket Tur'), 'Tur Kopi');
      await tekan(tester, 'Simpan Paket Tur');
      await pilih(tester, 'Pilih Paket', 'Tur Kopi');

      // Paket yang sedang dipilih ikut terhapus oleh reset
      await tester.tap(find.byTooltip('Reset Data Demo'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Tur Kopi'), findsNothing);

      await tekan(tester, 'Tambah Sesi (Kuota 20)');
      expect(controller.sesiList.last.paketId, 'pkt-1');
    });
  });

  testWidgets('booking melebihi kuota menampilkan pesan', (tester) async {
    await bukaAplikasi(tester, tab: 'Booking');
    await tester.enterText(kolom('Nama Wisatawan / Pemesan'), 'Budi');
    await tester.enterText(kolom('Dewasa (100%)'), '21');
    await tekan(tester, 'Konfirmasi Booking');
    expect(find.textContaining('Booking ditolak!'), findsOneWidget);
    expect(controller.bookingList, isEmpty);
  });

  testWidgets('kolom angka hanya menerima angka', (tester) async {
    await bukaAplikasi(tester, tab: 'Booking');
    await tester.enterText(kolom('Anak < 12 th (50%)'), '-3');
    await tester.pump();
    // 4 dewasa + 3 anak, bukan 4 dewasa - 3 anak
    expect(find.textContaining('Total Bayar: Rp1375000'), findsOneWidget);
  });

  testWidgets('paket tanpa harga ditolak dengan pesan', (tester) async {
    await bukaAplikasi(tester);
    await tester.enterText(kolom('Nama Paket Tur'), 'Tur Kopi');
    await tester.enterText(kolom('Harga (Rp)'), '');
    await tekan(tester, 'Simpan Paket Tur');
    expect(find.text('Harga paket harus lebih dari 0'), findsOneWidget);
    expect(controller.paketList.length, 1);
  });

  testWidgets('ulasan tersimpan untuk paket yang dipilih', (tester) async {
    await bukaAplikasi(tester);
    await tester.enterText(kolom('Nama Paket Tur'), 'Tur Kopi');
    await tekan(tester, 'Simpan Paket Tur');
    await tekan(tester, 'Pemandu & Ulasan');

    await tester.enterText(kolom('Nama Wisatawan'), 'Sari');
    await tester.enterText(kolom('Komentar Pengalaman Tur'), 'Enak');
    await pilih(tester, 'Paket yang Diulas', 'Tur Kopi');
    await tekan(tester, 'Kirim Ulasan');

    expect(controller.ulasanList.single.namaPaket, 'Tur Kopi');
    expect(find.text('Tur Kopi\n"Enak"'), findsOneWidget);
  });

  for (final lebar in [360.0, 412.0, 1280.0]) {
    for (final tab in ['Paket & Sesi', 'Booking', 'Pemandu & Ulasan']) {
      testWidgets('tab $tab tidak meluber di lebar $lebar', (tester) async {
        await bukaAplikasi(tester, tab: tab, ukuran: Size(lebar, 800));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
