import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../housing/utils/formatters.dart';
import '../models/complaint_ticket.dart';
import '../resident_repository.dart';

const _complaintCategories = {
  'fasilitas': 'Fasilitas',
  'kebersihan': 'Kebersihan',
  'pelayanan': 'Pelayanan',
  'lainnya': 'Lainnya',
};

class ComplaintsScreen extends StatefulWidget {
  const ComplaintsScreen({super.key, required this.repository});

  final ResidentRepository repository;

  @override
  State<ComplaintsScreen> createState() => _ComplaintsScreenState();
}

class _ComplaintsScreenState extends State<ComplaintsScreen> {
  late Future<List<ComplaintTicket>> _tickets;

  @override
  void initState() {
    super.initState();
    _tickets = widget.repository.fetchComplaints();
  }

  Future<void> _refresh() async {
    final request = widget.repository.fetchComplaints();
    setState(() {
      _tickets = request;
    });
    await request;
  }

  Future<void> _create() async {
    final created = await context.push<bool>('/keluhan/baru');
    if (created == true && mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Keluhan umum')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _create,
      icon: const Icon(Icons.add),
      label: const Text('Sampaikan keluhan'),
    ),
    body: FutureBuilder<List<ComplaintTicket>>(
      future: _tickets,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _ComplaintLoadError(
            message: snapshot.error is ApiException
                ? (snapshot.error! as ApiException).message
                : 'Daftar keluhan belum dapat dimuat.',
            onRetry: _refresh,
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final tickets = snapshot.data!;
        return RefreshIndicator(
          onRefresh: _refresh,
          child: tickets.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 180),
                    Center(child: Text('Belum ada keluhan.')),
                  ],
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                  itemCount: tickets.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) =>
                      _ComplaintCard(ticket: tickets[index]),
                ),
        );
      },
    ),
  );
}

class ComplaintFormScreen extends StatefulWidget {
  const ComplaintFormScreen({super.key, required this.repository});

  final ResidentRepository repository;

  @override
  State<ComplaintFormScreen> createState() => _ComplaintFormScreenState();
}

class _ComplaintFormScreenState extends State<ComplaintFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  String _category = 'fasilitas';
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.repository.createComplaint(
        title: _title.text.trim(),
        category: _category,
        description: _description.text.trim(),
      );
      if (mounted) context.pop(true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sampaikan keluhan')),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Keluhan akan dicatat dan dapat dipantau status tindak lanjutnya.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Kategori'),
            items: _complaintCategories.entries
                .map(
                  (entry) => DropdownMenuItem(
                    value: entry.key,
                    child: Text(entry.value),
                  ),
                )
                .toList(growable: false),
            onChanged: _sending
                ? null
                : (value) {
                    if (value != null) setState(() => _category = value);
                  },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _title,
            maxLength: 150,
            decoration: const InputDecoration(
              labelText: 'Judul keluhan',
              border: OutlineInputBorder(),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Judul keluhan wajib diisi.'
                : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _description,
            minLines: 4,
            maxLines: 8,
            maxLength: 5000,
            decoration: const InputDecoration(
              labelText: 'Ceritakan keluhan',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
            validator: (value) => value == null || value.trim().length < 5
                ? 'Deskripsi minimal 5 karakter.'
                : null,
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: Color(0xFFB42318))),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _sending ? null : _submit,
            child: _sending
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Kirim keluhan'),
          ),
        ],
      ),
    ),
  );
}

class AdminComplaintsScreen extends StatefulWidget {
  const AdminComplaintsScreen({super.key, required this.repository});

  final ResidentRepository repository;

  @override
  State<AdminComplaintsScreen> createState() => _AdminComplaintsScreenState();
}

class _AdminComplaintsScreenState extends State<AdminComplaintsScreen> {
  late Future<List<ComplaintTicket>> _tickets;

  @override
  void initState() {
    super.initState();
    _tickets = widget.repository.fetchAdminComplaints();
  }

  Future<void> _refresh() async {
    final request = widget.repository.fetchAdminComplaints();
    setState(() {
      _tickets = request;
    });
    await request;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Keluhan penghuni')),
    body: FutureBuilder<List<ComplaintTicket>>(
      future: _tickets,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _ComplaintLoadError(
            message: snapshot.error is ApiException
                ? (snapshot.error! as ApiException).message
                : 'Daftar keluhan belum dapat dimuat.',
            onRetry: _refresh,
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final tickets = snapshot.data!;
        return RefreshIndicator(
          onRefresh: _refresh,
          child: tickets.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 180),
                    Center(child: Text('Belum ada keluhan penghuni.')),
                  ],
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: tickets.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => _AdminComplaintCard(
                    key: ValueKey(tickets[index].id),
                    ticket: tickets[index],
                    repository: widget.repository,
                    onUpdated: _refresh,
                  ),
                ),
        );
      },
    ),
  );
}

class _AdminComplaintCard extends StatefulWidget {
  const _AdminComplaintCard({
    super.key,
    required this.ticket,
    required this.repository,
    required this.onUpdated,
  });

  final ComplaintTicket ticket;
  final ResidentRepository repository;
  final Future<void> Function() onUpdated;

  @override
  State<_AdminComplaintCard> createState() => _AdminComplaintCardState();
}

class _AdminComplaintCardState extends State<_AdminComplaintCard> {
  late String _status = widget.ticket.status;
  final _note = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void didUpdateWidget(covariant _AdminComplaintCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ticket.status != widget.ticket.status) {
      _status = widget.ticket.status;
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _update() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repository.updateComplaint(
        complaintId: widget.ticket.id,
        status: _status,
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      );
      _note.clear();
      await widget.onUpdated();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: ExpansionTile(
      title: Text(widget.ticket.title),
      subtitle: Text(
        '${widget.ticket.userName ?? 'Penghuni'} · ${widget.ticket.categoryLabel} · ${widget.ticket.statusLabel}',
      ),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(widget.ticket.description),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _status,
          decoration: const InputDecoration(labelText: 'Status'),
          items: const [
            DropdownMenuItem(value: 'dikirim', child: Text('Dikirim')),
            DropdownMenuItem(value: 'diproses', child: Text('Diproses')),
            DropdownMenuItem(value: 'selesai', child: Text('Selesai')),
          ],
          onChanged: _saving
              ? null
              : (value) {
                  if (value != null) setState(() => _status = value);
                },
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _note,
          maxLength: 2000,
          minLines: 1,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Catatan untuk penghuni',
            border: OutlineInputBorder(),
          ),
        ),
        if (_error != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _error!,
              style: const TextStyle(color: Color(0xFFB42318)),
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: _saving ? null : _update,
            child: Text(_saving ? 'Menyimpan...' : 'Simpan pembaruan'),
          ),
        ),
        ...widget.ticket.logs.map(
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

class _ComplaintCard extends StatelessWidget {
  const _ComplaintCard({required this.ticket});

  final ComplaintTicket ticket;

  @override
  Widget build(BuildContext context) => Card(
    child: ExpansionTile(
      title: Text(ticket.title),
      subtitle: Text(
        '${ticket.categoryLabel} · ${ticket.statusLabel} · ${formatTanggal(ticket.createdAt)}',
      ),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        Align(alignment: Alignment.centerLeft, child: Text(ticket.description)),
        const Divider(),
        ...ticket.logs.map(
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

class _ComplaintLoadError extends StatelessWidget {
  const _ComplaintLoadError({required this.message, required this.onRetry});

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
