# Jarwo Terminal Mobile — brief pengerjaan

Dokumen kerja untuk sesi terpisah yang membangun **app HP (Flutter)** Jarwo
Terminal. Sisi PC (Buddy, Windows) sudah dibangun; dokumen ini cukup untuk
mulai tanpa membaca percakapan sebelumnya. Rencana besar:
[JARWO_TERMINAL.md](JARWO_TERMINAL.md). Catat progres di bagian **Log** paling
bawah (format: tanggal — apa yang selesai, bukti uji, yang belum).

## Tujuan

Dari HP, **di mana saja** (bukan hanya Wi-Fi rumah), owner bisa memantau dan
mengendalikan sesi agen CLI (Claude Code, Codex, OpenCode, Pi, PowerShell, …)
yang berjalan di Jarwo Terminal di PC Windows.

- Lewat **Tailscale**: HP dan PC satu tailnet; PC membuka server sesi dengan
  `tailscale serve`. Tidak lewat Orange Pi — Jarwo Terminal berdiri sendiri.
- **Semua CLI di PC**, bukan hanya Claude: daftar agen, status, dan sesi
  datang dari PC.
- **Owner punya template Flutter sendiri** — tanyakan lokasinya ke owner
  sebelum membuat proyek; app dibangun di atas template itu.

## Keputusan yang sudah diambil (jangan diubah tanpa owner)

- Mockup disetujui sebagai acuan: [`mockups/jarwo-terminal/jt-mobile-dark.png`](mockups/jarwo-terminal/jt-mobile-dark.png),
  `jt-mobile-light.png`, sumber `jt-mobile.html` (data di gambar = contoh).
  Untuk perubahan tampilan di luar mockup: kirim PNG dulu, kode setelah owner
  setuju.
- Tanpa login sendiri: CLI di PC sudah login dengan akun PC. App hanya
  dipasangkan ke PC (kode/QR), lalu memakai token.
- Izin agen **tidak pernah otomatis diizinkan** dari HP.
- Tidak ada secret di repo; token HP disimpan di penyimpanan aman HP
  (Keystore / Keychain, mis. `flutter_secure_storage`).

## Yang sudah ada di PC (Buddy)

| Bagian | File |
|---|---|
| Server WebSocket `127.0.0.1:47821`, protokol di bawah | `apps/jarwo-buddy/src/terminal/remote.rs` |
| Pairing, token (PC simpan SHA-256 saja), `tailscale serve` | `apps/jarwo-buddy/src/terminal/remote_config.rs` |
| Dialog "Remote HP" di jendela Jarwo Terminal (nyalakan, serve, kode + QR, cabut HP) | `apps/jarwo-buddy/ui/src/terminal/remote-dialog.ts` |
| Sesi, status, output ring (2 MB/sesi) | `apps/jarwo-buddy/src/terminal/sessions.rs` |

Status: source selesai 2026-10-25, **belum divalidasi owner di Windows**.
Kalau ada yang tidak sesuai saat app diuji, perbaiki di file di atas.

### Menyiapkan PC untuk uji

1. Buddy terbaru di Windows (`scripts/sync-windows.ps1`).
2. Jarwo Terminal → **Remote HP** → *Nyalakan* → *Aktifkan* (tailscale serve)
   → *Buat kode*. Dialog menampilkan kode 8 digit + QR.
3. Alamat untuk HP: `wss://<nama-pc>.<tailnet>.ts.net/` (tertulis di dialog).
4. Uji tanpa app: `wscat -c wss://<nama-pc>.<tailnet>.ts.net/` dari perangkat
   di tailnet, kirim `{"type":"pair","code":"12345678","name":"tes"}`.

## Protokol (sudah dibangun)

WebSocket, frame **teks JSON**, field `type` menentukan isinya. Path apa pun
diterima; pakai `/`.

### Frame pertama (wajib)

| HP → PC | PC → HP |
|---|---|
| `{type:"pair", code:"12345678", name:"Pixel 8"}` | `{type:"paired", token}` lalu `sessions`. Simpan `token`. |
| `{type:"hello", token}` | `sessions`. Token salah/dicabut → `{type:"error"}` dan koneksi ditutup → app kembali ke layar Pasangkan PC. |

