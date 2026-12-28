import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/session/session_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/session/session_state.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/banner/connection_banner.dart';
import 'package:jarwo_terminal_mobile/core/components/dialog/forget_session_dialog.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/screen_reader.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/attachment.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/shared_file.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/draft/draft_repository.dart';
import 'package:jarwo_terminal_mobile/infrastructure/services/file_transfer_service.dart';
import 'package:jarwo_terminal_mobile/injection/injector.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_images.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_view.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/composer.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/design_feed.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/design_parts.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/file_card.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/handoff_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/hook_permission_card.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/menu_card.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/panel_card.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/phone_images.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_feed.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/session_chrome.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/session_document.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/session_files.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/test_feed.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/turn_reviews.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/ansi_theme.dart';
import 'package:xterm/xterm.dart' hide TerminalState;

@RoutePage()
class SessionScreen extends StatefulWidget {
  const SessionScreen({
    super.key,
    required this.id,
    this.initialPrompt = '',
    this.sendInitialPrompt = false,
    this.onMenu,
  });

  final String id, initialPrompt;
  final bool sendInitialPrompt;

  /// Opens the session drawer when this page is the Chat tab itself.
  final VoidCallback? onMenu;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

final double _cellWidth =
    (TextPainter(
      text: const TextSpan(
        text: 'MMMMMMMMMM',
        style: TextStyle(fontFamily: 'monospace', fontSize: 13),
      ),
      textDirection: TextDirection.ltr,
    )..layout()).width /
    10;

/// Unsent text and pictures per session, kept while the app runs so leaving
/// a session does not throw the message away. The text is also written to
/// [DraftRepository], so it outlives the app.
final _drafts = <String, (String, List<PendingImage>, List<PendingFile>)>{};

class _SessionScreenState extends State<SessionScreen> {
  final _message = TextEditingController();
  final _focus = FocusNode();
  late final TerminalCubit _client;
  late final SessionCubit _session;
  late final StreamSubscription<Object> _failures;
  Timer? _draftTimer;
  late final ChatImages _chatImages;
  late final DesignFeed _designs;
  late final QaFeed _qa;
  late final TestFeed _tests;
  late final TurnReviews _reviews;
  late final _designActions = DesignActions(
    fill: (text) {
      if (!mounted) return;
      setState(() {
        _message.text = text;
        _focus.requestFocus();
      });
    },
    send: (text) {
      if (!mounted) return Future<void>.value();
      _message.text = text;
      return _send();
    },
  );
  final _savedDrafts = inject<DraftRepository>();

  final _terminalFocus = FocusNode();
  LocalHistoryEntry? _subview;
  late final _transfers = FileTransfers.of(_client);
  late final _fileActions = FileActions(
    session: widget.id,
    transfers: _transfers,
    onUse: _useFile,
  );

  @override
  void initState() {
    super.initState();
    _client = context.read<TerminalCubit>();
    _reviews = TurnReviews(_client, widget.id, _addDraft);
    _chatImages = ChatImages(_fetchImage);
    _qa = QaFeed(_client, widget.id, () {
      if (mounted) setState(() {});
    });
    _tests = TestFeed(_client, widget.id, () {
      if (mounted) setState(() {});
    });
    _designs = DesignFeed(_client, widget.id, () {
      if (mounted) setState(() {});
    });
    final draft = _drafts[widget.id];
    _message.text = widget.sendInitialPrompt
        ? ''
        : widget.initialPrompt.isNotEmpty
        ? widget.initialPrompt
        : draft?.$1 ?? '';
    _session = SessionCubit(
      _client,
      widget.id,
      settings: inject(),
      transfers: _transfers,
      language: () => context.interfaceLanguage,
      firstPrompt: widget.sendInitialPrompt ? widget.initialPrompt : '',
      images: draft?.$2 ?? const [],
      files: draft?.$3 ?? const [],
    );
    _failures = _session.failures.listen((error) {
      if (mounted) showFailure(context, error);
    });
    if (draft == null && _message.text.isEmpty && !widget.sendInitialPrompt) {
      unawaited(
        _savedDrafts.read(widget.id).then((text) {
          if (mounted && text.isNotEmpty && _message.text.isEmpty) {
            setState(() => _message.text = text);
          }
        }, onError: (Object _) {}),
      );
    }
    _message.addListener(() {
      _draftTimer?.cancel();
      _draftTimer = Timer(const Duration(milliseconds: 600), _saveDraft);
    });
    _focus.addListener(() => setState(() {}));
  }

