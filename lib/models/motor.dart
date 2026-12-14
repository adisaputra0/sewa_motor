/// Model data untuk armada motor yang disewakan.
class Motor {
  final int? id;
  final String merek;
  final String platNomor;
  final int tarifHarian;
  final String? fotoPath;

  const Motor({
    this.id,
    required this.merek,
    required this.platNomor,
    required this.tarifHarian,
    this.fotoPath,
  });

  /// Mengonversi objek [Motor] ke dalam bentuk [Map] untuk SQLite/JSON.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'merek': merek,
      'platNomor': platNomor,
      'tarifHarian': tarifHarian,
      'fotoPath': fotoPath,
    };
  }

  /// Membuat objek [Motor] dari [Map] hasil query SQLite atau JSON.
  factory Motor.fromMap(Map<String, dynamic> map) {
    return Motor(
      id: map['id'] as int?,
      merek: map['merek'] as String,
      platNomor: map['platNomor'] as String,
      tarifHarian: map['tarifHarian'] as int,
      fotoPath: map['fotoPath'] as String?,
    );
  }

  /// Alias untuk serialisasi JSON.
  Map<String, dynamic> toJson() => toMap();

  /// Alias untuk deserialisasi JSON.
  factory Motor.fromJson(Map<String, dynamic> json) => Motor.fromMap(json);

  /// Membuat salinan objek [Motor] dengan nilai field yang dapat diubah.
  Motor copyWith({
    int? id,
    String? merek,
    String? platNomor,
    int? tarifHarian,
    String? fotoPath,
    bool clearFotoPath = false,
  }) {
    return Motor(
      id: id ?? this.id,
      merek: merek ?? this.merek,
      platNomor: platNomor ?? this.platNomor,
      tarifHarian: tarifHarian ?? this.tarifHarian,
      fotoPath: clearFotoPath ? null : (fotoPath ?? this.fotoPath),
    );
  }
}
