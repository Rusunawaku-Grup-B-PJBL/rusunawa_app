import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';

import '../models/booking_record.dart';
import '../resident_repository.dart';
import '../widgets/booking_card.dart';
import '../widgets/cancel_booking_dialog.dart';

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
    final confirmed = await showCancelBookingDialog(context, booking);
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
                  itemBuilder: (context, index) => BookingCard(
                    booking: bookings[index],
                    onCancel: () => _cancel(bookings[index]),
                  ),
                ),
        );
      },
    ),
  );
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
