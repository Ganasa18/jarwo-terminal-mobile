# Jarwo Terminal — rencana

Menu/jendela baru Buddy (seperti Jarwo Files) untuk menjalankan agen CLI coding
di PC Windows, lalu memantau dan mengendalikannya dari HP lewat Tailscale.
Referensi alur: [stablyai/orca](https://github.com/stablyai/orca) (dianalisa
lewat REA di JOMS; alurnya yang diambil, bukan aplikasinya).

Mockup disetujui owner 2026-10-25: [`mockups/jarwo-terminal/`](mockups/jarwo-terminal/)
(`jt-main-dark.png`, `jt-agents-dark.png`, `jt-new-dark.png`,
`jt-handoff-dark.png`, `jt-main-light.png`; sumber `jt-mockup.html`).

## Keputusan owner

- **Tampilan solid, bukan kaca** — ini terminal. Tata letak mengikuti Orca:
  sidebar workspace/sesi kiri, grup pane terminal bertab di tengah, explorer
  kanan, bar usage di bawah.
- **Tidak ada login sendiri.** Buddy menjalankan CLI yang sudah terpasang dan
  sudah login di host (Claude Code, Codex, OpenCode, Pi, …) sebagai user
  Windows itu, lalu men-stream PTY-nya. Inilah beda utama dengan Orca.
- **Dinamis per host.** Daftar agen hasil pindai (PATH, npm global, nvm, folder
  bawaan tiap CLI), bukan daftar tetap di kode. CLI yang tidak dikenal tetap
  bisa jalan sebagai tab terminal biasa; CLI lain bisa ditambah manual.
- **Versi node per sesi.** OpenCode dipakai dengan node berbeda lewat nvm.
  `nvm use` (nvm-windows) mengganti symlink global dan akan merusak sesi lain,
  jadi tiap sesi mendapat folder `%NVM_HOME%\v<ver>` di depan PATH-nya sendiri.
- **Konteks bisa dioper ke CLI lain.** Lihat "Pindah agen" di bawah.
- **Fokus PC dulu.** Remote HP dikerjakan setelah terminal PC jalan.
- **Berdiri sendiri, tanpa Orange Pi.** Semua bagian (pindai, ConPTY, hook,
  handoff, usage, server HP) berjalan di Buddy di PC. HP tersambung langsung
  ke PC lewat Tailscale, tidak lewat Pi. Menu Jarwo Terminal di panel tetap
  aktif saat Pi terputus.

## Bagian

### Agen di host (adapter)

| Jenis | Contoh | Yang didapat |
|---|---|---|
| Adapter dikenal | Claude Code, Codex, OpenCode, Pi, Gemini CLI | status bekerja/minta izin (dari hook `jarwo-hook` yang sudah ada), status login, resume asli, transkrip dibaca untuk pindah agen |
| CLI umum | aider, apa pun di PATH | tab terminal biasa; ringkasan pindah agen diambil dari scrollback |

Adapter (`src/terminal/adapters.rs`) berisi: nama exe, file login (hanya
dicek **ada**, tidak pernah dibuka) atau env API key, argumen resume
(`claude --resume <id>` / `--continue`, `codex resume <id>` / `resume --last`,
`opencode --continue`, `pi --continue`), cara memberi pesan pertama (argumen
posisi, `--prompt`, `-i`, atau diketik setelah TUI tenang), dan lokasi
transkrip (JSONL Claude `~/.claude/projects`, Codex `~/.codex/sessions`,
Pi `~/.pi/agent/sessions`; lainnya dari isi layar).

Pindai (`scan.rs`): PATH (+ `%APPDATA%\npm`, `~\.local\bin`), lalu tiap versi
nvm-windows (`%NVM_HOME%\v*`) yang punya salinan CLI sendiri → profil
`opencode@20.18.1` dsb. Versi dari `--version` (paralel, di-cache per tanggal
file). Shim `.cmd` npm dibaca dan skripnya dijalankan dengan node langsung —
cmd.exe merusak path/argumen berspasi.

### Sesi

- Proses CLI jalan di **ConPTY** dan dimiliki proses Buddy, bukan jendela:
  menutup jendela Jarwo Terminal tidak mematikan sesi.
