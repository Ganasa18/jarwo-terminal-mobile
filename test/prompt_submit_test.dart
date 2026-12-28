import 'dart:async';

import 'package:jarwo_terminal_mobile/core/services/terminal/prompt_submit.dart';
import 'package:test/test.dart';

void main() {
  test(
    'Enter waits for remote echo even when delivery exceeds 250 ms',
    () async {
      final output = StreamController<void>.broadcast(sync: true);
      addTearDown(output.close);
      var echoed = false;
      final writes = <String>[];
      final sending = submitPrompt(
        input: '\x1b[200~pesan\x1b[201~',
        write: writes.add,
        output: output.stream,
        echoed: () => echoed,
        checkAllowed: () {},
      );
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(writes, ['\x1b[200~pesan\x1b[201~']);
      // A status repaint is not an echo of the input.
      output.add(null);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(writes.length, 1);
      echoed = true;
      output.add(null);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(writes.length, 1);
      await sending;
      expect(writes.last, '\r');
    },
  );

  test('missing echo fails without sending Enter', () async {
    final output = StreamController<void>.broadcast();
    addTearDown(output.close);
    final writes = <String>[];
    await expectLater(
      submitPrompt(
        input: 'pesan',
        write: writes.add,
        output: output.stream,
        echoed: () => false,
        checkAllowed: () {},
        echoTimeout: const Duration(milliseconds: 30),
      ),
      throwsStateError,
    );
    expect(writes, ['pesan']);
  });

  test('a permission appearing after paste blocks Enter', () async {
    final output = StreamController<void>.broadcast(sync: true);
    addTearDown(output.close);
    var allowed = true;
    final writes = <String>[];
    final sending = submitPrompt(
      input: 'pesan',
      write: (text) {
        writes.add(text);
        allowed = false;
        output.add(null);
      },
      output: output.stream,
      echoed: () => true,
      checkAllowed: () {
        if (!allowed) throw StateError('permission');
      },
    );
    await expectLater(sending, throwsStateError);
    expect(writes, ['pesan']);
  });
}
