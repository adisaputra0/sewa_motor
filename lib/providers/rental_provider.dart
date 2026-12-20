import 'package:flutter/foundation.dart';

import '../logic/rental_rules.dart';
import '../models/booking.dart';
import '../models/motor.dart';
import '../services/database_helper.dart';

/// State management utama aplikasi Sewa Motor menggunakan [ChangeNotifier].
class RentalProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper;

  RentalProvider({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  List<Motor> _motors = [];
  List<Booking> _bookings = [];
  bool _isLoading = false;
  String? _errorMessage;

  // State filter armada motor (Fitur Bonus & Ketersediaan Tanggal)
  String _selectedMerek = 'Semua';
  int? _minHarga;
  int? _maxHarga;
  DateTime? _filterTanggalMulai;
  DateTime? _filterTanggalSelesai;

  // Getters data utama
  List<Motor> get motors => List.unmodifiable(_motors);
  List<Booking> get bookings => List.unmodifiable(_bookings);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Getters filter
  String get selectedMerek => _selectedMerek;
  int? get minHarga => _minHarga;
  int? get maxHarga => _maxHarga;
  DateTime? get filterTanggalMulai => _filterTanggalMulai;
  DateTime? get filterTanggalSelesai => _filterTanggalSelesai;

  bool get hasActiveFilters =>
      _selectedMerek != 'Semua' ||
      _minHarga != null ||
      _maxHarga != null ||
      _filterTanggalMulai != null;

  /// Daftar merek unik yang tersedia untuk dropdown filter.
  List<String> get availableMerekList {
    final merekSet = _motors.map((m) => m.merek.trim()).toSet().toList()
      ..sort();
    return ['Semua', ...merekSet];
  }

  /// Daftar motor setelah diterapkan filter merek, rentang harga,
  /// dan ketersediaan pada tanggal tertentu.
  List<Motor> get filteredMotors {
    return _motors.where((motor) {
      if (_selectedMerek != 'Semua' &&
          motor.merek.toLowerCase() != _selectedMerek.toLowerCase()) {
        return false;
      }

      if (_minHarga != null && motor.tarifHarian < _minHarga!) {
        return false;
      }

      if (_maxHarga != null && motor.tarifHarian > _maxHarga!) {
        return false;
      }

      if (_filterTanggalMulai != null && motor.id != null) {
        final end = _filterTanggalSelesai ?? _filterTanggalMulai!;
        final tersedia = RentalRules.isMotorTersedia(
          motorId: motor.id!,
          tanggalMulai: _filterTanggalMulai!,
          tanggalSelesai: end,
          bookings: _bookings,
        );
        if (!tersedia) return false;
      }

      return true;
    }).toList();
  }

  List<Booking> get activeBookings =>
      _bookings.where((b) => b.status == Booking.statusAktif).toList();

  List<Booking> get completedBookings =>
      _bookings.where((b) => b.status == Booking.statusSelesai).toList();

  int get totalMotor => _motors.length;
  int get totalSewaAktif => activeBookings.length;

  /// Total pendapatan dari seluruh booking (biaya sewa + denda).
  int get totalPendapatan {
    return _bookings.fold(
      0,
      (sum, item) => sum + item.totalBiayaSewa + item.denda,
    );
  }

  Motor? getMotorById(int id) {
    for (final motor in _motors) {
      if (motor.id == id) return motor;
    }
    return null;
  }

  /// Memuat seluruh data motor dan booking dari SQLite.
  Future<void> loadData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _motors = await _dbHelper.getMotors();
      _bookings = await _dbHelper.getBookings();
    } catch (e) {
      _errorMessage = 'Gagal memuat data dari database: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengisi data contoh motor ke database.
  Future<void> seedSampleMotors() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _dbHelper.seedSampleMotors();
      _motors = await _dbHelper.getMotors();
    } catch (e) {
      _errorMessage = 'Gagal mengisi data contoh: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menambah motor baru dengan validasi plat nomor unik.
  Future<String?> addMotor(Motor motor) async {
    try {
      final exists = await _dbHelper.isPlatNomorExists(motor.platNomor);
      if (exists) {
        return 'Plat nomor ${motor.platNomor.toUpperCase()} sudah terdaftar.';
      }
      await _dbHelper.insertMotor(
        motor.copyWith(platNomor: motor.platNomor.trim().toUpperCase()),
      );
      _motors = await _dbHelper.getMotors();
      notifyListeners();
      return null;
    } catch (e) {
      return 'Gagal menyimpan motor: $e';
    }
  }

  /// Memperbarui data motor yang sudah ada.
  Future<String?> updateMotor(Motor motor) async {
    try {
      final exists = await _dbHelper.isPlatNomorExists(
        motor.platNomor,
        excludeId: motor.id,
      );
      if (exists) {
        return 'Plat nomor ${motor.platNomor.toUpperCase()} sudah digunakan motor lain.';
      }
      await _dbHelper.updateMotor(
        motor.copyWith(platNomor: motor.platNomor.trim().toUpperCase()),
      );
      _motors = await _dbHelper.getMotors();
      notifyListeners();
      return null;
    } catch (e) {
      return 'Gagal memperbarui motor: $e';
    }
  }

  /// Menghapus motor beserta riwayat booking terkait.
  Future<String?> deleteMotor(int id) async {
    try {
      await _dbHelper.deleteMotor(id);
      _motors = await _dbHelper.getMotors();
      _bookings = await _dbHelper.getBookings();
      notifyListeners();
      return null;
    } catch (e) {
      return 'Gagal menghapus motor: $e';
    }
  }

  /// Membuat booking baru setelah memvalidasi ketersediaan motor (anti-overlap).
  /// Mengembalikan `null` jika berhasil, atau pesan error jika gagal/bentrok.
  /// Membuat booking baru setelah memvalidasi ketersediaan motor (anti-overlap).
  /// Mengembalikan `null` jika berhasil, atau pesan error jika gagal/bentrok.
  Future<String?> createBooking({
    required Motor motor,
    required String namaPenyewa,
    required DateTime tanggalMulai,
    required DateTime tanggalSelesai,
  }) async {
    if (motor.id == null) {
      return 'Data motor tidak valid.';
    }

    final normMulai = RentalRules.normalizeDate(tanggalMulai);
    final normSelesai = RentalRules.normalizeDate(tanggalSelesai);

    if (normSelesai.isBefore(normMulai)) {
      return 'Tanggal selesai tidak boleh sebelum tanggal mulai.';
    }

    // Cek ketersediaan tetap pakai tanggal saja (isOverlap sudah normalizeDate di dalamnya)
    final tersedia = RentalRules.isMotorTersedia(
      motorId: motor.id!,
      tanggalMulai: tanggalMulai,
      tanggalSelesai: tanggalSelesai,
      bookings: _bookings,
    );

    if (!tersedia) {
      return 'Motor ${motor.merek} (${motor.platNomor}) sudah dipesan pada rentang tanggal tersebut.';
    }

    final totalBiaya = RentalRules.hitungTotalBiayaSewa(
      tanggalMulai: tanggalMulai,
      tanggalSelesai: tanggalSelesai,
      tarifHarian: motor.tarifHarian,
    );

    // Ambil jam sekarang jika tanggalMulai dari form tidak memiliki jam (00:00)
    final now = DateTime.now();
    final hasCustomTime = tanggalMulai.hour != 0 || tanggalMulai.minute != 0;
    final jam = hasCustomTime ? tanggalMulai.hour : now.hour;
    final menit = hasCustomTime ? tanggalMulai.minute : now.minute;

    final mulaiDenganJam = DateTime(
      tanggalMulai.year,
      tanggalMulai.month,
      tanggalMulai.day,
      jam,
      menit,
    );

    final selesaiDenganJamMasuk = DateTime(
      tanggalSelesai.year,
      tanggalSelesai.month,
      tanggalSelesai.day,
      jam,
      menit,
    );

    final booking = Booking(
      motorId: motor.id!,
      namaPenyewa: namaPenyewa.trim(),
      tanggalMulai: mulaiDenganJam,
      tanggalSelesai: selesaiDenganJamMasuk,
      totalBiayaSewa: totalBiaya,
      status: Booking.statusAktif,
    );

    try {
      await _dbHelper.insertBooking(booking);
      _bookings = await _dbHelper.getBookings();
      notifyListeners();
      return null;
    } catch (e) {
      return 'Gagal menyimpan booking: $e';
    }
  }

  /// Menyelesaikan booking pada proses pengembalian motor dengan kalkulasi denda.
  Future<String?> completeBooking({
    required Booking booking,
    required DateTime waktuKembaliAktual,
  }) async {
    final motor = getMotorById(booking.motorId);
    final tarifHarian = motor?.tarifHarian ?? RentalRules.defaultTarifHarian;

    // Batas kembali mengikuti jam yang tersimpan di booking.tanggalSelesai (sama dengan jam masuk)
    final denda = RentalRules.hitungDenda(
      batasKembali: booking.tanggalSelesai,
      waktuKembaliAktual: waktuKembaliAktual,
      tarifHarian: tarifHarian,
    );

    final updated = booking.copyWith(
      status: Booking.statusSelesai,
      waktuKembaliAktual: waktuKembaliAktual,
      denda: denda,
    );

    try {
      await _dbHelper.updateBooking(updated);
      _bookings = await _dbHelper.getBookings();
      notifyListeners();
      return null;
    } catch (e) {
      return 'Gagal memproses pengembalian: $e';
    }
  }

  // ===========================================================================
  // FILTER & PENCARIAN
  // ===========================================================================

  void setFilterMerek(String merek) {
    _selectedMerek = merek;
    notifyListeners();
  }

  void setFilterHarga({int? minHarga, int? maxHarga}) {
    _minHarga = minHarga;
    _maxHarga = maxHarga;
    notifyListeners();
  }

  void setFilterTanggal({DateTime? mulai, DateTime? selesai}) {
    _filterTanggalMulai = mulai;
    _filterTanggalSelesai = selesai ?? mulai;
    notifyListeners();
  }

  void clearFilters() {
    _selectedMerek = 'Semua';
    _minHarga = null;
    _maxHarga = null;
    _filterTanggalMulai = null;
    _filterTanggalSelesai = null;
    notifyListeners();
  }
}
