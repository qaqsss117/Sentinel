import 'dart:async';

import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/xboard/features/connection/widgets/style.dart';
import 'package:fl_clash/xboard/utils/xboard_notification.dart';
import 'package:flutter/material.dart';
import 'package:flutter_xboard_sdk/flutter_xboard_sdk.dart';

class TicketSupportPage extends StatefulWidget {
  const TicketSupportPage({super.key, this.ticketApi});

  final TicketApi? ticketApi;

  @override
  State<TicketSupportPage> createState() => _TicketSupportPageState();
}

class _TicketSupportPageState extends State<TicketSupportPage> {
  TicketApi get _api => widget.ticketApi ?? XBoardSDK.instance.ticket;

  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  Timer? _refreshTimer;
  List<TicketModel> _tickets = const [];
  TicketDetailModel? _ticket;
  int? _selectedTicketId;
  Object? _error;
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isSending = false;
  bool _isClosing = false;
  bool _isCreating = false;

  bool get _hasOpenTicket => _tickets.any((ticket) => ticket.status == 0);

  @override
  void initState() {
    super.initState();
    _refresh();
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!_isSending && !_isClosing && !_isCreating) {
        _refresh(showLoading: false);
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _refresh({bool showLoading = true, int? selectTicketId}) async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    if (showLoading && mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final tickets = await _api.getTickets();
      final selected = _selectTicket(
        tickets,
        selectTicketId ?? _selectedTicketId,
      );
      final detail = selected == null
          ? null
          : await _api.getTicket(selected.id);
      if (!mounted) return;
      setState(() {
        _tickets = tickets;
        _selectedTicketId = selected?.id;
        _ticket = detail;
        _error = null;
        _isLoading = false;
      });
      _scrollToLatestMessage();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
      });
    } finally {
      _isRefreshing = false;
    }
  }

  TicketModel? _selectTicket(List<TicketModel> tickets, int? selectedId) {
    for (final ticket in tickets) {
      if (ticket.id == selectedId) return ticket;
    }
    for (final ticket in tickets) {
      if (ticket.status == 0) return ticket;
    }
    return tickets.isEmpty ? null : tickets.first;
  }

  Future<void> _selectTicketById(int ticketId) async {
    if (ticketId == _selectedTicketId) return;
    setState(() {
      _selectedTicketId = ticketId;
      _ticket = null;
      _error = null;
    });
    try {
      final detail = await _api.getTicket(ticketId);
      if (!mounted || _selectedTicketId != ticketId) return;
      setState(() => _ticket = detail);
      _scrollToLatestMessage();
    } catch (error) {
      if (!mounted || _selectedTicketId != ticketId) return;
      setState(() => _error = error);
    }
  }

  Future<void> _sendMessage() async {
    final ticket = _ticket;
    final message = _messageController.text.trim();
    if (ticket == null || ticket.status != 0 || message.isEmpty || _isSending) {
      return;
    }

    setState(() => _isSending = true);
    try {
      await _api.replyTicket(ticket.id, message);
      _messageController.clear();
      await _refresh(showLoading: false, selectTicketId: ticket.id);
    } catch (error) {
      if (!mounted) return;
      XBoardNotification.showError(
        AppLocalizations.of(context).ticketActionFailed(error.toString()),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _createTicket() async {
    if (_hasOpenTicket || _isCreating) return;
    final draft = await showDialog<_TicketDraft>(
      context: context,
      builder: (_) => const _NewTicketDialog(),
    );
    if (draft == null || !mounted) return;

    setState(() => _isCreating = true);
    try {
      await _api.createTicket(draft.subject, draft.message, draft.level);
      if (!mounted) return;
      XBoardNotification.showSuccess(
        AppLocalizations.of(context).ticketCreated,
      );
      _selectedTicketId = null;
      await _refresh(showLoading: false);
    } catch (error) {
      if (!mounted) return;
      XBoardNotification.showError(
        AppLocalizations.of(context).ticketActionFailed(error.toString()),
      );
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  Future<void> _closeTicket() async {
    final ticket = _ticket;
    if (ticket == null || ticket.status != 0 || _isClosing) return;
    final localizations = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(localizations.ticketClose),
        content: Text(localizations.ticketCloseConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(localizations.onlineSupportCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(localizations.ticketClose),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isClosing = true);
    try {
      await _api.closeTicket(ticket.id);
      if (!mounted) return;
      XBoardNotification.showSuccess(localizations.ticketClosed);
      await _refresh(showLoading: false, selectTicketId: ticket.id);
    } catch (error) {
      if (!mounted) return;
      XBoardNotification.showError(
        localizations.ticketActionFailed(error.toString()),
      );
    } finally {
      if (mounted) setState(() => _isClosing = false);
    }
  }

  void _scrollToLatestMessage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _showTicketHistory() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.65,
          child: _TicketList(
            tickets: _tickets,
            selectedTicketId: _selectedTicketId,
            onSelected: (ticketId) {
              Navigator.pop(context);
              _selectTicketById(ticketId);
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final desktop = context.wide;
    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.onlineSupportTitle),
        actions: [
          if (!desktop)
            IconButton(
              onPressed: _tickets.isEmpty ? null : _showTicketHistory,
              tooltip: localizations.ticketHistory,
              icon: const Icon(Icons.history),
            ),
          if (!desktop && !_hasOpenTicket)
            IconButton(
              onPressed: _isCreating ? null : _createTicket,
              tooltip: localizations.ticketNew,
              icon: const Icon(Icons.add_comment_outlined),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1240),
            child: LayoutBuilder(
              builder: (context, constraints) => Column(
                children: [
                  _RefundNotice(compact: constraints.maxHeight < 430),
                  Expanded(
                    child: Padding(
                      padding: desktop
                          ? const EdgeInsets.fromLTRB(24, 4, 24, 20)
                          : EdgeInsets.zero,
                      child: _buildBody(desktop),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(bool isDesktop) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null && _tickets.isEmpty) {
      return _TicketError(error: _error!, onRetry: _refresh);
    }

    final conversation = _error != null && _ticket == null
        ? _TicketError(
            error: _error!,
            onRetry: () =>
                _refresh(showLoading: false, selectTicketId: _selectedTicketId),
          )
        : _ticket == null
        ? _EmptyConversation(onCreate: _hasOpenTicket ? null : _createTicket)
        : _TicketConversation(
            ticket: _ticket!,
            messageController: _messageController,
            scrollController: _scrollController,
            isSending: _isSending,
            isClosing: _isClosing,
            onSend: _sendMessage,
            onClose: _closeTicket,
            onRefresh: () => _refresh(showLoading: false),
          );

    if (!isDesktop) return conversation;
    return Row(
      children: [
        SizedBox(
          width: (MediaQuery.sizeOf(context).width * .29).clamp(240.0, 300.0),
          child: Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _SupportHeader(
                  canCreate: !_hasOpenTicket,
                  isCreating: _isCreating,
                  onCreate: _createTicket,
                ),
                const Divider(height: 1),
                Expanded(
                  child: _TicketList(
                    tickets: _tickets,
                    selectedTicketId: _selectedTicketId,
                    onSelected: _selectTicketById,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Panel(padding: EdgeInsets.zero, child: conversation),
          ),
        ),
      ],
    );
  }
}

class _RefundNotice extends StatelessWidget {
  const _RefundNotice({required this.compact});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.strings;
    final title = t.ticketRefundNoticeTitle;
    final message = t.ticketRefundNoticeBody;
    final showMessage =
        !compact && MediaQuery.textScalerOf(context).scale(12) <= 16;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.wide ? 24 : 16,
        4,
        context.wide ? 24 : 16,
        8,
      ),
      child: DecoratedBox(
        decoration: p.box(
          14,
          fill: p.warnSurface,
          line: p.warn.withValues(alpha: .28),
        ),
        child: Touch(
          onTap: () => showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              scrollable: true,
              title: Text(title),
              content: Text(message),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(MaterialLocalizations.of(ctx).closeButtonLabel),
                ),
              ],
            ),
          ),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 18, color: p.warn),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: p.type(13, color: p.text, bold: true),
                      ),
                      if (showMessage) ...[
                        const SizedBox(height: 3),
                        Text(message, style: p.type(12, color: p.secondary)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Glyph.next.icon(14, p.secondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SupportHeader extends StatelessWidget {
  const _SupportHeader({
    required this.canCreate,
    required this.isCreating,
    required this.onCreate,
  });

  final bool canCreate;
  final bool isCreating;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              localizations.ticketHistory,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          IconButton.filledTonal(
            onPressed: canCreate && !isCreating ? onCreate : null,
            tooltip: localizations.ticketNew,
            icon: isCreating
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add_comment_outlined),
          ),
        ],
      ),
    );
  }
}

class _TicketList extends StatelessWidget {
  const _TicketList({
    required this.tickets,
    required this.selectedTicketId,
    required this.onSelected,
  });

  final List<TicketModel> tickets;
  final int? selectedTicketId;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    if (tickets.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            localizations.ticketNoTickets,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(10),
      itemCount: tickets.length,
      separatorBuilder: (_, _) => const SizedBox(height: 2),
      itemBuilder: (context, index) {
        final ticket = tickets[index];
        final isOpen = ticket.status == 0;
        final p = context.palette;
        final active = ticket.id == selectedTicketId;
        final color = active ? p.accent : p.secondary;
        final status = !isOpen
            ? localizations.ticketStatusClosed
            : ticket.replyStatus == 0
            ? localizations.ticketSupportReplied
            : localizations.ticketWaitingSupport;
        return DecoratedBox(
          decoration: p.box(12, fill: active ? p.tint : Colors.transparent),
          child: Touch(
            selected: active,
            onTap: () => onSelected(ticket.id),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        isOpen ? Icons.forum_outlined : Icons.lock_outline,
                        color: color,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ticket.subject,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: p.type(13, bold: true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Text(status, style: p.type(11, color: color)),
                      Text(
                        _formatTicketTime(context, ticket.updatedAt),
                        style: p.type(11, color: p.secondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TicketConversation extends StatelessWidget {
  const _TicketConversation({
    required this.ticket,
    required this.messageController,
    required this.scrollController,
    required this.isSending,
    required this.isClosing,
    required this.onSend,
    required this.onClose,
    required this.onRefresh,
  });

  final TicketDetailModel ticket;
  final TextEditingController messageController;
  final ScrollController scrollController;
  final bool isSending;
  final bool isClosing;
  final VoidCallback onSend;
  final VoidCallback onClose;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: _conversation);

  Widget _conversation(BuildContext context, BoxConstraints constraints) {
    final localizations = AppLocalizations.of(context);
    final isOpen = ticket.status == 0;
    final compact = isOpen && constraints.maxHeight < 280;
    return Column(
      children: [
        if (!compact) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ticket.subject,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isOpen
                            ? localizations.ticketStatusOpen
                            : localizations.ticketStatusClosed,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: isOpen
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onRefresh,
                  tooltip: localizations.xboardRetry,
                  icon: const Icon(Icons.refresh),
                ),
                if (isOpen)
                  IconButton(
                    onPressed: isClosing ? null : onClose,
                    tooltip: localizations.ticketClose,
                    icon: isClosing
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.lock_outline),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
        ],
        Expanded(
          child: RefreshIndicator(
            onRefresh: onRefresh,
            child: ListView.builder(
              controller: scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              itemCount: ticket.messages.length,
              itemBuilder: (context, index) =>
                  _MessageBubble(message: ticket.messages[index]),
            ),
          ),
        ),
        if (isOpen)
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * .5),
            child: _MessageComposer(
              controller: messageController,
              isSending: isSending,
              onSend: onSend,
            ),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            child: Text(
              localizations.ticketClosedHint,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final TicketMessageModel message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Align(
      alignment: message.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        decoration: BoxDecoration(
          color: message.isMe
              ? colorScheme.primaryContainer
              : colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(message.isMe ? 18 : 4),
            bottomRight: Radius.circular(message.isMe ? 4 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: message.isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            SelectableText(
              message.message,
              style: TextStyle(
                color: message.isMe
                    ? colorScheme.onPrimaryContainer
                    : colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _formatTicketTime(context, message.createdAt),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.isSending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return Material(
      color: Theme.of(context).colorScheme.surface,
      elevation: 0,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  minLines: 1,
                  maxLines: 5,
                  textInputAction: TextInputAction.newline,
                  decoration: InputDecoration(
                    hintText: localizations.onlineSupportInputHint,
                    filled: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: isSending ? null : onSend,
                tooltip: localizations.onlineSupportSend,
                icon: isSending
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyConversation extends StatelessWidget {
  const _EmptyConversation({required this.onCreate});

  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.forum_outlined,
              size: 48,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              localizations.ticketNoTickets,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              localizations.ticketNoTicketsDescription,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            if (onCreate != null) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add_comment_outlined),
                label: Text(localizations.ticketNew),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TicketError extends StatelessWidget {
  const _TicketError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 40),
            const SizedBox(height: 12),
            Text(
              localizations.ticketLoadFailed(error.toString()),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(localizations.xboardRetry),
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketDraft {
  const _TicketDraft({
    required this.subject,
    required this.message,
    required this.level,
  });

  final String subject;
  final String message;
  final int level;
}

class _NewTicketDialog extends StatefulWidget {
  const _NewTicketDialog();

  @override
  State<_NewTicketDialog> createState() => _NewTicketDialogState();
}

class _NewTicketDialogState extends State<_NewTicketDialog> {
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();
  int _level = 1;

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _submit() {
    final subject = _subjectController.text.trim();
    final message = _messageController.text.trim();
    final localizations = AppLocalizations.of(context);
    if (subject.isEmpty) {
      XBoardNotification.showError(localizations.ticketSubjectRequired);
      return;
    }
    if (message.isEmpty) {
      XBoardNotification.showError(localizations.ticketMessageRequired);
      return;
    }
    Navigator.pop(
      context,
      _TicketDraft(subject: subject, message: message, level: _level),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(localizations.ticketNew),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _subjectController,
                maxLength: 100,
                decoration: InputDecoration(
                  labelText: localizations.ticketSubject,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Text(localizations.ticketPriority),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                segments: [
                  ButtonSegment(
                    value: 0,
                    label: Text(localizations.ticketPriorityLow),
                  ),
                  ButtonSegment(
                    value: 1,
                    label: Text(localizations.ticketPriorityNormal),
                  ),
                  ButtonSegment(
                    value: 2,
                    label: Text(localizations.ticketPriorityHigh),
                  ),
                ],
                selected: {_level},
                onSelectionChanged: (levels) {
                  setState(() => _level = levels.first);
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _messageController,
                minLines: 4,
                maxLines: 8,
                maxLength: 2000,
                decoration: InputDecoration(
                  labelText: localizations.ticketFirstMessage,
                  alignLabelWithHint: true,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(localizations.onlineSupportCancel),
        ),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.send_outlined),
          label: Text(localizations.ticketCreate),
        ),
      ],
    );
  }
}

String _formatTicketTime(BuildContext context, DateTime value) {
  final localizations = MaterialLocalizations.of(context);
  final local = value.toLocal();
  final date = localizations.formatShortDate(local);
  final time = localizations.formatTimeOfDay(TimeOfDay.fromDateTime(local));
  return '$date $time';
}
