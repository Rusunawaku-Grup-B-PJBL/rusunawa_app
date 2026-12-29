import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../housing/utils/formatters.dart';
import '../models/booking_record.dart';
import '../resident_repository.dart';

class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key, required this.repository});

  final ResidentRepository repository;

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
  late Future<List<BookingRecord>> _bookings;

  @override
  void initState() {
    super.initState();
    _bookings = widget.repository.fetchMyBookings();
  }

  Future<void> _refresh() async {
    final request = widget.repository.fetchMyBookings();
    setState(() {
      _bookings = request;
    });
    await request;
  }

  Future<void> _cancel(BookingRecord booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batalkan booking?'),
        content: Text('Booking ${booking.roomName} akan dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Tidak'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, batalkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.repository.cancelBooking(booking.id);
      messenger.showSnackBar(
        const SnackBar(content: Text('Booking berhasil dibatalkan.')),
      );
      if (mounted) await _refresh();
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Riwayat booking')),
    body: FutureBuilder<List<BookingRecord>>(
      future: _bookings,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _BookingLoadError(
            message: snapshot.error is ApiException
                ? (snapshot.error! as ApiException).message
                : 'Riwayat booking belum dapat dimuat.',
            onRetry: _refresh,
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final bookings = snapshot.data!;
        return RefreshIndicator(
          onRefresh: _refresh,
          child: bookings.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 180),
                    Center(child: Text('Belum ada riwayat booking.')),
                  ],
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(18),
                  itemCount: bookings.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) => _BookingCard(
                    booking: bookings[index],
                    onCancel: () => _cancel(bookings[index]),
                  ),
                ),
        );
      },
    ),
  );
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({required this.booking, required this.onCancel});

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

class _BookingLoadError extends StatelessWidget {
  const _BookingLoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    ),
  );
}