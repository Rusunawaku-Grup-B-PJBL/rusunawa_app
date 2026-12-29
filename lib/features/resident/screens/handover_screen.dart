import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../housing/utils/formatters.dart';
import '../models/booking_record.dart';
import '../models/handover_record.dart';
import '../resident_repository.dart';

const _handoverItems = [
  'Kunci kamar',
  'Kasur & bantal',
  'Lemari',
  'AC',
  'Lampu',
  'Kran & kamar mandi',
];

class HandoverScreen extends StatefulWidget {
  const HandoverScreen({super.key, required this.repository});

  final ResidentRepository repository;

  @override
  State<HandoverScreen> createState() => _HandoverScreenState();
}

class _HandoverScreenState extends State<HandoverScreen> {
  late Future<_HandoverData> _data;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<_HandoverData> _load() async {
    final results = await Future.wait([
      widget.repository.fetchMyBookings(),
      widget.repository.fetchHandovers(),
    ]);
    return _HandoverData(
      bookings: results[0] as List<BookingRecord>,
      handovers: results[1] as List<HandoverRecord>,
    );
  }

  Future<void> _refresh() async {
    final request = _load();
    setState(() {
      _data = request;
    });
    await request;
  }

  Future<void> _openForm(String type) async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            HandoverFormScreen(repository: widget.repository, type: type),
      ),
    );
    if (created == true && mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.canvas,
    appBar: AppBar(title: const Text('Serah-terima kamar')),
    body: FutureBuilder<_HandoverData>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _HandoverLoadError(
            message: snapshot.error is ApiException
                ? (snapshot.error! as ApiException).message
                : 'Informasi serah-terima belum dapat dimuat.',
            onRetry: _refresh,
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = snapshot.data!;
        final activeBookings =
            data.bookings
                .where(
                  (booking) =>
                      booking.statusLabel == 'Aktif' && !booking.checkoutDone,
                )
                .toList()
              ..sort(
                (first, second) => (second.startDate ?? DateTime(1970))
                    .compareTo(first.startDate ?? DateTime(1970)),
              );
        final activeBooking = activeBookings.firstOrNull;

        return RefreshIndicator(
          color: AppTheme.darkOrange,
          onRefresh: _refresh,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                children: [
                  if (activeBooking == null)
                    const _InfoCard(
                      message: 'Tidak ada booking aktif untuk serah-terima.',
                    )
                  else ...[
                    _ActiveBookingCard(booking: activeBooking),
                    const SizedBox(height: 14),
                    if (!activeBooking.checkinDone)
                      FilledButton.icon(
                        onPressed: () => _openForm('checkin'),
                        icon: const Icon(Icons.login_rounded),
                        label: const Text('Mulai check-in'),
                      )
                    else
                      FilledButton.icon(
                        onPressed: () => _openForm('checkout'),
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text('Mulai check-out'),
                      ),
                  ],
                  const SizedBox(height: 28),
                  Text(
                    'Riwayat serah-terima',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (data.handovers.isEmpty)
                    const _InfoCard(message: 'Belum ada serah-terima kamar.')
                  else
                    ...data.handovers.map(
                      (handover) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _HandoverCard(handover: handover),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class HandoverFormScreen extends StatefulWidget {
  const HandoverFormScreen({
    super.key,
    required this.repository,
    required this.type,
  });

  final ResidentRepository repository;
  final String type;

  @override
  State<HandoverFormScreen> createState() => _HandoverFormScreenState();
}

class _HandoverFormScreenState extends State<HandoverFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _signatureKey = GlobalKey();
  final _notes = TextEditingController();
  final _conditions = {for (final item in _handoverItems) item: 'baik'};
  final _signaturePoints = <Offset?>[];
  PlatformFile? _photo;
  Uint8List? _photoBytes;
  bool _submitting = false;
  String? _error;

  bool get _hasDamagedItem => _conditions.values.contains('rusak');

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  IconData _iconForItem(String item) {
    return switch (item.toLowerCase()) {
      'kunci kamar' => Icons.key_rounded,
      'kasur & bantal' => Icons.bed_rounded,
      'lemari' => Icons.inventory_2_outlined,
      'ac' => Icons.ac_unit_rounded,
      'lampu' => Icons.lightbulb_outline_rounded,
      'kran & kamar mandi' => Icons.water_drop_outlined,
      _ => Icons.check_box_outlined,
    };
  }

  Future<void> _selectPhoto() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png'],
      );
      if (file == null || !mounted) return;
      final size = file.lengthSync() ?? await file.length();
      if (!mounted) return;
      if (size == null || size > 4 * 1024 * 1024) {
        setState(
          () => _error = size == null
              ? 'Ukuran foto tidak dapat diperiksa.'
              : 'Ukuran foto maksimal 4 MB.',
        );
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photo = file;
        _photoBytes = bytes;
        _error = null;
      });
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _error = error.message ?? 'Foto gagal dipilih.');
      }
    }
  }

  Future<Uint8List?> _captureSignature() async {
    final boundary = _signatureKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary || _signaturePoints.isEmpty) {
      return null;
    }
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_signaturePoints.isEmpty) {
      setState(() => _error = 'Tanda tangan wajib diisi.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final signature = await _captureSignature();
      if (!mounted) return;
      if (signature == null) {
        setState(() => _error = 'Tanda tangan tidak dapat dibaca.');
        return;
      }
      await widget.repository.createHandover(
        type: widget.type,
        notes: _notes.text.trim(),
        items: _conditions.entries
            .map(
              (entry) => HandoverItemSubmission(
                itemName: entry.key,
                condition: entry.value,
              ),
            )
            .toList(growable: false),
        signatureBytes: signature,
        photoFileName: _photo?.name,
        photoBytes: _photoBytes,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _error = error.message ?? 'Tanda tangan gagal dibaca.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(
        title: Text(
          widget.type == 'checkin' ? 'Formulir check-in' : 'Formulir check-out',
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
              children: [
                // Header Banner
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
                              color: AppTheme.darkOrange.withValues(
                                alpha: 0.12,
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.checklist_rtl_rounded,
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
                              widget.type == 'checkin'
                                  ? 'Check-in Fasilitas Kamar'
                                  : 'Check-out Fasilitas Kamar',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Periksa kondisi setiap barang sebelum mengirim formulir.',
                              style: const TextStyle(
                                fontSize: 12,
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
                const SizedBox(height: 20),

                // Checklist Section Title
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Pemeriksaan Barang',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_conditions.values.where((c) => c == 'rusak').length} Rusak / ${_handoverItems.length} Total',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.secondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Checklist Item Cards (with smooth Segmented Toggle)
                ..._handoverItems.map((item) {
                  final isDamaged = _conditions[item] == 'rusak';
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDamaged
                            ? const Color(0xFFFCA5A5)
                            : const Color(0xFFE2E8F0),
                        width: isDamaged ? 1.5 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFF0F172A,
                          ).withValues(alpha: 0.03),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isDamaged
                                ? const Color(0xFFFEF2F2)
                                : AppTheme.softAccent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            _iconForItem(item),
                            size: 20,
                            color: isDamaged
                                ? const Color(0xFFDC2626)
                                : AppTheme.darkOrange,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.ink,
                                ),
                              ),
                              if (isDamaged)
                                const Text(
                                  'Kondisi rusak tercatat',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFFDC2626),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        // Segmented buttons: [Baik] [Rusak]
                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.all(3),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _ConditionChip(
                                label: 'Baik',
                                icon: Icons.check_circle_rounded,
                                isSelected: !isDamaged,
                                activeColor: const Color(0xFF059669),
                                activeBg: const Color(0xFFECFDF5),
                                onTap: _submitting
                                    ? null
                                    : () {
                                        setState(
                                          () => _conditions[item] = 'baik',
                                        );
                                      },
                              ),
                              const SizedBox(width: 4),
                              _ConditionChip(
                                label: 'Rusak',
                                icon: Icons.error_rounded,
                                isSelected: isDamaged,
                                activeColor: const Color(0xFFDC2626),
                                activeBg: const Color(0xFFFEF2F2),
                                onTap: _submitting
                                    ? null
                                    : () {
                                        setState(
                                          () => _conditions[item] = 'rusak',
                                        );
                                      },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 16),

                // Notes Field
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _hasDamagedItem && _notes.text.trim().isEmpty
                          ? const Color(0xFFDC2626)
                          : const Color(0xFFE2E8F0),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.edit_note_rounded,
                            size: 20,
                            color: AppTheme.darkOrange,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Catatan',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.ink,
                            ),
                          ),
                          if (_hasDamagedItem) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Wajib Diisi',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFDC2626),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _notes,
                        minLines: 2,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: _hasDamagedItem
                              ? 'Wajib diisi jika ada barang rusak'
                              : 'Tambahkan catatan jika ada hal khusus...',
                          hintStyle: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.placeholder,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF8FAFC),
                          contentPadding: const EdgeInsets.all(12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFCBD5E1),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFCBD5E1),
                            ),
                          ),
                        ),
                        validator: (_) =>
                            _hasDamagedItem && _notes.text.trim().isEmpty
                            ? 'Catatan wajib diisi jika ada barang rusak.'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Digital Signature Section
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _signaturePoints.isEmpty && _error != null
                          ? const Color(0xFFDC2626)
                          : const Color(0xFFE2E8F0),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.draw_rounded,
                                size: 20,
                                color: AppTheme.darkOrange,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Tanda tangan',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.ink,
                                ),
                              ),
                            ],
                          ),
                          if (_signaturePoints.isNotEmpty)
                            InkWell(
                              onTap: _submitting
                                  ? null
                                  : () => setState(_signaturePoints.clear),
                              borderRadius: BorderRadius.circular(6),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 4,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.refresh_rounded,
                                      size: 15,
                                      color: Color(0xFFDC2626),
                                    ),
                                    SizedBox(width: 3),
                                    Text(
                                      'Hapus tanda tangan',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFDC2626),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Gambar tanda tangan di area berikut.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.secondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        height: 180,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFAFA),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFCBD5E1),
                            width: 1.5,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Stack(
                            children: [
                              RepaintBoundary(
                                key: _signatureKey,
                                child: GestureDetector(
                                  onPanUpdate: _submitting
                                      ? null
                                      : (details) => setState(
                                          () => _signaturePoints.add(
                                            details.localPosition,
                                          ),
                                        ),
                                  onPanEnd: _submitting
                                      ? null
                                      : (_) => setState(
                                          () => _signaturePoints.add(null),
                                        ),
                                  child: CustomPaint(
                                    painter: _SignaturePainter(
                                      _signaturePoints,
                                    ),
                                    child: const SizedBox(
                                      height: 180,
                                      width: double.infinity,
                                    ),
                                  ),
                                ),
                              ),
                              if (_signaturePoints.isEmpty)
                                const Center(
                                  child: IgnorePointer(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.gesture_rounded,
                                          color: Color(0xFF94A3B8),
                                          size: 28,
                                        ),
                                        SizedBox(height: 6),
                                        Text(
                                          'Sentuh atau tarik kursor di sini untuk tanda tangan',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF94A3B8),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Photo documentation
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.photo_camera_back_outlined,
                            size: 20,
                            color: AppTheme.darkOrange,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Foto Dokumentasi',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.ink,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      InkWell(
                        onTap: _submitting ? null : _selectPhoto,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _photo != null
                                  ? AppTheme.darkOrange
                                  : const Color(0xFFCBD5E1),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _photo != null
                                    ? Icons.image_rounded
                                    : Icons.add_photo_alternate_outlined,
                                color: _photo != null
                                    ? AppTheme.darkOrange
                                    : AppTheme.secondary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _photo?.name ??
                                          'Lampirkan foto (opsional)',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: _photo != null
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: _photo != null
                                            ? AppTheme.ink
                                            : AppTheme.secondary,
                                      ),
                                    ),
                                    Text(
                                      _photo != null
                                          ? 'Foto berhasil dipilih'
                                          : 'Format JPG, JPEG, atau PNG · Maksimal 4 MB',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.placeholder,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_photo != null)
                                IconButton(
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                  ),
                                  onPressed: _submitting
                                      ? null
                                      : () => setState(() {
                                          _photo = null;
                                          _photoBytes = null;
                                        }),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFCA5A5)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: Color(0xFFDC2626),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              color: Color(0xFFB91C1C),
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),

                // Submit Button
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Kirim serah-terima'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ConditionChip extends StatelessWidget {
  const _ConditionChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.activeColor,
    required this.activeBg,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final Color activeColor;
  final Color activeBg;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? activeColor : Colors.transparent,
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? activeColor : const Color(0xFF64748B),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? activeColor : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignaturePainter extends CustomPainter {
  const _SignaturePainter(this.points);

  final List<Offset?> points;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFAFAFA),
    );
    final paint = Paint()
      ..color = const Color(0xFF0F172A)
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    for (var index = 0; index < points.length - 1; index++) {
      final start = points[index];
      final end = points[index + 1];
      if (start != null && end != null) canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) =>
      oldDelegate.points != points;
}