- Status sesi: bekerja / minta izin / menunggu input / selesai. Agen dengan
  hook (Claude Code, Codex, Gemini — hook dipasang dari Pengaturan › Asisten ›
  Agen di terminal): relay `jarwo-hook` meneruskan `JARWO_TERMINAL_SESSION`
  yang dipasang Jarwo Terminal di env CLI-nya. Agen tanpa hook: dari
  aktivitas output (ada output < 2,5 dtk = bekerja).
- Resume di agen yang sama memakai fitur resume bawaan CLI → konteks utuh
  (id sesi CLI dari hook bila ada, selain itu "terakhir di folder ini").
- Daftar sesi disimpan (`%LOCALAPPDATA%`-state `terminal/sessions.json`);
  setelah Buddy restart sesi lama tampil "terputus" + **Lanjutkan**. Isi layar
  sesi yang berakhir disimpan untuk handoff.
- Tutup tab ≠ hentikan: sesi tetap jalan (sidebar); **■** di kartu menghentikan.

### Pindah agen (handoff)

Konteks dioper ke CLI lain tanpa hilang, dengan dua file di
`.jarwo/handoff/` proyek:

1. `<waktu>.md` — ringkasan: tujuan, keputusan, status/TODO, file disentuh +
   `git diff --stat`, beberapa giliran terakhir. Dikirim sebagai pesan pertama.
2. `<waktu>.transcript.md` — transkrip lengkap sesi asal dalam markdown netral
   (semua giliran, pemanggilan tool, hasilnya). Agen tujuan membukanya bila
   butuh detail.

Batasannya: agen tujuan membaca percakapan sebagai dokumen, bukan mewarisi
sesi internalnya (file yang dulu dibaca dibaca ulang bila perlu). Kembali ke
agen asal = resume asli + ringkasan apa yang dikerjakan agen lain sementara
itu. Rantai (π › CC › OC) tercatat di kartu sesi. Konversi langsung antar
format sesi CLI sengaja tidak dipakai: formatnya tidak terdokumentasi dan
berubah tiap update.

## Remote HP (Flutter) — sisi PC sudah dibangun, app menyusul

**Brief untuk mengerjakan app HP di sesi terpisah:** [JARWO_TERMINAL_MOBILE.md](JARWO_TERMINAL_MOBILE.md).

**Target owner:** dengan Tailscale, sesi di PC bisa dipantau dan dikendalikan
dari HP **di mana saja**, bukan hanya di Wi-Fi rumah.

### Jaringan

- Server sesi Buddy tetap bind **`127.0.0.1`** (aturan repo: API hanya
  loopback). Akses dari tailnet lewat **`tailscale serve`** di PC Windows —
  HTTPS dengan sertifikat Tailscale, hanya perangkat di tailnet yang bisa
  masuk. **Bukan** `tailscale funnel` (itu membuka ke internet publik).
- Karena Tailscale menembus NAT/CGNAT, HP di jaringan seluler pun tersambung
  tanpa port forwarding.
- Identitas: **token per HP** dari pairing (kode 8 digit sekali pakai, 10
  menit, 5 tebakan salah = hangus; QR berisi `{app, url, code}`). PC hanya
  menyimpan SHA-256 token. Header `Tailscale-User-Login` dari `tailscale
  serve` dicatat per HP (konteks, bukan pengganti token). HP bisa dicabut.
- Server mati secara bawaan; dinyalakan dari **Remote HP** di jendela, dan
  menyala lagi saat Buddy start bila owner membiarkannya nyala. Tombol di
  dialog yang sama menjalankan `tailscale serve --bg <port>` / mematikannya.

### Protokol (dibangun: `src/terminal/remote.rs`)

`wss://<nama-pc>.<tailnet>.ts.net/` (lewat `tailscale serve`) → WebSocket di
`127.0.0.1:47821`. Frame teks JSON, `type` menentukan isinya.

Frame pertama wajib salah satu:

| HP → PC | Jawaban |
|---|---|
| `{type:"pair", code, name}` | `{type:"paired", token}` lalu `sessions` — simpan token di HP |
| `{type:"hello", token}` | `sessions`; token salah → `error` dan koneksi ditutup |

