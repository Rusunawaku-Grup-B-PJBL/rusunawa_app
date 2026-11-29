import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/view_model_support.dart';
import '../housing_repository.dart';
import '../models/room.dart';
import '../utils/formatters.dart';
import '../viewmodels/room_detail_view_model.dart';
import '../widgets/availability_badge.dart';

class RoomDetailScreen extends StatefulWidget {
  const RoomDetailScreen({
    super.key,
    required this.roomId,
    required this.repository,
  });

  final int roomId;
  final HousingRepository repository;

  @override
  State<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends State<RoomDetailScreen> {
  late final RoomDetailViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = RoomDetailViewModel(widget.repository, widget.roomId)..load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(title: const Text('Detail kamar')),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          if (_viewModel.status == LoadStatus.error) {
            return _DetailError(
              message:
                  _viewModel.errorMessage ?? 'Detail kamar belum dapat dimuat.',
              onRetry: _viewModel.load,
            );
          }
          final room = _viewModel.room;
          if (room == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return _RoomDetails(room: room);
        },
      ),
    );
  }
}

class _RoomDetails extends StatelessWidget {
  const _RoomDetails({required this.room});

  final Room room;

  @override
  Widget build(BuildContext context) {
    final isMale = room.gender.toLowerCase().contains('putra');

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  height: 200,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFFFF7ED), Color(0xFFFFEDD5)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  child: room.imageUrl != null && room.imageUrl!.isNotEmpty
                      ? Image.network(
                          room.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _RoomHeaderPlaceholder(room: room),
                        )
                      : _RoomHeaderPlaceholder(room: room),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      room.name,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  AvailabilityBadge(
                    status: room.availabilityStatus,
                    label: room.availabilityLabel,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _DetailPill(
                    icon: isMale ? Icons.male_rounded : Icons.female_rounded,
                    label: room.genderLabel.isNotEmpty ? room.genderLabel : (isMale ? 'Putra' : 'Putri'),
                    color: isMale ? const Color(0xFF2563EB) : const Color(0xFFDB2777),
                    bgColor: isMale ? const Color(0xFFEFF6FF) : const Color(0xFFFDF2F8),
                  ),
                  _DetailPill(
                    icon: Icons.layers_outlined,
                    label: 'Lantai ${room.floor}',
                    color: AppTheme.secondary,
                    bgColor: const Color(0xFFF1F5F9),
                  ),
                  _DetailPill(
                    icon: Icons.single_bed_outlined,
                    label: '${room.capacity} Bed (${room.remainingSlots} Tersedia)',
                    color: AppTheme.secondary,
                    bgColor: const Color(0xFFF1F5F9),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tentang kamar',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      room.description ?? 'Fasilitas hunian standar Rusunawa UBBG yang nyaman, bersih, dan aman.',
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppTheme.secondary,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Fasilitas',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (room.facilities.isEmpty)
                      const Text(
                        'Informasi fasilitas lengkap dapat ditanyakan kepada pengelola.',
                        style: TextStyle(fontSize: 13, color: AppTheme.secondary),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: room.facilities
                            .map(
                              (facility) => Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppTheme.softAccent,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppTheme.accentBorder),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      size: 15,
                                      color: AppTheme.darkOrange,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      facility,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.ink,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(growable: false),
                      ),
                  ],
                ),
              ),
              if (room.schedule.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Jadwal ketersediaan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Oranye = semua bed terisi, putih = masih ada bed kosong',
                        style: TextStyle(fontSize: 12, color: AppTheme.secondary),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: room.schedule
                            .map((day) => Expanded(child: _ScheduleDay(day: day)))
                            .toList(growable: false),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _DepositCard(amount: room.deposit),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
            boxShadow: [
              BoxShadow(
                color: Color(0x08000000),
                blurRadius: 10,
                offset: Offset(0, -3),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: FilledButton(
              onPressed: room.isFull ? null : () => context.push('/booking/${room.id}'),
              child: const Text('Ajukan booking'),
            ),
          ),
        ),
      ],
    );
  }
}

class _RoomHeaderPlaceholder extends StatelessWidget {
  const _RoomHeaderPlaceholder({required this.room});

  final Room room;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          right: -20,
          bottom: -20,
          child: Icon(
            Icons.apartment_rounded,
            size: 140,
            color: AppTheme.accentBorder.withValues(alpha: 0.35),
          ),
        ),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.darkOrange.withValues(alpha: 0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.bedroom_parent_rounded,
                color: AppTheme.darkOrange,
                size: 40,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              room.code.isNotEmpty ? 'Kamar ${room.code}' : room.name,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppTheme.darkOrange,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DetailPill extends StatelessWidget {
  const _DetailPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.bgColor,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleDay extends StatelessWidget {
  const _ScheduleDay({required this.day});

  final RoomDay day;

  @override
  Widget build(BuildContext context) {
    final shortLabel = day.dayLabel.length > 3
        ? day.dayLabel.substring(0, 3)
        : day.dayLabel;
    return Column(
      children: [
        Text(
          shortLabel,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppTheme.secondary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: day.isFull ? AppTheme.orange : Colors.white,
            border: Border.all(
              color: day.isFull ? AppTheme.orange : const Color(0xFFCBD5E1),
              width: 1.5,
            ),
            shape: BoxShape.circle,
          ),
          child: Text(
            '${day.date?.day ?? '-'}',
            style: TextStyle(
              color: day.isFull ? Colors.white : AppTheme.ink,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _DepositCard extends StatelessWidget {
  const _DepositCard({required this.amount});

  final int amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.accentBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.payments_rounded, color: AppTheme.darkOrange, size: 22),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Deposit kamar',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.secondary,
                  ),
                ),
                Text(
                  'Dikembalikan di akhir masa sewa',
                  style: TextStyle(fontSize: 11, color: AppTheme.secondary),
                ),
              ],
            ),
          ),
          Text(
            formatRupiah(amount),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkOrange,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailError extends StatelessWidget {
  const _DetailError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, color: AppTheme.muted, size: 40),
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
