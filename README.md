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

| Sesi | Chat | Tugas | Aktivitas |
| --- | --- | --- | --- |
| ![Daftar sesi](docs/screenshots/hp-sesi.png) | ![Chat dengan agen](docs/screenshots/hp-chat.png) | ![Daftar tugas Pipeline](docs/screenshots/hp-tugas.png) | ![Permintaan yang menunggu keputusan](docs/screenshots/hp-aktivitas.png) |
| Sesi yang butuh jawaban tampil paling atas. | Baca langkah agen, balas, atau antrekan pesan. | Pantau tugas Pipeline dari backlog sampai QA. | Izin, pertanyaan, dan review yang menunggumu. |

### Di PC

| Terminal | Chat |
| --- | --- |
| ![Dua agen berdampingan di terminal](docs/screenshots/pc-terminal.png) | ![Permintaan izin di chat](docs/screenshots/pc-chat.png) |
| Beberapa agen berjalan berdampingan. | Sesi yang sama sebagai percakapan, lengkap dengan izinnya. |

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

## Struktur

Susunan folder, cara membuat state (cubit), rute, dan aturan teks dua bahasa ada
di [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). Perintah harian ada di `Makefile`;
`make runner-build` dijalankan setelah mengubah rute atau state freezed.

## Dokumen lain

- [PROGRESS.md](PROGRESS.md): status, hasil verifikasi, dan pekerjaan tersisa
- [Kontrak monitoring](docs/REMOTE_MONITORING_PROTOCOL.md): protokol antara HP dan PC
- [Rancangan layar](docs/mobile-design/README.md) dan [brief awal](docs/buddy/)
