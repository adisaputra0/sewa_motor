import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/motor.dart';
import '../providers/rental_provider.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/error_state_widget.dart';
import '../widgets/loading_widget.dart';
import '../widgets/motor_card.dart';
import 'booking_form_screen.dart';
import 'motor_form_screen.dart';

/// Layar daftar armada motor dengan filter merek, rentang harga (Bonus),
/// dan pengecekan ketersediaan motor pada tanggal tertentu.
class MotorListScreen extends StatelessWidget {
  const MotorListScreen({super.key});

  Future<void> _pickAvailabilityDateRange(
    BuildContext context,
    RentalProvider provider,
  ) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: provider.filterTanggalMulai != null
          ? DateTimeRange(
              start: provider.filterTanggalMulai!,
              end: provider.filterTanggalSelesai ?? provider.filterTanggalMulai!,
            )
          : DateTimeRange(start: now, end: now.add(const Duration(days: 1))),
    );

    if (picked != null) {
      provider.setFilterTanggal(mulai: picked.start, selesai: picked.end);
    }
  }

  void _showPriceFilterDialog(BuildContext context, RentalProvider provider) {
    final minController = TextEditingController(
      text: provider.minHarga?.toString() ?? '',
    );
    final maxController = TextEditingController(
      text: provider.maxHarga?.toString() ?? '',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Filter Rentang Harga'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: minController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Harga Minimum (Rp)',
                hintText: 'Contoh: 50000',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: maxController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Harga Maksimum (Rp)',
                hintText: 'Contoh: 100000',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              provider.setFilterHarga(minHarga: null, maxHarga: null);
              Navigator.pop(ctx);
            },
            child: const Text('Reset'),
          ),
          FilledButton(
            onPressed: () {
              final min = int.tryParse(minController.text.trim());
              final max = int.tryParse(maxController.text.trim());
              provider.setFilterHarga(minHarga: min, maxHarga: max);
              Navigator.pop(ctx);
            },
            child: const Text('Terapkan'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    RentalProvider provider,
    Motor motor,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Motor?'),
        content: Text(
          'Yakin ingin menghapus ${motor.merek} (${motor.platNomor})? '
          'Riwayat booking terkait juga akan terhapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && motor.id != null) {
      final error = await provider.deleteMotor(motor.id!);
      if (!context.mounted) return;
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Armada Motor'),
        actions: [
          Consumer<RentalProvider>(
            builder: (context, provider, _) {
              if (!provider.hasActiveFilters) return const SizedBox.shrink();
              return TextButton.icon(
                onPressed: provider.clearFilters,
                icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
                label: const Text('Reset'),
              );
            },
          ),
        ],
      ),
      body: Consumer<RentalProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const LoadingWidget(message: 'Memuat armada motor...');
          }
          if (provider.errorMessage != null) {
            return ErrorStateWidget(
              message: provider.errorMessage!,
              onRetry: provider.loadData,
            );
          }

          if (provider.motors.isEmpty) {
            return EmptyStateWidget(
              icon: Icons.two_wheeler_rounded,
              title: 'Belum Ada Armada Motor',
              subtitle:
                  'Tambahkan motor baru atau isi data contoh untuk mulai mengelola rental.',
              action: Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MotorFormScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah Motor'),
                  ),
                  OutlinedButton.icon(
                    onPressed: provider.seedSampleMotors,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Isi Data Contoh'),
                  ),
                ],
              ),
            );
          }

          final filtered = provider.filteredMotors;

          return Column(
            children: [
              _buildFilterBar(context, provider),
              Expanded(
                child: filtered.isEmpty
                    ? EmptyStateWidget(
                        icon: Icons.search_off_rounded,
                        title: 'Tidak Ada Motor Cocok',
                        subtitle:
                            'Tidak ada motor yang sesuai dengan filter merek, harga, atau tanggal yang dipilih.',
                        action: OutlinedButton(
                          onPressed: provider.clearFilters,
                          child: const Text('Reset Semua Filter'),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(top: 4, bottom: 80),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final motor = filtered[index];
                          return MotorCard(
                            motor: motor,
                            onBook: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      BookingFormScreen(initialMotor: motor),
                                ),
                              );
                            },
                            onEdit: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => MotorFormScreen(motor: motor),
                                ),
                              );
                            },
                            onDelete: () =>
                                _confirmDelete(context, provider, motor),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MotorFormScreen()),
          );
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Motor'),
      ),
    );
  }

  Widget _buildFilterBar(BuildContext context, RentalProvider provider) {
    final hasDate = provider.filterTanggalMulai != null;
    final hasPrice = provider.minHarga != null || provider.maxHarga != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // Filter Cek Ketersediaan Tanggal
            FilterChip(
              avatar: const Icon(Icons.date_range_rounded, size: 18),
              label: Text(
                hasDate
                    ? '${AppFormatters.formatDate(provider.filterTanggalMulai!)} - ${AppFormatters.formatDate(provider.filterTanggalSelesai ?? provider.filterTanggalMulai!)}'
                    : 'Cek Tanggal Tersedia',
              ),
              selected: hasDate,
              onSelected: (_) => _pickAvailabilityDateRange(context, provider),
            ),
            const SizedBox(width: 8),
            // Filter Merek (Bonus)
            DropdownButtonHideUnderline(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButton<String>(
                  value: provider.selectedMerek,
                  isDense: true,
                  items: provider.availableMerekList.map((merek) {
                    return DropdownMenuItem<String>(
                      value: merek,
                      child: Text(merek == 'Semua' ? 'Semua Merek' : merek),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) provider.setFilterMerek(val);
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Filter Rentang Harga (Bonus)
            FilterChip(
              avatar: const Icon(Icons.payments_outlined, size: 18),
              label: Text(
                hasPrice
                    ? 'Rp${provider.minHarga ?? 0} - Rp${provider.maxHarga ?? "∞"}'
                    : 'Rentang Harga',
              ),
              selected: hasPrice,
              onSelected: (_) => _showPriceFilterDialog(context, provider),
            ),
          ],
        ),
      ),
    );
  }
}
