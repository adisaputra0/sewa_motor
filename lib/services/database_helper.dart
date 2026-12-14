import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/booking.dart';
import '../models/motor.dart';

/// Singleton helper untuk mengelola database SQLite lokal (`sewa_motor.db`).
class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static const String _dbName = 'sewa_motor.db';
  static const int _dbVersion = 1;

  static const String tableMotors = 'motors';
  static const String tableBookings = 'bookings';

  Database? _database;

  /// Mengembalikan instance [Database], menginisialisasi jika belum ada.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableMotors (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        merek TEXT NOT NULL,
        platNomor TEXT NOT NULL UNIQUE,
        tarifHarian INTEGER NOT NULL,
        fotoPath TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableBookings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        motorId INTEGER NOT NULL,
        namaPenyewa TEXT NOT NULL,
        tanggalMulai TEXT NOT NULL,
        tanggalSelesai TEXT NOT NULL,
        totalBiayaSewa INTEGER NOT NULL,
        status TEXT NOT NULL,
        waktuKembaliAktual TEXT,
        denda INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (motorId) REFERENCES $tableMotors (id) ON DELETE CASCADE
      )
    ''');
  }

  // ===========================================================================
  // CRUD MOTOR
  // ===========================================================================

  Future<int> insertMotor(Motor motor) async {
    final db = await database;
    final map = motor.toMap()..remove('id');
    return db.insert(tableMotors, map);
  }

  Future<List<Motor>> getMotors() async {
    final db = await database;
    final maps = await db.query(tableMotors, orderBy: 'id DESC');
    return maps.map((m) => Motor.fromMap(m)).toList();
  }

  Future<int> updateMotor(Motor motor) async {
    final db = await database;
    return db.update(
      tableMotors,
      motor.toMap(),
      where: 'id = ?',
      whereArgs: [motor.id],
    );
  }

  Future<int> deleteMotor(int id) async {
    final db = await database;
    return db.delete(
      tableMotors,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<bool> isPlatNomorExists(String platNomor, {int? excludeId}) async {
    final db = await database;
    final normalized = platNomor.trim().toUpperCase();
    final result = await db.query(
      tableMotors,
      where: excludeId != null
          ? 'UPPER(platNomor) = ? AND id != ?'
          : 'UPPER(platNomor) = ?',
      whereArgs: excludeId != null ? [normalized, excludeId] : [normalized],
    );
    return result.isNotEmpty;
  }

  // ===========================================================================
  // CRUD BOOKING
  // ===========================================================================

  Future<int> insertBooking(Booking booking) async {
    final db = await database;
    final map = booking.toMap()..remove('id');
    return db.insert(tableBookings, map);
  }

  Future<List<Booking>> getBookings() async {
    final db = await database;
    final maps = await db.query(tableBookings, orderBy: 'id DESC');
    return maps.map((b) => Booking.fromMap(b)).toList();
  }

  Future<int> updateBooking(Booking booking) async {
    final db = await database;
    return db.update(
      tableBookings,
      booking.toMap(),
      where: 'id = ?',
      whereArgs: [booking.id],
    );
  }

  Future<int> deleteBooking(int id) async {
    final db = await database;
    return db.delete(
      tableBookings,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Mengisi data contoh armada motor secara opsional.
  Future<void> seedSampleMotors() async {
    final samples = [
      const Motor(
        merek: 'Honda Vario 160',
        platNomor: 'DK 1234 AB',
        tarifHarian: 75000,
      ),
      const Motor(
        merek: 'Yamaha NMAX 155',
        platNomor: 'DK 5678 CD',
        tarifHarian: 100000,
      ),
      const Motor(
        merek: 'Honda Scoopy',
        platNomor: 'DK 9012 EF',
        tarifHarian: 75000,
      ),
      const Motor(
        merek: 'Yamaha Aerox 155',
        platNomor: 'DK 3456 GH',
        tarifHarian: 90000,
      ),
    ];

    for (final motor in samples) {
      final exists = await isPlatNomorExists(motor.platNomor);
      if (!exists) {
        await insertMotor(motor);
      }
    }
  }
}
