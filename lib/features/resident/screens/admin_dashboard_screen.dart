import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../housing/utils/formatters.dart';
import '../models/booking_record.dart';
import '../models/complaint_ticket.dart';
import '../models/support_message.dart';
import '../resident_repository.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
    super.key,
    required this.name,
    required this.repository,
  });

  final String name;
  final ResidentRepository repository;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late Future<_AdminDashboardData> _dashboard;

  @override
  void initState() {
    super.initState();
    _dashboard = _load();
  }

  Future<_AdminDashboardData> _load() async {
    final results = await Future.wait([
      widget.repository.fetchAdminBookings(),
      widget.repository.fetchAdminComplaints(),
      widget.repository.fetchSupportInbox(),
    ]);
    return _AdminDashboardData(
      bookings: results[0] as List<BookingRecord>,
      complaints: results[1] as List<ComplaintTicket>,
      conversations: results[2] as List<SupportConversation>,
    );
  }

  Future<void> _refresh() async {
    final request = _load();
    setState(() => _dashboard = request);
    await request;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_AdminDashboardData>(
    future: _dashboard,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return _DashboardError(
          message: snapshot.error is ApiException
              ? (snapshot.error! as ApiException).message
              : 'Ringkasan admin belum dapat dimuat.',
          onRetry: _refresh,
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }

      final data = snapshot.data!;
      final pendingBookings = data.bookings
          .where((booking) => booking.paymentStatus == 'menunggu')
          .length;
      final activeComplaints = data.complaints
          .where((complaint) => complaint.status != 'selesai')
          .length;
      final unreadMessages = data.conversations.fold<int>(
        0,
        (total, conversation) => total + conversation.unreadCount,
      );
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            _AdminWelcome(name: widget.name),
            const SizedBox(height: 22),
            Text(
              'Ringkasan hari ini',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 760 ? 3 : 2;
                final cardWidth =
                    (constraints.maxWidth - (columns - 1) * 12) / columns;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: cardWidth,
                      child: _SummaryCard(
                        label: 'Booking menunggu verifikasi',
                        value: '$pendingBookings',
                        icon: Icons.pending_actions_rounded,
                        onTap: () => context.push('/admin/bookings'),
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _SummaryCard(
                        label: 'Keluhan perlu ditangani',
                        value: '$activeComplaints',
                        icon: Icons.assignment_outlined,
                        onTap: () => context.push('/admin/keluhan'),
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _SummaryCard(
                        label: 'Pesan belum dibaca',
                        value: '$unreadMessages',
                        icon: Icons.mark_chat_unread_outlined,
                        onTap: () => context.push('/admin/chat'),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            Text('Akses cepat', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            const _AdminServiceTile(
              title: 'Verifikasi booking',
              subtitle: 'Tinjau dan verifikasi bukti pembayaran penghuni.',
              icon: Icons.fact_check_outlined,
              route: '/admin/bookings',
            ),
            const SizedBox(height: 10),
            const _AdminServiceTile(
              title: 'Pesan penghuni',
              subtitle: 'Baca pesan dan balas percakapan.',
              icon: Icons.forum_outlined,
              route: '/admin/chat',
            ),
            const SizedBox(height: 10),
            const _AdminServiceTile(
              title: 'Keluhan penghuni',
              subtitle: 'Tinjau dan perbarui tindak lanjut.',
              icon: Icons.assignment_outlined,
              route: '/admin/keluhan',
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Keluhan terbaru',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/admin/keluhan'),
                  child: const Text('Lihat semua'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (data.complaints.isEmpty)
              const _DashboardEmpty(message: 'Belum ada keluhan dari penghuni.')
            else
              ...data.complaints
                  .take(3)
                  .map((complaint) => _RecentComplaint(complaint: complaint)),
          ],
        ),
      );
    },
  );
}

class _AdminDashboardData {
  const _AdminDashboardData({
    required this.bookings,
    required this.complaints,
    required this.conversations,
  });

  final List<BookingRecord> bookings;
  final List<ComplaintTicket> complaints;
  final List<SupportConversation> conversations;
}

class _AdminWelcome extends StatelessWidget {
  const _AdminWelcome({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final trimmedName = name.trim();
    final firstName = trimmedName.isEmpty
        ? 'Admin'
        : trimmedName.split(RegExp(r'\s+')).first;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF1DF), Color(0xFFFFE2C2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DASHBOARD ADMIN',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppTheme.darkOrange,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Halo, $firstName',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Pantau kebutuhan dan pesan penghuni.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(
            Icons.admin_panel_settings_outlined,
            size: 44,
            color: AppTheme.darkOrange,
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppTheme.darkOrange),
            const SizedBox(height: 12),
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(color: AppTheme.darkOrange),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    ),
  );
}

class _AdminServiceTile extends StatelessWidget {
  const _AdminServiceTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String route;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      onTap: () => context.push(route),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppTheme.softOrange,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(icon, color: AppTheme.darkOrange),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
    ),
  );
}

class _RecentComplaint extends StatelessWidget {
  const _RecentComplaint({required this.complaint});

  final ComplaintTicket complaint;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      onTap: () => context.push('/admin/keluhan'),
      title: Text(
        complaint.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${complaint.userName ?? 'Penghuni'} · ${formatTanggal(complaint.createdAt)}',
      ),
      trailing: Text(
        complaint.statusLabel,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: complaint.status == 'selesai'
              ? const Color(0xFF18794E)
              : AppTheme.darkOrange,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

class _DashboardEmpty extends StatelessWidget {
  const _DashboardEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
    ),
  );
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.message, required this.onRetry});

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
