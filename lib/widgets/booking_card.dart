import 'package:material_ui/material_ui.dart';

import '../models/booking.dart';
import '../models/motor.dart';
import '../utils/formatters.dart';

/// Kartu tampilan item transaksi booking.
class BookingCard extends StatelessWidget {
  final Booking booking;
  final Motor? motor;
  final VoidCallback? onReturn;

  const BookingCard({
    super.key,
    required this.booking,
    this.motor,
    this.onReturn,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isAktif = booking.status == Booking.statusAktif;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    booking.namaPenyewa,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                Chip(
                  label: Text(
                    isAktif ? 'Aktif' : 'Selesai',
                    style: TextStyle(
                      color: isAktif
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSecondaryContainer,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  backgroundColor: isAktif
                      ? colorScheme.primaryContainer
                      : colorScheme.secondaryContainer,
                  side: BorderSide.none,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  Icons.two_wheeler_rounded,
                  size: 16,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    motor != null
                        ? '${motor!.merek} (${motor!.platNomor})'
                        : 'Motor #${booking.motorId}',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.date_range_rounded,
                  size: 16,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${AppFormatters.formatDate(booking.tanggalMulai)} - ${AppFormatters.formatDate(booking.tanggalSelesai)}',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            const Divider(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sewa: ${AppFormatters.formatRupiah(booking.totalBiayaSewa)}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                    ),
                    if (!isAktif)
                      Text(
                        'Denda: ${AppFormatters.formatRupiah(booking.denda)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: booking.denda > 0
                                  ? colorScheme.error
                                  : colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                  ],
                ),
                if (isAktif && onReturn != null)
                  FilledButton.icon(
                    onPressed: onReturn,
                    icon: const Icon(Icons.assignment_return_rounded, size: 18),
                    label: const Text('Kembalikan'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