  /// What a card hands over goes below what is in the message box.
  void _addDraft(String report) {
    if (!mounted) return;
    final draft = [
      _message.text,
      report,
    ].where((s) => s.isNotEmpty).join('\n\n');
    _message.value = TextEditingValue(
      text: draft,
      selection: TextSelection.collapsed(offset: draft.length),
    );
  }

  void _saveDraft() => unawaited(
    _savedDrafts.write(widget.id, _message.text).catchError((Object _) {}),
  );

  @override
  void dispose() {
    final SessionState(:images, :files) = _session.state;
    if (_message.text.trim().isEmpty && images.isEmpty && files.isEmpty) {
      _drafts.remove(widget.id);
    } else {
      _drafts[widget.id] = (_message.text, images, files);
    }
    if (_draftTimer?.isActive ?? false) _saveDraft();
    _draftTimer?.cancel();
    unawaited(_failures.cancel());
    unawaited(_session.close());
    _designs.dispose();
    _qa.dispose();
    _tests.dispose();
    _reviews.dispose();
    _terminalFocus.dispose();
    final entry = _subview;
    _subview = null;
    if (entry != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => entry.remove());
    }
    _message.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<Uint8List?> _fetchImage(String path) async {
    if (!_client.state.capabilities.contains('image')) return null;
    final frame = await _client.request('image', {
      'path': path,
    }, const Duration(minutes: 1));
    final data = text(frame, 'data');
    return data.isEmpty ? null : base64Decode(data);
  }

  /// Shows a view of this session, or its changes on their own page.
  void _show(SessionView view) {
    if (view == SessionView.changes) {
      unawaited(
        context.router.push<void>(
          ChangesRoute(sessionId: widget.id, onDraft: _draft),
        ),
      );
      return;
    }
    _trackSubview(view);
    unawaited(_session.show(view));
  }

  // Terminal and Summary share the session's live controller. Give them
  // one Back step without mounting another copy of the session.
  void _trackSubview(SessionView view) {
    if (view == SessionView.chat) {
      final entry = _subview;
      _subview = null;
      entry?.remove();
    } else if (_subview == null) {
      final entry = LocalHistoryEntry(
        onRemove: () {
          if (!mounted || _subview == null) return;
          _subview = null;
          _show(SessionView.chat);
        },
      );
      _subview = entry;
      ModalRoute.of(context)!.addLocalHistoryEntry(entry);
    }
  }

  Future<void> _send() async {
    final message = _message.text.trim();
    final state = _session.state;
    if (message.isEmpty && state.images.isEmpty && state.files.isEmpty ||
        state.sending) {
      return;
    }
    if (_session.writtenAnswer case final menu?) {
      if (_session.answerInWords(menu, message)) {
        _message.clear();
        _focus.unfocus();
      }
      return;
    }
    // An open prompt reads keys: the Enter after the message would answer
    // it (Pi's gate takes Enter as approve) without the owner choosing.
    if (state.info.menu != null ||
        _client.state.permissionFor(widget.id) != null) {
      showFailure(
        context,
        context.uiText(
          'Jawab dulu pertanyaan di atas, lalu kirim lagi.',
          'Answer the question above, then try sending again.',
        ),
      );
      return;
    }
    // Buddy says the agent asks, but no question is shown here: it may be
    // stale (declined in the CLI with directions) or one this phone cannot
    // read. The owner decides; Enter is never sent into it unasked.
    final askConfirmed = _client.state.session(widget.id)?.status == 'ask';
    if (askConfirmed && !await _confirmAsking()) return;
    if (!mounted) return;
    final sent = await _session.send(
      message,
      askConfirmed: askConfirmed,
      uploaded: _chatImages.keep,
    );
    if (sent && mounted) _message.clear();
  }

