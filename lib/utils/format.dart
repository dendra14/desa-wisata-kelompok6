const _namaHari = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const namaBulan = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// 1000000 menjadi Rp1.000.000
String formatRupiah(int nominal) {
  // Beri titik di setiap kelipatan tiga angka dari belakang
  final angka = nominal.toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]}.',
  );
  return 'Rp$angka';
}

/// Contoh: Jumat, 8 Jan 2027
String formatTanggal(DateTime t) =>
    '${_namaHari[t.weekday - 1]}, ${formatTanggalPendek(t)} ${t.year}';

/// Contoh: 8 Jan
String formatTanggalPendek(DateTime t) => '${t.day} ${namaBulan[t.month - 1]}';

/// 480 menit dari tengah malam menjadi 08:00
String formatJam(int totalMenit) {
  final jam = (totalMenit ~/ 60).toString().padLeft(2, '0');
  final menit = (totalMenit % 60).toString().padLeft(2, '0');
  return '$jam:$menit';
}
