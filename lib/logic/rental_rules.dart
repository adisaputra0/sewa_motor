import '../models/booking.dart';

/// Kumpulan aturan bisnis murni (Pure Dart) untuk aplikasi Sewa Motor.
///
/// Seluruh konstanta tarif, promo, dan denda diletakkan di bagian atas
/// agar mudah dimodifikasi tanpa menyentuh lapisan UI atau database.
class RentalRules {
  RentalRules._();

  // ===========================================================================
  // KONSTANTA ATURAN BISNIS (Ubah nilai di sini jika aturan berubah)
  // ===========================================================================

  /// Tarif sewa dasar per hari dalam Rupiah.
  static const int defaultTarifHarian = 75000;

  /// Tarif denda keterlambatan per jam dalam Rupiah.
  static const int dendaPerJam = 10000;

  /// Jumlah hari dalam 1 siklus promo mingguan.
  static const int hariPerMinggu = 7;

  /// Jumlah hari yang dibayar untuk setiap 1 siklus promo mingguan.
  static const int hariBayarPerMinggu = 6;

  // ===========================================================================
  // KALKULASI DURASI & BIAYA SEWA
  // ===========================================================================

  /// Menormalisasi [DateTime] ke tanggal saja (jam 00:00:00).
  static DateTime normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// Menghitung total hari sewa berdasarkan selisih tanggal mulai dan selesai.
  /// Minimal durasi sewa adalah 1 hari.
  static int hitungTotalHari(DateTime tanggalMulai, DateTime tanggalSelesai) {
    final start = normalizeDate(tanggalMulai);
    final end = normalizeDate(tanggalSelesai);
    final diff = end.difference(start).inDays;
    return diff < 1 ? 1 : diff;
  }

  /// Menghitung jumlah hari yang harus dibayar setelah menerapkan promo mingguan
  /// (setiap 7 hari penuh hanya membayar 6 hari).
  static int hitungHariBayar(int totalHari) {
    if (totalHari <= 0) return 0;
    final int mingguPenuh = totalHari ~/ hariPerMinggu;
    final int sisaHari = totalHari % hariPerMinggu;
    return (mingguPenuh * hariBayarPerMinggu) + sisaHari;
  }

  /// Menghitung total biaya sewa berdasarkan tanggal mulai, tanggal selesai,
  /// dan [tarifHarian] (default Rp75.000).
  static int hitungTotalBiayaSewa({
    required DateTime tanggalMulai,
    required DateTime tanggalSelesai,
    int tarifHarian = defaultTarifHarian,
  }) {
    final int totalHari = hitungTotalHari(tanggalMulai, tanggalSelesai);
    final int hariBayar = hitungHariBayar(totalHari);
    return hariBayar * tarifHarian;
  }

  // ===========================================================================
  // KALKULASI DENDA KETERLAMBATAN
  // ===========================================================================

  /// Menghitung denda keterlambatan pengembalian motor.
  ///
  /// - Jika [waktuKembaliAktual] <= [batasKembali], denda = 0.
  /// - Keterlambatan dihitung per jam dengan pembulatan ke atas (ceiling).
  /// - Denda maksimal dibatasi sebesar [tarifHarian] (tarif 1 hari).
  static int hitungDenda({
    required DateTime batasKembali,
    required DateTime waktuKembaliAktual,
    int tarifHarian = defaultTarifHarian,
  }) {
    final int selisihMenit =
        waktuKembaliAktual.difference(batasKembali).inMinutes;
    if (selisihMenit <= 0) return 0;

    final int jamTerlambat = (selisihMenit / 60).ceil();
    final int dendaKotor = jamTerlambat * dendaPerJam;
    return dendaKotor > tarifHarian ? tarifHarian : dendaKotor;
  }

  // ===========================================================================
  // VALIDASI JADWAL BERTUMPUK (OVERLAP)
  // ===========================================================================

  /// Mengecek apakah dua rentang tanggal [startA..endA] dan [startB..endB]
  /// saling bertumpuk secara inklusif (termasuk tanggal batas).
  static bool isOverlap(
    DateTime startA,
    DateTime endA,
    DateTime startB,
    DateTime endB,
  ) {
    final normStartA = normalizeDate(startA);
    final normEndA = normalizeDate(endA);
    final normStartB = normalizeDate(startB);
    final normEndB = normalizeDate(endB);

    return !normEndA.isBefore(normStartB) && !normStartA.isAfter(normEndB);
  }

  /// Mengecek apakah motor dengan [motorId] tersedia pada rentang tanggal
  /// [tanggalMulai] hingga [tanggalSelesai] berdasarkan daftar [bookings].
  /// Hanya booking berstatus `'aktif'` yang memblokir ketersediaan.
  static bool isMotorTersedia({
    required int motorId,
    required DateTime tanggalMulai,
    required DateTime tanggalSelesai,
    required List<Booking> bookings,
  }) {
    for (final booking in bookings) {
      if (booking.motorId != motorId) continue;
      if (booking.status != Booking.statusAktif) continue;

      if (isOverlap(
        tanggalMulai,
        tanggalSelesai,
        booking.tanggalMulai,
        booking.tanggalSelesai,
      )) {
        return false;
      }
    }
    return true;
  }
}
