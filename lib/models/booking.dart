/// Model data untuk transaksi pemesanan (booking) sewa motor.
class Booking {
  static const String statusAktif = 'aktif';
  static const String statusSelesai = 'selesai';

  final int? id;
  final int motorId;
  final String namaPenyewa;
  final DateTime tanggalMulai;
  final DateTime tanggalSelesai;
  final int totalBiayaSewa;
  final String status;
  final DateTime? waktuKembaliAktual;
  final int denda;

  const Booking({
    this.id,
    required this.motorId,
    required this.namaPenyewa,
    required this.tanggalMulai,
    required this.tanggalSelesai,
    required this.totalBiayaSewa,
    this.status = statusAktif,
    this.waktuKembaliAktual,
    this.denda = 0,
  });

  /// Mengonversi objek [Booking] ke dalam bentuk [Map] untuk SQLite/JSON.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'motorId': motorId,
      'namaPenyewa': namaPenyewa,
      'tanggalMulai': tanggalMulai.toIso8601String(),
      'tanggalSelesai': tanggalSelesai.toIso8601String(),
      'totalBiayaSewa': totalBiayaSewa,
      'status': status,
      'waktuKembaliAktual': waktuKembaliAktual?.toIso8601String(),
      'denda': denda,
    };
  }

  /// Membuat objek [Booking] dari [Map] hasil query SQLite atau JSON.
  factory Booking.fromMap(Map<String, dynamic> map) {
    return Booking(
      id: map['id'] as int?,
      motorId: map['motorId'] as int,
      namaPenyewa: map['namaPenyewa'] as String,
      tanggalMulai: DateTime.parse(map['tanggalMulai'] as String),
      tanggalSelesai: DateTime.parse(map['tanggalSelesai'] as String),
      totalBiayaSewa: map['totalBiayaSewa'] as int,
      status: map['status'] as String? ?? statusAktif,
      waktuKembaliAktual: map['waktuKembaliAktual'] != null
          ? DateTime.parse(map['waktuKembaliAktual'] as String)
          : null,
      denda: (map['denda'] as int?) ?? 0,
    );
  }

  /// Alias untuk serialisasi JSON.
  Map<String, dynamic> toJson() => toMap();

  /// Alias untuk deserialisasi JSON.
  factory Booking.fromJson(Map<String, dynamic> json) => Booking.fromMap(json);

  /// Membuat salinan objek [Booking] dengan nilai field yang dapat diubah.
  Booking copyWith({
    int? id,
    int? motorId,
    String? namaPenyewa,
    DateTime? tanggalMulai,
    DateTime? tanggalSelesai,
    int? totalBiayaSewa,
    String? status,
    DateTime? waktuKembaliAktual,
    bool clearWaktuKembaliAktual = false,
    int? denda,
  }) {
    return Booking(
      id: id ?? this.id,
      motorId: motorId ?? this.motorId,
      namaPenyewa: namaPenyewa ?? this.namaPenyewa,
      tanggalMulai: tanggalMulai ?? this.tanggalMulai,
      tanggalSelesai: tanggalSelesai ?? this.tanggalSelesai,
      totalBiayaSewa: totalBiayaSewa ?? this.totalBiayaSewa,
      status: status ?? this.status,
      waktuKembaliAktual: clearWaktuKembaliAktual
          ? null
          : (waktuKembaliAktual ?? this.waktuKembaliAktual),
      denda: denda ?? this.denda,
    );
  }
}
