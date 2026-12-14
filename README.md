# Sewa Motor untuk Wisatawan

## Identitas Mahasiswa
- **Nama Lengkap:** `I Putu Adi Saputra`
- **NIM:** `2401020041`
- **Kelas / Program Studi:** `IF PAGI 2 / Informatika`
- **Judul Aplikasi:** **Sewa Motor untuk Wisatawan**

---

## Deskripsi Singkat Aplikasi
**Sewa Motor untuk Wisatawan** adalah aplikasi mobile berbasis Flutter untuk mengelola operasional penyewaan sepeda motor bagi wisatawan. Aplikasi ini dilengkapi dengan pendataan armada motor, pemesanan (booking) dengan validasi anti-bentrok jadwal, pengecekan ketersediaan motor pada tanggal tertentu, filter merek dan rentang harga, serta proses pengembalian motor dengan kalkulasi denda keterlambatan otomatis. Seluruh data tersimpan secara persisten menggunakan database lokal SQLite (`sqflite`).

---

## Daftar Fitur & Aturan Bisnis

### Fitur Utama
1. **Dashboard Utama:** Ringkasan total armada, transaksi sewa aktif, total pendapatan (sewa + denda), menu navigasi cepat, dan daftar sewa aktif terbaru.
2. **Manajemen Armada Motor (CRUD):** Tambah, ubah, hapus data motor (merek, plat nomor unik, tarif harian, foto opsional dari galeri/kamera) serta tombol **Isi Data Contoh** pada tampilan kosong.
3. **Cek Ketersediaan Tanggal:** Filter daftar motor yang bebas dari booking aktif pada rentang tanggal tertentu.
4. **Filter Merek & Rentang Harga (Fitur Bonus):** Menyaring daftar motor berdasarkan merek dan batas harga minimum/maksimum.
5. **Booking Anti-Bentrok Jadwal:** Estimasi biaya sewa secara real-time dan penolakan otomatis jika motor sudah dipesan pada tanggal yang beririsan.
6. **Pengembalian Motor & Denda Otomatis:** Pemilihan waktu kembali aktual, kalkulasi keterlambatan dan denda real-time, serta pembaruan status menjadi `selesai`.

### Aturan Bisnis (`lib/logic/rental_rules.dart`)
- **Tarif Dasar:** Default `Rp75.000` per hari (dapat dikustomisasi per motor).
- **Promo Mingguan:** Setiap **7 hari penuh** hanya dibayar **6 hari**:
  `hariBayar = (totalHari ~/ 7) * 6 + (totalHari % 7)`
- **Denda Keterlambatan:** `Rp10.000` per jam dengan pembulatan ke atas (*ceiling*) untuk jam berjalan, dan dibatasi maksimal sebesar **tarif 1 hari** (`Rp75.000` untuk tarif default).
- **Validasi Overlap:** Rentang tanggal dicek secara inklusif (termasuk tanggal batas) hanya terhadap booking berstatus `aktif`.

---

## Cara Menjalankan Aplikasi & Unit Test

### 1. Instalasi & Menjalankan Aplikasi
```bash
git clone https://github.com/adisaputra0/sewa_motor.git
cd sewa_motor
flutter pub get
flutter run
```

### 2. Menjalankan Unit Test
```bash
flutter test
```

### 3. Build APK Release
```bash
flutter build apk --release
```
File APK hasil build akan tersedia di `build/app/outputs/flutter-apk/app-release.apk`.

---

## Screenshot Aplikasi

| Dashboard Utama | Daftar Armada & Filter |
| :---: | :---: |
| ![Dashboard Utama](assets/screenshots/1_home.png) | ![Daftar Armada Motor](assets/screenshots/2_motor_list.png) |

| Form Booking & Estimasi | Pengembalian & Denda |
| :---: | :---: |
| ![Form Booking](assets/screenshots/3_booking_form.png) | ![Pengembalian Motor](assets/screenshots/4_return_motor.png) |
