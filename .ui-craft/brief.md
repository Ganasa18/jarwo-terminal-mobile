# Jarwo Terminal Mobile

## Purpose
Control the owner's existing Windows CLI sessions from a phone over Tailscale.

## User
Owner on Android/iOS, often on cellular, answering an agent permission request or checking work.

## Principles
1. Explicit user action is required for every permission response.
2. Show actual PC data; missing usage is never invented.
3. Follow the approved solid dark/light mobile mockups, including muted slate accent, grouped sessions and terminal keys.
4. Reconnect restores output, never replays input or process commands.
5. CLI identity and runtime come from host scanning.
6. Percakapan keeps its mobile composer; Terminal is the CLI itself, with direct keyboard input and only an accessory-key row below it.

## Success
Pair once, identify a waiting session, open its terminal and answer the CLI menu. Switching networks recovers a fresh snapshot.

## Scope boundaries
- No CLI account login on the phone.
- No automatic PTY resize or automatic approval.
- No public relay or Orange Pi dependency.
- Background delivery requires an owner decision about Android foreground service/iOS push.

## Learned constraints
- **2026-11-01** — Untuk pekerjaan UI, sajikan rancangan sebagai galeri PNG per layar sebelum implementasi, lalu tampilkan screenshot hasil untuk dibandingkan dengan rancangan yang disetujui. HTML boleh menjadi bahan render; path file atau dokumen rancangan saja tidak menggantikan preview visual. Ikuti desain existing proyek, bukan otomatis menyalin gaya contoh. *Why:* owner ingin dapat memvalidasi tampilan langsung dari HP dan menginginkan proses yang konsisten lintas model. Preferensi ini tercatat di proyek; penerapan lintas model/proyek memerlukan kebijakan terpusat di Jarwo, bukan mengandalkan ingatan model.
- **2026-11-01** — Pertahankan desain dan flow aplikasi existing saat menambah fitur. Gunakan kembali tema, tipografi, spacing, komponen, composer, menu sesi, dan navigasi yang ada. Gambar referensi menjelaskan kebutuhan fitur, bukan arahan mengganti tampilan. *Why:* owner menilai desain sekarang sudah clean dan ingin mempertahankannya.
