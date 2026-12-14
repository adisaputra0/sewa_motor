import 'package:flutter_test/flutter_test.dart';
import 'package:sewa_motor/logic/rental_rules.dart';
import 'package:sewa_motor/models/booking.dart';
import 'package:sewa_motor/models/motor.dart';

void main() {
  group('RentalRules - Perhitungan Biaya Sewa & Promo Mingguan', () {
    test('1. Sewa 3 hari dengan tarif Rp75.000 menghasilkan Rp225.000', () {
      final mulai = DateTime(2026, 1, 1);
      final selesai = DateTime(2026, 1, 4);

      final biaya = RentalRules.hitungTotalBiayaSewa(
        tanggalMulai: mulai,
        tanggalSelesai: selesai,
        tarifHarian: 75000,
      );

      expect(biaya, 225000);
    });

    test('2. Sewa 8 hari dengan tarif Rp75.000 (7 bayar 6 + 1) menghasilkan Rp525.000', () {
      final mulai = DateTime(2026, 1, 1);
      final selesai = DateTime(2026, 1, 9);

      final biaya = RentalRules.hitungTotalBiayaSewa(
        tanggalMulai: mulai,
        tanggalSelesai: selesai,
        tarifHarian: 75000,
      );

      expect(biaya, 525000);
    });

    test('3. Sewa 14 hari dengan tarif Rp75.000 (bayar 12 hari) menghasilkan Rp900.000', () {
      final mulai = DateTime(2026, 1, 1);
      final selesai = DateTime(2026, 1, 15);

      final biaya = RentalRules.hitungTotalBiayaSewa(
        tanggalMulai: mulai,
        tanggalSelesai: selesai,
        tarifHarian: 75000,
      );

      expect(biaya, 900000);
    });

    test('Sewa di hari yang sama dihitung minimal 1 hari (Rp75.000)', () {
      final tanggal = DateTime(2026, 1, 1);

      final biaya = RentalRules.hitungTotalBiayaSewa(
        tanggalMulai: tanggal,
        tanggalSelesai: tanggal,
        tarifHarian: 75000,
      );

      expect(biaya, 75000);
    });
  });

  group('RentalRules - Perhitungan Denda Keterlambatan', () {
    test('4. Denda terlambat 2 jam 10 menit menghasilkan Rp30.000', () {
      final batas = DateTime(2026, 1, 4, 10, 0);
      final aktual = DateTime(2026, 1, 4, 12, 10);

      final denda = RentalRules.hitungDenda(
        batasKembali: batas,
        waktuKembaliAktual: aktual,
        tarifHarian: 75000,
      );

      expect(denda, 30000);
    });

    test('5. Denda terlambat 12 jam dibatasi maksimal tarif 1 hari (Rp75.000)', () {
      final batas = DateTime(2026, 1, 4, 10, 0);
      final aktual = DateTime(2026, 1, 4, 22, 0);

      final denda = RentalRules.hitungDenda(
        batasKembali: batas,
        waktuKembaliAktual: aktual,
        tarifHarian: 75000,
      );

      expect(denda, 75000);
    });

    test('6. Tidak terlambat atau kembali lebih awal menghasilkan denda Rp0', () {
      final batas = DateTime(2026, 1, 4, 10, 0);
      final tepatWaktu = DateTime(2026, 1, 4, 10, 0);
      final lebihAwal = DateTime(2026, 1, 4, 8, 30);

      expect(
        RentalRules.hitungDenda(
          batasKembali: batas,
          waktuKembaliAktual: tepatWaktu,
        ),
        0,
      );
      expect(
        RentalRules.hitungDenda(
          batasKembali: batas,
          waktuKembaliAktual: lebihAwal,
        ),
        0,
      );
    });
  });

  group('RentalRules - Validasi Jadwal Bertumpuk (Overlap)', () {
    test('7. Deteksi jadwal bertumpuk di tengah, di tanggal batas, dan tidak bertumpuk', () {
      final startA = DateTime(2026, 2, 10);
      final endA = DateTime(2026, 2, 15);

      // Beririsan di tengah (12 Feb - 14 Feb)
      expect(
        RentalRules.isOverlap(
          startA,
          endA,
          DateTime(2026, 2, 12),
          DateTime(2026, 2, 14),
        ),
        isTrue,
      );

      // Beririsan tepat di tanggal batas (mulai == selesai booking lain: 15 Feb - 18 Feb)
      expect(
        RentalRules.isOverlap(
          startA,
          endA,
          DateTime(2026, 2, 15),
          DateTime(2026, 2, 18),
        ),
        isTrue,
      );

      // Tidak bertumpuk sebelum (1 Feb - 9 Feb)
      expect(
        RentalRules.isOverlap(
          startA,
          endA,
          DateTime(2026, 2, 1),
          DateTime(2026, 2, 9),
        ),
        isFalse,
      );

      // Tidak bertumpuk sesudah (16 Feb - 20 Feb)
      expect(
        RentalRules.isOverlap(
          startA,
          endA,
          DateTime(2026, 2, 16),
          DateTime(2026, 2, 20),
        ),
        isFalse,
      );
    });

    test('Booking berstatus selesai tidak memblokir booking baru', () {
      final bookings = [
        Booking(
          id: 1,
          motorId: 10,
          namaPenyewa: 'Andi',
          tanggalMulai: DateTime(2026, 3, 1),
          tanggalSelesai: DateTime(2026, 3, 5),
          totalBiayaSewa: 300000,
          status: Booking.statusSelesai,
        ),
      ];

      final tersedia = RentalRules.isMotorTersedia(
        motorId: 10,
        tanggalMulai: DateTime(2026, 3, 2),
        tanggalSelesai: DateTime(2026, 3, 4),
        bookings: bookings,
      );

      expect(tersedia, isTrue);
    });
  });

  group('Model Serialisasi - Motor & Booking', () {
    test('8. Serialisasi Motor (toMap & fromMap) berjalan akurat', () {
      const motor = Motor(
        id: 1,
        merek: 'Honda Vario 160',
        platNomor: 'DK 1234 AB',
        tarifHarian: 75000,
        fotoPath: '/storage/emulated/0/vario.jpg',
      );

      final map = motor.toMap();
      final decoded = Motor.fromMap(map);

      expect(decoded.id, 1);
      expect(decoded.merek, 'Honda Vario 160');
      expect(decoded.platNomor, 'DK 1234 AB');
      expect(decoded.tarifHarian, 75000);
      expect(decoded.fotoPath, '/storage/emulated/0/vario.jpg');
    });

    test('Serialisasi Booking (toMap & fromMap) berjalan akurat', () {
      final booking = Booking(
        id: 2,
        motorId: 1,
        namaPenyewa: 'Budi Santoso',
        tanggalMulai: DateTime(2026, 4, 1),
        tanggalSelesai: DateTime(2026, 4, 4),
        totalBiayaSewa: 225000,
        status: Booking.statusAktif,
        waktuKembaliAktual: null,
        denda: 0,
      );

      final map = booking.toMap();
      final decoded = Booking.fromMap(map);

      expect(decoded.id, 2);
      expect(decoded.motorId, 1);
      expect(decoded.namaPenyewa, 'Budi Santoso');
      expect(decoded.tanggalMulai, DateTime(2026, 4, 1));
      expect(decoded.tanggalSelesai, DateTime(2026, 4, 4));
      expect(decoded.totalBiayaSewa, 225000);
      expect(decoded.status, Booking.statusAktif);
      expect(decoded.waktuKembaliAktual, isNull);
      expect(decoded.denda, 0);
    });
  });
}
