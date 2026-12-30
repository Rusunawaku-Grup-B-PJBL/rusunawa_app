import 'package:flutter/material.dart';

import '../../housing/utils/formatters.dart';
import '../models/booking_record.dart';

class BookingCard extends StatelessWidget {
  const BookingCard({super.key, required this.booking, required this.onCancel});

  final BookingRecord booking;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bedroom_parent_outlined),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  booking.roomName,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _StatusChip(label: booking.statusLabel),
            ],
          ),
          const SizedBox(height: 12),
          _InfoLine(
            label: 'Masa sewa',
            value:
                '${formatTanggal(booking.startDate)} – ${formatTanggal(booking.endDate)}',
          ),
          _InfoLine(
            label: 'Penghuni',
            value:
                '${booking.occupants} orang · ${booking.durationMonths} bulan',
          ),
          _InfoLine(label: 'Deposit', value: formatRupiah(booking.deposit)),
          _InfoLine(label: 'Pembayaran', value: booking.paymentStatusLabel),
          const Divider(height: 22),
          Text(
            '${booking.checkinDone ? 'Check-in selesai' : 'Belum check-in'} · ${booking.checkoutDone ? 'Check-out selesai' : 'Belum check-out'}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (booking.status == 'aktif' &&
              booking.paymentStatus != 'terverifikasi' &&
              !booking.checkinDone)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onCancel,
                child: const Text('Batalkan'),
              ),
            ),
        ],
      ),
    ),
  );
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 88,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) =>
      Chip(label: Text(label), visualDensity: VisualDensity.compact);
}
