import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/booking.dart';
import '../providers/rental_provider.dart';
import '../widgets/booking_card.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/error_state_widget.dart';
import '../widgets/loading_widget.dart';
import 'booking_form_screen.dart';
import 'return_motor_screen.dart';

/// Layar daftar booking aktif dan riwayat sewa yang sudah selesai.
class BookingListScreen extends StatelessWidget {
  const BookingListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Daftar & Riwayat Sewa'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Aktif'),
              Tab(text: 'Selesai'),
            ],
          ),
        ),
        body: Consumer<RentalProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading) {
              return const LoadingWidget(message: 'Memuat data booking...');
            }
            if (provider.errorMessage != null) {
              return ErrorStateWidget(
                message: provider.errorMessage!,
                onRetry: provider.loadData,
              );
            }

            return TabBarView(
              children: [
                _BookingTabList(
                  bookings: provider.activeBookings,
                  emptyTitle: 'Tidak Ada Sewa Aktif',
                  emptySubtitle: 'Semua motor sedang tersedia atau belum ada booking.',
                  isAktif: true,
                ),
                _BookingTabList(
                  bookings: provider.completedBookings,
                  emptyTitle: 'Belum Ada Riwayat Selesai',
                  emptySubtitle: 'Transaksi yang sudah dikembalikan akan muncul di sini.',
                  isAktif: false,
                ),
              ],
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
      ),
    );
  }
}

class _BookingTabList extends StatelessWidget {
  final List<Booking> bookings;
  final String emptyTitle;
  final String emptySubtitle;
  final bool isAktif;

  const _BookingTabList({
    required this.bookings,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.isAktif,
  });

  @override
  Widget build(BuildContext context) {
    if (bookings.isEmpty) {
      return EmptyStateWidget(
        icon: isAktif ? Icons.event_available_rounded : Icons.history_rounded,
        title: emptyTitle,
        subtitle: emptySubtitle,
      );
    }

    final provider = context.read<RentalProvider>();
    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 80),
      itemCount: bookings.length,
      itemBuilder: (context, index) {
        final booking = bookings[index];
        final motor = provider.getMotorById(booking.motorId);
        return BookingCard(
          booking: booking,
          motor: motor,
          onReturn: isAktif
              ? () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReturnMotorScreen(booking: booking),
                    ),
                  );
                }
              : null,
        );
      },
    );
  }
}
