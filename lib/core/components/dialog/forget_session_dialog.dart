import 'dart:async';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

/// Asks first, then removes the session from the PC (stopping it if needed).
Future<bool> confirmForgetSession(
  BuildContext context,
  TerminalCubit client,
  TerminalSession session,
) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(dialogContext.uiText('Hapus sesi?', 'Delete session?')),
      content: Text(
        session.alive
            ? dialogContext.uiText(
                'Proses CLI di PC akan dihentikan lalu sesi dihapus dari daftar. Riwayat percakapan CLI tetap tersimpan di PC.',
                'The CLI process will stop and the session will be removed from the list. The CLI conversation history will stay on your PC.',
              )
            : dialogContext.uiText(
                'Sesi dihapus dari daftar di PC dan HP. Riwayat percakapan CLI tetap tersimpan di PC.',
                'The session will be removed from your PC and phone lists. The CLI conversation history will stay on your PC.',
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(dialogContext.uiText('Batal', 'Cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(dialogContext.uiText('Hapus', 'Delete')),
        ),
      ],
    ),
  );
  if (confirm != true || !context.mounted) return false;
  try {
    await client.forgetSession(session.id);
    return true;
  } on Object catch (error) {
    if (context.mounted) showFailure(context, error);
    return false;
  }
}
