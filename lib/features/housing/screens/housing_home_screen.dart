import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/app_user.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../models/announcement.dart';
import '../models/room.dart';
import '../widgets/room_card.dart';
import '../widgets/section_title.dart';
import '../../resident/resident_repository.dart';
import '../../resident/screens/admin_bookings_screen.dart';
import '../../resident/screens/admin_dashboard_screen.dart';

class HousingHomeScreen extends StatefulWidget {
  const HousingHomeScreen({
    super.key,
    required this.user,
    required this.repository,
  });

  final AppUser user;
  final ResidentRepository repository;

  @override
  State<HousingHomeScreen> createState() => _HousingHomeScreenState();
}

class _HousingHomeScreenState extends State<HousingHomeScreen> {
  late Future<_HomeData> _homeData;
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _homeData = _load();
  }

  Future<_HomeData> _load() async {
    final results = await Future.wait([
      widget.repository.fetchRooms(),
      widget.repository.fetchAnnouncements(),
    ]);
    return _HomeData(
      rooms: results[0] as List<Room>,
      announcements: results[1] as List<Announcement>,
    );
  }

  Future<void> _refresh() async {
    final future = _load();
    setState(() {
      _homeData = future;
    });
    await future;
  }

  Future<void> _openAnnouncements() async {
    await context.push('/pengumuman');
    if (mounted) await _refresh();
  }

  Future<void> _openAnnouncement(Announcement announcement) async {
    final changed = await context.push<bool>(
      '/pengumuman/${announcement.id}',
      extra: announcement,
    );
    if (changed == true && mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(
        titleSpacing: 20,
        title: Text(
          switch (_selectedTab) {
            1 =>
              widget.user.role == 'admin'
                  ? 'Layanan admin'
                  : 'Layanan penghuni',
            2 =>
              widget.user.role == 'admin'
                  ? 'Verifikasi booking'
                  : 'Pilih kamar',
            _ =>
              widget.user.role == 'admin' ? 'Dashboard admin' : 'Rusunawa UBBG',
          },
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 19,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          if (_selectedTab == 0)
            FutureBuilder<_HomeData>(
              future: _homeData,
              builder: (context, snapshot) {
                final unreadCount =
                    snapshot.data?.announcements
                        .where((a) => !a.isRead)
                        .length ??
                    0;
                return IconButton(
                  tooltip: 'Pengumuman',
                  onPressed: _openAnnouncements,
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.notifications_none_rounded, size: 24),
                      if (unreadCount > 0)
                        Positioned(
                          right: -1,
                          top: -1,
                          child: Container(
                            padding: const EdgeInsets.all(3.5),
                            decoration: const BoxDecoration(
                              color: Color(0xFFDC2626),
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 9,
                              minHeight: 9,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          Padding(
            padding: const EdgeInsets.only(right: 16, left: 4),
            child: InkWell(
              onTap: () => context.push('/profil'),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.accentBorder, width: 1.5),
                ),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: AppTheme.softAccent,
                  foregroundColor: AppTheme.darkOrange,
                  child: Text(
                    widget.user.name.trim().isNotEmpty
                        ? widget.user.name.trim()[0].toUpperCase()
                        : 'U',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<_HomeData>(
        future: _homeData,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _LoadError(
              message: _errorMessage(snapshot.error),
              onRetry: _refresh,
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!;
          return _tabContent(data);
        },
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFEAEFF4), width: 1)),
          boxShadow: [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 10,
              offset: Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          maintainBottomViewPadding: true,
          child: NavigationBar(
            selectedIndex: _selectedTab,
            onDestinationSelected: (index) {
              setState(() => _selectedTab = index);
            },
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Beranda',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view_rounded),
                label: widget.user.role == 'admin' ? 'Pengelolaan' : 'Layanan',
              ),
              NavigationDestination(
                icon: Icon(Icons.bedroom_parent_outlined),
                selectedIcon: Icon(Icons.bedroom_parent_rounded),
                label: widget.user.role == 'admin'
                    ? 'Verifikasi'
                    : 'Pilih kamar',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabContent(_HomeData data) {
    if (_selectedTab == 0 && widget.user.role == 'admin') {
      return AdminDashboardScreen(
        name: widget.user.name,
        repository: widget.repository,
      );
    }

    if (_selectedTab == 1) {
      return _ServicesTab(userRole: widget.user.role);
    }

    if (_selectedTab == 2) {
      if (widget.user.role == 'admin') {
        return AdminBookingsScreen(
          repository: widget.repository,
          embedded: true,
        );
      }
      return _RoomsTab(rooms: data.rooms);
    }

    return _homeTab(data);
  }

  Widget _homeTab(_HomeData data) {
    final unreadAnnouncements = data.announcements
        .where((announcement) => !announcement.isRead)
        .toList();
    final availableRooms = data.rooms
        .where((room) => room.remainingSlots > 0)
        .length;

    return RefreshIndicator(
      color: AppTheme.darkOrange,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          _WelcomeHeader(
            name: widget.user.name,
            totalRooms: data.rooms.length,
            availableRooms: availableRooms,
            role: widget.user.role,
          ),
          const SizedBox(height: 18),
          _AnnouncementCard(
            unreadAnnouncements: unreadAnnouncements,
            onOpenAll: _openAnnouncements,
            onOpenItem: _openAnnouncement,
          ),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Kamar tersedia',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.softAccent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${data.rooms.length}',
                        style: const TextStyle(
                          color: AppTheme.darkOrange,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() => _selectedTab = 2),
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                label: const Text('Jelajahi kamar'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (data.rooms.isEmpty)
            const _EmptySection(message: 'Belum ada data kamar.')
          else
            ...data.rooms.map(
              (room) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: RoomCard(room: room),
              ),
            ),
        ],
      ),
    );
  }

  String _errorMessage(Object? error) {
    return error is ApiException
        ? error.message
        : 'Data belum dapat dimuat. Periksa koneksi lalu coba lagi.';
  }
}

class _HomeData {
  const _HomeData({required this.rooms, required this.announcements});

  final List<Room> rooms;
  final List<Announcement> announcements;
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({
    required this.name,
    required this.totalRooms,
    required this.availableRooms,
    required this.role,
  });

  final String name;
  final int totalRooms;
  final int availableRooms;
  final String role;

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context) {
    final trimmedName = name.trim();
    final firstName = trimmedName.isEmpty
        ? 'Penghuni'
        : trimmedName.split(RegExp(r'\s+')).first;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEA580C), Color(0xFFF97316), Color(0xFFFB923C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEA580C).withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Positioned(
              right: -24,
              top: -24,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Positioned(
              right: 48,
              bottom: -40,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.verified_user_rounded,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    role == 'admin'
                                        ? 'Administrator'
                                        : 'Penghuni Rusunawa',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _greeting(),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Halo, $firstName',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                        ),
                        child: const Icon(
                          Icons.apartment_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _WelcomeMetric(
                          icon: Icons.meeting_room_outlined,
                          label: 'TOTAL KAMAR',
                          value: '$totalRooms',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _WelcomeMetric(
                          icon: Icons.check_circle_outline_rounded,
                          label: 'TERSEDIA',
                          value: '$availableRooms',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeMetric extends StatelessWidget {
  const _WelcomeMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
    ),
    child: Row(
      children: [
        Icon(icon, color: Colors.white, size: 22),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 18,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontWeight: FontWeight.w700,
                fontSize: 10,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({
    required this.unreadAnnouncements,
    required this.onOpenAll,
    required this.onOpenItem,
  });

  final List<Announcement> unreadAnnouncements;
  final VoidCallback onOpenAll;
  final ValueChanged<Announcement> onOpenItem;

  @override
  Widget build(BuildContext context) {
    final hasUnread = unreadAnnouncements.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: hasUnread ? AppTheme.accentBorder : const Color(0xFFEAEFF4),
        ),
        boxShadow: [
          BoxShadow(
            color: hasUnread
                ? AppTheme.darkOrange.withValues(alpha: 0.05)
                : const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: hasUnread
                      ? const Color(0xFFFEF2F2)
                      : AppTheme.softAccent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  hasUnread
                      ? Icons.notifications_active_rounded
                      : Icons.campaign_rounded,
                  size: 20,
                  color: hasUnread
                      ? const Color(0xFFDC2626)
                      : AppTheme.darkOrange,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Pengumuman',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: AppTheme.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    if (hasUnread) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${unreadAnnouncements.length} Baru',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              InkWell(
                onTap: onOpenAll,
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Lihat semua',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkOrange,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: AppTheme.darkOrange,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!hasUnread)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: Color(0xFF10B981),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Belum ada pengumuman baru hari ini.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.secondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            for (final announcement in unreadAnnouncements.take(2))
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onOpenItem(announcement),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 4,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 6),
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: AppTheme.darkOrange,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            announcement.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppTheme.ink,
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 12,
                          color: AppTheme.secondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _ResidentServices extends StatelessWidget {
  const _ResidentServices({required this.userRole});

  final String userRole;

  @override
  Widget build(BuildContext context) {
    final services = userRole == 'admin'
        ? const [
            _ServiceInfo(
              title: 'Verifikasi booking',
              subtitle: 'Validasi & konfirmasi pendaftar',
              icon: Icons.fact_check_rounded,
              color: Color(0xFF059669),
              bgColor: Color(0xFFECFDF5),
              route: '/admin/bookings',
            ),
            _ServiceInfo(
              title: 'Chat penghuni',
              subtitle: 'Respon konsultasi penghuni',
              icon: Icons.forum_rounded,
              color: Color(0xFF2563EB),
              bgColor: Color(0xFFEFF6FF),
              route: '/admin/chat',
            ),
            _ServiceInfo(
              title: 'Keluhan penghuni',
              subtitle: 'Tindak lanjut laporan keluhan',
              icon: Icons.assignment_late_rounded,
              color: Color(0xFF7C3AED),
              bgColor: Color(0xFFF5F3FF),
              route: '/admin/keluhan',
            ),
          ]
        : const [
            _ServiceInfo(
              title: 'Riwayat booking',
              subtitle: 'Status kontrak & pembayaran',
              icon: Icons.receipt_long_rounded,
              color: Color(0xFFEA580C),
              bgColor: Color(0xFFFFF7ED),
              route: '/booking-saya',
            ),
            _ServiceInfo(
              title: 'Laporan kerusakan',
              subtitle: 'Ajukan perbaikan kamar',
              icon: Icons.handyman_rounded,
              color: Color(0xFFE11D48),
              bgColor: Color(0xFFFFF1F2),
              route: '/laporan',
            ),
            _ServiceInfo(
              title: 'Keluhan umum',
              subtitle: 'Sampaikan kendala fasilitas',
              icon: Icons.rate_review_rounded,
              color: Color(0xFF7C3AED),
              bgColor: Color(0xFFF5F3FF),
              route: '/keluhan',
            ),
            _ServiceInfo(
              title: 'Serah-terima',
              subtitle: 'Check-in & serah terima kunci',
              icon: Icons.key_rounded,
              color: Color(0xFF059669),
              bgColor: Color(0xFFECFDF5),
              route: '/serah-terima',
            ),
            _ServiceInfo(
              title: 'Chat pengelola',
              subtitle: 'Hubungi petugas rusunawa',
              icon: Icons.chat_bubble_rounded,
              color: Color(0xFF0284C7),
              bgColor: Color(0xFFF0F9FF),
              route: '/chat',
            ),
            _ServiceInfo(
              title: 'Profil saya',
              subtitle: 'Kelola akun & biodata diri',
              icon: Icons.person_rounded,
              color: Color(0xFFD97706),
              bgColor: Color(0xFFFFFBEB),
              route: '/profil',
            ),
          ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 620 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: services.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: columns == 3 ? 1.25 : 1.15,
          ),
          itemBuilder: (context, index) =>
              _ServiceCard(service: services[index]),
        );
      },
    );
  }
}

class _ServicesTab extends StatelessWidget {
  const _ServicesTab({required this.userRole});

  final String userRole;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
    children: [
      SectionTitle(
        title: userRole == 'admin' ? 'Layanan admin' : 'Layanan penghuni',
        subtitle: 'Pilih layanan yang ingin Anda gunakan.',
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFF7ED), Color(0xFFFFEDD5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.accentBorder),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.darkOrange.withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.domain_verification_rounded,
                color: AppTheme.darkOrange,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    userRole == 'admin'
                        ? 'Pusat Manajemen'
                        : 'Pusat Layanan Hunian',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    userRole == 'admin'
                        ? 'Kelola pendaftaran, laporan, dan interaksi penghuni secara terpadu.'
                        : 'Akses perizinan, pengaduan fasilitas, dan bantuan pengelola dalam satu aplikasi.',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.secondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      _ResidentServices(userRole: userRole),
      const SizedBox(height: 20),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEAEFF4)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.support_agent_rounded,
                color: Color(0xFF2563EB),
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pusat Bantuan & Keamanan',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Pos satpam dan pengelola siaga 24 jam untuk keadaan darurat.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.secondary,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _RoomsTab extends StatefulWidget {
  const _RoomsTab({required this.rooms});

  final List<Room> rooms;

  @override
  State<_RoomsTab> createState() => _RoomsTabState();
}

class _RoomsTabState extends State<_RoomsTab> {
  String _selectedFilter = 'Semua';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _filters = const [
    'Semua',
    'Putra',
    'Putri',
    'Tersedia',
    'Lantai 1',
    'Lantai 2',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Room> get _filteredRooms {
    return widget.rooms.where((room) {
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchName = room.name.toLowerCase().contains(query);
        final matchCode = room.code.toLowerCase().contains(query);
        final matchGender = room.genderLabel.toLowerCase().contains(query);
        if (!matchName && !matchCode && !matchGender) return false;
      }

      switch (_selectedFilter) {
        case 'Putra':
          return room.gender.toLowerCase().contains('putra');
        case 'Putri':
          return room.gender.toLowerCase().contains('putri');
        case 'Tersedia':
          return room.remainingSlots > 0;
        case 'Lantai 1':
          return room.floor == 1;
        case 'Lantai 2':
          return room.floor == 2;
        default:
          return true;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredRooms;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        SectionTitle(
          title: 'Pilih kamar',
          subtitle: '${widget.rooms.length} pilihan kamar',
        ),
        const SizedBox(height: 16),

        // Search Bar
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val.trim()),
            decoration: InputDecoration(
              hintText: 'Cari kamar (contoh: A-101)...',
              hintStyle: const TextStyle(
                fontSize: 13.5,
                color: AppTheme.placeholder,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
                color: AppTheme.secondary,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _filters.map((filter) {
              final isSelected = _selectedFilter == filter;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  selected: isSelected,
                  showCheckmark: false,
                  label: Text(filter),
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected ? Colors.white : AppTheme.secondary,
                  ),
                  backgroundColor: Colors.white,
                  selectedColor: AppTheme.darkOrange,
                  side: BorderSide(
                    color: isSelected
                        ? AppTheme.darkOrange
                        : const Color(0xFFE2E8F0),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  onSelected: (selected) {
                    setState(() {
                      _selectedFilter = filter;
                    });
                  },
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),

        // Result count info
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                'Menampilkan ${filtered.length} dari ${widget.rooms.length} kamar',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.secondary,
                ),
              ),
            ),
            if (_selectedFilter != 'Semua' || _searchQuery.isNotEmpty)
              InkWell(
                onTap: () {
                  setState(() {
                    _selectedFilter = 'Semua';
                    _searchQuery = '';
                    _searchController.clear();
                  });
                },
                child: const Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: Text(
                    'Reset filter',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.darkOrange,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Room list or Empty State
        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFEAEFF4)),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: const BoxDecoration(
                    color: AppTheme.softAccent,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.search_off_rounded,
                    color: AppTheme.darkOrange,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Kamar tidak ditemukan',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Coba ganti filter atau gunakan kata kunci pencarian yang lain.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: AppTheme.secondary),
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _selectedFilter = 'Semua';
                      _searchQuery = '';
                      _searchController.clear();
                    });
                  },
                  child: const Text('Tampilkan Semua Kamar'),
                ),
              ],
            ),
          )
        else
          ...filtered.map(
            (room) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: RoomCard(room: room),
            ),
          ),
      ],
    );
  }
}

class _ServiceInfo {
  const _ServiceInfo({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.route,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final String route;
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service});

  final _ServiceInfo service;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFEAEFF4)),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.035),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => context.push(service.route),
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: service.bgColor,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(service.icon, size: 23, color: service.color),
                  ),
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 13,
                      color: service.color,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                service.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                service.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.secondary,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppTheme.softAccent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.bedroom_parent_outlined,
              color: AppTheme.darkOrange,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppTheme.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Data kamar akan muncul di sini setelah pengelola menambahkannya.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.secondary,
                    height: 1.35,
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

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, color: AppTheme.muted, size: 42),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