class _HandoverData {
  const _HandoverData({required this.bookings, required this.handovers});

  final List<BookingRecord> bookings;
  final List<HandoverRecord> handovers;
}

class _ActiveBookingCard extends StatelessWidget {
  const _ActiveBookingCard({required this.booking});

  final BookingRecord booking;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE2E8F0)),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.03),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppTheme.softAccent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.meeting_room_outlined,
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
                booking.roomName,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: booking.checkinDone
                          ? const Color(0xFFECFDF5)
                          : const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      booking.checkinDone ? 'Sudah check-in' : 'Belum check-in',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: booking.checkinDone
                            ? const Color(0xFF047857)
                            : const Color(0xFFB45309),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatTanggal(booking.startDate),
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.secondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _HandoverCard extends StatelessWidget {
  const _HandoverCard({required this.handover});

  final HandoverRecord handover;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE2E8F0)),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.03),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: handover.type == 'checkin'
                ? const Color(0xFFEFF6FF)
                : const Color(0xFFFFF7ED),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            handover.type == 'checkin'
                ? Icons.login_rounded
                : Icons.logout_rounded,
            color: handover.type == 'checkin'
                ? const Color(0xFF2563EB)
                : AppTheme.darkOrange,
            size: 20,
          ),
        ),
        title: Text(
          '${handover.typeLabel} · Kamar ${handover.roomCode}',
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: AppTheme.ink,
          ),
        ),
        subtitle: Text(
          formatTanggal(handover.createdAt),
          style: const TextStyle(fontSize: 12, color: AppTheme.secondary),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          const Divider(color: Color(0xFFF1F5F9)),
          const SizedBox(height: 4),
          ...handover.items.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      item.itemName,
                      style: const TextStyle(fontSize: 13, color: AppTheme.ink),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: item.condition == 'baik'
                          ? const Color(0xFFECFDF5)
                          : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      item.condition == 'baik' ? 'Baik' : 'Rusak',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: item.condition == 'baik'
                            ? const Color(0xFF047857)
                            : const Color(0xFFDC2626),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (handover.notes?.isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Catatan: ${handover.notes}',
                style: const TextStyle(fontSize: 12, color: AppTheme.secondary),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    ),
    child: Center(
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13.5, color: AppTheme.secondary),
      ),
    ),
  );
}

class _HandoverLoadError extends StatelessWidget {
  const _HandoverLoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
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
