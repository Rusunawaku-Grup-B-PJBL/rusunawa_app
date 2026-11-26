import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../housing/models/announcement.dart';
import '../../housing/utils/formatters.dart';
import '../../housing/widgets/section_title.dart';
import '../resident_repository.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key, required this.repository});

  final ResidentRepository repository;

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  late Future<List<Announcement>> _announcements;

  @override
  void initState() {
    super.initState();
    _announcements = widget.repository.fetchAnnouncements();
  }

  Future<void> _refresh() async {
    final request = widget.repository.fetchAnnouncements();
    setState(() {
      _announcements = request;
    });
    await request;
  }

  Future<void> _open(Announcement announcement) async {
    final changed = await context.push<bool>(
      '/pengumuman/${announcement.id}',
      extra: announcement,
    );
    if (changed == true && mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengumuman')),
      body: FutureBuilder<List<Announcement>>(
        future: _announcements,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _ErrorView(
              message: snapshot.error.toString(),
              onRetry: _refresh,
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final announcements = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                const SectionTitle(
                  title: 'Semua pengumuman',
                  subtitle: 'Pengumuman yang pernah diterbitkan.',
                ),
                const SizedBox(height: 14),
                if (announcements.isEmpty)
                  const _EmptyView(message: 'Belum ada pengumuman.')
                else
                  ...announcements.map(
                    (announcement) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _AnnouncementTile(
                        announcement: announcement,
                        onTap: () => _open(announcement),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class AnnouncementDetailScreen extends StatefulWidget {
  const AnnouncementDetailScreen({
    super.key,
    required this.announcement,
    required this.repository,
  });

  final Announcement announcement;
  final ResidentRepository repository;

  @override
  State<AnnouncementDetailScreen> createState() =>
      _AnnouncementDetailScreenState();
}

class _AnnouncementDetailScreenState extends State<AnnouncementDetailScreen> {
  bool _saving = false;
  String? _error;

  Future<void> _markRead() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repository.markAnnouncementRead(widget.announcement.id);
      if (mounted) context.pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final announcement = widget.announcement;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail pengumuman')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Text(
            announcement.title,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            formatTanggal(announcement.publishedAt),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const Divider(height: 28),
          Text(announcement.body, style: Theme.of(context).textTheme.bodyLarge),
          if (_error != null) ...[
            const SizedBox(height: 18),
            Text(_error!, style: const TextStyle(color: Color(0xFFB42318))),
          ],
          const SizedBox(height: 28),
          if (!announcement.isRead)
            FilledButton(
              onPressed: _saving ? null : _markRead,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Tandai sudah dibaca'),
            )
          else
            const _ReadStatus(),
        ],
      ),
    );
  }
}

class _AnnouncementTile extends StatelessWidget {
  const _AnnouncementTile({required this.announcement, required this.onTap});

  final Announcement announcement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: Icon(
          announcement.isRead
              ? Icons.notifications_none_rounded
              : Icons.notifications_active_outlined,
          color: announcement.isRead
              ? Colors.grey
              : Theme.of(context).colorScheme.primary,
        ),
        title: Text(
          announcement.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: announcement.isRead ? FontWeight.w500 : FontWeight.w700,
          ),
        ),
        subtitle: Text(
          '${formatTanggal(announcement.publishedAt)} · ${announcement.isRead ? 'Sudah dibaca' : 'Belum dibaca'}',
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}

class _ReadStatus extends StatelessWidget {
  const _ReadStatus();

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      Icon(Icons.check_circle_outline, size: 20),
      SizedBox(width: 8),
      Text('Pengumuman sudah dibaca'),
    ],
  );
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 30),
    child: Center(child: Text(message)),
  );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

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
