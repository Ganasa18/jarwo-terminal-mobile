# Jarwo Terminal Mobile — progres

## 2026-12-22 — Pratinjau QA di chat dan Pipeline

Chat memakai qa_chat_v1. Selama running, HP meminta screen setiap dua detik
saat halaman aktif. Tombol waktu kegagalan hanya tampil setelah video tersedia.
Pipeline memakai pipeline_qa_media_v1 dengan root, name, card, kind, offset
dan tester untuk layar atau recording dari daftar kartu untuk video.
Balasan berisi kind, offset, size (total byte), data (base64). Video diambil
saat diputar. PC lama tetap menampilkan jumlah rekaman. UI mendukung EN dan ID.

## 2026-12-22 — Review dan pemulihan dari chat

PC menyediakan `turn_review_v1` untuk sesi Codex biasa. Kartu mengikuti
perubahan yang tercatat dalam event FileChange yang berhasil. Tab Workspace
memuat Git secara terpisah. Komentar masuk ke draf. Penanda tinjauan per
giliran disimpan di HP dan tidak mengubah file.

Checkpoint teks lokal dibuat di memori PC sebelum pengiriman dari HP atau
ketika HP melihat giliran baru sebelum edit pertama. Riwayat lama, file tanpa
checkpoint yang cocok, dan edit di luar folder sesi tidak dapat dipulihkan.
Mengakhiri proses desktop menghapus checkpoint. Pemulihan membutuhkan
konfirmasi eksplisit dan pengecekan ulang isi seluruh pilihan di PC. Jika ada
edit lebih baru, bandingkan perubahan dan keluarkan file tersebut dari pilihan.

Uji Flutter ada di `test/turn_review_test.dart`. Uji PC ada di
`apps/jarwo-terminal/src/routes/ws/review/turns/tests.rs`.

## 2026-12-21 — Uji mandiri dari chat v1

Repo Flutter ada di `D:\Dev\Orange Pi\jarwo-terminal-mobile`. Pendamping PC ada di
`D:\Dev\Rust\jarwo-terminal`, modul `apps/jarwo-terminal/src/domains/qa/standalone.rs`.
Desain acuan ada di `design/mockup-mobile-qa/uji-mandiri-{chat,hasil}.png` di repo PC.

Pada koneksi `qa_chat_v1`, kartu mengikuti `qa_changed` dan memuat ulang `qa_runs`
saat tersambung kembali. Kartu dicocokkan dengan sesi induk dan ID pengujian,
termasuk saat hasil MCP dibungkus Codex. Halaman pantau mengambil layar terakhir
yang diamati penguji setiap dua detik. Pengguna bisa menghentikan uji lewat `qa_cancel`.

Rekaman MP4 diambil lewat `qa_media` saat diputar, maksimal 128 MiB. Pemutar
`video_player` 2.10.0 mendukung penanda waktu kegagalan. Tombol kirim temuan
menambahkan laporan ke draf chat. Pengguna tetap menentukan kapan mengirimnya.
Tes terarah ada di `test/qa_feed_test.dart`. Uji perangkat memerlukan PC dengan
Docker dan image QA siap, aplikasi target berjalan, serta HP yang dipasangkan.

## 2026-11-01: kartu desain tidak muncul pada uji pertama Codex

Uji nyata pertama: Codex memanggil `tampilkan_desain` dan Buddy merender
2 PNG, tetapi kartu tidak tampil di HP. Ada dua penyebab:
- **Code mode Codex:** panggilan MCP dibungkus skrip (`exec`: `await
  tools.mcp__jarwo_desain__tampilkan_desain(…)`), jadi nama alatnya bukan
  `tampilkan_desain`. Mobile `isDesignTool` sekarang juga mengenali input
  yang menyebut `tampilkan_desain` dan hasil yang memuat `[design:id]`.
  Ditambah tes.
- **Sesi kosong:** Codex tidak meneruskan `JARWO_TERMINAL_SESSION` ke server
  MCP, sehingga set tersimpan dengan `session: ""` dan tersaring di HP.
  Buddy (diedit langsung di P:) sekarang:
  - mencari sesi aktif berdasarkan folder kerja (`design_tool.rs`
    `session_in`);
  - menyertakan set tanpa sesi yang folder proyeknya cocok saat menjawab
    RPC `designs` (`design_review.rs` `list`, helper `norm`).
  `cargo check` lolos dan tes `design_review` 3 lulus. Backup ada di
  scratchpad `buddy-backup/session-fallback`.

## 2026-11-01: sync menimpa kerja Buddy di D:, disiapkan pemulihan

- `sync-windows.ps1` (sekitar 20:40) menyalin P: (versi 31 Okt 18:50) ke
  `<salinan lokal Buddy>`. Akibatnya kerja Codex (`remote_permissions.rs`,
  `remote_review.rs`, perubahan `remote.rs`/`sessions.rs`/`agent_hooks`) dan
  fitur `tampilkan_desain` hilang dari D:. P: juga tidak pernah memilikinya.
- Sumber pemulihan: paket Codex di `.checks/buddy-monitoring` (basisnya cocok
  persis dengan P:), ditambah edit Claude dari transkrip.
- Hasilnya disusun di staging scratchpad `restore\apps`, dengan 10 file
  berbeda dari P:. Buddy: `cargo check` lolos, tes `remote_` 14 lulus,
  `design_review` 2 lulus. jarwo-hook: 31 tes lulus.
- Penyalinan ke P: memakai `restore\apply-to-P.ps1` (dengan backup otomatis),
  dijalankan owner. Penimpaan langsung oleh agen ditolak pengaman.
- Pelajaran: Buddy wajib diedit di P:, bukan di salinan D:, karena sync
  selalu menimpa D:.
- **Selesai:** owner menjalankan `apply-to-P.ps1` (P: terverifikasi sama
  dengan staging), sync ulang (jarwo-hook.exe 22:49), lalu mendaftarkan
  `jarwo-desain` di Codex dan Claude. `tools/list` dari jarwo-hook
  mengembalikan `tampilkan_desain`, `daftar_halaman`, `lihat_halaman` dan
  `info_elemen`.

## 2026-11-01: `session_page.dart` dipecah (1035 → 738 baris)

Aturan ProtoCoGent (batas keras 1000 baris). Perilaku tidak berubah.
- `session_chrome.dart`: app bar sesi, dialog "masih menunggu jawaban" dan
  "Hentikan sesi?", `QueuedRow`, `AskHint`.
- `phone_images.dart`: pemilih gambar Android (channel, batas 10 MB).
- `session_document.dart`: tampilan Ringkasan/File.
Analyze bersih. Semua tes lulus kecuali `menu_card_preview_test`, yang sudah
gagal sebelumnya karena path scratchpad lama.

## 2026-11-01: rancangan desain sebagai PNG di chat (`tampilkan_desain`)

Implementasi rancangan di atas (pratinjau `design-review.png` disetujui owner).

- **jarwo-hook `mcp-design`:** alat baru `tampilkan_desain` (judul, jenis
  rancangan|hasil, layar[] berisi file .html/.png, lebar, tema
  gelap|terang|keduanya, catatan). Instruksi server meminta agen menampilkan
  rancangan sebelum mengimplementasikan UI, lalu hasilnya setelah selesai.
  31 tes lulus.
