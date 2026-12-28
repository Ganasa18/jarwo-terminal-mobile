import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/banner/connection_banner.dart';
import 'package:jarwo_terminal_mobile/core/components/dialog/forget_session_dialog.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/cli_panel.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/conpty.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/prompt_submit.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/screen_reader.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/shared_file.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_chunk.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/draft/draft_repository_impl.dart';
import 'package:jarwo_terminal_mobile/infrastructure/services/file_transfer_service.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/main_screen.dart';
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
import 'package:jarwo_terminal_mobile/routing/route.dart';
import 'package:jarwo_terminal_mobile/theme/ansi_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xterm/xterm.dart' hide TerminalState;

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

const _chatView = 0, _terminalView = 1, _summaryView = 2, _filesView = 3;

/// Documents of the session; [_filesView] is its Git changes.
const _documentsView = 4;

bool _sameMessages(List<ChatItem>? before, List<ChatItem> after) {
  if (before == null || before.length != after.length) return false;
  for (var i = 0; i < before.length; i++) {
    final a = before[i], b = after[i];
    if (a.kind != b.kind ||
        a.text != b.text ||
        a.name != b.name ||
        a.result != b.result ||
        a.review != b.review ||
        !listEquals(a.shared, b.shared) ||
        !listEquals(a.pics, b.pics)) {
      return false;
    }
  }
  return true;
}

/// Unsent text and pictures per session, kept while the app runs so leaving
/// a session does not throw the message away. The text is also written to
/// [DraftStore], so it outlives the app.
final _drafts = <String, (String, List<PendingImage>, List<PendingFile>)>{};

class _QueuedMessage {
  _QueuedMessage(
    this.message,
    this.imageCount,
    this.fileCount,
    this.payload,
    this.occurrence,
    this.screenSeen,
  );

  final String message, payload;
  final int imageCount, fileCount, occurrence;

  /// Copies of the message the screen showed as the owner's before it was
  /// sent: one more confirms it when the CLI has no readable transcript.
  final int screenSeen;

  /// The CLI holds a queued message until its turn ends: the wait for proof
  /// starts there, not at the send, so a long turn is no failure.
  int _checksLeft = 10;
  bool turnEnded = false;
  bool get overdue => _checksLeft <= 0;

  void endTurn() {
    if (turnEnded) return;
    turnEnded = true;
    _checksLeft = 10;
  }

  /// One poll (every 3 s) went by without proof; true once that is too long.
  bool missed() => --_checksLeft == 0;

  String label(BuildContext context) => message.isNotEmpty
      ? message
      : [
          if (imageCount > 0)
            context.uiText(
              '$imageCount gambar',
              '$imageCount ${imageCount == 1 ? 'image' : 'images'}',
            ),
          if (fileCount > 0)
            context.uiText(
              '$fileCount file',
              '$fileCount ${fileCount == 1 ? 'file' : 'files'}',
            ),
        ].join(', ');
}

class _SessionScreenState extends State<SessionScreen> {
  final _terminal = Terminal(maxLines: 4000, reflowEnabled: false);
  final _message = TextEditingController();
  final _focus = FocusNode();
  late final TerminalCubit _client;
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
  StreamSubscription<TerminalChunk>? _subscription;
  Timer? _screenTimer, _pollTimer, _soonTimer, _draftTimer;
  bool _initialHandled = false, _readingOutput = false;
  bool _commandPending = false, _sending = false, _loading = false;
  int _tab = _chatView, _cols = 80, _rows = fallbackRows, _sent = 0;

  /// Sticky modifiers for the next terminal key, and the terminal's keys.
  bool _ctrl = false, _alt = false, _moreKeys = true;
  bool _keysChanged = false;
  static const _keysPref = 'terminal.expandedKeys';