QR berisi JSON: `{"app":"jarwo-terminal","url":"wss://…/","code":"12345678"}`.
Kode berlaku 10 menit, sekali pakai, 5 kali salah = hangus.

### Setelah masuk

| Pesan | Arah | Isi |
|---|---|---|
| `sessions {device, pc, sessions[], workspaces[]}` | PC → HP | saat masuk; minta lagi dengan `{type:"sessions"}` |
| `session {session}` | PC → HP | satu sesi berubah (status, judul, selesai, baru) |
| `attach {id}` | HP → PC | dijawab `snapshot {id, seq, data}` lalu `output` sesi itu terus mengalir |
| `output {id, seq, data}` | PC → HP | teks ANSI; `seq` = total byte sesi itu sampai potongan ini |
| `detach {id}` | HP → PC | berhenti menerima output sesi itu |
| `input {id, data}` | HP → PC | ketikan langsung (≤ 64 KB). Enter = `"\r"`. Menjawab menu izin CLI juga lewat ini (mis. `"1"`). |
| `keys {id, keys[]}` | HP → PC | urutan maksimal 64 tombol yang ditulis terpisah dengan jeda singkat; dipakai untuk slash command dan navigasi TUI agar tidak dibaca sebagai paste. Capability: `keys`. |
| `upload {id, name, mime, data, request_id}` | HP → PC | gambar base64 (maks. 10 MB); dijawab `upload {path, request_id}`. Buddy menyimpan gambar di `<cwd>/.jarwo/attachments/`, lalu HP menyisipkan path ke pesan agen. Capability: `upload`. |
| `resize {id, cols, rows}` | HP → PC | opsional — **hati-hati**: mengubah ukuran PTY juga untuk jendela PC; bawaan app jangan kirim |
| `spawn {agent, cwd, cols, rows}` | HP → PC | `agent` = id profil; `cwd` harus di dalam workspace PC → `session` |
| `resume {id}` / `stop {id}` | HP → PC | lanjutkan sesi yang berakhir / hentikan proses |
| `agents` | HP → PC | dijawab `agents {agents[]}` (hasil pindai PC) |
| `lagged` | PC → HP | HP tertinggal: kirim `attach` lagi |
| `error {message}` | PC → HP | pesan berbahasa Indonesia, tampilkan apa adanya |

Putus (pindah jaringan, layar mati) → sambung lagi, `hello`, lalu `attach`
sesi yang sedang dibuka (snapshot berisi isi terakhir).

### Bentuk data

`session` (dari `sessions.rs` `SessionInfo`):
`id, title, agent, workspace, cwd, branch, state ("busy"|"ask"|"idle"|"done"),
detail, started_ms, last_ms, chain[] (id agen, terlama dulu), turns, alive,
cli_session?, transcript?, hooks_seen, named`.

`agent` (dari `scan.rs` `Profile`):
`id ("claude", "opencode@20.18.1", …), name, short (badge 2 huruf), color,
kind ("known"|"generic"), command, version, runtime, nvm, login {state:
"ok"|"missing"|"unchecked", label}, transcript, enabled, found, shell`.
Tampilkan hanya `found && enabled` di Sesi baru.

`workspace`: `name, path, branch`.

Kata status untuk UI (sama dengan PC): busy = "bekerja", ask = "minta izin",
idle = "menunggu", done = "selesai". Warna badge agen: field `color`.

## Layar (dari mockup)

1. **Beranda** — "Halo lagi", statistik (sesi dijalankan, waktu agen, pindah
   agen — hitung dari daftar sesi), kartu PC (nama dari `pc`, tersambung lewat
   Tailscale, jumlah sesi), **Sedang jalan** (semua agen; yang `ask` diberi
   tombol *Jawab*; rantai agen dari `chain`), Pemakaian per agen, aksi cepat
   *Pasangkan PC* / *Sesi baru*.
