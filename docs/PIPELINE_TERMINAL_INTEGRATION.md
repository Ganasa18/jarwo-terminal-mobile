# Pipeline di HP: yang dibutuhkan di Jarwo Terminal (PC)

Status per 2026-12-02. Sisi mobile sudah jadi (branch `feature/mobile-monitoring`).
Sisi PC (`<repo jarwo-terminal>`) belum. Sampai PC mengiklankan capability
di bawah, tab Pipeline di HP menampilkan "PC belum mendukung Pipeline dari HP".
Data demo bisa dicoba tanpa PC:

```
fvm flutter run --dart-define=JARWO_PIPELINE_DEMO=true
```

Daftar tugas PC dan skenario uji end-to-end:
`<repo jarwo-terminal>/docs/superpowers/plans/2026-12-02-pipeline-mobile-terminal-tasks.md`.
Cek protokol ke PC asli tanpa HP: `fvm dart run tool/pipeline_live_check.dart <wss-url> <kode> [root]`.

Engine, gate, agen, dan file tetap di PC. HP hanya membaca dan mengirim
keputusan pemilik. Semua aturan tetap ditegakkan PC; aturan di HP hanya
petunjuk tampilan (`PipelineSnapshot.moveBlock`, `AgentSettings.problem`).

## 1. Capability di frame `sessions`

Tambahkan ke array `capabilities` di `remote.rs` (baris ±228). HP mengaktifkan
tiap bagian hanya bila capability-nya ada.

| Capability | Yang dibuka di HP |
|---|---|
| `pipeline_read_v1` | Tab Pipeline, Beranda "Perlu keputusan", Ringkasan, dokumen, galeri UI |
| `spec_v1` | Blueprint baru, jawab pertanyaan interview |
| `pipeline_review_v1` | Setujui / revisi / tolak, voting AI, lewati UI, ganti desain, minta desain |
| `pipeline_control_v1` | Issue Generator, tambah/pindah tugas, orchestrator, pengaturan agen |

## 2. Modul baru: `terminal/remote_pipeline.rs`

Di-route dari `remote::handle` seperti `remote_handoff`. Semua lewat
`spawn_blocking`, dan `root` divalidasi dengan `project_files::workspace_root`.

**Wajib:** setiap balasan, termasuk error, membawa `request_id`. Helper
`blocking` di `remote.rs` sekarang membuat `{"type":"error","message":…}` tanpa
`request_id`. Akibatnya HP hanya melihat error global, lalu request-nya
timeout. Untuk aksi, HP menganggap timeout sebagai "hasil belum diketahui".

### 2a. Baca

| RPC | Param | Isi | Balasan |
|---|---|---|---|
| `pipeline_list` | `root` | `spec::list` + ringkasan `pipeline.json` + pertanyaan yang menunggu | `{blueprints:[…], questions:[…]}` |
| `pipeline_open` | `root, name` | `pipeline::open` + `spec::open` | isi `pipeline::open` + `revision` + `spec` |
| `pipeline_document` | `root, name, file` | `spec::doc` (hanya `.md` di folder blueprint) | `{text}` |
| `pipeline_ui_manifest` | `root, name` | layar desain yang ditautkan, dirender ke PNG | `{design, version, screens:[{name, path, width, height, flows:["A1"]}], drawing}` — dengan `partial: true` PC langsung menjawab; selama `drawing` benar, layar yang belum jadi punya `path` kosong dan HP bertanya lagi tiap 2 detik |
| `pipeline_subscribe` / `pipeline_unsubscribe` | `root, name` | daftarkan koneksi untuk event blueprint ini | `{}` |
| `pipeline_action_status` | `operation_id` | hasil aksi yang balasannya hilang | `{status: done\|failed\|unknown, message?, …payload open}` |

Bentuk baris `blueprints[]` (dibaca `BlueprintSummary.fromJson`):

```json
{ "name": "billing-v2", "stage": "selesai", "platform": "mobile", "docs": 4,
  "updated_ms": 1764660000000, "question": false,
  "pipeline": { "prd": "disetujui", "alur": "disetujui", "ui": "seri",
    "cards_total": 21, "cards_done": 12, "cards_blocked": 1, "cards_active": 2,
    "votes_in": 2, "reviewers": 2, "orchestrator_running": true, "issue_running": false } }
```

