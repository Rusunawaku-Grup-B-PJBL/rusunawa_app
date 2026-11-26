import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../housing_repository.dart';
import '../models/room.dart';
import '../utils/formatters.dart';

const _maximumProofSize = 4 * 1024 * 1024;

class BookingScreen extends StatefulWidget {
  const BookingScreen({
    super.key,
    required this.roomId,
    required this.repository,
  });

  final int roomId;
  final HousingRepository repository;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _formKey = GlobalKey<FormState>();
  late Future<Room> _room;
  DateTime _startDate = DateUtils.dateOnly(DateTime.now());
  int _durationMonths = 1;
  int _occupants = 1;
  PlatformFile? _proof;
  Uint8List? _proofBytes;
  bool _submitting = false;
  String? _errorMessage;
  String? _startDateError;
  String? _proofError;

  @override
  void initState() {
    super.initState();
    _room = widget.repository.fetchRoom(widget.roomId);
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateUtils.dateOnly(DateTime.now()),
      lastDate: DateTime.now().add(const Duration(days: 730)),
      locale: const Locale('id', 'ID'),
      helpText: 'Pilih tanggal mulai',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (selected != null && mounted) {
      setState(() {
        _startDate = selected;
        _startDateError = null;
      });
    }
  }

  Future<void> _selectProof() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
      );
      if (file == null || !mounted) return;

      final extension = file.extension?.toLowerCase();
      if (!const {'jpg', 'jpeg', 'png', 'pdf'}.contains(extension)) {
        setState(() {
          _proof = null;
          _proofBytes = null;
          _proofError = 'Pilih file JPG, PNG, atau PDF.';
        });
        return;
      }
      final size = file.lengthSync() ?? await file.length();
      if (!mounted) return;
      if (size == null) {
        setState(() {
          _proof = null;
          _proofBytes = null;
          _proofError = 'Ukuran file tidak dapat diperiksa. Pilih file lain.';
        });
        return;
      }
      if (size > _maximumProofSize) {
        setState(() {
          _proof = null;
          _proofBytes = null;
          _proofError = 'Ukuran file maksimal 4 MB.';
        });
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.length > _maximumProofSize) {
        setState(() {
          _proof = null;
          _proofBytes = null;
          _proofError = 'Ukuran file maksimal 4 MB.';
        });
        return;
      }

      setState(() {
        _proof = file;
        _proofBytes = bytes;
        _proofError = null;
        _errorMessage = null;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _proofError = error.message ?? 'File tidak dapat dipilih.';
      });
    }
  }

  Future<void> _submit(Room room) async {
    if (!_formKey.currentState!.validate()) return;
    if (_proof == null) {
      setState(() => _proofError = 'Bukti pembayaran wajib dilampirkan.');
      return;
    }
    if (_proofBytes == null) {
      setState(() => _proofError = 'File tidak dapat dibaca. Pilih file lain.');
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
      _proofError = null;
    });

    try {
      final receipt = await widget.repository.createBooking(
        roomId: room.id,
        startDate: _startDate,
        durationMonths: _durationMonths,
        occupants: _occupants,
        proofFileName: _proof!.name,
        proofBytes: _proofBytes!,
      );
      if (mounted) {
        context.go('/booking-sukses', extra: receipt);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _proofError = error.firstErrorFor('payment_proof');
        _startDateError = error.firstErrorFor('start_date');
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message ?? 'Bukti pembayaran gagal dibaca.';
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Formulir booking')),
      body: FutureBuilder<Room>(
        future: _room,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _BookingLoadError(
              message: snapshot.error is ApiException
                  ? (snapshot.error! as ApiException).message
                  : 'Informasi kamar belum dapat dimuat.',
              onRetry: () => setState(
                () => _room = widget.repository.fetchRoom(widget.roomId),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final room = snapshot.data!;
          _occupants = _occupants.clamp(1, room.capacity).toInt();
          return _bookingForm(room);
        },
      ),
    );
  }

  Widget _bookingForm(Room room) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _RoomSummary(room: room),
          const SizedBox(height: 22),
          Text('Tanggal mulai', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _selectDate,
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text(formatTanggal(_startDate)),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.ink,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
              side: const BorderSide(color: AppTheme.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          if (_startDateError != null) _FieldError(message: _startDateError!),
          const SizedBox(height: 18),
          DropdownButtonFormField<int>(
            initialValue: _durationMonths,
            decoration: const InputDecoration(
              labelText: 'Durasi sewa',
              prefixIcon: Icon(Icons.schedule_outlined),
            ),
            items: List.generate(
              24,
              (index) => DropdownMenuItem(
                value: index + 1,
                child: Text('${index + 1} bulan'),
              ),
            ),
            onChanged: _submitting
                ? null
                : (value) {
                    if (value != null) {
                      setState(() => _durationMonths = value);
                    }
                  },
          ),
          const SizedBox(height: 18),
          DropdownButtonFormField<int>(
            initialValue: _occupants,
            decoration: const InputDecoration(
              labelText: 'Jumlah penghuni',
              prefixIcon: Icon(Icons.people_outline_rounded),
            ),
            items: List.generate(
              room.capacity,
              (index) => DropdownMenuItem(
                value: index + 1,
                child: Text('${index + 1} orang'),
              ),
            ),
            onChanged: _submitting
                ? null
                : (value) {
                    if (value != null) setState(() => _occupants = value);
                  },
          ),
          const SizedBox(height: 20),
          Text(
            'Bukti pembayaran',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Lampirkan file JPG, PNG, atau PDF dengan ukuran maksimal 4 MB.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _submitting ? null : _selectProof,
            icon: const Icon(Icons.upload_file_outlined),
            label: Text(_proof?.name ?? 'Pilih bukti pembayaran'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.darkOrange,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
              side: const BorderSide(color: AppTheme.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          if (_proofError != null) _FieldError(message: _proofError!),
          if (_errorMessage != null) ...[
            const SizedBox(height: 14),
            _ErrorBanner(message: _errorMessage!),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _submitting ? null : () => _submit(room),
            child: _submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Kirim pengajuan'),
          ),
          const SizedBox(height: 8),
          Text(
            'Deposit kamar ${formatRupiah(room.deposit)}. Pembayaran akan menunggu verifikasi admin.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _RoomSummary extends StatelessWidget {
  const _RoomSummary({required this.room});

  final Room room;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.softOrange,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.bedroom_parent_outlined,
            size: 30,
            color: AppTheme.darkOrange,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  room.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${room.genderLabel} · ${room.capacity} bed',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          Text(
            formatRupiah(room.deposit),
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _FieldError extends StatelessWidget {
  const _FieldError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, top: 6),
      child: Text(
        message,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: const Color(0xFFB42318)),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3F2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: const Color(0xFFB42318)),
      ),
    );
  }
}

class _BookingLoadError extends StatelessWidget {
  const _BookingLoadError({required this.message, required this.onRetry});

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
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