- **Buddy `design_review.rs`:** merender halaman lewat Edge headless atau
  menyalin PNG, lalu menyimpan ke `<proyek>/.jarwo/design/<id>/` beserta
  `design.json`. Versi (v1, v2…) dihitung per judul. Buddy mengirim event
  `design`, RPC `designs` (capability) dan notifikasi "Rancangan … siap
  ditinjau". Balasan ke agen memuat `[design:id]` dan meminta agen menunggu
  owner. `cargo check` dan tes lulus.
- **Mobile:** kartu desain di chat (`design_card.dart`, `design_feed.dart`)
  dengan thumbnail per layar, status "menunggu review/ditanggapi", viewer
  layar penuh (geser, zoom, toggle Gelap/Terang). **Setujui** hanya mengisi
  composer; owner tetap menekan kirim. **Minta revisi** membuka sheet, lalu
  pesan revisi dikirim lewat jalur kirim biasa. `ChatView` mendapat hook
  `special`. Tes `test/design_test.dart`.
- **Catatan:** perubahan Buddy/hook ada di salinan `<salinan lokal Buddy>`; P:
  (Orange Pi) offline. Gabungkan ke P: sebelum menjalankan
  `sync-windows.ps1`, karena skrip itu bisa menimpa D:.

## 2026-11-01: kebutuhan validasi desain PNG lintas model

**Permintaan owner:** setiap pekerjaan UI harus menyajikan rancangan visual
sebagai galeri PNG per layar untuk divalidasi dari HP. Dokumen atau daftar path
file saja tidak cukup. Contoh yang dikirim menunjukkan bentuk penyajian;
gaya visual tetap mengikuti desain existing masing-masing proyek.

Rancangan arsitektur yang direkomendasikan:

1. Agen membuat rancangan UI; HTML biasa boleh menjadi bahan render.
2. Jarwo Buddy di PC merender PNG per layar.
3. Mobile menampilkan galeri dengan tindakan Setujui / Minta revisi.
4. Buddy menyimpan status persetujuan dan memeriksanya sebelum tahap
   implementasi melalui integrasi masing-masing CLI.
5. Setelah implementasi, screenshot hasil ditampilkan untuk dibandingkan
   dengan rancangan yang disetujui.

Aturan utama ditempatkan di Jarwo Buddy pada PC agar konsisten lintas model
dan perangkat; HP menjadi tempat review. Instruksi/skill model mendukung
proses tersebut, tetapi belum menjamin kepatuhan tanpa pemeriksaan pada
sesi yang dikelola Jarwo. Rancangan ini belum menjadi jaminan penguncian
untuk semua CLI atau pekerjaan yang dijalankan di luar Jarwo.

**Sudah diperiksa:** source Buddy memiliki alat desain `daftar_halaman`,
`lihat_halaman`, dan `info_elemen`, renderer screenshot Edge/Chrome headless,
serta penyimpanan hasil tangkapan. Preferensi galeri PNG sudah dicatat di
`.ui-craft/brief.md`.

**Belum diimplementasikan:** kebijakan desain wajib lintas proyek/model,
galeri persetujuan mobile, status/versioning persetujuan rancangan,
pemeriksaan sebelum implementasi pada masing-masing CLI, serta alur
perbandingan PNG rancangan dan hasil. Belum ada perubahan kode, build,
atau pengujian fitur baru untuk kebutuhan ini; langkah berikutnya adalah
merinci rancangan integrasi dan batas dukungan tiap CLI sebelum implementasi.

## 2026-11-01: monitoring, approval hook, dan review hasil

Rancangan disetujui owner; desain dan flow existing dipertahankan. Tidak ada
perubahan tema, font, navigasi utama, pairing, sesi baru, atau layout composer.

- Approval PC diteruskan sebagai data terstruktur ke mobile. Kartu Percakapan,
  tombol beranda dan aksi notifikasi memakai satu jalur jawaban di TerminalCubit,
  terikat ke sesi dan ID hook. Jawaban harus dikonfirmasi PC, tidak diantre atau
  dikirim ulang saat reconnect. Menu CLI/Terminal menjadi fallback server lama.
- Memperbaiki penyebab pilihan approval tidak muncul di chat: sebelumnya hook
  hanya dikirim ke notch dan jendela terminal PC. Mobile hanya membaca menu TUI,
  padahal hook bisa menahan pertanyaan sebelum menu itu tampil di terminal.
- PC/HP berbagi pipe jawaban sekali pakai; ACK idempotent dan pemeriksaan
  decline atomik mencegah kartu HP yang terlihat dibatalkan oleh race notch.
  Kedaluwarsa tetap kembali ke terminal. Metadata hook dibatasi ukurannya;
  permintaan Write menampilkan path, bukan seluruh isi file.
- Notifikasi Android mendukung izin, pertanyaan, selesai dan error. Hook Stop
  mengirim event selesai giliran tanpa mengubah status idle existing. Event dan
  ID permintaan dideduplikasi; reconnect memakai baseline dan broadcast lagged
  memulihkan daftar izin. Notifikasi izin memiliki Izinkan/Tolak/Buka.
- Aksi Android memakai nonce acak sekali pakai agar Intent eksternal tidak
  dapat meniru klik approval. Cold start/koneksi belum siap/nonce hilang membuka
  sesi untuk ditinjau. Tidak ada jawaban otomatis setelah autentikasi ulang.
- Menu Ringkasan menampilkan todo dari payload TodoWrite/update_plan asli.
  Menu File menampilkan working tree dan detail diff dengan renderer existing,
  termasuk file baru, metadata rename, biner dan penanda hasil terpotong.
  Pembacaan file dibatasi folder sesi dan 256 KiB, Git punya batas waktu.
- Minta ubah/Oke, lanjut mengisi composer existing, mempertahankan draft dan
  menunggu tombol Kirim. Screenshot yang gagal dimuat dapat dicoba lagi.
- Source Buddy diperbarui di `<salinan lokal Buddy>`; backup file
  PC sebelum perubahan ada di `.checks/buddy-monitoring/backup`. Kontrak dan
  batas integrasi: `docs/REMOTE_MONITORING_PROTOCOL.md`.

Verifikasi native: 12 tes core Rust lulus pada harness yang memakai modul review,
metadata dan kode pipe produksi; `cargo check --offline --tests` Buddy lulus
dengan warning lama di luar perubahan. Tiga file Kotlin Android berhasil
dikompilasi langsung memakai SDK Android/Flutter dan dependency terpasang;
tes nonce memastikan identitas tepat, sekali pakai, serta invalidasi saat clear.
Ini pemeriksaan source, bukan build APK atau uji perangkat.

Verifikasi mobile terakhir: **55 tes core Flutter lulus**, mencakup regresi
chat/kode/terminal, approval hook, event, reconnect, todo/diff/draft dan retry
gambar. Analyzer in-process terhadap `lib` dan `test` masing-masing melaporkan
**0 findings**. Fixture WebSocket ditutup dengan aman saat peer menutup sink,
agar balasan fixture yang sudah tidak relevan tidak menggagalkan tes teardown.
Screenshot generator existing yang menulis ke scratch lama dikecualikan.

