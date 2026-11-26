import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../housing/utils/formatters.dart';
import '../models/damage_report.dart';
import '../resident_repository.dart';

const _maximumPhotoBytes = 4 * 1024 * 1024;

class DamageReportsScreen extends StatefulWidget {
  const DamageReportsScreen({super.key, required this.repository});

  final ResidentRepository repository;

  @override
  State<DamageReportsScreen> createState() => _DamageReportsScreenState();
}

class _DamageReportsScreenState extends State<DamageReportsScreen> {
  late Future<List<DamageReport>> _reports;

  @override
  void initState() {
    super.initState();
    _reports = widget.repository.fetchDamageReports();
  }

  Future<void> _refresh() async {
    final request = widget.repository.fetchDamageReports();
    setState(() {
      _reports = request;
    });
    await request;
  }

  Future<void> _createReport() async {
    final created = await context.push<bool>(
      '/laporan/baru',
      extra: widget.repository,
    );
    if (created == true && mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Laporan kerusakan')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _createReport,
      icon: const Icon(Icons.add),
      label: const Text('Buat laporan'),
    ),
    body: FutureBuilder<List<DamageReport>>(
      future: _reports,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _ReportLoadError(
            message: snapshot.error is ApiException
                ? (snapshot.error! as ApiException).message
                : 'Daftar laporan belum dapat dimuat.',
            onRetry: _refresh,
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final reports = snapshot.data!;
        return RefreshIndicator(
          onRefresh: _refresh,
          child: reports.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 180),
                    Center(child: Text('Belum ada laporan kerusakan.')),
                  ],
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                  itemCount: reports.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) =>
                      _ReportCard(report: reports[index]),
                ),
        );
      },
    ),
  );
}

class DamageReportFormScreen extends StatefulWidget {
  const DamageReportFormScreen({super.key, required this.repository});

  final ResidentRepository repository;

  @override
  State<DamageReportFormScreen> createState() => _DamageReportFormScreenState();
}

class _DamageReportFormScreenState extends State<DamageReportFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  String _category = 'air';
  PlatformFile? _photo;
  Uint8List? _photoBytes;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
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
      if (size == null || size > _maximumPhotoBytes) {
        setState(() {
          _photo = null;
          _photoBytes = null;
          _error = size == null
              ? 'Ukuran foto tidak dapat diperiksa.'
              : 'Ukuran foto maksimal 4 MB.';
        });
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.repository.createDamageReport(
        category: _category,
        description: _description.text.trim(),
        photoFileName: _photo?.name,
        photoBytes: _photoBytes,
      );
      if (mounted) context.pop(true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _error = error.message ?? 'Foto gagal dibaca.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Buat laporan')),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Laporan hanya dapat dikirim jika Anda memiliki booking aktif.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Kategori kerusakan'),
            items: const [
              DropdownMenuItem(value: 'air', child: Text('Air / kebocoran')),
              DropdownMenuItem(value: 'ac', child: Text('AC')),
              DropdownMenuItem(value: 'lampu', child: Text('Lampu')),
            ],
            onChanged: _submitting
                ? null
                : (value) {
                    if (value != null) setState(() => _category = value);
                  },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _description,
            minLines: 4,
            maxLines: 7,
            maxLength: 2000,
            decoration: const InputDecoration(
              labelText: 'Jelaskan keluhan',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().length < 5) {
                return 'Deskripsi minimal 5 karakter.';
              }
              return null;
            },
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _submitting ? null : _selectPhoto,
            icon: const Icon(Icons.photo_outlined),
            label: Text(_photo?.name ?? 'Lampirkan foto (opsional)'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            _InlineError(message: _error!),
          ],
          const SizedBox(height: 24),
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
                : const Text('Kirim laporan'),
          ),
        ],
      ),
    ),
  );
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report});

  final DamageReport report;

  @override
  Widget build(BuildContext context) => Card(
    child: ExpansionTile(
      title: Text(
        '${report.categoryLabel} · Kamar ${report.roomCode}',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${report.statusLabel} · ${formatTanggal(report.createdAt)}',
      ),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        Align(alignment: Alignment.centerLeft, child: Text(report.description)),
        if (report.technicianName != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Text('Petugas: ${report.technicianName}'),
          ),
        const Divider(),
        ...report.logs.map(
          (log) => ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.history, size: 18),
            title: Text(log.statusLabel),
            subtitle: Text(
              [
                if (log.note?.isNotEmpty == true) log.note!,
                formatTanggal(log.createdAt),
              ].join(' · '),
            ),
          ),
        ),
      ],
    ),
  );
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) =>
      Text(message, style: const TextStyle(color: Color(0xFFB42318)));
}

class _ReportLoadError extends StatelessWidget {
  const _ReportLoadError({required this.message, required this.onRetry});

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
