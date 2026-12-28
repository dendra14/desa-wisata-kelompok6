import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'controllers/wisata_controller.dart';
import 'pages/booking_page.dart';
import 'pages/paket_sesi_page.dart';
import 'pages/pemandu_ulasan_page.dart';
import 'widgets/komponen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = WisataController();
  await controller.load();
  runApp(DesaWisataApp(controller: controller));
}

class DesaWisataApp extends StatelessWidget {
  const DesaWisataApp({super.key, required this.controller});
  final WisataController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Desa Wisata - Kelompok 6',
      debugShowCheckedModeBanner: false,
      theme: _tema(),
      // Kalender dan tombol bawaan Flutter ikut berbahasa Indonesia
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: MainShellPage(controller: controller),
    );
  }

  ThemeData _tema() {
    final warna = ColorScheme.fromSeed(seedColor: const Color(0xFF1B6B4A));
    final dasar = ThemeData(
      colorScheme: warna,
      fontFamily: 'PlusJakartaSans',
      // Font ini sudah renggang, jadi jarak huruf bawaan dihilangkan
      typography: Typography.material2021(
        colorScheme: warna,
        englishLike: Typography.englishLike2021.apply(letterSpacingFactor: 0),
      ),
      scaffoldBackgroundColor: warna.surfaceContainerLow,
    );
    final sudut = BorderRadius.circular(12);
    const ukuranTombol = Size(64, 48);

    return dasar.copyWith(
      appBarTheme: AppBarThemeData(
        backgroundColor: warna.primary,
        foregroundColor: warna.onPrimary,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: warna.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: warna.outlineVariant),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: warna.surfaceContainerLowest,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: warna.surfaceContainerLowest,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        border: OutlineInputBorder(borderRadius: sudut),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: ukuranTombol,
          shape: RoundedRectangleBorder(borderRadius: sudut),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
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
  static const _menu = [
    (ikon: Icons.map_outlined, ikonAktif: Icons.map, label: 'Paket & Sesi'),
    (
      ikon: Icons.confirmation_number_outlined,
      ikonAktif: Icons.confirmation_number,
      label: 'Booking',
    ),
    (
      ikon: Icons.person_pin_outlined,
      ikonAktif: Icons.person_pin,
      label: 'Pemandu & Ulasan',
    ),
  ];

  // Kunci ini menjaga isian formulir tetap ada saat ukuran layar berubah
  final _kunciHalaman = GlobalKey();
  int _tabIndex = 0;

  void _pindahTab(int i) => setState(() => _tabIndex = i);

  Future<void> _reset() async {
    final yakin = await konfirmasi(
      context,
      judul: 'Kembali ke data contoh?',
      isi: const Text(
        'Semua paket, sesi, booking, pemandu, dan ulasan yang sudah diisi '
        'akan dihapus.',
      ),
      tombolSetuju: 'Ya, reset',
    );
    if (!yakin) return;
    await widget.controller.resetSemuaData();
    if (mounted) tampilkanPesan(context, 'Data kembali ke data contoh');
  }

  @override
  Widget build(BuildContext context) {
    final layarLebar = MediaQuery.sizeOf(context).width >= 900;

    // Isi tab dibuat di dalam builder supaya ikut diperbarui
    // setiap kali data di controller berubah
    final halaman = ListenableBuilder(
      key: _kunciHalaman,
      listenable: widget.controller,
      builder: (context, _) => IndexedStack(
        index: _tabIndex,
        sizing: StackFit.expand,
        children: [
          PaketSesiPage(controller: widget.controller),
          BookingPage(controller: widget.controller),
          PemanduUlasanPage(controller: widget.controller),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(11),
          child: Image.asset('assets/ikon.png'),
        ),
        titleSpacing: 0,
        title: const Text('Desa Wisata - Kelompok 6'),
        actions: [
          IconButton(
            tooltip: 'Reset Data Demo',
            icon: const Icon(Icons.refresh),
            onPressed: _reset,
          ),
          const SizedBox(width: 8),
        ],
      ),
      // Laptop: menu di samping. HP: menu di bawah.
      body: layarLebar
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _tabIndex,
                  onDestinationSelected: _pindahTab,
                  labelType: NavigationRailLabelType.all,
                  minWidth: 132,
                  destinations: [
                    for (final m in _menu)
                      NavigationRailDestination(
                        icon: Icon(m.ikon),
                        selectedIcon: Icon(m.ikonAktif),
                        label: Text(m.label),
                        padding: const EdgeInsets.symmetric(vertical: 6),
                      ),
                  ],
                ),
                Expanded(child: halaman),
              ],
            )
          : halaman,
      bottomNavigationBar: layarLebar
          ? null
          : NavigationBar(
              selectedIndex: _tabIndex,
              onDestinationSelected: _pindahTab,
              destinations: [
                for (final m in _menu)
                  NavigationDestination(
                    icon: Icon(m.ikon),
                    selectedIcon: Icon(m.ikonAktif),
                    label: m.label,
                  ),
              ],
            ),
    );
  }
}