**Belum dijalankan:** build APK/release Buddy, restart Buddy, pemasangan HP,
dan uji end-to-end di perangkat. Owner tetap menjalankan build sendiri.
Fitur baru perlu pembaruan mobile dan Buddy agar aktif; `AskUserQuestion`
tetap lewat jalur pertanyaan PC/Terminal existing, dan dukungan latar iOS
tidak ditambah.

## 2026-10-26: input TUI langsung dan pemilih model Codex

- Tab Terminal tidak lagi menampilkan composer chat atau kartu menu hasil pembacaan layar. `TerminalView` menerima keyboard layar langsung; hanya baris Esc, Tab, panah, Ctrl C, Shift Tab, dan Enter yang tetap berada di bawah terminal.
- Tombol model di Percakapan mengetik `/model` sebagai urutan tombol, bukan bracketed paste. Buddy menambahkan capability `keys` dan menahan writer PTY selama urutan tombol agar slash command, navigasi, dan Enter tidak bergabung atau diselingi input remote lain.
- Buddy lama tanpa capability `keys` tetap memakai fallback urutan input per tombol dari HP.
- Target sentuh tombol terminal dinaikkan menjadi minimal 44 × 44.
- `dart format` dan `rustfmt --check` selesai. Sesuai arahan owner, build tidak dijalankan. Tes Dart tidak dijalankan karena cache dependency aktif kehilangan `bloc 8.1.4`, `xterm 4.0.0`, dan `flutter_lints 6.0.0`; owner akan memulihkan dependency dan menjalankan build sendiri.

## 2026-10-25

Lokasi pengerjaan: `<repo mobile>`.
Base platform disalin dari `<template Flutter owner>`.
Dokumen sumber: `<dokumen Buddy di Orange Pi>`.

**Status: implementasi awal sudah ditulis, belum tervalidasi sebagai app yang berjalan. Belum selesai dan belum dipasang ke HP.**

**Arahan terbaru owner:** perbaiki source Buddy dan mobile, tetapi jangan menjalankan build; owner akan membangun sendiri.

### Yang sudah dikerjakan

- Menyalin base Android, iOS, dan web dari template; tidak membawa riwayat Git, cache build, environment assets, signing key, atau layar login contoh.
- Menyalin brief PC/mobile dan mockup dark/light yang disetujui ke `docs/buddy/`; logo ada di `assets/brand/`.
- Menulis rencana implementasi di `docs/IMPLEMENTATION_PLAN.md` dan batasan desain di `.ui-craft/brief.md`.
- Menulis model sesi, agen, workspace, serta validasi QR Buddy, kode 8 digit dan URL. Remote memakai `wss`; `ws` hanya untuk loopback fixture.
- Menulis penyimpanan token menggunakan `flutter_secure_storage`, koneksi WebSocket, pairing/hello, reconnect, attach/detach, snapshot/output, deduplikasi sequence, pemulihan `lagged`, dan batas input 64 KB berdasarkan UTF-8. Input tidak diantrekan untuk dikirim ulang saat reconnect.
- Menulis UI beranda, pairing QR/manual, sheet sesi baru, terminal ANSI dengan xterm, tombol khusus, input, stop/resume, serta sheet handoff dan tab Ringkasan/File yang dibatasi kemampuan server.
- Daftar agen dan workspace berasal dari PC. App tidak mengirim resize PTY otomatis. Izin dijawab pengguna melalui menu CLI; tidak ada auto-approve atau pemetaan jawaban izin yang ditebak.
- Menyesuaikan identitas Android/iOS menjadi `id.jarwo.terminal`, mempertahankan flavor Android dev/staging/prod, menambahkan izin kamera, dan menonaktifkan Android backup/cleartext. Bypass sertifikat TLS dari entrypoint template tidak dibawa.
- Memisahkan interface credential ke domain dan Cubit koneksi memakai `bloc`, agar pemeriksaan protokol dapat berjalan tanpa UI Flutter.
- Menulis `test/protocol_test.dart` serta pemeriksaan alternatif `tool/protocol_check.dart` dan `tool/analyze_in_process.dart`.

### Bukti verifikasi dan hambatan

- Formatter Dart berhasil dijalankan pada 14 file dengan exit code 0 sebelum refactor terakhir. Ada peringatan resolusi `flutter_lints` karena dependency proyek penuh belum terpasang. Formatter perlu dijalankan kembali setelah perubahan terakhir.
- `pub get` proyek penuh gagal karena akses jaringan pub.dev dibatasi. `xterm`, `mobile_scanner`, dan `flutter_markdown_plus` belum tersedia di cache yang diperiksa; `pubspec.lock` proyek penuh belum terbentuk.
- SDK Flutter asli `<SDK Flutter lokal>` tidak bisa menulis cache dari sandbox. Salinan SDK untuk pemeriksaan dibuat di workspace `.tools/flutter-sdk`; direktori percobaan `.tools/flutter` juga ada di luar repo mobile.
- Harness sementara `.checks/core` berhasil menyelesaikan dependency dari cache offline dan membentuk package config, tetapi perintah berakhir gagal ketika mencoba menulis `D:\.pub-cache\active_roots` yang berada di luar area tulis.
- `dart analyze` biasa gagal membuat proses analysis server (`Access is denied`). `flutter test --no-pub` gagal menjalankan `vswhere.exe` dari sandbox. Ini belum menjadi bukti bahwa source bebas error.
- Percobaan awal runner protokol gagal karena flag VM `--suppress-analytics` tidak berlaku untuk eksekusi file; perintah diperbaiki, tetapi turn dihentikan saat menjalankan runner protokol/analyzer alternatif. Hasil akhir kedua pemeriksaan itu belum dikonfirmasi.
- Belum ada hasil tes protokol/UI yang dinyatakan lulus, build APK, screenshot hasil render, uji perangkat nyata, atau uji Tailscale lewat jaringan seluler.

### Yang belum selesai

1. Memasang dependency proyek penuh, menjalankan formatter/analyzer, memperbaiki temuan dan memastikan kompilasi UI/API package benar.
2. Menjalankan tes koneksi terhadap WebSocket fixture dan widget tests; memeriksa race pairing/reconnect, pencabutan token, snapshot, spawn dan pesan pertama.
3. Menyiapkan perubahan server PC untuk capability negotiation, request correlation (`request_id`), usage, summary, files, dan handoff. **Patch PC belum dibuat dan source PC belum diubah.** Source `remote.rs` yang dibaca belum mengiklankan capabilities; fitur tambahan mobile belum dapat dipakai dengan server tersebut.
4. Kartu jawaban izin langsung melalui hook belum dibangun. Saat ini UI mengarahkan pengguna menjawab menu CLI di terminal.
5. Menentukan strategi notifikasi latar bersama owner. Pertanyaan sudah diajukan; belum ada keputusan yang diterima. Belum ada layanan foreground Android atau jaminan notifikasi ketika app ditangguhkan.
6. Membuat README/runbook, log pengujian, dan menginisialisasi repo Git terpisah; folder proyek saat catatan ini dibuat belum mempunyai `.git`.
7. Memeriksa perangkat ADB owner, membangun APK debug Flutter, lalu memasangnya setelah build dan pemeriksaan berhasil. Owner sudah mengizinkan pemasangan lewat ADB.
8. Menguji alur pair → beranda → attach → input → spawn → stop → resume pada Buddy Windows dan HP, termasuk perpindahan Wi-Fi/seluler.
9. Menyalin catatan ke `<dokumen Buddy di Orange Pi>` ketika lokasi itu bisa ditulis. Saat ini hanya salinan lokal `docs/buddy/` yang dapat diedit dalam sandbox; dokumen bersama belum diperbarui.

