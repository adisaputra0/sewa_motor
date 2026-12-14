import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/rental_provider.dart';
import '../utils/formatters.dart';
import '../widgets/booking_card.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/error_state_widget.dart';
import '../widgets/loading_widget.dart';
import 'booking_form_screen.dart';
import 'booking_list_screen.dart';
import 'motor_list_screen.dart';
import 'return_motor_screen.dart';

/// Dashboard utama aplikasi Sewa Motor untuk Wisatawan.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sewa Motor Wisata'),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat Ulang Data',
            onPressed: () => context.read<RentalProvider>().loadData(),
          ),
        ],
      ),
      body: Consumer<RentalProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.motors.isEmpty) {
            return const LoadingWidget(message: 'Memuat data rental...');
          }

          if (provider.errorMessage != null && provider.motors.isEmpty) {
            return ErrorStateWidget(
              message: provider.errorMessage!,
              onRetry: provider.loadData,
            );
          }

          final activeBookings = provider.activeBookings;

          return RefreshIndicator(
            onRefresh: provider.loadData,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                _buildStatsSection(context, provider),
                const SizedBox(height: 8),
                _buildQuickMenu(context),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Sewa Aktif Terbaru',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const BookingListScreen(),
                            ),
                          );
                        },
                        child: const Text('Lihat Semua'),
                      ),
                    ],
                  ),
                ),
                if (activeBookings.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: EmptyStateWidget(
                      icon: Icons.event_available_rounded,
                      title: 'Belum Ada Sewa Aktif',
                      subtitle:
                          'Buat booking baru untuk mulai menyewakan armada motor kepada wisatawan.',
                    ),
                  )
                else
                  ...activeBookings.take(5).map((booking) {
                    final motor = provider.getMotorById(booking.motorId);
                    return BookingCard(
                      booking: booking,
                      motor: motor,
                      onReturn: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ReturnMotorScreen(booking: booking),
                          ),
                        );
                      },
                    );
                  }),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const BookingFormScreen()),
          );
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Booking Baru'),
      ),
    );
  }

  Widget _buildStatsSection(BuildContext context, RentalProvider provider) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: 'Total Armada',
                  value: '${provider.totalMotor} Unit',
                  icon: Icons.two_wheeler_rounded,
                  color: colorScheme.primaryContainer,
                  onColor: colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  title: 'Sewa Aktif',
                  value: '${provider.totalSewaAktif} Transaksi',
                  icon: Icons.key_rounded,
                  color: colorScheme.secondaryContainer,
                  onColor: colorScheme.onSecondaryContainer,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _StatCard(
            title: 'Total Pendapatan (Sewa + Denda)',
            value: AppFormatters.formatRupiah(provider.totalPendapatan),
            icon: Icons.payments_rounded,
            color: colorScheme.tertiaryContainer,
            onColor: colorScheme.onTertiaryContainer,
            fullWidth: true,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickMenu(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Menu Cepat',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MenuTile(
                  icon: Icons.garage_rounded,
                  label: 'Armada Motor',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MotorListScreen(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MenuTile(
                  icon: Icons.add_box_rounded,
                  label: 'Buat Booking',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const BookingFormScreen(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MenuTile(
                  icon: Icons.receipt_long_rounded,
                  label: 'Riwayat Sewa',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const BookingListScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Color onColor;
  final bool fullWidth;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.onColor,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, size: 32, color: onColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: onColor.withValues(alpha: 0.85),
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: onColor,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Ink(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Column(
          children: [
            Icon(icon, color: colorScheme.primary, size: 28),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
