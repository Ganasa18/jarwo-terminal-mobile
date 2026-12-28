import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';

export 'package:jarwo_terminal_mobile/core/components/motion/motion.dart';

class AgentBadge extends StatelessWidget {
  const AgentBadge({super.key, this.profile, required this.id, this.size = 24});
  final AgentProfile? profile;
  final String id;
  final double size;
  @override
  Widget build(BuildContext context) {
    final hex = profile?.color.replaceFirst('#', '');
    final color = Color(
      hex == null
          ? 0xff899cac
          : int.tryParse('ff$hex', radix: 16) ?? 0xff899cac,
    );
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        profile?.short ?? id.substring(0, id.length.clamp(0, 2)).toUpperCase(),
        style: TextStyle(
          fontFamily: 'monospace',
          fontWeight: FontWeight.w700,
          fontSize: size * .4,
          color: color.computeLuminance() > .5 ? Colors.black : Colors.white,
        ),
      ),
    );
  }
}

class StatusDot extends StatelessWidget {
  const StatusDot(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: status == 'idle' ? Colors.transparent : JarwoColors.status(status),
      border: Border.all(color: JarwoColors.status(status)),
    ),
  );
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.title, {super.key, this.trailing});
  final String title;
  final String? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 11,
              letterSpacing: .7,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (trailing != null)
          Text(trailing!, style: const TextStyle(fontSize: 11)),
      ],
    ),
  );
}

class EmptyMessage extends StatelessWidget {
  const EmptyMessage(this.message, {super.key, this.icon = Icons.terminal});
  final String message;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(height: 12),
        Text(message, textAlign: TextAlign.center),
      ],
    ),
  );
}

/// Local text for known mobile errors. Preserve other details from the PC.
String uiErrorText(BuildContext context, Object error) {
  if (error is TimeoutException) {
    return context.uiText(
      'Waktu tunggu habis. Coba lagi.',
      'The request timed out. Try again.',
    );
  }
  final message = switch (error) {
    StateError(:final message) => message.toString(),
    FormatException(:final message) => message,
    ArgumentError(:final message) when message is String => message,
    _ => error.toString(),
  };
  final english = switch (message) {
    'Penyimpanan aman tidak bisa dibuka. Coba lagi.' =>
      'Could not open secure storage. Try again.',
    'Koneksi ke PC terputus.' ||
    'Koneksi terputus.' => 'Lost the connection to your PC.',
    'PC belum menjawab. Coba lagi.' => 'Your PC has not responded. Try again.',
    'PC tidak terjangkau. Periksa Tailscale dan Remote HP di Buddy.' =>
      'Could not reach your PC. Check Tailscale and Remote HP in Buddy.',
    'PC mengirim pesan yang tidak valid.' => 'Your PC sent an invalid message.',
    'Terjadi kesalahan di PC.' => 'An error occurred on your PC.',
    'PC terputus. Tunggu hingga tersambung kembali.' =>
      'Your PC is disconnected. Wait for it to reconnect.',
    'Koneksi terputus. Periksa hasil di PC sebelum mencoba lagi.' =>
      'Connection lost. Check the result on your PC before trying again.',
    'Permintaan izin tidak aktif. Muat ulang status dari PC.' =>
      'This permission request is no longer active. Refresh the PC status.',
    'Izin sudah dijawab atau kedaluwarsa.' =>
      'This permission request has been answered or has expired.',
    'Gunakan alamat wss:// dari Remote HP di Buddy.' =>
      'Use the wss:// address from Remote HP in Buddy.',
    'Kode harus berisi 8 digit.' => 'The code must contain 8 digits.',
    'QR bukan pairing Jarwo Terminal.' =>
      'This QR code is not a Jarwo Terminal pairing code.',
    'Token pairing kosong.' => 'The pairing token is empty.',
    'File sudah tidak ada di HP.' =>
      'The file is no longer on this phone. Download it again.',
    'Tidak ada aplikasi untuk membuka file ini.' =>
      'No app on this phone can open this file.',
    'Pemilih file masih terbuka.' => 'The file picker is still open.',
    'File tidak bisa disimpan di HP.' || 'Folder Unduhan tidak bisa ditulis.' =>
      'The file could not be saved on this phone.',
    'File tidak bisa diunduh.' => 'The file could not be downloaded.',
    'File kosong.' => 'The file is empty.',
    'Pemilih gambar masih terbuka.' => 'The picture picker is still open.',
    'Aplikasi kamera/galeri tidak ditemukan.' =>
      'No camera or gallery app was found.',
    'Izin kamera ditolak.' => 'Camera permission was denied.',
    'Clipboard tidak berisi gambar.' => 'The clipboard has no picture.',
    'Gambar clipboard tidak bisa dibaca.' =>
      'The picture on the clipboard could not be read.',
    'Pemilihan gambar dibatalkan.' => 'No picture was chosen.',
    'Tidak ada gambar dipilih.' => 'No picture was chosen.',
    'Foto tidak tersimpan.' => 'The photo was not saved.',
    'Gambar tidak bisa dibaca.' ||
    'Gambar tidak bisa dibuka.' => 'The picture could not be opened.',
    'File yang dipilih bukan gambar.' => 'The chosen file is not a picture.',
    'Ukuran gambar maksimal 10 MB.' => 'A picture can be at most 10 MB.',
    'Ukuran gambar terlalu besar.' => 'The picture is too large.',
    'Tidak ada file dipilih.' => 'No file was chosen.',
    'File tidak bisa dibaca.' => 'The file could not be read.',
    'Sesi tidak berjalan.' ||
    'sesi tidak berjalan' => 'The session is not running.',
    'Sesi tidak ditemukan.' ||
    'sesi tidak ditemukan' => 'The session was not found.',
    'Data file tidak valid.' ||
    'Potongan file terlalu besar.' ||
    'Potongan file tidak ada.' =>
      'The file did not arrive in order. Try again.',
    'Aplikasi file tidak ditemukan.' => 'No file app was found on this phone.',
    'Penyimpanan HP tidak tersedia.' =>
      'The storage of this phone is not available.',
    'Unduhan terputus. Ketuk ulangi untuk melanjutkan.' =>
      'The download was interrupted. Tap retry to continue.',
    'Pengiriman file terputus. Kirim ulang.' =>
      'Sending the file was interrupted. Send it again.',
    'File berubah saat diunduh. Coba lagi.' =>
      'The file changed while it was downloading. Try again.',
    'File tidak ada lagi di PC, atau di luar workspace sesi.' =>
      'The file is no longer on the PC, or lies outside the session workspace.',
    'File lebih dari 200 MB. Ambil di PC.' =>
      'The file is over 200 MB. Get it on the PC.',
    'Ukuran file maksimal 25 MB.' => 'Files can be up to 25 MB.',
    'Jenis file ini tidak bisa dikirim ke agen.' =>
      'This type of file cannot be sent to the agent.',
    'Terlalu banyak file sedang dikirim. Tunggu sebentar.' =>
      'Too many files are being sent. Wait a moment.',
    'Lampiran file tersedia di Android.' =>
      'File attachments are available on Android.',
    'Pesan maksimal 64 KB.' => 'The maximum message size is 64 KB.',
    'Urutan tombol tidak valid.' => 'The key sequence is invalid.',
    'Teks belum terlihat di PC. Periksa tab Terminal sebelum kirim ulang.' =>
      'Your text has not appeared on the PC. Check the Terminal tab before resending.',
    // These end with what the system said.
    _ when message.startsWith('File tidak bisa disimpan: ') =>
      message.replaceFirst('File tidak bisa disimpan', 'Could not save'),
    _ when message.startsWith('File tidak bisa dibaca: ') =>
      message.replaceFirst('File tidak bisa dibaca', 'Could not read'),
    _ when message.startsWith('Folder lampiran tidak bisa dibuat: ') =>
      message.replaceFirst(
        'Folder lampiran tidak bisa dibuat',
        'Could not create the attachments folder',
      ),
    _ => null,
  };
  return english == null ? message : context.uiText(message, english);
}