### Kelanjutan

Mulai dari verifikasi yang belum terkonfirmasi dan inventaris perangkat ADB. Jangan mengklaim mobile selesai, APK berhasil dibuat, fitur ekstensi PC aktif, atau app sudah terpasang sebelum ada bukti perintah dan pengujian.

### Pembaruan setelah permintaan pemasangan ADB

- `adb devices -l` berhasil, exit code 0. Perangkat owner terhubung dan authorized: model `CPH2651`, serial `UK6HIBOZ45CMUC8D`.
- Repo Git lokal telah diinisialisasi dengan branch `main`. Belum ada commit atau remote Git yang dibuat.
- Runner `tool/protocol_check.dart` terhadap kode koneksi produksi mencetak 11 assertion `PASS`: URL remote insecure ditolak, QR Buddy, token pairing tersimpan, snapshot attach, carriage return input, batas UTF-8, output duplikat, pemulihan lagged, reconnect tanpa replay input, tidak ada resize otomatis, dan token dicabut. **Proses runner tetap hidup setelah cleanup, sehingga exit sukses belum diperoleh; investigasi teardown/koneksi yang tertinggal masih diperlukan.**
- Analyzer in-process pada **salinan core di `.checks/core/lib`** selesai dengan exit code 0 dan `0 analyzer findings`. Ini pemeriksaan terbatas pada snapshot harness, bukan analyzer penuh terhadap source UI/proyek terbaru.
- Percobaan `flutter build apk --debug --flavor dev --no-pub` melalui SDK workspace gagal, exit code 1: sandbox menolak eksekusi `C:\Program Files\Android\Android Studio\jbr\bin\java -version` (`Access is denied`).
- Dependency penuh juga masih terhambat akses pub.dev. APK belum dibuat dan **belum ada pemasangan ke HP**. Setelah dependency dan build berhasil, lanjutkan pemasangan APK debug ke perangkat authorized di atas; izin owner sudah ada dan tidak perlu diminta ulang.
- `.checks/` telah ditambahkan ke `.gitignore` sebagai harness sementara.

### Lanjutan — core dan build release

- Bug teardown WebSocket ditemukan melalui pelacakan timer: membatalkan stream sebelum handshake penutup menyisakan timer ping. Penutupan sekarang tetap membaca sampai handshake selesai dan menonaktifkan ping. Runner protokol selesai dengan exit code 0.
- Operasi credential diserialkan agar penulisan token yang lambat tidak menimpa tindakan Lupakan/pairing baru. Callback koneksi lama diperiksa terhadap generation koneksi.
- `dart test test/protocol_test.dart` langsung berhasil: **10 tes core lulus**, mencakup race credential, QR/URL, pairing, snapshot, UTF-8/input, reconnect, revocation, sequence gap, filter agen dan RPC correlation/error. Tidak dibuat widget tests atau tes seluruh UI, sesuai owner.
- Dependency Dart sudah terselesaikan dan `pubspec.lock` terbentuk. Package yang tidak tersedia di cache diambil dari pub.dev lewat browser connector; checksum archive pub.dev diverifikasi sebelum ekstraksi.
- Formatter berhasil. Analyzer in-process terhadap source `lib/` terbaru melaporkan **0 findings**. Konflik nama `TerminalState` dari xterm sudah diperbaiki. Ini bukan klaim perintah `flutter analyze` standar berhasil di sandbox.
- Kompilasi Flutter product kernel berhasil dan `gen_snapshot` arm64 release berhasil, exit code 0. Bundel aset dan registrasi plugin dibuat melalui tooling resmi Flutter; shader dikompilasi dengan `impellerc`.
- Menyesuaikan versi plugin Kotlin/Android lintas subproject, menetapkan CMake 3.22.1 yang terpasang dan minimum Android API 24 sesuai Flutter 3.38.5; izin lokasi/storage sisa template dihapus, launcher memakai logo Jarwo, terminal light memakai palet terang.
- Karena Dart tidak dapat membuat subprocess di sandbox, packaging memakai Gradle langsung terhadap output compiler Flutter resmi. Cache Gradle diletakkan di workspace; dependency Android tambahan diambil dari repositori Google Maven/Maven Central ke mirror lokal sementara `.checks/maven`.
- Packaging dan signing release masih berlangsung saat catatan ini ditulis. Belum ada klaim APK tersedia sebelum build berhasil dan artifact diverifikasi.
- Source PC tidak disentuh. Pekerjaan patch PC dibatalkan dari cakupan atas arahan owner; fitur tambahan tetap memeriksa capabilities server.

### Build release berhasil (2026-10-25, di luar sandbox)

- `flutter pub get` berhasil. `flutter analyze`: 20 temuan level **info** saja (gaya `curly_braces`, lint di `tool/`), tanpa error/warning.
- `flutter test test/protocol_test.dart`: **10 tes core lulus**.
- `flutter build apk --release --flavor prod`: berhasil → `build/app/outputs/flutter-apk/app-prod-release.apk` (65.4 MB, universal arm64-v8a/armeabi-v7a/x86_64).
- Verifikasi: `id.jarwo.terminal` v0.1.0 (code 1), minSdk 24, target 36; izin INTERNET, CAMERA, ACCESS_NETWORK_STATE. SHA-256 `ceb61ea6f657461ffaa08811501b16027847fddb35f4b4983c90a1860410f315`.
- **Signing memakai debug keystore** (belum ada `android/key.properties`). Cukup untuk uji manual; untuk distribusi perlu keystore release sendiri. APK yang ditandatangani kunci berbeda tidak bisa meng-update instalasi ini tanpa uninstall.
- Belum diuji di HP: pemasangan manual dan alur pair → attach → input → spawn → stop → resume masih menunggu owner.

### Mode Teks dan perbaikan render terminal (2026-10-25)

