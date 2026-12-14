import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/rental_rules.dart';
import '../models/booking.dart';
import '../providers/rental_provider.dart';
import '../utils/formatters.dart';

/// Layar pengembalian motor dengan kalkulasi keterlambatan dan denda otomatis.
class ReturnMotorScreen extends StatefulWidget {
  final Booking booking;

  const ReturnMotorScreen({super.key, required this.booking});

  @override
  State<ReturnMotorScreen> createState() => _ReturnMotorScreenState();
}

class _ReturnMotorScreenState extends State<ReturnMotorScreen> {
  late DateTime _waktuKembaliAktual;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _waktuKembaliAktual = DateTime.now();
  }

  Future<void> _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _waktuKembaliAktual,
      firstDate: widget.booking.tanggalMulai,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_waktuKembaliAktual),
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _waktuKembaliAktual = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  Future<void> _confirmReturn() async {
    setState(() => _isSaving = true);

    final provider = context.read<RentalProvider>();
    final error = await provider.completeBooking(
      booking: widget.booking,
      waktuKembaliAktual: _waktuKembaliAktual,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pengembalian motor berhasil diproses')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RentalProvider>();
    final motor = provider.getMotorById(widget.booking.motorId);
    final tarifHarian = motor?.tarifHarian ?? RentalRules.defaultTarifHarian;

    final selisihMenit =
        _waktuKembaliAktual.difference(widget.booking.tanggalSelesai).inMinutes;
    final jamTerlambat = selisihMenit > 0 ? (selisihMenit / 60).ceil() : 0;
    final denda = RentalRules.hitungDenda(
      batasKembali: widget.booking.tanggalSelesai,
      waktuKembaliAktual: _waktuKembaliAktual,
      tarifHarian: tarifHarian,
    );
    final totalAkhir = widget.booking.totalBiayaSewa + denda;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengembalian Motor'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Detail Sewa',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 10),
                  _InfoRow(label: 'Penyewa', value: widget.booking.namaPenyewa),
                  _InfoRow(
                    label: 'Motor',
                    value: motor != null
                        ? '${motor.merek} (${motor.platNomor})'
                        : 'Motor #${widget.booking.motorId}',
                  ),
                  _InfoRow(
                    label: 'Tanggal Mulai',
                    value: AppFormatters.formatDate(widget.booking.tanggalMulai),
                  ),
                  _InfoRow(
                    label: 'Batas Kembali',
                    value:
                        AppFormatters.formatDateTime(widget.booking.tanggalSelesai),
                  ),
                  _InfoRow(
                    label: 'Biaya Sewa Awal',
                    value: AppFormatters.formatRupiah(
                      widget.booking.totalBiayaSewa,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.access_time_rounded),
              title: const Text('Waktu Kembali Aktual'),
              subtitle: Text(AppFormatters.formatDateTime(_waktuKembaliAktual)),
              trailing: TextButton(
                onPressed: _pickDateTime,
                child: const Text('Ubah'),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: denda > 0
                ? colorScheme.errorContainer.withValues(alpha: 0.45)
                : colorScheme.primaryContainer.withValues(alpha: 0.45),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kalkulasi Denda & Total',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 10),
                  _InfoRow(
                    label: 'Status Keterlambatan',
                    value: jamTerlambat > 0
                        ? 'Terlambat $jamTerlambat jam'
                        : 'Tepat Waktu',
                  ),
                  _InfoRow(
                    label: 'Denda (${AppFormatters.formatRupiah(RentalRules.dendaPerJam)}/jam, maks 1 hari)',
                    value: AppFormatters.formatRupiah(denda),
                  ),
                  const Divider(height: 20),
                  _InfoRow(
                    label: 'Total Akhir',
                    value: AppFormatters.formatRupiah(totalAkhir),
                    isBold: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _isSaving ? null : _confirmReturn,
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_circle_outline_rounded),
            label: const Text('Konfirmasi Selesai'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _InfoRow({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = isBold
        ? Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.bold)
        : Theme.of(context).textTheme.bodyMedium;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