Setelah itu:

| Pesan | Arah | Isi |
|---|---|---|
| `sessions {device, pc, sessions[], workspaces[]}` | PC → HP | saat masuk, dan bila HP minta `{type:"sessions"}` |
| `session {session}` | PC → HP | satu sesi berubah (status, judul, selesai) — dikirim ke semua HP |
| `attach {id}` → `snapshot {id, seq, data}` | HP → PC → HP | isi layar terakhir; setelah itu `output` untuk sesi itu |
| `output {id, seq, data}` | PC → HP | potongan PTY (teks ANSI); `seq` = total byte sesi itu |
| `detach {id}` | HP → PC | berhenti menerima output |
| `input {id, data}` | HP → PC | ketikan (≤ 64 KB), termasuk menjawab menu izin CLI (mis. `1`, `\r`) |
| `resize {id, cols, rows}` | HP → PC | opsional |
| `spawn {agent, cwd, cols, rows}` | HP → PC | hanya di folder workspace PC → `session` |
| `resume {id}` / `stop {id}` | HP → PC | lanjutkan / hentikan (oleh Buddy) |
| `agents` → `agents {agents[]}` | HP → PC → HP | hasil pindai CLI di PC |
| `lagged` | PC → HP | HP tertinggal: kirim `attach` lagi untuk snapshot baru |
| `error {message}` | PC → HP | |

Koneksi putus → HP `hello` lagi lalu `attach` (snapshot berisi isi terakhir).
Izin dari notch (PermissionRequest hook) tetap hanya di PC; dari HP izin
dijawab lewat menu CLI di terminal (`input`). Kartu izin khusus HP menyusul
bersama app Flutter.

### Aplikasi Flutter

Owner punya template Flutter sendiri — dipakai saat mulai sync Buddy ↔ HP.
Mockup (menunggu persetujuan owner, 2026-10-25):
[`mockups/jarwo-terminal/jt-mobile-dark.png`](mockups/jarwo-terminal/jt-mobile-dark.png)
dan `jt-mobile-light.png` (sumber `jt-mobile.html`) — beranda, sesi, sesi baru,
pindah agen. Semua CLI di PC tampil, bukan hanya Claude: daftar agen dan
pemakaian datang dari pindai PC.
Layar yang dibutuhkan (mengikuti screenshot app Claude/Orca mobile):

1. **Beranda** — perangkat (PC tersambung / terputus), sesi berjalan
   dengan status, tombol Sesi baru.
2. **Sesi** — tampilan terminal (xterm.dart atau render ANSI sendiri) +
   kolom kirim pesan, kartu izin di atas keyboard, tombol Stop.
3. **Ringkasan markdown** — transkrip/handoff dirender sebagai markdown agar
   nyaman dibaca di layar kecil (bukan hanya grid terminal).
4. **Pasangkan PC** — scan QR dari Buddy.
5. **Notifikasi** — minta izin / selesai / gagal saat app di latar.

### Urutan kerja remote

1. [x] Server sesi di Buddy (loopback) + buffer cincin per sesi.
2. [x] Pairing (kode + QR) + token per HP + catat login Tailscale.
3. [x] Cek/aktifkan `tailscale serve` dari dialog Remote HP.
4. [ ] App Flutter: beranda → sesi baca-saja → input → izin → notifikasi.

## Tahap PC

- [x] Mockup disetujui (2026-10-25).
- [x] UI jendela Jarwo Terminal dengan data contoh (2026-10-25; pola Jarwo
      Files: window Tauri dibuat saat dibuka, dihancurkan saat ditutup).
      Potret: `apps/jarwo-buddy/ui/design-previews/jarwo-terminal-ui/`.
- [x] ConPTY + xterm.js, tab & split (source 2026-10-25).
- [x] Pindai agen + adapter dikenal + profil runtime nvm.
- [x] Hook status dari `jarwo-hook` ke sidebar.
- [x] Pindah agen (ringkasan + transkrip penuh).
- [x] Server HP + pairing + `tailscale serve` (sisi PC).
- [ ] Validasi owner di Windows (lihat PROGRESS.md).
- [ ] App Flutter.
