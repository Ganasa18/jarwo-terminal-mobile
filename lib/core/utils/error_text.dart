import 'dart:async';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

final _waitFor = RegExp(r'^Tunggu (.+) selesai dulu\.$');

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
    // GitHub, asked by the PC.
    'GitHub CLI (gh) tidak ada di PC ini. Pasang dari cli.github.com, lalu gh auth login.' =>
      'The GitHub CLI (gh) is not on this PC. Install it from cli.github.com, then run gh auth login.',
    'Masuk dulu ke GitHub di PC: jalankan gh auth login' =>
      'Sign in to GitHub on the PC first: run gh auth login',
    'Proyek ini tidak ada di GitHub' => 'This project is not on GitHub',
    'PC tidak bisa menghubungi GitHub. Cek internetnya.' =>
      'The PC cannot reach GitHub. Check its internet connection.',
    'Ada commit baru di pull request ini. Muat ulang, lalu baca lagi sebelum menggabungkan.' =>
      'This pull request has a new commit. Refresh and read it again before merging.',
    'Pull request ini tidak ada' => 'There is no such pull request',
    'Issue ini tidak ada' => 'There is no such issue',
    'Jawaban GitHub tidak terbaca' => 'The answer from GitHub is not readable',
    'GitHub menolak permintaan ini' => 'GitHub refused this request',
    // A decision on a task.
    'Data berubah di PC. Muat ulang lalu coba lagi.' =>
      'It changed on the PC. Read it again, then decide.',
    'PC terputus atau belum mendukung tindakan ini.' =>
      'The PC is disconnected, or does not support this yet.',
    'Tindakan ini masih dikirim.' => 'This is still being sent.',
    'Tulis apa yang perlu diubah.' => 'Write what has to change.',
    'Hanya tugas di Review atau Terblokir yang bisa diminta revisi.' =>
      'Only a task in Review or Blocked can be sent back.',
    'kartu tidak ditemukan' => 'This task is gone.',
    'Tunggu kiriman sebelumnya selesai.' =>
      'Wait until the previous one is sent.',
    'Pesan maksimal 64 KB.' => 'The maximum message size is 64 KB.',
    'Urutan tombol tidak valid.' => 'The key sequence is invalid.',
    'Teks belum terlihat di PC. Periksa tab Terminal sebelum kirim ulang.' =>
      'Your text has not appeared on the PC. Check the Terminal tab before resending.',
    _ when message.startsWith('Tugas dikunci selama dikerjakan agen.') =>
      'An agent is working on this task. Wait for its report.',
    _ when message.startsWith('In progress penuh ') =>
      'In progress is full. Raise the parallel limit under Orchestration on the PC, or wait for a task to finish.',
    _ when _waitFor.hasMatch(message) => message.replaceFirstMapped(
      _waitFor,
      (m) => 'Wait until ${m[1]} is done.',
    ),
    // These end with what the system said.
    _ when message.startsWith('Agen tidak bisa dijalankan: ') =>
      message.replaceFirst(
        'Agen tidak bisa dijalankan',
        'The agent could not be started',
      ),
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
