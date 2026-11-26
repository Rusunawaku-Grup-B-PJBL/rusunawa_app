import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../housing/utils/formatters.dart';
import '../models/booking_record.dart';
import '../resident_repository.dart';

class AdminBookingsScreen extends StatefulWidget {
  const AdminBookingsScreen({
    super.key,
    required this.repository,
    this.embedded = false,
  });

  final ResidentRepository repository;
  final bool embedded;

  @override
  State<AdminBookingsScreen> createState() => _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends State<AdminBookingsScreen> {
  late Future<List<BookingRecord>> _bookings;

  @override
  void initState() {
    super.initState();
    _bookings = widget.repository.fetchAdminBookings();
  }

  Future<void> _refresh() async {
    final request = widget.repository.fetchAdminBookings();
    setState(() {
      _bookings = request;
    });
    await request;
  }

  @override
  Widget build(BuildContext context) {
    final body = FutureBuilder<List<BookingRecord>>(
      future: _bookings,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _BookingError(
            message: snapshot.error is ApiException
                ? (snapshot.error! as ApiException).message
                : 'Daftar booking belum dapat dimuat.',
            onRetry: _refresh,
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final bookings = snapshot.data!;
        final pending = bookings
            .where((booking) => booking.paymentStatus == 'menunggu')
            .toList(growable: false);
        final reviewed = bookings
            .where((booking) => booking.paymentStatus != 'menunggu')
            .toList(growable: false);

        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: [
              if (!widget.embedded) ...[
                Text(
                  'Verifikasi booking',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Periksa bukti pembayaran dan tentukan status pengajuan.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
              ],
              _PendingSummary(count: pending.length),
              const SizedBox(height: 20),
              Text(
                'Menunggu verifikasi (${pending.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              if (pending.isEmpty)
                const _EmptyBookings(
                  message: 'Tidak ada pengajuan yang menunggu verifikasi.',
                )
              else
                ...pending.map(
                  (booking) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _AdminBookingCard(
                      booking: booking,
                      repository: widget.repository,
                      onUpdated: _refresh,
                    ),
                  ),
                ),
              if (reviewed.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Sudah ditinjau (${reviewed.length})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                ...reviewed.map(
                  (booking) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ReviewedBookingCard(booking: booking),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );

    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('Verifikasi booking')),
      body: body,
    );
  }
}

class _PendingSummary extends StatelessWidget {
  const _PendingSummary({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppTheme.softOrange,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        const Icon(Icons.pending_actions_rounded, color: AppTheme.darkOrange),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            count == 0
                ? 'Semua pengajuan sudah ditinjau.'
                : 'Ada $count pengajuan menunggu pemeriksaan.',
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
      ],
    ),
  );
}

class _AdminBookingCard extends StatefulWidget {
  const _AdminBookingCard({
    required this.booking,
    required this.repository,
    required this.onUpdated,
  });

  final BookingRecord booking;
  final ResidentRepository repository;
  final Future<void> Function() onUpdated;

  @override
  State<_AdminBookingCard> createState() => _AdminBookingCardState();
}

class _AdminBookingCardState extends State<_AdminBookingCard> {
  bool _updating = false;

  Future<void> _review(String paymentStatus) async {
    final isApproval = paymentStatus == 'terverifikasi';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isApproval ? 'Verifikasi pembayaran?' : 'Tolak booking?'),
        content: Text(
          isApproval
              ? 'Pembayaran booking ${widget.booking.roomName} akan ditandai terverifikasi.'
              : 'Pengajuan booking ${widget.booking.roomName} akan ditolak.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(isApproval ? 'Verifikasi' : 'Tolak pengajuan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _updating = true;
    });
    var updatedSuccessfully = false;
    try {
      final updated = await widget.repository.updateBookingPayment(
        bookingId: widget.booking.id,
        paymentStatus: paymentStatus,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              updated.paymentStatus == 'terverifikasi'
                  ? 'Pembayaran booking berhasil diverifikasi.'
                  : 'Pengajuan booking berhasil ditolak.',
            ),
          ),
        );
      updatedSuccessfully = true;
    } on ApiException catch (error, stackTrace) {
      debugPrint('Gagal memperbarui status booking: $error\n$stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Status booking gagal diperbarui.')),
          );
      }
    } catch (error, stackTrace) {
      debugPrint('Gagal memperbarui status booking: $error\n$stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Status booking gagal diperbarui.')),
          );
      }
    } finally {
      if (mounted) setState(() => _updating = false);
    }

    if (!updatedSuccessfully || !mounted) return;
    try {
      await widget.onUpdated();
    } catch (error, stackTrace) {
      debugPrint('Gagal memuat ulang daftar booking: $error\n$stackTrace');
    }
  }

  Future<void> _showProof() async {
    final proofUrl = widget.booking.paymentProofUrl;
    if (proofUrl == null || proofUrl.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Bukti pembayaran tidak tersedia.')),
        );
      return;
    }

    final isImage = RegExp(
      r'\.(jpe?g|png)(\?.*)?$',
      caseSensitive: false,
    ).hasMatch(proofUrl);
    await showDialog<void>(
      context: context,
      builder: (context) {
        final screenSize = MediaQuery.sizeOf(context);
        final maxProofWidth = math.min(screenSize.width - 64, 560.0);
        final maxProofHeight = math.min(screenSize.height * 0.65, 560.0);
        return AlertDialog(
          title: const Text('Bukti pembayaran'),
          content: isImage
              ? ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: maxProofWidth,
                    maxHeight: maxProofHeight,
                  ),
                  child: InteractiveViewer(
                    child: Image.network(
                      proofUrl,
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return const SizedBox(
                          height: 200,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        debugPrint(
                          'Gagal load bukti: $proofUrl -> $error\n$stackTrace',
                        );
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.broken_image_outlined, size: 40),
                              SizedBox(height: 8),
                              Text('Bukti tidak dapat dimuat.'),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                )
              : SelectableText(
                  'Bukti berbentuk PDF. Salin tautan berikut dan buka melalui browser:\n\n$proofUrl',
                ),
          actions: [
            if (!isImage)
              TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: proofUrl));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Tautan bukti disalin.')),
                    );
                  }
                },
                icon: const Icon(Icons.copy_rounded),
                label: const Text('Salin tautan'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.booking.roomName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              _PaymentBadge(label: widget.booking.paymentStatusLabel),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${widget.booking.userName ?? 'Penghuni'}${widget.booking.userNim == null ? '' : ' · ${widget.booking.userNim}'}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const Divider(height: 20),
          _BookingInfo(
            label: 'Tanggal mulai',
            value: formatTanggal(widget.booking.startDate),
          ),
          _BookingInfo(
            label: 'Masa sewa',
            value:
                '${widget.booking.durationMonths} bulan · ${widget.booking.occupants} penghuni',
          ),
          _BookingInfo(
            label: 'Deposit',
            value: formatRupiah(widget.booking.deposit),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _updating ? null : _showProof,
            icon: const Icon(Icons.receipt_long_outlined),
            label: const Text('Periksa bukti pembayaran'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _updating ? null : () => _review('ditolak'),
                  child: const Text('Tolak'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: _updating ? null : () => _review('terverifikasi'),
                  child: _updating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Verifikasi'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _ReviewedBookingCard extends StatelessWidget {
  const _ReviewedBookingCard({required this.booking});

  final BookingRecord booking;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      title: Text(booking.roomName),
      subtitle: Text(
        '${booking.userName ?? 'Penghuni'} · ${booking.paymentStatusLabel}',
      ),
      trailing: _PaymentBadge(label: booking.paymentStatusLabel),
    ),
  );
}

class _PaymentBadge extends StatelessWidget {
  const _PaymentBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final normalized = label.toLowerCase();
    final color = normalized.contains('tolak')
        ? const Color(0xFFB42318)
        : normalized.contains('menunggu')
        ? const Color(0xFF8A5A00)
        : const Color(0xFF18794E);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _BookingInfo extends StatelessWidget {
  const _BookingInfo({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        SizedBox(
          width: 104,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

class _EmptyBookings extends StatelessWidget {
  const _EmptyBookings({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
    ),
  );
}

class _BookingError extends StatelessWidget {
  const _BookingError({required this.message, required this.onRetry});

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