- Penyebab tampilan berantakan: Buddy meneruskan output **ConPTY Windows** yang menggambar ulang layar dengan posisi kursor absolut sesuai ukuran PTY PC (log asli: 53 baris, kolom >300). Emulator HP sebelumnya dipatok 80×30, sehingga baris terpotong dan bertumpuk.
- Emulator HP sekarang 400 kolom (batas server) dan jumlah barisnya dibaca dari stream (`lib/domain/conpty.dart`: pola clear awal ConPTY + baris CUP maksimum, tumbuh saat output menunjuk baris lebih bawah). Tidak mengirim `resize` ke PC.
- Tab baru **Teks** (default) di layar sesi (`lib/presentation/terminal_text_view.dart`): buffer terminal dibaca sebagai teks yang bisa dipilih, paragraf yang di-wrap CLI disambung lagi, warna/bold CLI dipertahankan, pesan user `>` jadi gelembung, output tool `⎿` monospace dengan garis kiri, garis kotak jadi divider. Tab Terminal tetap ada dengan lebar mengikuti isi.
- Diuji dengan log ConPTY asli dari `%LOCALAPPDATA%\ProtoCoGent\terminal\screens` dan rekaman ConPTY buatan (scratch, tidak masuk repo). Tes core 11 lulus (tambah tes `conptyRows`).
- Batasan: kalau snapshot sudah tidak memuat clear awal dan belum ada posisi kursor absolut, baris memakai fallback 24 sampai stream memberi petunjuk. Mode Teks adalah tafsiran layar TUI, bukan transkrip JSONL; transkrip asli butuh dukungan server PC.
- APK release baru: `build/app/outputs/flutter-apk/app-prod-release.apk` (66.0 MB), SHA-256 `bb8e599904a199b49c5a10b0d3a33d470a4aaadb1c0fb731b64d7f8aa4ab8a6c`, masih debug keystore. Belum diuji di HP.

### UI percakapan dan lampiran gambar (2026-10-25)

- Layar sesi diubah dari tab terminal yang dominan menjadi percakapan mobile: header terpusat, prosa tanpa atribut ANSI yang berantakan, aktivitas tool dapat dibuka, composer ringkas, serta tampilan Terminal/Ringkasan/File dipindahkan ke menu.
- Tombol `+` membuka pilihan gambar Android dari file atau clipboard dan tombol terminal. Gambar tampil sebagai pratinjau, maksimal 10 MB, lalu di-upload sebelum pesan dikirim.
- Source Buddy `<repo Buddy di Orange Pi>/src/terminal/remote.rs` mendapat capability dan handler `upload`. File disimpan di `<cwd>/.jarwo/attachments/`, dan app menyisipkan path-nya ke pesan agen. Source sudah diformat tetapi Buddy yang sedang berjalan belum dibangun ulang atau direstart agar sesi aktif tidak terputus tanpa izin owner.
- `flutter test test/protocol_test.dart`: 11 tes core lulus, termasuk korelasi RPC upload. Analyzer `lib test`: tidak ada error/warning, tersisa 7 info lama. Kontras utama dark theme: 6.30:1 sampai 13.52:1.
- `flutter build apk --release --flavor prod`: berhasil. APK v2 signature valid, `id.jarwo.terminal` v0.1.0. Artifact: `build/app/outputs/flutter-apk/app-prod-release.apk` (66.0 MB), SHA-256 `7e2b1e6173e743c06613b439cafa04f6268eb1d0d0fb9cc1c2b3175be7cfe980`.

### Remote ala Claude Code mobile (2026-10-25)

- Mobile: percakapan dari transkrip JSONL CLI (Buddy `transcript`), fallback pembaca layar yang membuang chrome Pi/Codex/Claude; grup tool satu baris + sheet timeline + badge diff; gambar inline (Buddy `image`) dengan viewer zoom; lampiran Kamera/Galeri multi (maks 4)/Tempel, foto diperkecil ke 2048 px; menu izin bernomor jadi tombol (gerak kursor + Enter); tombol ■ = Esc (interupsi); beranda baru (cari, filter, grup sesi).
- Buddy (<repo Buddy di Orange Pi>): `terminal/remote_transcript.rs` baru, `remote.rs` (handler + capability `transcript`, `image`), `handoff.rs` (`jsonl_path`), `mod.rs`. **Perlu build ulang Buddy oleh owner.** `cargo test` penuh gagal di build script Tauri (Access is denied menulis ke `gen/` di P:); modul baru diuji di crate terpisah: 2 tes lulus, diuji ke JSONL asli Pi (96 giliran) dan Codex (48).
- `flutter analyze`: 0 error/warning. `flutter test`: 16 lulus (core + `test/chat_test.dart`).
- APK: `build/app/outputs/flutter-apk/app-prod-release.apk` (66.8 MB), SHA-256 `c4c4f5067fed1ee7ac8c61c9359961ad90b70e74ae7d9ceb10a1709177a1aab7`. Belum diuji di HP.
- Perbaikan uji HP pertama: pesan multi-baris menumpuk di input CLI tanpa terkirim → teks dikirim sebagai bracketed paste lalu Enter terpisah (250 ms). Pembaca layar: sel kosong ConPTY jadi spasi, logo blok dan banner Claude dibuang, isi kotak input yang belum terkirim tidak ditampilkan, pesan pengguna multi-baris digabung. Hapus sesi: Buddy `forget` (hentikan dulu bila berjalan) + geser/tekan lama di beranda dan menu ⋮. 17 tes lulus. APK arm64 SHA-256 `61aaa70b44a765f56474be76dc64524d1cb6b8405140d24c2814726852b4821c`.

### Perbaikan uji HP kedua dan notifikasi latar (2026-10-25)

Hanya source mobile yang diubah; Buddy/PC tidak disentuh.

- **Composer** ala Claude Code: teks di atas, baris bawah berisi `+`, chip model, dan kirim/■. Garis border di dalam kotak input hilang (theme global memberi `enabledBorder` + `filled` yang tidak dimatikan oleh `InputDecoration.collapsed`).
- **Ganti model di mode chat:** tap chip mengirim `/model`, dan picker CLI muncul sebagai kartu menu. Model dibaca dari banner Claude (`Opus 5.5 with medium effort` → "Opus 5.5 Medium") atau dari "Set model to …", lalu diingat setelah banner ter-scroll. Chip nonaktif saat agen bekerja.
- **Auto-scroll:** `ChatView` turun ke pesan terbaru setiap kirim pesan dan saat ada pesan user baru. Balasan agen diikuti kecuali pembaca sedang scroll jauh ke atas; dalam kondisi itu muncul tombol ↓.
- **Terminal bergaris bawah + redup:** Claude Code mengirim `CSI > 4 ; 2 m` (modifyOtherKeys). xterm 4.0.0 membuang prefix `>` lalu menjalankannya sebagai SGR 4;2. Sekarang `terminalSafe()` (`lib/domain/conpty.dart`) membuang SGR berprefix `<=>` dan menulis ulang SGR bertitik dua (`38:2::r:g:b`, `4:3`) sebelum `Terminal.write`.
- **Bubble pesan Pi:** Pi tidak menampilkan penanda `>` untuk pesan user, sehingga pesan terbaca sebagai teks agen. `markSent()` menandai paragraf layar yang sama persis dengan pesan yang dikirim dari HP sebagai bubble user. Pesan yang diketik langsung di PC tetap tampil sebagai teks biasa.
- **Draft per sesi:** teks disimpan ke `shared_preferences` (`lib/infrastructure/draft_store.dart`, debounce 600 ms + saat keluar sesi, maks 30 sesi) sehingga tetap ada setelah app ditutup. Gambar lampiran hanya diingat selama app hidup.
- **Kartu izin sesuai mockup `.ask-card`:** opsi dikenali sebagai Izinkan/Selalu/Tolak, perintah diambil dari layar (`$ …` atau `"command": "…"`), lalu tombol ditampilkan sejajar. Teks asli opsi muncul sebagai tooltip. Prompt tombol seperti approval gate Pi (`y/Enter approve • n/Esc reject`) kini terbaca sebagai menu yang mengirim `y`/`n`. Menu non-izin (picker model) tetap berupa daftar.
- **Beranda:** label "Tailscale" yang ditulis mati diganti "Tersambung".
- **Notifikasi latar (keputusan owner: koneksi latar):** foreground service Android `BackgroundService` (tipe `remoteMessaging`, `stopWithTask`) dengan notifikasi tetap "Tersambung ke <PC>", ditambah notifikasi prioritas tinggi per sesi saat Buddy menandai status `ask` dan app tidak terlihat. Tap notifikasi membuka sesi tersebut, baik saat app hidup maupun cold start. Notifikasi hilang saat status `ask` berakhir. Izin `POST_NOTIFICATIONS` diminta saat pertama tersambung. Kode: `android/.../BackgroundService.kt`, channel `id.jarwo.terminal/background` di `MainActivity.kt`, `lib/infrastructure/background.dart`, `lib/app.dart`.
- Verifikasi: `flutter analyze lib test` tanpa error/warning (sisa info lama). `flutter test`: **23 tes lulus**, termasuk tes baru `test/terminal_safe_test.dart`, approval gate Pi, klasifikasi izin, dan banner model. `flutter build apk --debug` berhasil mengompilasi Kotlin/manifest untuk flavor dev/staging/prod; tanpa `--flavor`, Flutter tidak menemukan APK-nya. **APK release belum dibuat ulang dan belum ada yang diuji di HP.**

