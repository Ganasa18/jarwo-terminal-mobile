import 'dart:async';

/// Keep Enter outside the CLI's paste burst, including on a slow connection.
Future<void> submitPrompt({
  required String input,
  required void Function(String) write,
  required Stream<void> output,
  required bool Function() echoed,
  required void Function() checkAllowed,
  Duration echoTimeout = const Duration(seconds: 8),
}) async {
  checkAllowed();
  final received = Completer<void>();
  // Subscribe before writing: loopback and fast hosts can echo synchronously.
  final subscription = output.listen((_) {
    if (!received.isCompleted && echoed()) received.complete();
  });
  try {
    write(input);
    await received.future.timeout(echoTimeout);
  } on TimeoutException {
    throw StateError(
      'Teks belum terlihat di PC. Periksa tab Terminal sebelum kirim ulang.',
    );
  } finally {
    await subscription.cancel();
  }
  // Measured from the PC echo, not from the phone's socket write. Network
  // buffering must not merge the Enter into Codex's Windows paste burst.
  await Future<void>.delayed(const Duration(milliseconds: 250));
  checkAllowed();
  write('\r');
}
