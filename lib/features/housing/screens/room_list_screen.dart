import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/view_model_support.dart';
import '../housing_repository.dart';
import '../viewmodels/room_list_view_model.dart';
import '../widgets/room_card.dart';

class RoomListScreen extends StatefulWidget {
  const RoomListScreen({super.key, required this.repository});

  final HousingRepository repository;

  @override
  State<RoomListScreen> createState() => _RoomListScreenState();
}

class _RoomListScreenState extends State<RoomListScreen> {
  late final RoomListViewModel _viewModel;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _viewModel = RoomListViewModel(widget.repository)..load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _resetFilters() {
    _searchController.clear();
    _viewModel.resetFilters();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(title: const Text('Pilih Kamar')),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          switch (_viewModel.status) {
            case LoadStatus.loading:
              return const Center(child: CircularProgressIndicator());
            case LoadStatus.error:
              return _ErrorState(
                message:
                    _viewModel.errorMessage ?? 'Daftar kamar belum dapat dimuat.',
                onRetry: _viewModel.load,
              );
            case LoadStatus.empty:
              return RefreshIndicator(
                onRefresh: _viewModel.refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  children: const [
                    SizedBox(height: 120),
                    Icon(Icons.meeting_room_outlined,
                        size: 40, color: AppTheme.muted),
                    SizedBox(height: 12),
                    Text(
                      'Belum ada kamar yang tersedia.',
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Tarik layar ke bawah untuk memuat ulang.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: AppTheme.secondary),
                    ),
                  ],
                ),
              );
            case LoadStatus.success:
              return RefreshIndicator(
                onRefresh: _viewModel.refresh,
                child: _buildList(),
              );
          }
        },
      ),
    );
  }

  Widget _buildList() {
    final allRooms = _viewModel.rooms;
    final filtered = _viewModel.filteredRooms;
    final selectedFilter = _viewModel.selectedFilter;
    final searchQuery = _viewModel.searchQuery;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        // Search input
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
            onChanged: (val) => _viewModel.setSearch(val.trim()),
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
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        _viewModel.setSearch('');
                      },
                    )
                  : null,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
            children: RoomListViewModel.filters.map((filter) {
              final isSelected = selectedFilter == filter;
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  onSelected: (_) => _viewModel.setFilter(filter),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),

        // Results count
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Menampilkan ${filtered.length} dari ${allRooms.length} kamar',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.secondary,
              ),
            ),
            if (_viewModel.hasActiveFilter)
              InkWell(
                onTap: _resetFilters,
                child: const Text(
                  'Reset filter',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.darkOrange,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Room cards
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
                  'Coba gunakan filter atau kata kunci lain.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: AppTheme.secondary),
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: _resetFilters,
                  child: const Text('Tampilkan Semua'),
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

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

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