void showFailure(BuildContext context, Object error) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(uiErrorText(context, error))));
}

class ConnectionBanner extends StatelessWidget {
  const ConnectionBanner(this.state, {super.key});
  final TerminalState state;
  @override
  Widget build(BuildContext context) {
    if (state.connected) return const SizedBox.shrink();
    if (state.syncedMs > 0 && state.phase != ConnectionPhase.unpaired) {
      return _Reconnecting(state);
    }
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.cloud_off_outlined, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                state.error == null
                    ? context.uiText(
                        'Menyambungkan ke PC…',
                        'Connecting to your PC…',
                      )
                    : uiErrorText(context, state.error!),
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The link dropped after a sync: what is shown is as of [syncedMs], and
/// nothing typed is sent until the PC is back.
class _Reconnecting extends StatelessWidget {
  const _Reconnecting(this.state);
  final TerminalState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final at = DateTime.fromMillisecondsSinceEpoch(state.syncedMs);
    String two(int v) => v.toString().padLeft(2, '0');
    final time = '${two(at.hour)}:${two(at.minute)}';
    final compact =
        MediaQuery.sizeOf(context).width < 400 ||
        MediaQuery.textScalerOf(context).scale(14) > 16;
    final retry = context.uiText('Coba sekarang', 'Retry now');
    final retryNow = state.phase == ConnectionPhase.connecting
        ? null
        : () => unawaited(context.read<TerminalCubit>().retryNow());
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: JarwoColors.ask.withValues(alpha: .12),
        border: Border.all(color: JarwoColors.ask.withValues(alpha: .5)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, color: JarwoColors.ask),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.uiText(
                    'Menyambungkan ulang ke PC',
                    'Reconnecting to your PC',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  context.uiText(
                    'Data terakhir dari $time. Pesan tidak dikirim sampai tersambung.',
                    'Last synced $time. Nothing is sent until it reconnects.',
                  ),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (compact)
            IconButton(
              tooltip: retry,
              onPressed: retryNow,
              icon: const Icon(Icons.refresh),
            )
          else
            TextButton(onPressed: retryNow, child: Text(retry)),
        ],
      ),
    );
  }
}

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