  Future<void> _syncKeys({bool? save}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (save != null) {
        await prefs.setBool(_keysPref, save);
      } else if (mounted && !_keysChanged) {
        final expanded = prefs.getBool(_keysPref) ?? true;
        if (_moreKeys != expanded) setState(() => _moreKeys = expanded);
      }
    } on Object {
      // Keep the current selection if storage is unavailable.
    }
  }

  final _terminalFocus = FocusNode();
  LocalHistoryEntry? _subview;
  String? _markdown;
  Object? _loadError;
  Json? _files;
  bool _summaryTruncated = false;
  int _documentGeneration = 0;
  final List<PendingImage> _images = [];
  final List<PendingFile> _attached = [];
  late final _transfers = FileTransfers.of(_client);
  late final _fileActions = FileActions(
    session: widget.id,
    transfers: _transfers,
    onUse: _useFile,
  );

  /// The CLI's transcript, when Buddy can read it; otherwise the screen.
  List<ChatItem>? _transcript;
  String _version = '';
  bool _polling = false, _pollAgain = false, _transcriptTimedOut = false;
  List<ChatItem> _screenItems = const [];
  ScreenInfo _info = const ScreenInfo();
  bool _screenStatusCurrent = false;
  bool _latestChunkIsSnapshot = false;

  /// Messages sent from this phone, to tell them apart on a CLI's screen.
  final List<String> _sentTexts = [];

  /// Sent while the agent worked: the CLI holds them until its turn ends.
  /// Kept per session past this page, so leaving and coming back still
  /// shows what is waiting.
  static final Map<String, List<_QueuedMessage>> _queues = {};
  List<_QueuedMessage> get _queued => _queues.putIfAbsent(widget.id, () => []);

  List<ChatItem> _readScreenItems() =>
      markSent(readScreen(_terminal), _sentTexts);

  bool _isBusy(TerminalSession? session) =>
      session?.alive == true &&
      (session?.status == 'busy' ||
          _screenStatusCurrent && _info.status.isNotEmpty);

  String _promptText(String value) => normalizePhoneAttachments(
    stripTerminalReplies(value).replaceAll('\r\n', '\n').trim(),
  ).replaceAll(RegExp(r'[ \t]*\n[ \t]*'), '\n');

  int _transcriptOccurrences(String payload) =>
      _transcript
          ?.where(
            (item) =>
                item.kind == ChatKind.user && _promptText(item.text) == payload,
          )
          .length ??
      0;

  // An existing copy or an agent quoting the message cannot confirm a send.
  int _nextOccurrence(String payload) {
    var previous = _transcriptOccurrences(payload);
    for (final pending in _queued) {
      if (pending.payload == payload) {
        previous = max(previous, pending.occurrence);
      }
    }
    return previous + 1;
  }

  int _screenOccurrences(String payload) => _screenItems
      .where(
        (item) =>
            item.kind == ChatKind.user && screenShowsPrompt(item.text, payload),
      )
      .length;

  void _reconcileQueue() {
    if (_transcript == null) {
      _queued.removeWhere(
        (pending) =>
            pending.turnEnded &&
            _screenOccurrences(pending.payload) > pending.screenSeen,
      );
      return;
    }
    _queued.removeWhere(
      (pending) =>
          _transcriptOccurrences(pending.payload) >= pending.occurrence,
    );
  }

  /// The CLI command sent from here whose output is shown as a card.
  CliPanel? _panel;
  Timer? _panelTimer;

  /// Last model the screen named; the banner scrolls away, the model stays.
  String _model = '';

  @override
  void initState() {
    super.initState();
    unawaited(_syncKeys());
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
    if (draft != null) {
      _images.addAll(draft.$2);
      _attached.addAll(draft.$3);
    }
    if (draft == null && _message.text.isEmpty && !widget.sendInitialPrompt) {
      unawaited(
        DraftStore.read(widget.id).then((text) {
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
    _terminal.resize(hostCols, _rows);
    _terminal.onOutput = (data) {
      if (!_readingOutput && _client.state.connected) {
        _typed(keyboardInput(data));
      }
    };
    _subscription = _client.output
        .where((c) => c.id == widget.id)
        .listen(_onChunk);
    _client.attach(widget.id);
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      // Even when the PC is offline or returns an unchanged transcript,
      // avoid claiming that an unverified message is still in the CLI queue.
      for (final item in _queued) {
        if (!item.overdue &&
            (item.turnEnded || !_client.state.connected) &&
            item.missed()) {
          setState(() {});
        }
      }
      unawaited(_poll());
    });
    unawaited(_poll());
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
    DraftStore.write(widget.id, _message.text).catchError((Object _) {}),
  );

  @override
  void dispose() {
    if (_message.text.trim().isEmpty && _images.isEmpty && _attached.isEmpty) {
      _drafts.remove(widget.id);
    } else {
      _drafts[widget.id] = (
        _message.text,
        List.of(_images),
        List.of(_attached),
      );
    }
    if (_draftTimer?.isActive ?? false) _saveDraft();
    _draftTimer?.cancel();
    _client.detach(widget.id);
    _designs.dispose();
    _qa.dispose();
    _tests.dispose();
    _reviews.dispose();
    unawaited(_subscription?.cancel());
    _screenTimer?.cancel();
    _panelTimer?.cancel();
    _answerTimer?.cancel();
    _pollTimer?.cancel();
    _soonTimer?.cancel();
    _terminal.onOutput = null;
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

  void _onChunk(TerminalChunk chunk) {
    _screenStatusCurrent = true;
    _latestChunkIsSnapshot = chunk.snapshot;
    _readingOutput = true;
    try {
      final data = terminalSafe(chunk.data);
      final rows = conptyRows(data);
      if (chunk.snapshot) {
        // The emulator has no full reset (ESC c): without this the old screen
        // stays under the new one, with menus that are gone.
        _terminal.write('\x1b[?1049l\x1b[m\x1b[r\x1b[H\x1b[2J\x1b[3J');
        _rows = rows ?? _rows;
        _terminal.resize(hostCols, _rows);
      } else if (rows != null && rows > _rows) {
        _rows = rows;
        _terminal.resize(hostCols, _rows);
      }
      _terminal.write(data);
    } finally {
      _readingOutput = false;
    }
    final cols = max(80, (usedColumns(_terminal) + 9) ~/ 10 * 10);
    if (cols != _cols && mounted) setState(() => _cols = cols);
    if (chunk.snapshot && !_initialHandled) {
      _initialHandled = true;
      if (widget.sendInitialPrompt && widget.initialPrompt.isNotEmpty) {
        unawaited(_submit(widget.initialPrompt).catchError((Object _) {}));
      }
    }
    _readScreenSoon();
    if (_answered != null) {
      final left = _answerEnd.difference(DateTime.now());
      const quiet = Duration(milliseconds: 200);
      _answeredIn(left < quiet ? left : quiet);
    }
    // New output usually means a new transcript line: fetch it shortly.
    _soonTimer ??= Timer(const Duration(milliseconds: 900), () {
      _soonTimer = null;
      unawaited(_poll(followUp: true));
    });
  }

  void _readScreenSoon() {
    if (_screenTimer?.isActive ?? false) return;
    _screenTimer = Timer(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      _readPanel();
      final info = readScreenInfo(_terminal);
      final rows = _transcript == null ? _readScreenItems() : null;
      if (info.status != _info.status ||
          info.elapsed != _info.elapsed ||
          info.model != _info.model ||
          info.context != _info.context ||
          info.contextEnglish != _info.contextEnglish ||
          info.completedTurn != _info.completedTurn ||
          info.menu != _info.menu ||
          rows != null && !_sameMessages(_screenItems, rows)) {
        if (info.completedTurn.isNotEmpty &&
            info.completedTurn != _info.completedTurn) {
          for (final item in _queued) {
            item.endTurn();
          }
        }
        setState(() {
          _info = info;
          if (_info.model.isNotEmpty) _model = _info.model;
          if (rows != null) {
            _screenItems = rows;
            _reconcileQueue();
          }
        });
      }
      final agent = _client.state.session(widget.id)?.agent ?? '';
      if ((agent == 'codex' || agent.startsWith('codex-')) &&
          _info.completedTurn.isNotEmpty) {
        _client.observeTerminalCompletion(
          widget.id,
          _info.completedTurn,
          snapshot: _latestChunkIsSnapshot,
        );
      }
    });
  }

  void _readPanel() {
    final panel = _panel;
    if (panel == null || panel.settled) return;
    final rows = screenRows(_terminal);
    if (!panel.read(rows, rows.length - _terminal.viewHeight, DateTime.now())) {
      return;
    }
    setState(() {
      if (panel.closed) _panel = null;
    });
    if (panel.closed || panel.settled) _panelTimer?.cancel();
  }

  void _dropPanel() {
    _panelTimer?.cancel();
    if (_panel != null) setState(() => _panel = null);
  }

  /// Esc for as long as the CLI shows the panel (one inside another takes one
  /// each); never one more, which would stop the agent's turn.
  Future<void> _closePanel() async {
    final panel = _panel;
    if (panel == null) return;
    for (var n = 0; n < 3 && panel.open && _panel == panel; n++) {
      _input('\x1b');
      for (var i = 0; i < 10 && _panel == panel; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        if (!mounted) return;
        _readPanel();
      }
    }
    if (_panel == panel) _dropPanel();
  }

  Future<void> _poll({bool followUp = false}) async {
    final state = _client.state;
    if (!mounted ||
        (_tab != _chatView && _tab != _summaryView && _queued.isEmpty) ||
        !state.connected ||
        !state.capabilities.contains('transcript')) {
      return;
    }
    if (_polling) {
      // The in-flight response may have been read before the latest output.
      _pollAgain |= followUp;
      return;
    }
    _polling = true;
    try {
      final frame = await _client.request('transcript', {
        'id': widget.id,
        'after': _version,
      }, Duration(seconds: _transcriptTimedOut ? 30 : 10));
      _transcriptTimedOut = false;
      if (!mounted || frame['unchanged'] == true) return;
      final items = transcriptItems(frame);
      _version = text(frame, 'version');
      final valid = text(frame, 'source') == 'jsonl' && items.isNotEmpty;
      if (valid && _sameMessages(_transcript, items)) return;
      final rows = valid ? null : _readScreenItems();
      if (rows != null &&
          _transcript == null &&
          _sameMessages(_screenItems, rows)) {
        return;
      }
      setState(() {
        if (rows == null) {
          _transcript = items;
          _reconcileQueue();
        } else {
          _transcript = null;
          _screenItems = rows;
          _reconcileQueue();
        }
      });
    } on TimeoutException {
      // A slow transfer of a full transcript may need the normal RPC deadline.
      _transcriptTimedOut = true;
    } on Object {
      // A missed poll is retried on the next tick; the screen stays shown.
    } finally {
      _polling = false;
      if (_pollAgain) {
        _pollAgain = false;
        unawaited(_poll());
      }
    }
  }

  Future<Uint8List?> _fetchImage(String path) async {
    if (!_client.state.capabilities.contains('image')) return null;
    final frame = await _client.request('image', {
      'path': path,
    }, const Duration(minutes: 1));
    final data = text(frame, 'data');
    return data.isEmpty ? null : base64Decode(data);
  }

  /// A terminal key with the sticky modifiers applied, which then release.
  void _typed(String data) {
    if (_ctrl || _alt) {
      data = withModifiers(data, ctrl: _ctrl, alt: _alt);
      setState(() => _ctrl = _alt = false);
    }
    _input(data);
  }

  // Terminal and Summary share the session's live controller. Give them
  // one Back step without mounting another copy of the session.
  void _trackSubview(int tab) {
    if (tab == _chatView) {
      final entry = _subview;
      _subview = null;
      entry?.remove();
    } else if (_subview == null) {
      final entry = LocalHistoryEntry(
        onRemove: () {
          if (!mounted || _subview == null) return;
          _subview = null;
          unawaited(_load(_chatView));
        },
      );
      _subview = entry;
      ModalRoute.of(context)!.addLocalHistoryEntry(entry);
    }
  }

  void _input(String data) {
    try {
      _client.sendInput(widget.id, data);
    } on Object catch (error) {
      showFailure(context, error);
    }
  }

  /// CLIs that turn on bracketed paste for their prompt. The mode itself may
  /// have scrolled out of Buddy's output ring, so it is not read from there.
  static const _pasteAware = {
    'claude',
    'codex',
    'pi',
    'opencode',
    'gemini',
    'cursor',
  };

  /// Types a message and submits it. Typed in one burst, a TUI takes the
  /// text as a paste and the Enter inside it as a new line, so the message
  /// would pile up unsent: the text goes as a bracketed paste (or on one
  /// line), and Enter follows on its own.
  /// [askConfirmed]: the owner chose to send although Buddy still says the
  /// agent asks (a hook's `ask` outlives a request declined in the CLI).
  Future<void> _submit(String message, {bool askConfirmed = false}) async {
    final language = context.interfaceLanguage;
    bool asking() =>
        !askConfirmed && _client.state.session(widget.id)?.status == 'ask';
    if (_client.state.permissionFor(widget.id) != null ||
        asking() ||
        _info.menu != null) {
      throw StateError(
        language.text(
          'Jawab dulu pertanyaan agen sebelum mengirim pesan.',
          'Answer the agent’s question before sending a message.',
        ),
      );
    }
    if (!message.startsWith('/')) {
      _sentTexts.add(message);
      if (_sentTexts.length > 50) _sentTexts.removeAt(0);
    }
    final agent = _client.state.session(widget.id)?.agent ?? '';
    if (agent.startsWith('codex') &&
        !_isBusy(_client.state.session(widget.id)) &&
        _client.state.capabilities.contains('turn_review_v1')) {
      try {
        await _client.request('review_begin', {
          'id': widget.id,
        }, const Duration(seconds: 4));
      } on Object {
        // A missing checkpoint still permits a read-only review.
      }
      if (!mounted) return;
    }
    final paste =
        _terminal.bracketedPasteMode ||
        _pasteAware.any((id) => agent == id || agent.startsWith('$id-'));
    void checkAllowed() {
      if (!mounted) {
        throw StateError(
          language.text(
            'Halaman sesi sudah ditutup.',
            'The session page has closed.',
          ),
        );
      }
      if (_client.state.permissionFor(widget.id) != null ||
          asking() ||
          readScreenInfo(_terminal).menu != null) {
        throw StateError(
          language.text(
            'Agen meminta jawaban. Jawab pertanyaan dahulu untuk mengirim pesan.',
            'Answer the agent’s question to send your message.',
          ),
        );
      }
    }

    // The PC pastes and presses Enter itself: the phone does not wait for
    // the whole message to appear on its screen, which a long paste (taller
    // than the terminal) never did until the wait ran out.
    if (_client.state.capabilities.contains('submit_v1')) {
      checkAllowed();
      if (utf8.encode(message).length > 256 * 1024) {
        throw StateError(
          language.text(
            'Pesan maksimal 256 KB.',
            'Messages are 256 KB at most.',
          ),
        );
      }
      await _client.request('submit', {
        'id': widget.id,
        'text': message,
        'paste': paste,
      }, const Duration(seconds: 15));
      return;
    }
    await submitPrompt(
      input: paste
          ? '\x1b[200~$message\x1b[201~'
          : message.replaceAll(RegExp(r'\s*\n\s*'), ' '),
      write: (data) => _client.sendInput(widget.id, data),
      output: _client.output
          .where((chunk) => chunk.id == widget.id && !chunk.snapshot)
          .map((_) {}),
      echoed: () => promptIsVisible(_terminal, message),
      checkAllowed: checkAllowed,
    );
  }

  Future<void> _send() async {
    final message = _message.text.trim();
    final images = List.of(_images);
    final files = List.of(_attached);
    if ((message.isEmpty && images.isEmpty && files.isEmpty) || _sending) {
      return;
    }
    final language = context.interfaceLanguage;
    final open = readScreenInfo(_terminal).menu;
    if (open != null &&
        open.typedRow >= 0 &&
        images.isEmpty &&
        files.isEmpty &&
        _client.state.permissionFor(widget.id) == null) {
      _answerInWords(open);
      return;
    }
    // An open prompt reads keys: the Enter after the message would answer
    // it (Pi's gate takes Enter as approve) without the owner choosing.
    if (_info.menu != null || _client.state.permissionFor(widget.id) != null) {
      showFailure(
        context,
        language.text(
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
    setState(() => _sending = true);
    CliPanel? panel;
    try {
      if (_panel != null) await _closePanel();
      if (!mounted) return;
      final agent = _client.state.session(widget.id)?.agent ?? '';
      final command = images.isEmpty && files.isEmpty
          ? panelCommand(agent, message)
          : null;
      if (command != null) {
        final shown = panel = CliPanel(command, screenRows(_terminal));
        setState(() => _panel = shown);
      }
      final lines = <String>[];
      for (final image in images) {
        final result = await _client.request('upload', {
          'id': widget.id,
          'name': image.name,
          'mime': image.mime,
          'data': base64Encode(image.bytes),
        }, const Duration(minutes: 2));
        final path = text(result, 'path');
        if (path.isEmpty) {
          throw StateError(
            language.text(
              'Buddy tidak mengembalikan path gambar.',
              'Buddy did not return an image path.',
            ),
          );
        }
        _chatImages.keep(path, image.bytes);
        lines.add(attachmentText(path));
      }
      for (final file in files) {
        final path = await _transfers.send(widget.id, file, () {
          if (mounted) setState(() {});
        });
        lines.add(fileText(path));
      }
      final payload = [if (message.isNotEmpty) message, ...lines].join('\n\n');
      // The CLI runs its own command at once, also during a turn.
      final queue = panel == null && _isBusy(_client.state.session(widget.id));
      final queuedPayload = _promptText(payload);
      final occurrence = queue ? _nextOccurrence(queuedPayload) : 0;
      final screenSeen = queue ? _screenOccurrences(queuedPayload) : 0;
      await _submit(payload, askConfirmed: askConfirmed);
      if (panel != null && mounted && _panel == panel) {
        panel.sent(DateTime.now());
        _panelTimer?.cancel();
        _panelTimer = Timer.periodic(
          const Duration(milliseconds: 500),
          (_) => _readPanel(),
        );
      }
      _message.clear();
      for (final file in files) {
        file.discard();
      }
      if (mounted) {
        setState(() {
          if (queue) {
            _queued.add(
              _QueuedMessage(
                message,
                images.length,
                files.length,
                queuedPayload,
                occurrence,
                screenSeen,
              ),
            );
            _reconcileQueue();
          }
          _images.clear();
          _attached.clear();
          _sent++;
        });
      }
      _soonTimer ??= Timer(const Duration(milliseconds: 600), () {
        _soonTimer = null;
        unawaited(_poll(followUp: true));
      });
    } on Object catch (error) {
      if (mounted) {
        if (panel != null && _panel == panel) _dropPanel();
        showFailure(context, error);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pickImage(String method) async {
    final room = maxImages - _images.length;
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
      setState(() => _images.addAll(picked.$1));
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
    final room = maxFiles - _attached.length;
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
      if (taken.isNotEmpty) setState(() => _attached.addAll(taken));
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
    if (_attached.any((f) => f.remote == file.path)) {
      if (_tab != _chatView) unawaited(_load(_chatView));
      return;
    }
    if (_attached.length >= maxFiles) {
      showFailure(
        context,
        context.uiText(
          'Maksimal $maxFiles file per pesan.',
          'You can attach up to $maxFiles files per message.',
        ),
      );
      return;
    }
    setState(
      () => _attached.add(PendingFile(file.name, file.size, remote: file.path)),
    );
    if (_tab != _chatView) unawaited(_load(_chatView));
  }

  Future<void> _load(int tab) async {
    if (tab == _filesView) {
      // Changes have their own page, with diffs per file and hunk.
      await Navigator.of(
        context,
      ).push<void>(AppRoutes.changes(widget.id, onDraft: _draft));
      return;
    }
    final generation = ++_documentGeneration;
    setState(() {
      _tab = tab;
      _loadError = null;
      _loading = false;
    });
    _trackSubview(tab);
    if (tab == _chatView || tab == _summaryView) {
      unawaited(_poll(followUp: true));
    }
    if (tab < _summaryView || tab == _documentsView) return;
    final capability = tab == _summaryView ? 'summary' : 'files';
    if (!_client.state.capabilities.contains(capability)) return;
    setState(() => _loading = true);
    try {
      final result = await _client.request(capability, {'id': widget.id});
      if (mounted && generation == _documentGeneration) {
        setState(() {
          if (tab == _summaryView) {
            _markdown = text(result, 'markdown');
            _summaryTruncated = result['truncated'] == true;
          } else {
            _files = result;
          }
        });
      }
    } on Object catch (error) {
      if (mounted && generation == _documentGeneration) {
        setState(() => _loadError = error);
      }
    } finally {
      if (mounted && generation == _documentGeneration) {
        setState(() => _loading = false);
      }
    }
  }

  Future<bool> _confirmAsking() async {
    final choice = await confirmAsking(context);
    if (choice == 'terminal' && mounted) unawaited(_load(_terminalView));
    return choice == 'send';
  }

  Future<void> _process(String command) async {
    if (command == 'stop' && !await confirmStop(context)) return;
    if (!mounted) return;
    setState(() => _commandPending = true);
    try {
      if (_client.state.capabilities.contains('rpc')) {
        await _client.request(command, {'id': widget.id});
      } else {
        _client.send({'type': command, 'id': widget.id});
      }
    } on Object catch (error) {
      if (mounted) showFailure(context, error);
    } finally {
      if (mounted) setState(() => _commandPending = false);
    }
  }

  /// Done once the screen shows what the last answer did.
  Completer<void>? _answered;
  Timer? _answerTimer;

  /// At the latest then, also when the screen never pauses.
  DateTime _answerEnd = DateTime(0);

  void _answeredIn(Duration time) {
    _answerTimer?.cancel();
    _answerTimer = Timer(time, () {
      final done = _answered;
      _answered = null;
      done?.complete();
    });
  }

  /// Answers a CLI menu the way a person would: move the cursor, then Enter.
  /// A second tap waits for the screen, as the cursor moves from where it is;
  /// a tap on a menu that is gone does nothing.
  void _choose(ScreenMenu menu, int index) {
    if (_answered case final before?) {
      unawaited(
        before.future.then((_) {
          if (mounted) _choose(menu, index);
        }),
      );
      return;
    }
    final now = readScreenInfo(_terminal).menu;
    if (now == null || !now.same(menu)) return _readScreenSoon();
    _keys(now.keys?[index] ?? '${_steps(now, index).join()}\r');
    _answered = Completer();
    const wait = Duration(milliseconds: 1500);
    _answerEnd = DateTime.now().add(wait);
    _answeredIn(wait);
  }

  List<String> _steps(ScreenMenu menu, int index) => List.filled(
    (index - menu.selected).abs(),
    index > menu.selected ? '\x1b[B' : '\x1b[A',
  );

  /// Types the owner's own answer into the menu's text row. Enter sends it,
  /// except in a multiple choice: typing ticks the row, Enter unticks it.
  void _answerInWords(ScreenMenu menu) {
    final answer = _message.text.trim().replaceAll(RegExp(r'\s*\n\s*'), ' ');
    if (answer.isEmpty) return;
    final move = _steps(menu, menu.typedRow);
    final enter = [if (!menu.multiple) '\r'];
    if (_client.state.capabilities.contains('keys')) {
      try {
        _client.sendKeys(widget.id, [...move, answer, ...enter]);
      } on Object catch (error) {
        showFailure(context, error);
        return;
      }
    } else {
      _keys([...move, answer, ...enter].join());
    }
    _message.clear();
    _focus.unfocus();
  }

  Future<void> _keyQueue = Future.value();

  /// Types [data] one key at a time. Sent in one write, `↓↓⏎` reaches a TUI
  /// as one unknown sequence and the menu does not move: a person's keys
  /// come apart, so these do too. Queued, so two taps never interleave.
  void _keys(String data) {
    final keys = RegExp(
      r'\x1b\[[0-9;]*[A-Za-z~]|\x1b|[\s\S]',
    ).allMatches(data).map((m) => m[0]!).toList();
    if (_client.state.capabilities.contains('keys')) {
      try {
        _client.sendKeys(widget.id, keys);
      } on Object catch (error) {
        if (mounted) showFailure(context, error);
      }
      return;
    }
    _keyQueue = _keyQueue.then((_) async {
      for (final key in keys) {
        if (!mounted) return;
        _input(key);
        await Future<void>.delayed(const Duration(milliseconds: 45));
      }
    });
  }

  List<(int, IconData, String)> _views(TerminalState state) => [
    (
      _chatView,
      Icons.chat_bubble_outline,
      context.uiText('Percakapan', 'Chat'),
    ),
    (_terminalView, Icons.terminal, 'Terminal'),
    if (state.capabilities.contains('summary') ||
        state.capabilities.contains('transcript'))
      (_summaryView, Icons.subject, context.uiText('Ringkasan', 'Summary')),
    if (state.capabilities.contains('files_v1'))
      (
        _documentsView,
        Icons.insert_drive_file_outlined,
        context.uiText('File', 'Files'),
      ),
    if (state.capabilities.contains('files'))
      (
        _filesView,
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
  Widget build(
    BuildContext context,
  ) => BlocConsumer<TerminalCubit, TerminalState>(
    listenWhen: (previous, current) =>
        previous.session(widget.id)?.status != 'idle' &&
        current.session(widget.id)?.status == 'idle',
    listener: (context, state) {
      setState(() {
        // A working line can stay on the screen after the PC reports idle.
        _screenStatusCurrent = false;
        for (final item in _queued) {
          item.endTurn();
        }
        _reconcileQueue();
      });
      _designs.refresh();
      unawaited(_poll(followUp: true));
    },
    builder: (context, state) {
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
      final busy = _isBusy(session);
      final menu = _info.menu;
      final hook = state.permissionFor(widget.id);
      final permission = hook != null && hook.options.isNotEmpty ? hook : null;
      final waiting = permission != null || menu != null && writable;
      final chips = [
        if (_info.context.isNotEmpty)
          context.uiText(_info.context, _info.contextEnglish),
      ];

      return Scaffold(
        appBar: _appBar(state, session, agentName, busy),
        body: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, room) => Column(
              children: [
                ConnectionBanner(state),
                Expanded(
                  child: switch (_tab) {
                    _chatView => Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: ChatView(
                          items: _designs.items(
                            _tests.items(
                              _qa.items(_transcript ?? _screenItems),
                            ),
                            transcript: _transcript != null,
                          ),
                          images: _chatImages,
                          busy: busy && !waiting,
                          status: _info.status,
                          elapsed: _info.elapsed,
                          empty: context.uiText(
                            'Menunggu percakapan dari PC…',
                            'Waiting for chat from the PC…',
                          ),
                          sent: _sent,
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
                                _transcript ?? _screenItems,
                                _chatImages,
                                _designActions,
                              ),
                        ),
                      ),
                    ),
                    _terminalView => _terminalPane(writable),
                    _documentsView => SessionDocuments(
                      key: ValueKey(widget.id),
                      actions: _fileActions,
                      request: () =>
                          _client.request('file_list', {'id': widget.id}),
                    ),
                    _ => _document(state),
                  },
                ),
                if (_tab == _chatView) ...[
                  if (!waiting && _panel == null && session.status == 'ask')
                    AskHint(
                      detail: session.detail,
                      onOpenTerminal: () => unawaited(_load(_terminalView)),
                    ),
                  if (_queued.isNotEmpty)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 92),
                      child: SingleChildScrollView(
                        reverse: true,
                        child: Column(
                          children: [
                            for (final queued in _queued)
                              QueuedRow(
                                queued.label(context),
                                onDismiss: queued.overdue
                                    ? () =>
                                          setState(() => _queued.remove(queued))
                                    : null,
                              ),
                          ],
                        ),
                      ),
                    ),
                  Composer(
                    top: _boxTop(
                      session,
                      agentName,
                      permission,
                      writable ? menu : null,
                      // The keyboard and its key row take their part.
                      room.maxHeight * (_focus.hasFocus ? .45 : .6),
                    ),
                    controller: _message,
                    focus: _focus,
                    images: _images,
                    files: _attached,
                    onRemoveFile: (file) {
                      setState(() => _attached.remove(file));
                      file.discard();
                    },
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
                    sending: _sending,
                    busy: busy && !waiting,
                    chips: chips,
                    model: waiting || _panel != null ? '' : _model,
                    // Slash commands must arrive as keystrokes, not pasted
                    // text, or Codex can read `/model` as a model name.
                    onModel: writable && !busy && !waiting && _panel == null
                        ? () => _keys('/model\r')
                        : null,
                    // A card has its own controls, and needs the room.
                    showKeys: _focus.hasFocus && !waiting && _panel == null,
                    onAdd: () => _openAddSheet(state, writable),
                    onRemoveImage: (i) => setState(() => _images.removeAt(i)),
                    onSend: () => unawaited(_send()),
                    onInterrupt: () => _input('\x1b'),
                    onKey: _input,
                    onChanged: () => setState(() {}),
                  ),
                ] else if (_tab == _terminalView)
                  TerminalAccessoryBar(
                    enabled: writable,
                    ctrl: _ctrl,
                    alt: _alt,
                    expanded: _moreKeys,
                    onKey: _typed,
                    onCtrl: () => setState(() => _ctrl = !_ctrl),
                    onAlt: () => setState(() => _alt = !_alt),
                    onExpanded: () {
                      _keysChanged = true;
                      setState(() => _moreKeys = !_moreKeys);
                      unawaited(_syncKeys(save: _moreKeys));
                    },
                    onKeyboard: () => _terminalFocus.hasFocus
                        ? _terminalFocus.unfocus()
                        : _terminalFocus.requestFocus(),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  PreferredSizeWidget _appBar(
    TerminalState state,
    TerminalSession session,
    String agentName,
    bool busy,
  ) => sessionAppBar(
    context,
    state: state,
    session: session,
    agentName: agentName,
    busy: busy,
    pending: _commandPending,
    views: _views(state),
    tab: _tab,
    openTerminal: _tab == _chatView
        ? () => unawaited(_load(_terminalView))
        : null,
    leading: _tab == _chatView
        ? null
        : BackButton(onPressed: () => unawaited(_load(_chatView))),
    sessionMenu: _menuButton(),
    onAction: (value) {
      if (value.startsWith('view:')) {
        unawaited(_load(int.parse(value.substring(5))));
      } else if (value == 'handoff') {
        showHandoff(context, session);
      } else if (value == 'forget') {
        unawaited(
          confirmForgetSession(context, _client, session).then((done) {
            if (!done || !mounted) return;
            final shell = MainScreen.maybeOf(context);
            if (shell != null) {
              shell.closeSession(widget.id);
            } else {
              Navigator.of(context).pop();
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
        onChoose: (i) => _choose(menu, i),
        onKey: _keys,
      );
    }
    if (_panel case final panel?) {
      return PanelCard(
        panel: panel,
        maxHeight: height,
        onClose: () => unawaited(_closePanel()),
        onKey: _keys,
        onTerminal: () {
          _dropPanel();
          unawaited(_load(_terminalView));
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

  Widget _terminalPane(bool writable) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: max(constraints.maxWidth, _cols * _cellWidth + 8),
        height: constraints.maxHeight,
        child: TerminalView(
          _terminal,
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

  Widget _document(TerminalState state) => SessionDocument(
    summary: _tab == _summaryView,
    sessionId: widget.id,
    items: _transcript ?? _screenItems,
    markdown: _markdown ?? '',
    truncated: _summaryTruncated,
    files: _files?['changes'] as List? ?? [],
    capabilities: state.capabilities,
    loading: _loading,
    error: _loadError == null ? null : uiErrorText(context, _loadError!),
    onRetry: () => unawaited(_load(_tab)),
    onDraft: _draft,
  );

  /// Back to Chat with a review request in the composer; with no [path]
  /// and no [proceed] only the composer is focused.
  void _draft(String? path, bool proceed) {
    if (!mounted) return;
    setState(() {
      if (path != null || proceed) {
        _message.text = reviewDraft(
          _message.text,
          path: path,
          proceed: proceed,
        );
        _message.selection = TextSelection.collapsed(
          offset: _message.text.length,
        );
      }
      _tab = _chatView;
    });
    _trackSubview(_chatView);
    unawaited(_poll(followUp: true));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }
}