`questions[]` adalah event `tanya_pengguna` apa adanya, yaitu isi
`PENDING[*].question` yang `root`-nya sama: `id, root, blueprint (slug),
name, session, question, topic, options[{teks, keterangan, disarankan}],
number, total, at`.

PNG dari `pipeline_ui_manifest` harus bisa diambil lewat RPC `image` yang
sudah ada. Tambahkan folder render-nya ke allowlist
`remote_transcript::image`. Bisa memakai ulang renderer `tampilkan_desain` /
`design_review`. `flows` adalah kode alur (`A1`…) yang dicakup layar itu;
kalau belum ada pemetaannya, kirim `[]` (HP lalu menampilkan cakupan sebagai
belum tercakup).

### 2b. Aksi (petakan ke perintah `flow_*` / `spec_*` di `commands.rs`)

Setiap aksi membawa `root`, `name`, `operation_id`, dan, bila HP sudah punya
data, `expected_revision`. Balasan sukses berisi payload yang sama dengan
`pipeline_open`, supaya HP langsung memperbarui layar.

| RPC dari HP | Param tambahan | Fungsi PC |
|---|---|---|
| `spec_create` | `description, platform, agent` | **baru:** jalankan sesi `agent` di `root` → `spec::create_for_platform(…, session, platform)` → ketik prompt kickoff |
| `spec_answer` | `id, answer` | `spec::answer(id, answer)`; cek dulu `id` milik `root`/`name` |
| `pipeline_review_start` | `stage, mode (ai\|manusia), agents[], target?` | `pipeline::review_start` |
| `pipeline_review_decide` | `stage, verdict (setuju\|revisi\|tolak), notes, round` | `pipeline::review_decide`; tolak bila `round` ≠ `review.round` |
| `pipeline_review_skip` | `stage:"ui"` | `pipeline::review_skip` |
| `pipeline_revise` | `stage, notes`, lalu `session` **atau** `agent` | `pipeline::revise`; bila `agent`, jalankan sesi baru dulu |
| `pipeline_ui_link` | `target` | `pipeline::link_design` |
| `pipeline_design_ui` | `target, platform`, lalu `session` **atau** `agent` | `pipeline::design_ui`; bila `agent`, jalankan sesi baru dulu |
| `pipeline_issues_start` | `agent` | `pipeline::issues_start` |
| `pipeline_card_add` | `issue{judul, deskripsi, kriteria[], prioritas, tergantung[]}` | `pipeline::card_add` |
| `pipeline_card_move` | `id, status` | `pipeline::card_move` |
| `pipeline_orchestrate` | `run`, plus `agent, parallel` bila `run=true` | `pipeline::orchestrate` |
| `pipeline_settings_save` | `settings{reviewers{prd,alur,ui}, generator, worker, parallel}` | `pipeline::settings_save` |

Catatan:
- **Prompt kickoff blueprint baru** sekarang ada di UI desktop
  (`ui/src/terminal/spec-view.ts`, fungsi `kickoff()`). Pindahkan ke Rust,
  misalnya `spec::kickoff(name, desc, dir, platform)`, supaya desktop dan HP
  mengirim teks yang sama. Validasi desktop (nama 1–80 karakter, deskripsi
  ≥ 20, platform wajib) sudah diterapkan juga di HP.
- HP mengirim `agent` untuk "Sesi baru · Claude" dan `session` untuk sesi yang
  sedang berjalan di workspace itu. Bila memang ditolak, pesan error PC
  ditampilkan apa adanya.

## 3. Idempotensi dan `revision`

- **`operation_id`**: simpan hasil per `operation_id` (LRU ±500 entri,
  ≥ 24 jam). Kalau `operation_id` yang sama datang lagi, kembalikan hasil
  tersimpan tanpa menjalankan ulang. Kalau HP kehilangan koneksi setelah
  mengirim, HP mencatat aksi sebagai "hasil belum diketahui", lalu saat
  tersambung lagi menanyakan `pipeline_action_status`. HP tidak pernah
  mengirim ulang aksi secara otomatis.
- **`revision`**: penghitung yang naik setiap `pipeline::edit` berhasil dan
  setiap perubahan `spec.json`. Bisa disimpan di `pipeline.json`, atau
  `mtime + hash`. Kirim di `pipeline_open` dan semua balasan aksi. Bila
  `expected_revision` < revision sekarang **dan** aksinya bergantung pada
  keadaan (decide, move, settings), tolak dengan pesan seperti
  "Data berubah di PC. Muat ulang lalu coba lagi." HP lalu memuat ulang
  otomatis.