Belum / perlu dicek:

1. Notifikasi untuk approval gate Pi bergantung pada Buddy menandai sesi `ask`; extension kustom itu belum tentu terdeteksi Buddy.
2. Penghemat baterai vendor (mis. ColorOS di CPH2651) bisa tetap mematikan app; owner perlu mengatur baterai app ke "Tanpa batasan".
3. Belum ada tombol Izinkan/Tolak di notifikasi. Jawaban langsung menunggu jalur `agent_hooks::pipe::answer` di protokol (lihat brief). Butir 4 dan 5 di "Yang belum selesai" di atas sekarang sebagian terjawab oleh kartu izin dan service ini.
4. Picker `/model` Pi hanya muncul sebagai kartu bila opsinya bernomor.
5. Filter `terminalSafe` tidak menangani escape sequence yang terpotong di antara dua chunk.

### Desain remote disetujui, dikerjakan (2026-10-25)
- Kartu izin baru (judul, agen · tool, perintah, alasan; Izinkan / Selalu izinkan / Tolak dan beri arahan…) dan sheet "Pilih model" dari `/model` CLI (deskripsi, ✓ aktif, effort ←/→) — `menu_card.dart`.
- Chat field: stop (Esc) muncul juga saat layar menunjukkan agen bekerja; pesan yang dikirim saat agen bekerja tampil "Antre". Status "6}…" diperbaiki (baris `·` harus berakhiran … atau punya waktu).
- Gambar yang disebut agen di balasan (path absolut/relatif ke folder sesi, `![](…)`) tampil sebagai thumbnail, bisa di-zoom.
- Sheet sesi baru: satu kartu per CLI (versi lain di sub-sheet), CLI belum login diredupkan, baris Folder → `folder_picker.dart` (cari nama folder di semua workspace, telusuri subfolder, workspace dobel digabung, badge branch).
- Buddy: request `folders` (`remote_folders.rs`, jalur kanonik; spawn juga dicek kanonik) dan `usage` (`remote_usage.rs`); capability `folders`, `usage`. Perlu jalankan ulang sync-windows.ps1.
- Menunggu persetujuan: halaman token per model (preview-tokens.png) — butuh pembaca log Claude/Codex/Pi + opencode.db (rusqlite).
- Halaman "Pemakaian token" (`token_usage.dart`): total token per model dari semua CLI di PC (7 hari / 30 hari / Semua), grafik harian, detail model (input/output/cache/biaya). Ringkasan 30 hari di sheet detail PC. Buddy `tokens` (`remote_tokens.rs`): log Claude/Codex/Pi + `opencode.db` via rusqlite (bundled, read-only), cache per file. Data PC ini: 1,08 M token / 30 hari.
- Kode berwarna (`code_view.dart`, tanpa paket baru selain `markdown` yang sudah transitif): blok kode di balasan agen, isi Write bernomor baris, diff Edit dengan latar merah/hijau, perintah shell.
- Fix pilih model: tombol menu dikirim satu per satu (jeda 45 ms, antre) — `↓⏎` dalam satu tulis dibaca TUI sebagai satu urutan tak dikenal. Label `◐ medium · /effort` di garis Claude tidak lagi dibaca sebagai status "bekerja" (dulu bikin chip model mati + "Antre"); effort-nya ikut di chip model. Daftar model Pi: kolom cari (ketik = filter di Pi), "Cari di N model", tanpa nomor.
- Buddy: notch/panel memasang ulang skip-taskbar setiap kali tampil (`reveal` di main.rs) — tombol "Jarwo Buddy" muncul di taskbar.
- Percakapan rapi untuk OpenCode: Buddy `remote_opencode.rs` membaca sesi dari `opencode.db` (read-only; cocok lewat folder + waktu mulai, atau id CLI) jadi item yang sama dengan Claude/Codex/Pi. HP mengenali argumen camelCase OpenCode (`filePath`, `oldString`/`newString`). Gemini/Cursor belum terpasang di PC ini → tetap baca layar.

### Build gagal: pub cache tidak lengkap (2026-10-26)
- Ratusan error `Matrix4`/`CharacterRange`/`md.Element` isn't a type berasal dari `PUB_CACHE=D:\.pub-cache`: `vector_math`, `characters` dan `markdown` tidak ada di cache, padahal `package_config.json` menunjuk ke sana. Kodenya tidak salah.
- Solusi: `flutter pub get` (unduh ulang). Setelah itu `flutter analyze` hanya menyisakan 7 info lama, dan `build apk --release --flavor prod --split-per-abi` berhasil (arm64 24.9 MB).


### Pindah agen dari HP (2026-10-26)
- Toast "Pindah agen memerlukan pembaruan Remote HP di Buddy" muncul karena Buddy belum mengirim capability `handoff`. Selama ini `handoff_preview` dan `handoff_start` hanya ada di perintah Tauri PC, belum di WebSocket Remote HP.
- Buddy: `terminal/remote_handoff.rs` baru memakai `handoff::preview` dan `handoff::start`; balasan errornya juga membawa `request_id`. `remote.rs` menambah handler dan capability `handoff`. `mod.rs` ikut diperbarui. `cargo check --release` lolos. **Perlu build ulang Buddy.** APK tidak berubah.