2. **Sesi:** tab *Percakapan* memakai composer dan kartu izin. Tab *Terminal*
   adalah terminal interaktif asli tanpa kolom kirim terpisah: ketuk terminal
   untuk membuka keyboard, lalu input masuk langsung ke TUI. Baris tombol
   khusus (Esc, Tab, ↑, ↓, Ctrl C, ⇧Tab, Enter) tetap ada untuk tombol yang
   tidak tersedia konsisten di keyboard HP. *Ringkasan* dan *File* tetap
   menjadi tampilan terpisah.
3. **Sesi baru** — sheet: daftar agen dari `agents` (versi, login, runtime;
   "belum login di PC" redup tapi boleh dipilih), pilih proyek dari
   `workspaces`, pesan pertama opsional (kirim sebagai `input` + `"\r"`
   setelah snapshot pertama datang), *Mulai*.
4. **Lanjutkan di agen lain** — lihat "Perlu ditambah di PC".
5. **Pasangkan PC** — pindai QR atau ketik alamat + kode.

## Perlu ditambah di PC (bagian dari pekerjaan mobile)

Protokol sekarang belum mencakup semua yang ada di mockup. Tambahkan di
`remote.rs` (fungsi Rust-nya sudah ada, tinggal dipanggil):

- [ ] `handoff_preview {id, choice}` / `handoff_start {id, target, markdown,
  choice, base, source_action}` → `handoff::preview` / `handoff::start`
  (layar 4).
- [ ] `usage` → sama dengan `commands.rs` `usage()` (Pemakaian di Beranda).
- [ ] Ringkasan & File di layar Sesi: `handoff::load` + `transcript_markdown`
  untuk Ringkasan; `projects::state(cwd)` untuk File.
- [ ] Kartu izin yang dijawab langsung (bukan lewat menu CLI): hubungkan ke
  `agent_hooks::pipe::answer` untuk sesi yang punya `PermissionRequest`
  terbuka. Tetap: tanpa klik = tidak diizinkan.
- [ ] Unit/uji: setelah menambah pesan, uji dengan `wscat` atau tes Rust.

## Urutan kerja yang disarankan

1. Tanya owner lokasi template Flutter; buat proyek di atasnya.
2. Lapisan koneksi: WebSocket + pairing + simpan token + sambung ulang.
3. Beranda (sesi, PC) — baca saja.
4. Layar Sesi: attach, render ANSI, input, tombol khusus.
5. Sesi baru (spawn), Hentikan/Lanjutkan.
6. Tambahan PC (handoff, usage, ringkasan) lalu layar 4 + tab Ringkasan/File.
7. Notifikasi saat app di latar (minta izin / selesai) — perlu dirancang:
   tanpa server push publik, pilihannya polling berkala atau koneksi latar;
   diskusikan dengan owner.

## Uji

- Tanpa PC Windows: buat server palsu kecil yang meniru tabel protokol di
  atas (Dart/Python) untuk uji UI.
- Dengan PC: alur lengkap pair → beranda → attach → ketik → spawn → stop →
  resume, dari jaringan seluler (bukan Wi-Fi rumah) agar Tailscale teruji.
- Laporkan apa yang diuji di perangkat nyata dan apa yang belum.

## Log

- 2026-10-26: Terminal memakai keyboard langsung tanpa composer; `/model` dikirim sebagai urutan tombol lewat capability Buddy `keys`. Source diformat, build tidak dijalankan atas arahan owner.

- 2026-10-25 — Implementasi awal mobile ditulis di `D:\Dev\Orange Pi\jarwo-terminal-mobile` memakai base platform template owner. Progres rinci dan hambatan pengujian: `../../PROGRESS.md`. Dependency penuh, analyzer, tes, APK dan perangkat nyata belum tervalidasi; ekstensi protokol PC belum dibuat. Owner mengizinkan pemasangan APK debug ke perangkat ADB setelah build berhasil. Catatan ini berada pada salinan lokal brief; dokumen sumber di `P:` belum tersinkron.

- 2026-10-25 — brief dibuat; sisi PC (server, pairing, serve) selesai di
  source, belum divalidasi di Windows. App belum dimulai.
