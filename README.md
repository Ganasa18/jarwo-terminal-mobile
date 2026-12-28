# Jarwo Terminal Mobile

App Flutter untuk sesi CLI Jarwo Terminal di PC Windows melalui Tailscale.
Base Android/iOS berasal dari template owner `<template Flutter owner>`.

**Status terbaru dan bukti verifikasi ada di PROGRESS.md.**
Lihat [PROGRESS.md](PROGRESS.md) untuk hasil pemeriksaan dan pekerjaan tersisa.
Brief serta mockup yang menjadi acuan ada di [docs/buddy](docs/buddy/).

## Menjalankan

Gunakan Flutter 3.38.5 sesuai `.fvmrc` dan lingkungan yang dapat mengakses
pub.dev serta menjalankan Java/Android SDK.

```powershell
flutter pub get
dart format lib test tool
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release --flavor prod --target-platform android-arm64
```

Output standar: `build/app/outputs/flutter-apk/app-prod-release.apk`.
Owner memasang APK secara manual. Tidak ada pemasangan ADB otomatis.
Build release untuk pemakaian sendiri memakai fallback signing bawaan template
bila signing key khusus belum dikonfigurasi.

## Menghubungkan ke PC

1. Aktifkan Tailscale di PC dan HP pada tailnet yang sama.
2. Buddy → Jarwo Terminal → Remote HP → Nyalakan → Aktifkan → Buat kode.
3. Di app pilih Pasangkan PC, pindai QR atau isi alamat `wss://` dan kode.
4. Buka sesi dari beranda. Buddy dengan capability `permissions` menampilkan
   pilihan izin langsung di Percakapan dan notifikasi Android. Server lama
   tetap memakai menu CLI/Terminal, tanpa persetujuan otomatis.

Token memakai secure storage. Verifikasi sertifikat TLS tetap aktif. App tidak
mengubah ukuran PTY host secara otomatis dan tidak mengirim ulang input saat
reconnect. URL `ws://` hanya diizinkan untuk fixture loopback.

## Folder structure

```text
.
├── lib/
│   ├── main.dart, bootstrap.dart, app.dart   Start, setup, the app widget
│   ├── injection/          What the app shares (get_it)
│   ├── routing/            Pages and their addresses (auto_route)
│   ├── bloc/               Cubits and their states, one folder per area
│   │   ├── folder/         PC folder picker
│   │   ├── locale/         Interface language
│   │   ├── photos/         Photo strip in the + sheet
│   │   ├── pipeline/       Tasks, reviews, designs
│   │   ├── session/        One open session: messages, attachments, changes
│   │   ├── shell/          The open session, pins, chosen workspace
│   │   ├── terminal/       Connection to the PC
│   │   ├── theme/
│   │   └── usage/
│   ├── domain/             What the app works with; no widgets
│   │   ├── cubit/          What cubits build on
│   │   ├── models/         pipeline, session, terminal, usage
│   │   └── repositories/   What the app may ask for, as interfaces
│   ├── infrastructure/     How it is done
│   │   ├── repositories/   Storage, the PC, Android
│   │   └── services/       File transfers, background connection
│   ├── core/
│   │   ├── components/     Widgets used by more than one page
│   │   ├── services/       Notifications, reading the terminal
│   │   └── utils/
│   ├── presentation/       One *_screen.dart per page, its parts in widgets/
│   │   ├── main/           Tab bar, header, session list
│   │   ├── home/           Chat tab
│   │   ├── session/        Conversation, terminal, files, message box
│   │   ├── work/           Work tab: what waits, tasks, QA
│   │   ├── pipeline/       Blueprints and one task
│   │   ├── github/         GitHub tab: pull requests, issues, reviews
│   │   ├── more/           More tab
│   │   ├── pairing/        Connect to a PC
│   │   └── usage/
│   ├── l10n/               Indonesian and English
│   └── theme/
├── android/app/src/main/kotlin/   Camera, photos, files, notifications
├── ios/, web/
├── test/                   Unit and widget tests
├── tool/                   Checks against a fake PC
├── docs/                   Architecture, PC protocol, screenshots
└── Makefile                Daily commands
```

Where a new file goes, how state and routes are made, and the rules for text in
two languages are in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). Run
`make runner-build` after a change to a route or a freezed state.

Usage, Ringkasan, File dan handoff aktif sesuai capabilities PC. Fitur monitoring
baru memerlukan pembaruan mobile dan Buddy; lihat
[kontrak monitoring](docs/REMOTE_MONITORING_PROTOCOL.md). Desain serta navigasi
existing dipertahankan. Build APK dan restart Buddy dikerjakan owner.
Pengujian perangkat nyata dan Tailscale melalui seluler masih diperlukan.
