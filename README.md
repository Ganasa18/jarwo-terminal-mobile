# Jarwo Terminal Mobile

**J**alankan · **A**wasi · **R**eview · **W**ujudkan · **O**rkestrasi

App Flutter untuk memantau dan mengendalikan sesi agen coding (Claude Code,
Codex, OpenCode, Pi, shell) yang berjalan di PC, langsung dari HP melalui
Tailscale. Agen, akun, dan kode tetap di PC.

| Bagian | Peran | Teknologi |
| --- | --- | --- |
| **Jarwo Terminal** ([repo PC](https://github.com/Ganasa18/jarwo-terminal)) | Menjalankan CLI agen di terminal asli dan menyimpan sesinya | Rust, Tauri 2, TypeScript |
| **Jarwo Terminal Mobile** (repo ini) | Membaca sesi, membalas agen, memberi izin, dan memantau tugas | Flutter |

## Arti nama JARWO

Tiap huruf adalah satu langkah kerja development bersama agen, di PC maupun
di HP.

| Huruf | Arti | Di PC (Jarwo Terminal) | Di HP (Jarwo Terminal Mobile) |
| :---: | --- | --- | --- |
| **J** | **Jalankan** | Jalankan CLI agen dan shell di terminal asli. | Mulai sesi baru di PC dan kirim pesan ke agen. |
| **A** | **Awasi** | Awasi status tiap sesi: bekerja, menunggu, atau selesai. | Awasi sesi dan permintaan izin dari mana saja. |
| **R** | **Review** | Review PRD, alur, desain, dan perubahan kode. | Review dokumen, desain, dan diff dari layar kecil. |
| **W** | **Wujudkan** | Wujudkan spec menjadi issue, kode, lalu pull request. | Jawab interview dan pantau tugas sampai selesai. |
| **O** | **Orkestrasi** | Orkestrasi banyak agen menurut dependensi dan prioritas. | Jalankan orkestrator dan atur agennya dari HP. |

Nama ini juga menjadi penanda di kode:

| Dipakai untuk | PC | HP |
| --- | --- | --- |
| Nama paket | `jarwo-terminal`, `jarwo-terminal-hook` | `jarwo_terminal_mobile` |
| ID aplikasi | `id.jarwo.terminal` | `id.jarwo.terminal` (`.dev` dan `.staging` untuk flavor lain) |
| Pairing | QR berisi `"app": "jarwo-terminal"` | Menolak QR dengan nilai `app` lain |
| Integrasi agen | MCP `jarwo-terminal`, env `JARWO_TERMINAL_SESSION` | Tidak ada, semua lewat PC |
| Data di folder proyek | `.jarwo/` (handoff, desain, lampiran) | Dibaca dan dikirim lewat PC |

## Fitur utama

Semua gambar memakai data contoh.

### Di HP

| Sesi | Chat | Inbox | Tugas |
| --- | --- | --- | --- |
| ![Daftar sesi](docs/screenshots/hp-sesi.png) | ![Chat dengan agen](docs/screenshots/hp-chat.png) | ![Inbox dengan yang butuh kamu di atas](docs/screenshots/inbox/inbox-id.png) | ![Lane papan Kanban](docs/screenshots/marks/tasks-id.png) |
| Sesi yang butuh jawaban tampil paling atas. | Baca langkah agen, balas, atau antrekan pesan. | Yang butuh kamu tebal di atas, lalu kabar terbaru tiap tugas. | Lane yang sama dengan papan di PC, dari Backlog sampai Terblokir. |

#### Lihat sudah sampai mana

| Dari halaman tugas | Jalur | Langkah | Setelah revisi |
| --- | --- | --- | --- |
| ![Baris Pipeline di halaman tugas](docs/screenshots/road/first-task-id.png) | ![Jalur dari Antre sampai Selesai](docs/screenshots/road/first-road-id.png) | ![Langkah di dalam Dikerjakan](docs/screenshots/road/first-stage-id.png) | ![Isi tugas yang berubah](docs/screenshots/road/details-id.png) |
| Satu baris, satu batang per status. | Berapa langkah lagi ke status berikutnya. | Baru tampil setelah statusnya dibuka. | Yang diubah, di revisi berapa, oleh siapa. |

#### Setujui atau tolak dengan satu geseran

| Buka tugas | Geser | PC mengerjakan | Tolak |
| --- | --- | --- | --- |
| ![Tugas yang menunggu keputusanmu](docs/screenshots/road/approve-task-id.png) | ![Cincin terisi mengikuti geseran](docs/screenshots/marks/swipe-id.png) | ![Warna naik dari bawah](docs/screenshots/marks/rising-id.png) | ![Alasan revisi](docs/screenshots/marks/reason-id.png) |
| Hasil, riwayat worker, reviewer, dan QA, lalu file dan chatnya. | Hanya cincin penuh yang memutuskan. Lepas lebih awal, tidak ada yang terkirim. | Halaman tertutup sampai PC menjawab. Kalau PC menolak, cairannya turun lagi. | Pilih alasan atau tulis catatan untuk worker. |

#### Jalankan agen, dan lihat apa yang terjadi di baliknya

| Blueprint | Semua log | Log satu tugas |
| --- | --- | --- |
| ![Blueprint berjalan dengan tombol Jeda](docs/screenshots/road/blueprint-id.png) | ![Log semua blueprint seperti terminal](docs/screenshots/run-log/log-id.png) | ![Log satu tugas dengan perintah agennya](docs/screenshots/run-log/log-task-id.png) |
| Satu tap untuk menjalankan atau menjeda. Setelannya dari PC. | Baris terbaru di bawah, lalu agen yang sedang bekerja. | Tap kode tugas: perintah, tes, file, lama, dan token. |

#### Terima atau kembalikan perubahan agen

| Chat | Menunggu keputusan | Sebagian diputuskan |
| --- | --- | --- |
| ![Satu baris perubahan per giliran](docs/screenshots/agent-edits/chat-id.png) | ![Perubahan agen dengan kode berwarna](docs/screenshots/agent-edits/review-id.png) | ![Satu file sudah diterima](docs/screenshots/agent-edits/partly-decided-id.png) |
| Satu baris per giliran. **Tinjau** membuka semua filenya. | Perubahan sudah diterapkan. Terima, atau kembalikan per bagian, per file, atau semua. | Setiap keputusan bisa dibatalkan. |

### Di PC

| Terminal | Chat |
| --- | --- |
| ![Dua agen berdampingan di terminal](docs/screenshots/pc-terminal.png) | ![Permintaan izin di chat](docs/screenshots/pc-chat.png) |
| Beberapa agen berjalan berdampingan. | Sesi yang sama sebagai percakapan, lengkap dengan izinnya. |

#### Terima atau kembalikan perubahan agen

| Tinjau di samping chat | 40 file di chat |
| --- | --- |
| ![Daftar perubahan agen di samping chat](docs/screenshots/agent-edits/pc-review-id.png) | ![Tiga file tampil, sisanya bisa dibuka](docs/screenshots/agent-edits/pc-chat-id.png) |
| Daftar yang sama dengan di HP. Keputusan di satu tempat terlihat di tempat lain. | Chat menampilkan 3 file. Sisanya terbuka dengan satu klik. |

## Menghubungkan ke PC

1. Aktifkan Tailscale di PC dan HP pada tailnet yang sama.
2. Di Jarwo Terminal, buka **Remote**, nyalakan server, aktifkan Tailscale
   Serve, lalu pilih **Buat kode**. Di Jarwo Buddy, menunya ada di
   Jarwo Terminal → Remote HP.
3. Di HP, pilih **Pasangkan PC**, lalu pindai QR atau isi alamat `wss://` dan
   kode 8 digit.

Fitur yang tampil mengikuti kemampuan versi PC yang tersambung. Token disimpan
di secure storage dan sertifikat TLS selalu diperiksa. Izin tidak pernah
disetujui otomatis, dan input tidak dikirim ulang saat koneksi tersambung lagi.

## Menjalankan

Gunakan Flutter 3.38.5 sesuai `.fvmrc`, beserta Java dan Android SDK.

```powershell
flutter pub get
dart format lib test tool
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release --flavor prod --target-platform android-arm64
```

APK tersimpan di `build/app/outputs/flutter-apk/app-prod-release.apk` dan
dipasang manual. Tanpa signing key khusus, build release memakai signing
bawaan template, yang hanya cocok untuk pemakaian sendiri.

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
│   │   ├── work/           Work tab: inbox, tasks, decisions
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

## Dokumen lain

- [PROGRESS.md](PROGRESS.md): status, hasil verifikasi, dan pekerjaan tersisa
- [Kontrak monitoring](docs/REMOTE_MONITORING_PROTOCOL.md): protokol antara HP dan PC
- [Rancangan layar](docs/mobile-design/README.md) dan [brief awal](docs/buddy/)
