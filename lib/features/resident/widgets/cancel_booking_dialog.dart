import 'package:flutter/material.dart';

import '../models/booking_record.dart';

Future<bool?> showCancelBookingDialog(
  BuildContext context,
  BookingRecord booking,
) => showDialog<bool>(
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
