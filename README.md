# Jarwo Terminal Mobile

App Flutter untuk sesi CLI Jarwo Terminal di PC Windows melalui Tailscale.
Base Android/iOS berasal dari template owner `D:\Dev\flutter\my_template`.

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

## Struktur

- `lib/domain`: model wire, validasi pairing, interface credential.
- `lib/infrastructure`: implementasi secure storage.
- `lib/bloc`: kepemilikan koneksi, protokol dan status app.
- `lib/presentation`: layar, sheet dan komponen.
- `lib/theme`: tema solid dark/light berdasarkan mockup.
- `test`, `tool`: tes protokol dan pemeriksaan alternatif untuk host terbatas.

Usage, Ringkasan, File dan handoff aktif sesuai capabilities PC. Fitur monitoring
baru memerlukan pembaruan mobile dan Buddy; lihat
[kontrak monitoring](docs/REMOTE_MONITORING_PROTOCOL.md). Desain serta navigasi
existing dipertahankan. Build APK dan restart Buddy dikerjakan owner.
Pengujian perangkat nyata dan Tailscale melalui seluler masih diperlukan.