### Approval Pi tidak muncul di HP; pesan ikut menjawab approval (2026-10-26)
- Penyebab: sesi dari HP berjalan di 80 kolom, padahal baris bantuan `approval-gate.ts` panjangnya sekitar 88 karakter. `n/Esc reject` terpotong, jadi `_keyMenu` tidak menemukan dua pilihan.
- Lebih berbahaya: tanpa kartu approval, pesan dari composer terkirim sebagai paste lalu Enter, dan gate Pi membaca Enter itu sebagai **approve**.
- Perbaikan: `lib/presentation/pi_gate.dart` mengenali gate dari bingkainya (`Approve x?`, `N lines`/`Lines a-b/N`, rule, rule, `↑/↓ scroll`). `session_page`: kirim pesan ditolak selama masih ada pertanyaan terbuka (hint "Jawab pertanyaan di atas dulu"); antrean disimpan per sesi sehingga tidak hilang saat halaman dibuka lagi, dan baru dikosongkan setelah layar menunjukkan giliran selesai.
- Tes: 2 tes gate baru lulus (total 35). `menu_card_preview_test` gagal karena menulis ke scratchpad sesi lama yang sudah tidak ada; ini masalah lingkungan, bukan regresi. APK arm64 24.9 MB.


### Buddy: quick chat notch lebih mudah diakses (2026-10-26)
- Preview disetujui owner (`quickchat.png`: balas langsung, `Alt+Space`, jawaban panjang).
- `src/quick_ask.rs` baru: hotkey global `Alt+Space` (RegisterHotKey, pola `files/hotkey.rs`) memegang notch terbuka (`HELD`), mengambil fokus, lalu emit `quick-ask`. Saat dilepas (`quick_ask_end`), fokus dikembalikan ke aplikasi sebelumnya. Kalau notch tidak tampil atau panel sedang terbuka, yang dibuka adalah panel chat. `hover.rs` memperlakukan `HELD` seperti kursor berada di atas notch.
- UI: `notch-quick.ts` (buka di tab Tanya dan fokus ke input; dilepas dengan Esc, klik di luar, atau saat window kehilangan fokus); `island-reply.ts/.css` (jawaban penuh dengan clamp 4 baris dan "Tampilkan semua", kolom "Balas <agen>…" yang lewat `notch_ask` ke chat panel yang sama, draft tetap tersimpan, tombol Salin). `island-activity.ts`: kartu selesai memakai keduanya untuk giliran chat Buddy (`CardActions.reply`); kartu sesi terminal tetap seperti sebelumnya. `notch.ts`: `actionResultLine` dipindah ke `action-result.ts` agar tetap di bawah 1000 baris.
- Batas: window notch tingginya 300px, jadi jawaban yang dibuka di-scroll di dalam kartu (body maksimal 256px).
- Verifikasi: `cargo check --release` lolos; `tsc --noEmit` (lokal) bersih. **Belum dicoba di Windows; perlu build ulang Buddy.**


## 2026-11-01: Enter keyboard HP tidak mengirim pesan di tab Terminal

- Gejala: pesan yang diketik di tab Terminal tertinggal di prompt Codex dan tidak terkirim.
- Penyebab, dibuktikan dengan harness portable-pty (sama dengan Buddy) terhadap Codex 0.164 dan Claude asli: IME Android di xterm (`TextInputAction.newline`) mengirim Enter sebagai `\n` (LF). Codex mengabaikannya sebagai submit, dan Claude menjadikannya baris baru. `\r` langsung men-submit. Jalur kirim tab Percakapan (bracketed paste lalu `\r`) sudah benar; pembaca layar tidak salah mendeteksi menu pada teks multi-baris atau bernomor.
- Perbaikan: `keyboardInput()` di `screen_reader.dart` mengubah `\r\n`/`\n` menjadi `\r` sebelum input terminal dikirim (`session_page` `onOutput`). Ada tes baru; 56 tes lulus, sedangkan `menu_card_preview` gagal karena masalah lingkungan lama. APK arm64 25.0 MB.
- Catatan lain: (1) Status Buddy `ask` dari hook `PermissionRequest` hanya hilang pada event hook berikutnya. Kalau izin ditolak dengan arahan, status bisa tertahan dan HP menolak kirim pesan. Belum diubah, karena itu bagian pekerjaan approval hook Codex. (2) Saat Codex baru dibuka, menu Update available (1/2/3) membaca teks yang diketik sebagai tombol.
- Peringatan sinkronisasi: perubahan Buddy saya (handoff, quick ask `Alt+Space`) ada di `<repo Buddy di Orange Pi>`, sedangkan Codex mengubah `<salinan lokal Buddy>`. Keduanya perlu digabung sebelum build Buddy.


## 2026-11-01: status `ask` yang tertahan tidak lagi mengunci kirim pesan

- Mobile (`session_page`): pengiriman tetap diblokir selama menu terlihat atau izin hook masih terbuka. Kalau hanya status Buddy yang `ask` tanpa pertanyaan yang terlihat, muncul dialog "Agen mungkin masih menunggu jawaban" dengan pilihan Lihat terminal / Batal / Tetap kirim. Enter tidak pernah terkirim tanpa pilihan owner. `_submit(askConfirmed:)`.
- Buddy (salinan `<salinan lokal Buddy>`, `terminal/remote_permissions.rs`): setelah izin dijawab dari HP, `ask` menjadi `busy` (diizinkan) atau `idle` ("ditolak · menunggu arahan"). `cargo check --release` lolos. Backup ada di scratchpad `buddy-backup/d-copy`.
- Penggabungan dengan `P:` tertunda: P: adalah SSHFS ke Orange Pi <IP LAN> yang sedang offline (ping/SSH timeout).
- Tes: 56 lulus; `menu_card_preview` gagal karena masalah lingkungan lama. APK arm64 25.0 MB.

## 2026-11-02: kirim Percakapan menunggu echo dari PC

- Direproduksi pada Codex 0.164.0 asli melalui ConPTY: bracketed paste + Enter dalam satu burst meninggalkan teks di prompt (Enter dianggap newline). Jeda 250 ms dari socket HP tidak menjamin jeda yang sama ketika frame tiba di PC.
- `prompt_submit.dart` menunggu output yang menunjukkan teks input sudah tampil, baru menghitung jeda 250 ms dan mengirim Enter sekali. `screen_reader.dart` mencocokkan prompt terbaru, menangani wrap dan penanda paste panjang Codex/Claude. Pesan lama dan repaint status tidak cukup untuk melanjutkan submit.
- Jika echo tidak terlihat dalam 8 detik, Enter tidak dikirim, draft tidak dihapus, dan pengguna diminta memeriksa Terminal sebelum mencoba lagi. Pemeriksaan izin/menu tetap dilakukan sebelum paste dan sebelum Enter, termasuk jika halaman sudah ditutup.
- Bukti: probe Codex dengan paste+Enter sekaligus tidak submit; probe tunggu echo + 250 ms berhasil submit `/help` (Codex membalas command tidak dikenal, tanpa permintaan model). Tes regresi gagal pada jeda lama, lalu lulus pada perbaikan. **65 tes core lulus**; generator `menu_card_preview_test.dart` dikecualikan karena bergantung pada folder scratch lama. Analyzer tidak menemukan error/warning; 26 info lint existing.
- Perubahan hanya mobile. Uji kirim dari perangkat HP melalui Tailscale masih diperlukan.
- APK arm64 release: `build/app/outputs/flutter-apk/app-arm64-v8a-prod-release.apk` (25.1 MB); pemasangan dilakukan manual oleh owner.

## 2026-12-19: redesign mobile tahap 1, shell 4 tab dan laci sesi

