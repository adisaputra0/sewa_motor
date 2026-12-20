import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/rental_rules.dart';
import '../models/motor.dart';
import '../providers/rental_provider.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state_widget.dart';
import 'motor_form_screen.dart';

/// Form pembuatan booking baru dengan estimasi biaya real-time dan validasi overlap.
class BookingFormScreen extends StatefulWidget {
  final Motor? initialMotor;

  const BookingFormScreen({super.key, this.initialMotor});

  @override
  State<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends State<BookingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();

  Motor? _selectedMotor;
  late DateTime _tanggalMulai;
  late DateTime _tanggalSelesai;
  bool _isSaving = false;
  String? _overlapError;

  @override
  void initState() {
    super.initState();
    _selectedMotor = widget.initialMotor;
    final now = DateTime.now();
    _tanggalMulai = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    _tanggalSelesai = _tanggalMulai.add(const Duration(days: 1));
  }

  @override
  void dispose() {
    _namaController.dispose();
    super.dispose();
  }

  Future<void> _pickTanggalMulai() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _tanggalMulai,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_tanggalMulai),
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _tanggalMulai = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
      if (!_tanggalSelesai.isAfter(_tanggalMulai)) {
        _tanggalSelesai = _tanggalMulai.add(const Duration(days: 1));
      }
      _overlapError = null;
    });
  }

  Future<void> _pickTanggalSelesai() async {
    final initial = _tanggalSelesai.isBefore(_tanggalMulai)
        ? _tanggalMulai
        : _tanggalSelesai;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: RentalRules.normalizeDate(_tanggalMulai),
      lastDate: DateTime(2035),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_tanggalSelesai),
    );
    if (pickedTime == null || !mounted) return;

    final result = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    if (result.isBefore(_tanggalMulai)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Waktu selesai tidak boleh sebelum waktu mulai'),
        ),
      );
      return;
    }

    setState(() {
      _tanggalSelesai = result;
      _overlapError = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedMotor == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih motor terlebih dahulu')),
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _overlapError = null;
    });

    final provider = context.read<RentalProvider>();
    final error = await provider.createBooking(
      motor: _selectedMotor!,
      namaPenyewa: _namaController.text.trim(),
      tanggalMulai: _tanggalMulai,
      tanggalSelesai: _tanggalSelesai,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (error != null) {
      setState(() => _overlapError = error);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Booking berhasil dibuat')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RentalProvider>();
    final motors = provider.motors;

    if (motors.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Booking Baru')),
        body: EmptyStateWidget(
          icon: Icons.two_wheeler_rounded,
          title: 'Belum Ada Armada Motor',
          subtitle: 'Tambahkan data motor terlebih dahulu sebelum membuat booking.',
          action: FilledButton.icon(
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const MotorFormScreen()),
              );
            },
            icon: const Icon(Icons.add),
            label: const Text('Tambah Motor'),
          ),
        ),
      );
    }

    _selectedMotor ??= motors.first;

    final totalHari = RentalRules.hitungTotalHari(_tanggalMulai, _tanggalSelesai);
    final hariBayar = RentalRules.hitungHariBayar(totalHari);
    final tarif = _selectedMotor!.tarifHarian;
    final totalBiaya = RentalRules.hitungTotalBiayaSewa(
      tanggalMulai: _tanggalMulai,
      tanggalSelesai: _tanggalSelesai,
      tarifHarian: tarif,
    );
    final hematHari = totalHari - hariBayar;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Booking Baru')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<int>(
              initialValue: _selectedMotor!.id,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Pilih Motor',
                prefixIcon: Icon(Icons.two_wheeler_rounded),
                border: OutlineInputBorder(),
              ),
              items: motors.map((m) {
                return DropdownMenuItem<int>(
                  value: m.id,
                  child: Text(
                    '${m.merek} (${m.platNomor}) - ${AppFormatters.formatRupiah(m.tarifHarian)}/hr',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                );
              }).toList(),
              onChanged: (id) {
                if (id == null) return;
                setState(() {
                  _selectedMotor = motors.firstWhere((m) => m.id == id);
                  _overlapError = null;
                });
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _namaController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nama Penyewa (Wisatawan)',
                hintText: 'Contoh: Budi Santoso',
                prefixIcon: Icon(Icons.person_outline_rounded),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama penyewa wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTanggalMulai,
                    icon: const Icon(Icons.calendar_today_rounded, size: 18),
                    label: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Mulai', style: TextStyle(fontSize: 11)),
                        Text(
                          AppFormatters.formatDateTime(_tanggalMulai),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 10,
                      ),
                      alignment: Alignment.centerLeft,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTanggalSelesai,
                    icon: const Icon(Icons.event_rounded, size: 18),
                    label: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Selesai', style: TextStyle(fontSize: 11)),
                        Text(
                          AppFormatters.formatDateTime(_tanggalSelesai),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 10,
                      ),
                      alignment: Alignment.centerLeft,
                    ),
                  ),
                ),
              ],
            ),
            if (_overlapError != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: colorScheme.error),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _overlapError!,
                        style: TextStyle(color: colorScheme.onErrorContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            Card(
              color: colorScheme.primaryContainer.withValues(alpha: 0.45),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Estimasi Biaya Sewa',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _SummaryRow(
                      label: 'Durasi Sewa',
                      value: '$totalHari hari',
                    ),
                    _SummaryRow(
                      label: 'Hari Dibayar (Promo 7=6)',
                      value: '$hariBayar hari',
                    ),
                    if (hematHari > 0)
                      _SummaryRow(
                        label: 'Gratis Promo Mingguan',
                        value: '$hematHari hari',
                      ),
                    _SummaryRow(
                      label: 'Tarif Harian',
                      value: AppFormatters.formatRupiah(tarif),
                    ),
                    const Divider(height: 20),
                    _SummaryRow(
                      label: 'Total Biaya Sewa',
                      value: AppFormatters.formatRupiah(totalBiaya),
                      isBold: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSaving ? null : _submit,
              icon: _isSaving
                  ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Icon(Icons.check_rounded),
              label: const Text('Konfirmasi Booking'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _SummaryRow({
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
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 8),
          Text(value, style: style),
        ],
      ),
    );
  }
}