  Future<void> _pickImage(String method) async {
    final room = maxImages - _session.state.images.length;
    if (room <= 0) {
      showFailure(
        context,
        context.uiText(
          'Maksimal $maxImages gambar per pesan.',
          'You can attach up to $maxImages images per message.',
        ),
      );
      return;
    }
    try {
      final picked = await pickPhoneImages(
        method,
        room,
        context.interfaceLanguage,
      );
      if (picked == null || !mounted) return;
      _session.addImages(picked.$1);
      if (picked.$2 > room) {
        showFailure(
          context,
          context.uiText(
            'Hanya $room gambar ditambahkan (maks $maxImages).',
            'Added $room ${room == 1 ? 'image' : 'images'} (limit $maxImages).',
          ),
        );
      }
    } on Object catch (error) {
      if (mounted) showFailure(context, error);
    }
  }

  /// Documents from the phone's storage. A picture goes the picture's way, so
  /// the chat shows it as one.
  Future<void> _pickFiles() async {
    final room = maxFiles - _session.state.files.length;
    final language = context.interfaceLanguage;
    if (room <= 0) {
      showFailure(
        context,
        language.text(
          'Maksimal $maxFiles file per pesan.',
          'You can attach up to $maxFiles files per message.',
        ),
      );
      return;
    }
    try {
      final picked = await pickPhoneFiles(room);
      if (picked == null) return;
      final taken = <PendingFile>[], refused = <String>[];
      for (final file in picked.$1) {
        final why = file.local.isEmpty
            ? language.text('lebih dari 25 MB', 'over 25 MB')
            : file.size == 0
            ? language.text('kosong', 'empty')
            : !canSendFile(file.name)
            ? language.text('jenisnya tidak didukung', 'type not supported')
            : '';
        if (why.isEmpty && mounted) {
          taken.add(file);
        } else {
          file.discard();
          refused.add('${file.name}: $why');
        }
      }
      if (!mounted) return;
      if (taken.isNotEmpty) _session.addFiles(taken);
      if (picked.$2 > room) {
        refused.add(
          language.text(
            'Hanya $room file ditambahkan (maks $maxFiles).',
            'Added $room ${room == 1 ? 'file' : 'files'} (limit $maxFiles).',
          ),
        );
      }
      if (refused.isNotEmpty) showFailure(context, refused.join('\n'));
    } on Object catch (error) {
      if (mounted) showFailure(context, error);
    }
  }

  /// A file that is on the PC already, into the message box.
  void _useFile(SharedFile file) {
    if (!mounted) return;
    final SessionState(:files, :view) = _session.state;
    if (files.any((f) => f.remote == file.path)) {
      if (view != SessionView.chat) _show(SessionView.chat);
      return;
    }
    if (files.length >= maxFiles) {
      showFailure(
        context,
        context.uiText(
          'Maksimal $maxFiles file per pesan.',
          'You can attach up to $maxFiles files per message.',
        ),
      );
      return;
    }
    _session.addFiles([PendingFile(file.name, file.size, remote: file.path)]);
    if (view != SessionView.chat) _show(SessionView.chat);
  }

  Future<bool> _confirmAsking() async {
    final choice = await confirmAsking(context);
    if (choice == 'terminal' && mounted) _show(SessionView.terminal);
    return choice == 'send';
  }

  Future<void> _process(String command) async {
    if (command == 'stop' && !await confirmStop(context)) return;
    if (mounted) await _session.command(command);
  }