- Desain PNG di `docs/mobile-design/` (sesi Codex sebelumnya) mulai diterapkan. Tahap 1 mengganti shell Beranda · Sesi · Pipeline dengan Chat · Tugas · Aktivitas · Lainnya (`modules/home/views/shell_page.dart`). Tiap tab punya `Navigator` sendiri di dalam `IndexedStack`, jadi halaman, scroll, dan draft tetap ada saat pindah tab. Tombol Back menutup halaman di tab dulu, lalu kembali ke Chat.
- Chat menampilkan `SessionPage` milik sesi aktif. Sesi aktif dan sesi yang disematkan disimpan di SharedPreferences. Sesi yang dipulihkan baru dibuka setelah PC mencantumkannya lagi. Prompt awal sesi baru hanya diberikan sekali.
- Laci sesi (`sessions/views/session_drawer.dart`) berisi pilihan workspace, pencarian, sesi yang disematkan, sesi yang butuh jawaban, sesi berjalan, sesi terakhir, dan tombol Sesi baru. Tekan lama untuk menyematkan atau menghapus sesi.
- Aktivitas menggabungkan permintaan izin (kartu dengan perintah dan tombol Tinjau), sesi yang bertanya, interview, review seri, dan tugas terblokir. Jumlahnya sama dengan badge tab (`attentionCount`). Tugas menampilkan kanban satu blueprint sebagai daftar dengan filter status. Filter QA tidak ditampilkan karena PC belum mengirim status QA ke HP.
- Semua pembukaan sesi (notifikasi, handoff, sesi baru, review, tugas) lewat `AppRoutes.openSession`, yang berpindah ke tab Chat. `HomeOverview` dan `SessionListPage` dihapus. Lembar detail PC dipindah ke `pc_details_sheet.dart`.
- Tes: 96 lulus dan analyzer tanpa error/warning. Render 390×844 terang/gelap dicek lewat test sementara. Satu luapan baris tugas pada teks lebar ikut diperbaiki.
- Belum: layar Permission review, Changes (diff), Design review, QA monitor, Terminal layar penuh dengan tombol aksesori, banner offline baru, uji di HP nyata dan Tailscale.

## 2026-12-19: redesign mobile tahap 2, layar detail

- **Permission** (`sessions/views/permission_page.dart`, `AppRoutes.permission`): dibuka dari tombol Tinjau di Aktivitas. Isinya tool, perintah, cwd, agen, workspace, akses "hanya permintaan ini", dampak menurut jenis tool, dan hitung mundur. Jawaban dikirim sekali lewat `answerPermission`, dan permintaan di-ack saat tampil. Perintah berisiko (`isSensitiveCommand`: rm -rf, git push/reset --hard/commit, drop table, publish, …) meminta konfirmasi kedua sebelum Izinkan. Tolak tidak meminta konfirmasi.
- **Changes** (`sessions/views/changes_page.dart`, `AppRoutes.changes`): daftar `files`. Diff tiap file dimuat saat dibuka (`file_diff`) dan dipecah per hunk (`parseHunks`), lengkap dengan nomor baris lama dan baru. Jumlah +/− hanya ditampilkan bila diff lengkap; file biner dan diff terpotong diberi keterangan. Ada catatan "mencakup semua edit di workspace" dan tombol Bahas di chat. Pintu masuk: menu tampilan File di sesi, Lainnya → File berubah, dan detail tugas.
- **Terminal layar penuh**: tab bar disembunyikan saat tampilan Terminal (`ShellPageState.setImmersive`); Back kembali ke Chat. `TerminalAccessoryBar` berisi Ctrl dan Alt sticky (berlaku untuk tombol bar dan keyboard HP, lewat `withModifiers`), Esc, Tab, panah, ⇧Tab, Enter, baris Ctrl C/D/L/R/Z yang bisa dilipat, dan tombol keyboard.
- **Offline**: `TerminalState.syncedMs` diisi tiap daftar sesi tiba. Setelah pernah sinkron, banner menjadi kartu "Menyambungkan ulang ke PC" dengan jam data terakhir dan tombol Coba sekarang (`retryNow`). Header menampilkan "Offline" dengan titik berwarna ask.
- **Design review**: viewer desain punya mode Tandai area. Area disimpan sebagai pecahan gambar asli (`DesignRegion`) dan dikirim bersama revisi sebagai persen dan piksel. Perbandingan versi menyusul di tahap 3.
- **QA**: koreksi tahap 1, PC memang punya status kartu `qa` (lihat `Card` di `domains/pipeline/model.rs`). `PipelineCard` sekarang membaca `reviewer`, `findings`, `tester`, `qa_why`, `qa_fails`, `revisions`, `retries`, dan `recordings`. Filter QA kembali ada di Tugas. Detail tugas menampilkan status QA dan jumlah gagal, dengan keterangan jujur bahwa pratinjau VM langsung belum tersedia di HP; tidak ada protokol streaming VM.
- **Detail tugas**: menampilkan sesi agen, reviewer, dan tester (buka chat, dan file berubah untuk agen), temuan reviewer AI, dan riwayat pengerjaan dari semua catatan (terbaru di atas).
- Tes: 119 lulus. Termasuk `responsive_shell_test` (360×800 sampai tablet landscape, teks ×1 dan ×1.3, tanpa overflow), tes halaman Permission, parser hunk, modifier terminal, dan region desain. `tool/protocol_check.dart` lulus.
- Belum: live check `tool/pipeline_live_check.dart` (butuh kode pairing baru dari PC), uji di HP nyata lewat Tailscale, perbandingan versi desain, dan header Chat sesuai desain (sekarang masih app bar sesi yang lama).

## 2026-12-19 — Tahap 3, header Chat dan perbandingan desain

- Header Chat menampilkan judul sesi, workspace dan status. Ketuk judul untuk melihat agen, PC, branch dan aksi sesi. Tombol Terminal membuka sesi yang sama. Kembali ke Chat mempertahankan draf dan tidak mengirim input.
- Koreksi tahap 2 berdasarkan kode desktop. RPC `designs` memanggil `review::list` yang mengembalikan hingga 30 set terbaru. Tombol Bandingkan muncul bila sesi, judul, nama layar unik dan tema cocok. Rancangan dibandingkan dengan versi lebih rendah yang paling dekat. Hasil dibandingkan dengan rancangan terakhir sebelum waktu hasil dibuat. Keduanya memiliki penomoran terpisah.
- Sebelum dan Sesudah mempertahankan zoom dan posisi gambar. Gambar terdahulu baru dimuat saat perbandingan dibuka. Kembali mempertahankan area yang sudah ditandai, sedangkan ganti tema menghapus seleksi agar koordinat tidak tertukar.
- Di layar kecil atau saat teks diperbesar, tombol sambung ulang memakai ikon dengan label aksesibilitas. Tes responsif menggulir ke filter QA dan memastikan filter benar-benar terpilih.
- Seluruh 122 tes dan 11 pemeriksaan WebSocket lokal lulus. Analyzer melaporkan 23 info lint tanpa error atau warning. Render Flutter memakai data contoh di `.checks/review/`.
- Uji Pipeline langsung masih membutuhkan pairing sementara yang diizinkan. ADB belum mendeteksi HP untuk uji Tailscale.
