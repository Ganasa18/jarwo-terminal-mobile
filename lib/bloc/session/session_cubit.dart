import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart' show Uint8List, listEquals;
import 'package:jarwo_terminal_mobile/bloc/session/session_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/cli_panel.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/conpty.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/prompt_submit.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/screen_reader.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/safe_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/attachment.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/queued_message.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_chunk.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/settings/settings_repository.dart';
import 'package:jarwo_terminal_mobile/infrastructure/services/file_transfer_service.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:xterm/xterm.dart' hide TerminalState;

/// One session's page: its terminal, its transcript and what the owner sends
/// into it. The page itself keeps the text box, focus and dialogs.
class SessionCubit extends SafeCubit<SessionState> {
  SessionCubit(
    this._client,
    this.id, {
    required SettingsRepository settings,
    required FileTransfers transfers,

    /// The interface language, for the errors the owner reads.
    required InterfaceLanguage Function() language,

    /// Sent by itself once the CLI is there.
    String firstPrompt = '',
    List<PendingImage> images = const [],
    List<PendingFile> files = const [],
  }) : _settings = settings,
       _transfers = transfers,
       _language = language,
       _firstPrompt = firstPrompt,
       super(SessionState(images: List.of(images), files: List.of(files))) {
    unawaited(_restoreKeys());
    terminal.resize(hostCols, _rows);
    terminal.onOutput = (data) {
      if (!_readingOutput && _client.state.connected) {
        typeKey(keyboardInput(data));
      }
    };
    _lastStatus = _client.state.session(id)?.status;
    _output = _client.output.where((c) => c.id == id).listen(_onChunk);
    _connection = _client.stream.listen(_onTerminal);
    _client.attach(id);
    if (_queued.isNotEmpty) _showQueue();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      // Even when the PC is offline or returns an unchanged transcript,
      // avoid claiming that an unverified message is still in the CLI queue.
      for (final item in _queued) {
        if (!item.overdue &&
            (item.turnEnded || !_client.state.connected) &&
            item.missed()) {
          _showQueue();
        }
      }
      unawaited(_poll());
    });
    unawaited(_poll());
  }

  final String id;
  final TerminalCubit _client;
  final SettingsRepository _settings;
  final FileTransfers _transfers;
  final InterfaceLanguage Function() _language;
  final String _firstPrompt;

  /// The emulator the terminal view draws.
  final terminal = Terminal(maxLines: 4000, reflowEnabled: false);

  /// What went wrong, for the page to say once.
  Stream<Object> get failures => _failures.stream;
  final _failures = StreamController<Object>.broadcast();
  void _fail(Object error) {
    if (!isClosed) _failures.add(error);
  }

  late final StreamSubscription<TerminalChunk> _output;
  late final StreamSubscription<TerminalState> _connection;
  late final Timer _pollTimer;
  Timer? _screenTimer, _soonTimer, _panelTimer;
  String? _lastStatus;
  bool _initialHandled = false, _readingOutput = false, _keysChanged = false;
  int _rows = fallbackRows;
  int _documentGeneration = 0;
  String _version = '';
  bool _polling = false, _pollAgain = false, _transcriptTimedOut = false;
  bool _latestChunkIsSnapshot = false, _screenCurrent = false;

  @override
  Future<void> close() async {
    _client.detach(id);
    terminal.onOutput = null;
    for (final timer in [
      _screenTimer,
      _soonTimer,
      _panelTimer,
      _answerTimer,
      _pollTimer,
    ]) {
      timer?.cancel();
    }
    unawaited(_output.cancel());
    unawaited(_connection.cancel());
    unawaited(_failures.close());
    return super.close();
  }

  /// The PC says the turn is over.
  void _onTerminal(TerminalState pc) {
    final status = pc.session(id)?.status, before = _lastStatus;
    _lastStatus = status;
    if (status != 'idle' || before == 'idle') return;
    // A working line can stay on the screen after the PC reports idle.
    _screenCurrent = false;
    emit(state.copyWith(screenCurrent: false));
    for (final item in _queued) {
      item.endTurn();
    }
    _reconcileQueue();
    unawaited(_poll(followUp: true));
  }

  Future<void> _restoreKeys() async {
    final expanded = await _settings.expandedKeys();
    if (_keysChanged || state.moreKeys == expanded) return;
    emit(state.copyWith(moreKeys: expanded));
  }

  void toggleKeys() {
    _keysChanged = true;
    emit(state.copyWith(moreKeys: !state.moreKeys));
    unawaited(_settings.saveExpandedKeys(state.moreKeys));
  }

  void toggleCtrl() => emit(state.copyWith(ctrl: !state.ctrl));
  void toggleAlt() => emit(state.copyWith(alt: !state.alt));

  void addImages(List<PendingImage> images) =>
      emit(state.copyWith(images: [...state.images, ...images]));
  void removeImage(int index) =>
      emit(state.copyWith(images: [...state.images]..removeAt(index)));
  void addFiles(List<PendingFile> files) =>
      emit(state.copyWith(files: [...state.files, ...files]));
  void removeFile(PendingFile file) {
    emit(state.copyWith(files: [...state.files]..remove(file)));
    file.discard();
  }

  /// The owner has read that [message] may not have arrived.
  void dismissQueued(QueuedMessage message) {
    _queued.remove(message);
    _showQueue();
  }

  /// Shows [view] and reads what it needs from the PC.
  Future<void> show(SessionView view) async {
    final generation = ++_documentGeneration;
    emit(state.copyWith(view: view, loadError: null, loading: false));
    if (view == SessionView.chat || view == SessionView.summary) {
      unawaited(_poll(followUp: true));
    }
    if (view != SessionView.summary ||
        !_client.state.capabilities.contains('summary')) {
      return;
    }
    emit(state.copyWith(loading: true));
    try {
      final result = await _client.request('summary', {'id': id});
      if (generation != _documentGeneration) return;
      emit(
        state.copyWith(
          loading: false,
          markdown: text(result, 'markdown'),
          summaryTruncated: result['truncated'] == true,
        ),
      );
    } on Object catch (error) {
      if (generation != _documentGeneration) return;
      emit(state.copyWith(loading: false, loadError: error));
    }
  }

  /// Stops or restarts the session on the PC.
  Future<void> command(String type) async {
    emit(state.copyWith(commandPending: true));
    try {
      if (_client.state.capabilities.contains('rpc')) {
        await _client.request(type, {'id': id});
      } else {
        _client.send({'type': type, 'id': id});
      }
    } on Object catch (error) {
      _fail(error);
    } finally {
      emit(state.copyWith(commandPending: false));
    }
  }

  /// The open question that takes the owner's own words, if any.
  ScreenMenu? get writtenAnswer {
    final open = readScreenInfo(terminal).menu;
    return open != null &&
            open.typedRow >= 0 &&
            state.images.isEmpty &&
            state.files.isEmpty &&
            _client.state.permissionFor(id) == null
        ? open
        : null;
  }

  /// Types the owner's own answer into the menu's text row. Enter sends it,
  /// except in a multiple choice: typing ticks the row, Enter unticks it.
  /// False when it was not sent.
  bool answerInWords(ScreenMenu menu, String message) {
    final answer = message.trim().replaceAll(RegExp(r'\s*\n\s*'), ' ');
    if (answer.isEmpty) return false;
    final move = _steps(menu, menu.typedRow);
    final enter = [if (!menu.multiple) '\r'];
    if (_client.state.capabilities.contains('keys')) {
      try {
        _client.sendKeys(id, [...move, answer, ...enter]);
      } on Object catch (error) {
        _fail(error);
        return false;
      }
    } else {
      keys([...move, answer, ...enter].join());
    }
    return true;
  }

  /// Uploads what is attached and submits the message, or queues it while
  /// the agent works. False when it did not go, and [failures] says why.
  Future<bool> send(
    String message, {
    bool askConfirmed = false,
    required void Function(String path, Uint8List bytes) uploaded,
  }) async {
    if (state.sending) return false;
    final language = _language();
    final images = state.images, files = state.files;
    emit(state.copyWith(sending: true));
    CliPanel? panel;
    try {
      if (state.panel != null) await closePanel();
      if (isClosed) return false;
      final agent = _client.state.session(id)?.agent ?? '';
      final command = images.isEmpty && files.isEmpty
          ? panelCommand(agent, message)
          : null;
      if (command != null) {
        final shown = panel = CliPanel(command, screenRows(terminal));
        emit(state.copyWith(panel: shown));
      }
      final lines = <String>[];
      for (final image in images) {
        final result = await _client.request('upload', {
          'id': id,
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
        uploaded(path, image.bytes);
        lines.add(attachmentText(path));
      }
      for (final file in files) {
        // Every emit repaints the file's progress.
        final path = await _transfers.send(
          id,
          file,
          () => emit(state.copyWith()),
        );
        lines.add(fileText(path));
      }
      final payload = [if (message.isNotEmpty) message, ...lines].join('\n\n');
      // The CLI runs its own command at once, also during a turn.
      final queue = panel == null && state.isBusy(_client.state.session(id));
      final queuedPayload = _promptText(payload);
      final occurrence = queue ? _nextOccurrence(queuedPayload) : 0;
      final screenSeen = queue ? _screenOccurrences(queuedPayload) : 0;
      await _submit(payload, askConfirmed: askConfirmed);
      if (panel != null && state.panel == panel) {
        panel.sent(DateTime.now());
        _panelTimer?.cancel();
        _panelTimer = Timer.periodic(
          const Duration(milliseconds: 500),
          (_) => _readPanel(),
        );
      }
      // Left meanwhile: the page kept its draft, with the files.
      if (isClosed) return false;
      for (final file in files) {
        file.discard();
      }
      if (queue) {
        _queued.add(
          QueuedMessage(
            message,
            images.length,
            files.length,
            queuedPayload,
            occurrence,
            screenSeen,
          ),
        );
      }
      emit(
        state.copyWith(images: const [], files: const [], sent: state.sent + 1),
      );
      if (queue) _reconcileQueue();
      _soonTimer ??= Timer(const Duration(milliseconds: 600), () {
        _soonTimer = null;
        unawaited(_poll(followUp: true));
      });
      return true;
    } on Object catch (error) {
      if (isClosed) return false;
      if (panel != null && state.panel == panel) dropPanel();
      _fail(error);
      return false;
    } finally {
      emit(state.copyWith(sending: false));
    }
  }

  /// Messages sent from this phone, to tell them apart on a CLI's screen.
  final List<String> _sentTexts = [];

  /// Per session and past this page, so leaving and coming back still shows
  /// what is waiting.
  static final Map<String, List<QueuedMessage>> _queues = {};
  List<QueuedMessage> get _queued => _queues.putIfAbsent(id, () => []);

  List<ChatItem> _readScreenItems() =>
      markSent(readScreen(terminal), _sentTexts);

  String _promptText(String value) => normalizePhoneAttachments(
    stripTerminalReplies(value).replaceAll('\r\n', '\n').trim(),
  ).replaceAll(RegExp(r'[ \t]*\n[ \t]*'), '\n');

  int _transcriptOccurrences(String payload) =>
      state.transcript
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

  int _screenOccurrences(String payload) => state.screenItems
      .where(
        (item) =>
            item.kind == ChatKind.user && screenShowsPrompt(item.text, payload),
      )
      .length;

  /// Drops the queued messages the CLI has taken, and shows the rest.
  void _reconcileQueue() {
    _queued.removeWhere(
      state.transcript == null
          ? (pending) =>
                pending.turnEnded &&
                _screenOccurrences(pending.payload) > pending.screenSeen
          : (pending) =>
                _transcriptOccurrences(pending.payload) >= pending.occurrence,
    );
    _showQueue();
  }

  void _showQueue() => emit(state.copyWith(queued: List.of(_queued)));

  void _onChunk(TerminalChunk chunk) {
    _screenCurrent = true;
    _latestChunkIsSnapshot = chunk.snapshot;
    _readingOutput = true;
    try {
      final data = terminalSafe(chunk.data);
      final rows = conptyRows(data);
      if (chunk.snapshot) {
        // The emulator has no full reset (ESC c): without this the old screen
        // stays under the new one, with menus that are gone.
        terminal.write('\x1b[?1049l\x1b[m\x1b[r\x1b[H\x1b[2J\x1b[3J');
        _rows = rows ?? _rows;
        terminal.resize(hostCols, _rows);
      } else if (rows != null && rows > _rows) {
        _rows = rows;
        terminal.resize(hostCols, _rows);
      }
      terminal.write(data);
    } finally {
      _readingOutput = false;
    }
    final cols = max(80, (usedColumns(terminal) + 9) ~/ 10 * 10);
    if (cols != state.cols) emit(state.copyWith(cols: cols));
    if (chunk.snapshot && !_initialHandled) {
      _initialHandled = true;
      if (_firstPrompt.isNotEmpty) {
        unawaited(_submit(_firstPrompt).catchError((Object _) {}));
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
      if (isClosed) return;
      _readPanel();
      final info = readScreenInfo(terminal);
      final rows = state.transcript == null ? _readScreenItems() : null;
      if (info.status != state.info.status ||
          info.elapsed != state.info.elapsed ||
          info.model != state.info.model ||
          info.context != state.info.context ||
          info.contextEnglish != state.info.contextEnglish ||
          info.completedTurn != state.info.completedTurn ||
          info.menu != state.info.menu ||
          state.screenCurrent != _screenCurrent ||
          rows != null && !_same(state.screenItems, rows)) {
        if (info.completedTurn.isNotEmpty &&
            info.completedTurn != state.info.completedTurn) {
          for (final item in _queued) {
            item.endTurn();
          }
        }
        emit(
          state.copyWith(
            info: info,
            screenCurrent: _screenCurrent,
            model: info.model.isEmpty ? state.model : info.model,
            screenItems: rows ?? state.screenItems,
          ),
        );
        if (rows != null) _reconcileQueue();
      }
      final agent = _client.state.session(id)?.agent ?? '';
      if ((agent == 'codex' || agent.startsWith('codex-')) &&
          state.info.completedTurn.isNotEmpty) {
        _client.observeTerminalCompletion(
          id,
          state.info.completedTurn,
          snapshot: _latestChunkIsSnapshot,
        );
      }
    });
  }

  void _readPanel() {
    final panel = state.panel;
    if (panel == null || panel.settled) return;
    final rows = screenRows(terminal);
    if (!panel.read(rows, rows.length - terminal.viewHeight, DateTime.now())) {
      return;
    }
    emit(state.copyWith(panel: panel.closed ? null : panel));
    if (panel.closed || panel.settled) _panelTimer?.cancel();
  }

  void dropPanel() {
    _panelTimer?.cancel();
    if (state.panel != null) emit(state.copyWith(panel: null));
  }

  /// Esc for as long as the CLI shows the panel (one inside another takes one
  /// each); never one more, which would stop the agent's turn.
  Future<void> closePanel() async {
    final panel = state.panel;
    if (panel == null) return;
    for (var n = 0; n < 3 && panel.open && state.panel == panel; n++) {
      input('\x1b');
      for (var i = 0; i < 10 && state.panel == panel; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        if (isClosed) return;
        _readPanel();
      }
    }
    if (state.panel == panel) dropPanel();
  }

  Future<void> _poll({bool followUp = false}) async {
    final pc = _client.state;
    if (isClosed ||
        (state.view != SessionView.chat &&
            state.view != SessionView.summary &&
            _queued.isEmpty) ||
        !pc.connected ||
        !pc.capabilities.contains('transcript')) {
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
        'id': id,
        'after': _version,
      }, Duration(seconds: _transcriptTimedOut ? 30 : 10));
      _transcriptTimedOut = false;
      if (isClosed || frame['unchanged'] == true) return;
      final items = transcriptItems(frame);
      _version = text(frame, 'version');
      final valid = text(frame, 'source') == 'jsonl' && items.isNotEmpty;
      if (valid && _same(state.transcript, items)) return;
      final rows = valid ? null : _readScreenItems();
      if (rows != null &&
          state.transcript == null &&
          _same(state.screenItems, rows)) {
        return;
      }
      emit(
        rows == null
            ? state.copyWith(transcript: items)
            : state.copyWith(transcript: null, screenItems: rows),
      );
      _reconcileQueue();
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

  /// A terminal key with the sticky modifiers applied, which then release.
  void typeKey(String data) {
    if (state.ctrl || state.alt) {
      data = withModifiers(data, ctrl: state.ctrl, alt: state.alt);
      emit(state.copyWith(ctrl: false, alt: false));
    }
    input(data);
  }

  void input(String data) {
    try {
      _client.sendInput(id, data);
    } on Object catch (error) {
      _fail(error);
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
    final language = _language();
    bool asking() =>
        !askConfirmed && _client.state.session(id)?.status == 'ask';
    if (_client.state.permissionFor(id) != null ||
        asking() ||
        state.info.menu != null) {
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
    final agent = _client.state.session(id)?.agent ?? '';
    if (agent.startsWith('codex') &&
        !state.isBusy(_client.state.session(id)) &&
        _client.state.capabilities.contains('turn_review_v1')) {
      try {
        await _client.request('review_begin', {
          'id': id,
        }, const Duration(seconds: 4));
      } on Object {
        // A missing checkpoint still permits a read-only review.
      }
      if (isClosed) return;
    }
    final paste =
        terminal.bracketedPasteMode ||
        _pasteAware.any((id) => agent == id || agent.startsWith('$id-'));
    void checkAllowed() {
      if (isClosed) {
        throw StateError(
          language.text(
            'Halaman sesi sudah ditutup.',
            'The session page has closed.',
          ),
        );
      }
      if (_client.state.permissionFor(id) != null ||
          asking() ||
          readScreenInfo(terminal).menu != null) {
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
        'id': id,
        'text': message,
        'paste': paste,
      }, const Duration(seconds: 15));
      return;
    }
    await submitPrompt(
      input: paste
          ? '\x1b[200~$message\x1b[201~'
          : message.replaceAll(RegExp(r'\s*\n\s*'), ' '),
      write: (data) => _client.sendInput(id, data),
      output: _client.output
          .where((chunk) => chunk.id == id && !chunk.snapshot)
          .map((_) {}),
      echoed: () => promptIsVisible(terminal, message),
      checkAllowed: checkAllowed,
    );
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
  void choose(ScreenMenu menu, int index) {
    if (_answered case final before?) {
      unawaited(
        before.future.then((_) {
          if (!isClosed) choose(menu, index);
        }),
      );
      return;
    }
    final now = readScreenInfo(terminal).menu;
    if (now == null || !now.same(menu)) return _readScreenSoon();
    keys(now.keys?[index] ?? '${_steps(now, index).join()}\r');
    _answered = Completer();
    const wait = Duration(milliseconds: 1500);
    _answerEnd = DateTime.now().add(wait);
    _answeredIn(wait);
  }

  List<String> _steps(ScreenMenu menu, int index) => List.filled(
    (index - menu.selected).abs(),
    index > menu.selected ? '\x1b[B' : '\x1b[A',
  );

  Future<void> _keyQueue = Future.value();

  /// Types [data] one key at a time. Sent in one write, `↓↓⏎` reaches a TUI
  /// as one unknown sequence and the menu does not move: a person's keys
  /// come apart, so these do too. Queued, so two taps never interleave.
  void keys(String data) {
    final strokes = RegExp(
      r'\x1b\[[0-9;]*[A-Za-z~]|\x1b|[\s\S]',
    ).allMatches(data).map((m) => m[0]!).toList();
    if (_client.state.capabilities.contains('keys')) {
      try {
        _client.sendKeys(id, strokes);
      } on Object catch (error) {
        _fail(error);
      }
      return;
    }
    _keyQueue = _keyQueue.then((_) async {
      for (final key in strokes) {
        if (isClosed) return;
        input(key);
        await Future<void>.delayed(const Duration(milliseconds: 45));
      }
    });
  }
}

bool _same(List<ChatItem>? before, List<ChatItem> after) {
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