  List<(SessionView, IconData, String)> _views(TerminalState state) => [
    (
      SessionView.chat,
      Icons.chat_bubble_outline,
      context.uiText('Percakapan', 'Chat'),
    ),
    (SessionView.terminal, Icons.terminal, 'Terminal'),
    if (state.capabilities.contains('summary') ||
        state.capabilities.contains('transcript'))
      (
        SessionView.summary,
        Icons.subject,
        context.uiText('Ringkasan', 'Summary'),
      ),
    if (state.capabilities.contains('files_v1'))
      (
        SessionView.documents,
        Icons.insert_drive_file_outlined,
        context.uiText('File', 'Files'),
      ),
    if (state.capabilities.contains('files'))
      (
        SessionView.changes,
        Icons.difference_outlined,
        context.uiText('Perubahan', 'Changes'),
      ),
  ];

  void _openAddSheet(TerminalState state, bool writable) {
    final canUpload = state.capabilities.contains('upload');
    final canSend = state.capabilities.contains('files_v1');
    final attach = writable && Platform.isAndroid;
    unawaited(
      showAddSheet(
        context,
        canAttach: attach && canUpload,
        canAttachFiles: attach && canSend,
        note: !Platform.isAndroid
            ? context.uiText(
                'Lampiran tersedia di Android.',
                'Attachments are available on Android.',
              )
            : !canUpload
            ? context.uiText(
                'Lampiran memerlukan Buddy PC terbaru.',
                'Attachments require the latest Buddy for PC.',
              )
            : !canSend
            ? context.uiText(
                'Kirim file memerlukan Jarwo Terminal PC terbaru.',
                'Sending files requires the latest Jarwo Terminal for PC.',
              )
            : context.uiText(
                'Word, Excel, PDF, Markdown, teks, dan gambar. Maksimal 25 MB per file.',
                'Word, Excel, PDF, Markdown, text and pictures. Up to 25 MB per file.',
              ),
        onImage: (method) => unawaited(_pickImage(method)),
        onFile: () => unawaited(_pickFiles()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<TerminalCubit, TerminalState>(
        listenWhen: (previous, current) =>
            previous.session(widget.id)?.status != 'idle' &&
            current.session(widget.id)?.status == 'idle',
        listener: (context, state) {
          _designs.refresh();
        },
        builder: (context, state) => BlocBuilder<SessionCubit, SessionState>(
          bloc: _session,
          builder: (context, view) => _page(context, state, view),
        ),
      );

  Widget _page(BuildContext context, TerminalState state, SessionState view) {
    final session = state.session(widget.id);
    if (session == null) {
      return Scaffold(
        appBar: AppBar(leading: _menuButton()),
        body: Center(
          child: Text(
            context.uiText(
              'Sesi tidak ditemukan di PC.',
              'Session not found on the PC.',
            ),
          ),
        ),
      );
    }
    final writable = state.connected && session.alive;
    final profile = state.agent(session.agent);
    final agentName = profile?.name.isNotEmpty == true
        ? profile!.name
        : session.agent;
    // Buddy's status lags and not every CLI reports one: a working
    // line on screen counts too, so the stop button is there.
    final busy = view.isBusy(session);
    final menu = view.info.menu;
    final hook = state.permissionFor(widget.id);
    final permission = hook != null && hook.options.isNotEmpty ? hook : null;
    final waiting = permission != null || menu != null && writable;
    final chips = [
      if (view.info.context.isNotEmpty)
        context.uiText(view.info.context, view.info.contextEnglish),
    ];

    return Scaffold(
      appBar: _appBar(state, view, session, agentName, busy),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, room) => Column(
            children: [
              ConnectionBanner(state),
              Expanded(
                child: switch (view.view) {
                  SessionView.chat => Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: ChatView(
                        items: _designs.items(
                          _tests.items(_qa.items(view.items)),
                          transcript: view.transcript != null,
                        ),
                        images: _chatImages,
                        busy: busy && !waiting,
                        status: view.info.status,
                        elapsed: view.info.elapsed,
                        empty: context.uiText(
                          'Menunggu percakapan dari PC…',
                          'Waiting for chat from the PC…',
                        ),
                        sent: view.sent,
                        cwd: session.cwd,
                        agentName: agentName,
                        files: state.capabilities.contains('files_v1')
                            ? _fileActions
                            : null,
                        special: (item) =>
                            _reviews.card(item.review) ??
                            _qa.card(item, session.cwd, _addDraft) ??
                            _tests.card(
                              item,
                              session.cwd.split(RegExp(r'[/\\]')).last,
                              state.capabilities.contains('files_v1')
                                  ? _fileActions
                                  : null,
                              _addDraft,
                            ) ??
                            _designs.card(
                              item,
                              view.items,
                              _chatImages,
                              _designActions,
                            ),
                      ),
                    ),
                  ),
                  SessionView.terminal => _terminalPane(view, writable),
                  SessionView.documents => SessionDocuments(
                    key: ValueKey(widget.id),
                    actions: _fileActions,
                    request: () =>
                        _client.request('file_list', {'id': widget.id}),
                  ),
                  _ => _document(state, view),
                },
              ),
              if (view.view == SessionView.chat) ...[
                if (!waiting && view.panel == null && session.status == 'ask')
                  AskHint(
                    detail: session.detail,
                    onOpenTerminal: () => _show(SessionView.terminal),
                  ),
                if (view.queued.isNotEmpty)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 92),
                    child: SingleChildScrollView(
                      reverse: true,
                      child: Column(
                        children: [
                          for (final queued in view.queued)
                            QueuedRow(
                              queued.label(context.interfaceLanguage),
                              onDismiss: queued.overdue
                                  ? () => _session.dismissQueued(queued)
                                  : null,
                            ),
                        ],
                      ),
                    ),
                  ),
                Composer(
                  top: _boxTop(
                    view,
                    session,
                    agentName,
                    permission,
                    writable ? menu : null,
                    // The keyboard and its key row take their part.
                    room.maxHeight * (_focus.hasFocus ? .45 : .6),
                  ),
                  controller: _message,
                  focus: _focus,
                  images: view.images,
                  files: view.files,
                  onRemoveFile: _session.removeFile,
                  hint: !writable
                      ? context.uiText('Sesi tidak aktif', 'Session inactive')
                      : permission == null && (menu?.typedRow ?? -1) >= 0
                      ? context.uiText(
                          'Atau tulis jawabanmu…',
                          'Or write your own answer…',
                        )
                      : waiting
                      ? context.uiText(
                          'Pilih dulu di atas',
                          'Choose above first',
                        )
                      : session.status == 'ask'
                      ? context.uiText(
                          'Jawab pertanyaan di atas dulu',
                          'Answer the question above first',
                        )
                      : busy
                      ? context.uiText(
                          'Antre pesan ke $agentName…',
                          'Queue a message for $agentName…',
                        )
                      : context.uiText(
                          'Kirim pesan ke $agentName…',
                          'Send a message to $agentName…',
                        ),
                  enabled: writable,
                  sending: view.sending,
                  busy: busy && !waiting,
                  chips: chips,
                  model: waiting || view.panel != null ? '' : view.model,
                  // Slash commands must arrive as keystrokes, not pasted
                  // text, or Codex can read `/model` as a model name.
                  onModel: writable && !busy && !waiting && view.panel == null
                      ? () => _session.keys('/model\r')
                      : null,
                  // A card has its own controls, and needs the room.
                  showKeys: _focus.hasFocus && !waiting && view.panel == null,
                  onAdd: () => _openAddSheet(state, writable),
                  onRemoveImage: _session.removeImage,
                  onSend: () => unawaited(_send()),
                  onInterrupt: () => _session.input('\x1b'),
                  onKey: _session.input,
                  onChanged: () => setState(() {}),
                ),
              ] else if (view.view == SessionView.terminal)
                TerminalAccessoryBar(
                  enabled: writable,
                  ctrl: view.ctrl,
                  alt: view.alt,
                  expanded: view.moreKeys,
                  onKey: _session.typeKey,
                  onCtrl: _session.toggleCtrl,
                  onAlt: _session.toggleAlt,
                  onExpanded: _session.toggleKeys,
                  onKeyboard: () => _terminalFocus.hasFocus
                      ? _terminalFocus.unfocus()
                      : _terminalFocus.requestFocus(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _appBar(
    TerminalState state,
    SessionState view,
    TerminalSession session,
    String agentName,
    bool busy,
  ) => sessionAppBar(
    context,
    state: state,
    session: session,
    agentName: agentName,
    busy: busy,
    pending: view.commandPending,
    views: _views(state),
    tab: view.view,
    openTerminal: view.view == SessionView.chat
        ? () => _show(SessionView.terminal)
        : null,
    leading: view.view == SessionView.chat
        ? null
        : BackButton(onPressed: () => _show(SessionView.chat)),
    sessionMenu: _menuButton(),
    onAction: (value) {
      if (value.startsWith('view:')) {
        _show(SessionView.values.byName(value.substring(5)));
      } else if (value == 'handoff') {
        showHandoff(context, session);
      } else if (value == 'forget') {
        unawaited(
          confirmForgetSession(context, _client, session).then((done) {
            if (!done || !mounted) return;
            if (context.read<ShellCubit>().state.active == widget.id) {
              context.closeSession(widget.id);
            } else {
              context.router.pop();
            }
          }),
        );
      } else {
        unawaited(_process(value));
      }
    },
  );

  /// What waits for the owner, else what a command shows, else nothing.
  Widget? _boxTop(
    SessionState view,
    TerminalSession session,
    String agentName,
    AgentPermission? permission,
    ScreenMenu? menu,
    double height,
  ) {
    if (permission != null) {
      return HookPermissionCard(
        key: ValueKey(permission.permissionId),
        permission: permission,
        agentName: agentName,
        maxHeight: height,
      );
    }
    if (menu != null) {
      return MenuCard(
        menu: menu,
        agentName: agentName,
        detail: session.detail,
        folder: session.cwd,
        maxHeight: height,
        onChoose: (i) => _session.choose(menu, i),
        onKey: _session.keys,
      );
    }
    if (view.panel case final panel?) {
      return PanelCard(
        panel: panel,
        maxHeight: height,
        onClose: () => unawaited(_session.closePanel()),
        onKey: _session.keys,
        onTerminal: () {
          _session.dropPanel();
          _show(SessionView.terminal);
        },
      );
    }
    return null;
  }

  Widget? _menuButton() => widget.onMenu == null
      ? null
      : IconButton(
          tooltip: context.uiText('Daftar sesi', 'Sessions'),
          icon: const Icon(Icons.view_sidebar_outlined),
          onPressed: widget.onMenu,
        );

  Widget _terminalPane(SessionState view, bool writable) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: max(constraints.maxWidth, view.cols * _cellWidth + 8),
        height: constraints.maxHeight,
        child: TerminalView(
          _session.terminal,
          focusNode: _terminalFocus,
          autoResize: false,
          readOnly: !writable,
          hardwareKeyboardOnly: false,
          textStyle: const TerminalStyle(fontSize: 13, fontFamily: 'monospace'),
          theme: ansiTheme(Theme.of(context).brightness),
          backgroundOpacity: 1,
        ),
      ),
    ),
  );

  Widget _document(TerminalState state, SessionState view) => SessionDocument(
    summary: view.view == SessionView.summary,
    sessionId: widget.id,
    items: view.items,
    markdown: view.markdown,
    truncated: view.summaryTruncated,
    files: const [],
    capabilities: state.capabilities,
    loading: view.loading,
    error: view.loadError == null
        ? null
        : uiErrorText(context, view.loadError!),
    onRetry: () => _show(view.view),
    onDraft: _draft,
  );

  /// Back to Chat with a review request in the composer; with no [path]
  /// and no [proceed] only the composer is focused.
  void _draft(String? path, bool proceed) {
    if (!mounted) return;
    if (path != null || proceed) {
      final draft = reviewDraft(_message.text, path: path, proceed: proceed);
      _message.value = TextEditingValue(
        text: draft,
        selection: TextSelection.collapsed(offset: draft.length),
      );
    }
    _show(SessionView.chat);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }
}
