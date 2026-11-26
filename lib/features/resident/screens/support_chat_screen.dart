import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../housing/utils/formatters.dart';
import '../models/support_message.dart';
import '../resident_repository.dart';

class SupportChatScreen extends StatefulWidget {
  const SupportChatScreen({super.key, required this.repository});

  final ResidentRepository repository;

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  late Future<SupportThread> _thread;
  Timer? _poller;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _thread = widget.repository.fetchSupportThread();
    _poller = Timer.periodic(const Duration(seconds: 12), (_) => _refresh());
  }

  @override
  void dispose() {
    _poller?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final request = widget.repository.fetchSupportThread();
    if (mounted) {
      setState(() {
        _thread = request;
      });
    }
    try {
      await request;
      if (mounted) _scrollToLatest();
    } catch (_) {
      if (mounted && !_sending) {
        setState(() => _error = 'Pesan belum dapat dimuat.');
      }
    }
  }

  Future<void> _send() async {
    final body = _messageController.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.repository.sendSupportMessage(body);
      _messageController.clear();
      await _refresh();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Chat dengan pengelola')),
    body: Column(
      children: [
        Expanded(
          child: FutureBuilder<SupportThread>(
            future: _thread,
            builder: (context, snapshot) {
              if (snapshot.hasError && !snapshot.hasData) {
                return _ChatLoadError(
                  message: snapshot.error is ApiException
                      ? (snapshot.error! as ApiException).message
                      : 'Pesan belum dapat dimuat.',
                  onRetry: _refresh,
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              return _MessageList(
                messages: snapshot.data!.messages,
                isAdminView: false,
                controller: _scrollController,
              );
            },
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _error!,
                style: const TextStyle(color: Color(0xFFB42318)),
              ),
            ),
          ),
        _Composer(
          controller: _messageController,
          sending: _sending,
          onSend: _send,
        ),
      ],
    ),
  );
}

class AdminSupportInboxScreen extends StatefulWidget {
  const AdminSupportInboxScreen({super.key, required this.repository});

  final ResidentRepository repository;

  @override
  State<AdminSupportInboxScreen> createState() =>
      _AdminSupportInboxScreenState();
}

class _AdminSupportInboxScreenState extends State<AdminSupportInboxScreen> {
  late Future<List<SupportConversation>> _conversations;
  Timer? _poller;

  @override
  void initState() {
    super.initState();
    _conversations = widget.repository.fetchSupportInbox();
    _poller = Timer.periodic(const Duration(seconds: 15), (_) => _refresh());
  }

  @override
  void dispose() {
    _poller?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final request = widget.repository.fetchSupportInbox();
    if (mounted) {
      setState(() {
        _conversations = request;
      });
    }
    try {
      await request;
    } catch (_) {
      // FutureBuilder displays the API error.
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pesan penghuni')),
    body: FutureBuilder<List<SupportConversation>>(
      future: _conversations,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _ChatLoadError(
            message: snapshot.error is ApiException
                ? (snapshot.error! as ApiException).message
                : 'Daftar percakapan belum dapat dimuat.',
            onRetry: _refresh,
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final conversations = snapshot.data!;
        return RefreshIndicator(
          onRefresh: _refresh,
          child: conversations.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 180),
                    Center(child: Text('Belum ada pesan dari penghuni.')),
                  ],
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: conversations.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final conversation = conversations[index];
                    return ListTile(
                      leading: CircleAvatar(
                        child: Text(
                          conversation.userName.isEmpty
                              ? '?'
                              : conversation.userName[0].toUpperCase(),
                        ),
                      ),
                      title: Text(conversation.userName),
                      subtitle: Text(
                        conversation.latestMessage?.body ?? 'Belum ada pesan.',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: conversation.unreadCount > 0
                          ? CircleAvatar(
                              radius: 13,
                              child: Text('${conversation.unreadCount}'),
                            )
                          : const Icon(Icons.chevron_right_rounded),
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AdminSupportChatScreen(
                              repository: widget.repository,
                              conversationId: conversation.id,
                            ),
                          ),
                        );
                        if (mounted) await _refresh();
                      },
                    );
                  },
                ),
        );
      },
    ),
  );
}

class AdminSupportChatScreen extends StatefulWidget {
  const AdminSupportChatScreen({
    super.key,
    required this.repository,
    required this.conversationId,
  });

  final ResidentRepository repository;
  final int conversationId;

  @override
  State<AdminSupportChatScreen> createState() => _AdminSupportChatScreenState();
}

class _AdminSupportChatScreenState extends State<AdminSupportChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  late Future<AdminSupportThread> _thread;
  Timer? _poller;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _thread = widget.repository.fetchAdminSupportThread(widget.conversationId);
    _poller = Timer.periodic(const Duration(seconds: 12), (_) => _refresh());
  }

  @override
  void dispose() {
    _poller?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final request = widget.repository.fetchAdminSupportThread(
      widget.conversationId,
    );
    if (mounted) {
      setState(() {
        _thread = request;
      });
    }
    try {
      await request;
      if (mounted) _scrollToLatest();
    } catch (_) {
      if (mounted && !_sending) {
        setState(() => _error = 'Pesan belum dapat dimuat.');
      }
    }
  }

  Future<void> _send() async {
    final body = _messageController.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.repository.replyToSupportConversation(
        widget.conversationId,
        body,
      );
      _messageController.clear();
      await _refresh();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: FutureBuilder<AdminSupportThread>(
        future: _thread,
        builder: (context, snapshot) =>
            Text(snapshot.data?.userName ?? 'Percakapan penghuni'),
      ),
    ),
    body: Column(
      children: [
        Expanded(
          child: FutureBuilder<AdminSupportThread>(
            future: _thread,
            builder: (context, snapshot) {
              if (snapshot.hasError && !snapshot.hasData) {
                return _ChatLoadError(
                  message: snapshot.error is ApiException
                      ? (snapshot.error! as ApiException).message
                      : 'Pesan belum dapat dimuat.',
                  onRetry: _refresh,
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              return _MessageList(
                messages: snapshot.data!.messages,
                isAdminView: true,
                controller: _scrollController,
              );
            },
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _error!,
                style: const TextStyle(color: Color(0xFFB42318)),
              ),
            ),
          ),
        _Composer(
          controller: _messageController,
          sending: _sending,
          onSend: _send,
        ),
      ],
    ),
  );
}

class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.messages,
    required this.isAdminView,
    required this.controller,
  });

  final List<SupportMessage> messages;
  final bool isAdminView;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Text(
            'Belum ada pesan. Mulai percakapan dengan pengelola Rusunawa.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.builder(
      controller: controller,
      padding: const EdgeInsets.all(16),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[index];
        final isMine = isAdminView
            ? message.senderRole == 'admin'
            : message.senderRole != 'admin';
        return Align(
          alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * .78,
            ),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isMine
                  ? Theme.of(context).colorScheme.primaryContainer
                  : Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isAdminView && !isMine)
                  Text(
                    message.senderName,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                Text(message.body),
                const SizedBox(height: 4),
                Text(
                  formatTanggal(message.createdAt),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 5,
              maxLength: 5000,
              decoration: const InputDecoration(
                hintText: 'Tulis pesan...',
                counterText: '',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: sending ? null : onSend,
            icon: sending
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.send_rounded),
          ),
        ],
      ),
    ),
  );
}

class _ChatLoadError extends StatelessWidget {
  const _ChatLoadError({required this.message, required this.onRetry});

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