## 4. Event push

Kirim ke koneksi HP yang sudah terautentikasi:

| Event | Kapan | Isi |
|---|---|---|
| `pipeline_changed` | setelah setiap `edit` / `save_state` (oleh pemilik, agen, orchestrator, reviewer) | `{type, root, name, revision}` |
| `spec_question` | saat `tanya_pengguna` masuk `PENDING` | `{type, root, name, id}` |
| `spec_question_done` | saat dijawab, dari desktop atau HP, atau saat habis 30 menit | `{type, root, name, id}` |

HP mengirim event ini ke `PipelineCubit` (`TerminalCubit.pipelineEvents`).
HP tidak membaca isinya; HP hanya mengambil ulang `pipeline_list` /
`pipeline_open` setelah jeda 300 ms. Event juga bisa dikirim ke semua
koneksi, tidak hanya pelanggan, karena daftar blueprint dan Beranda ikut
berubah. Setelah `lagged`, cukup kirim `pipeline_changed` tanpa `name`.

## 5. Keamanan

- Hanya untuk perangkat yang sudah dipasangkan dan terautentikasi (sama
  dengan RPC lain).
- `root` harus workspace yang terdaftar. `file` hanya nama `.md` di folder
  blueprint (tolak `..`, path absolut).
- Catat aksi dari HP di log pipeline, misalnya "dari HP: setujui UI", supaya
  pemilik di desktop tahu asalnya.

## 6. Tes di PC

- `pipeline_open` lewat remote = `flow_open` desktop + `revision` + `spec`.
- `operation_id` ganda menjalankan aksi sekali saja.
- `round` / `expected_revision` lama ditolak.
- Error selalu membawa `request_id`.
- `spec_answer` dengan `id` milik root lain ditolak.
- Event `pipeline_changed` terkirim setelah agen memanggil `review_kirim`,
  `kanban_lapor`, dan `issue_tulis`.

## 7. Sudah di HP (2026-12-20)

- **Notifikasi Android** saat app di background: pertanyaan interview baru
  (event `spec_question`) dan review yang seri. Setiap pertanyaan atau
  review seri memberi notifikasi satu kali, dan notifikasinya hilang setelah
  dijawab. Mengetuk notifikasi membuka blueprint-nya. Logikanya ada di
  `lib/domain/pipeline_alerts.dart`, dan tag notifikasinya `pipeline:<nama>`.
- **Gambar diagram alur** (`pipeline_diagram`, capability
  `pipeline_diagram_v1`): PC mengirim bentuk dan garis dari
  `.jarwo/diagrams/spec <blueprint> - <alur>.diag`. HP menggambarnya sendiri,
  dan bisa di-zoom serta digeser. Diagram milik blueprint lain ditolak PC.
- **Arsipkan blueprint** (`pipeline_archive`) dan **kosongkan Kanban**
  (`pipeline_cards_clear`), capability `pipeline_manage_v1`, ada di menu ⋮
  halaman blueprint. Keduanya selalu minta konfirmasi. PC menolak selama
  review, orchestrator, atau tugas masih berjalan. Arsip memindahkan
  blueprint ke arsip PC, bukan menghapusnya, dan mengembalikannya hanya
  bisa dari PC.

## File mobile terkait

- `lib/domain/pipeline.dart`, `lib/domain/pipeline_steps.dart`: model dan 6 tahap
- `lib/domain/flow_diagram.dart`, `lib/modules/pipeline/views/flow_diagram_page.dart`: diagram alur
- `lib/domain/pipeline_alerts.dart`: notifikasi Pipeline
- `lib/infrastructure/pipeline_api.dart`: RPC remote dan capability
- `lib/infrastructure/pipeline_demo.dart`: data demo
- `lib/modules/pipeline/controllers/pipeline_cubit.dart`: status, aksi sekali kirim, `operation_id`
- `lib/modules/home/views/`: tab Beranda/Sesi/Pipeline
- `lib/modules/pipeline/views/`: semua layar Pipeline
- `lib/routes/app_routes.dart`: rute layar penuh
- `test/pipeline_test.dart`, `test/pipeline_screens_test.dart`
