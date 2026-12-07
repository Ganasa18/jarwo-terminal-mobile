# Rancangan fitur pemantauan dan keputusan dari HP

Status: disetujui owner dalam percakapan; implementasi dimulai.

## Tujuan dan batasan

Lengkapi fungsi pada gambar `1793493475785-1000139655.jpg` agar owner bisa
memantau sesi, menjawab permintaan agen, dan meninjau hasil dari HP.
Desain dan flow existing menjadi sumber kebenaran. Warna, font, spacing,
radius, header, composer, menu sesi, dan navigasi dipertahankan.
Tidak menyalin tab horizontal atau bottom navigation dari gambar.
Terminal tetap menerima keyboard langsung. Pairing, sesi baru, pindah agen,
draft, dan koneksi Tailscale mengikuti implementasi sekarang.

## Inventaris berdasarkan source mobile

| Kebutuhan gambar | Kondisi sekarang | Tambahan yang dirancang |
| --- | --- | --- |
| Notifikasi | Service Android dan notifikasi status ask; tap membuka sesi | Jenis bertanya, selesai, error; aksi izin saat PC mendukung |
| Daftar sesi | Pencarian, filter, kelompok butuh jawaban/berjalan/sebelumnya | Detail permintaan aktif dan aksi inline untuk izin terstruktur |
| Kartu izin | Menu dari layar CLI dan fallback Terminal | Identitas permintaan, metadata dan jawaban melalui hook PC |
| Chat dan hasil gambar | Transkrip, ringkasan tool, gambar inline, viewer zoom | Gunakan komponen yang ada untuk hasil screenshot dari PC |
| File dan diff | Menu File bergantung capability; daftar perubahan sederhana; renderer diff pada aktivitas tool | Detail diff per file dan tindakan meminta revisi |
| Todo | Aktivitas tool plan sudah dikenali | Status tugas terstruktur di Ringkasan dan progres jika datanya tersedia |

Inventaris ini tidak membuktikan dukungan Buddy yang sedang berjalan.
Handler dan payload PC harus diperiksa sebelum implementasi integrasi.

## Pendekatan

1. **Direkomendasikan: melengkapi komponen existing dengan data terstruktur PC.**
   Menjaga tampilan dan alur; izin, hasil dan diff lebih akurat. Memerlukan
   dukungan capability serta handler Buddy untuk fitur yang belum tersedia.
2. **Mobile saja, memakai pembacaan layar dan transkrip.** Perubahan lebih
   terbatas, tetapi tidak cukup untuk jawaban hook dari notifikasi, deadline
   izin yang valid, atau diff Git lengkap. Tetap berguna sebagai fallback.
3. **Menyalin layar pada gambar.** Mencakup tampilan referensi, tetapi mengubah
   navigasi dan desain existing; tidak sesuai batasan owner.

## Rancangan interaksi

### Beranda dan izin

Beranda tetap memakai pencarian, filter dan kelompok saat ini. Pada baris sesi
yang mempunyai permintaan izin terstruktur, tampilkan ringkasan perintah serta
Izinkan/Tolak memakai gaya tombol existing. Tap judul tetap membuka sesi.
Permintaan biasa yang membutuhkan jawaban teks dibuka ke composer sesi.

Di Percakapan, gunakan kartu izin existing; sumber hook mengisi agen, tool,
perintah, folder, alasan dan deadline yang benar-benar dikirim PC. Countdown
hanya muncul jika deadline tersedia. Pilihan mengikuti opsi yang diizinkan PC;
opsi Selalu izinkan tidak dibuat bila permintaan tidak menyediakannya.

Semua tempat menjawab permintaan yang sama. Saat mengirim, tombol nonaktif;
sukses ditampilkan setelah konfirmasi PC. PC memvalidasi session_id,
permission_id, opsi dan masa berlaku. Jawaban bersamaan dari PC/HP hanya
berlaku sekali. Permintaan yang sudah dijawab atau kedaluwarsa diperbarui,
tanpa mengirim jawaban ke permintaan berikutnya. Saat koneksi terputus, muat
ulang status sebelum tindakan baru; jangan mengantre atau mengulang jawaban.

CLI tanpa hook mempertahankan menu dan Terminal existing. Aksi notifikasi
tidak mengirim angka, Enter, atau tombol TUI sebagai pengganti jawaban hook.
Composer tetap menahan pesan biasa saat ada pertanyaan terbuka.

### Notifikasi Android

Gunakan service dan channel existing. Notifikasi mencantumkan sesi dan
ringkasan kejadian. Izin terstruktur dapat menampilkan Izinkan, Tolak, Buka;
pertanyaan teks membuka sesi; selesai/error membuka hasil sesi.
Klik izin harus melewati koneksi terautentikasi dan validasi permintaan PC.
Jika koneksi belum siap, buka sesi untuk memuat status, tanpa mengirim ulang
aksi otomatis. Status sedang mengirim dan kegagalan tidak ditampilkan sukses.

Deduplicasi per event/permintaan, bukan hanya status ask sesi. Event yang sudah
ditangani di PC membersihkan notifikasi. Reconnect tidak mengirim ulang
notifikasi lama. Tanpa riwayat event server, sinkronisasi pertama menjadi
baseline; notifikasi baru mengikuti perubahan berikutnya. Tidak ada push
publik baru. iOS tidak diklaim mendukung service Android atau pengiriman
latar yang setara.

### Chat, screenshot dan progres

Percakapan, composer, attachment dan viewer gambar tetap seperti sekarang.
Hasil tool screenshot tampil inline jika PC menyediakan path gambar yang
dapat diambil. Gagal mengambil gambar menampilkan status dan coba lagi;
tidak menggantinya dengan gambar contoh. Fitur menangkap screenshot sendiri
memerlukan tool PC; mobile hanya menampilkan hasilnya.

Ringkasan menampilkan todo beserta status pending/berjalan/selesai bila PC atau
transkrip terstruktur menyediakannya. Progres sesi dihitung dari daftar itu;
tidak menebak persentase dari output terminal. Tidak membuat tab Todo baru.

### Review File

Masuk melalui menu File existing. Daftar memakai baris existing dengan path,
status perubahan dan +/− bila tersedia. Ketuk baris membuka detail diff dengan
renderer kode existing, baris tambah/hapus dan scroll. File biner, file baru,
rename, hasil terpotong dan folder tanpa Git ditangani secara eksplisit.
Daftar berasal dari working tree; tidak mengklaim seluruh perubahan dibuat
agen tertentu jika PC tidak menyediakan atribusi.

Minta ubah kembali ke Percakapan dan mengisi draft dengan path file serta
permintaan revisi. Draft yang ada dipertahankan dan konteks ditambahkan;
pesan baru dikirim setelah owner menekan Kirim. Oke, lanjut juga masuk ke
draft percakapan melalui aksi eksplisit; tombol ini tidak menyetujui hook,
melakukan commit, merge, atau deploy.

## Integrasi dan batas implementasi

- Tambahkan model permintaan/event dan layanan jawaban bersama yang dipakai
  kartu, beranda dan notifikasi; hindari tiga implementasi jawaban terpisah.
- Gunakan RPC berkorelasi request_id yang sudah ada. Nama capability baru
  dan bentuk payload ditetapkan setelah memeriksa source Buddy, dengan
  kompatibilitas untuk server lama dan penolakan opsi/payload tidak valid.
- PC memegang otoritas izin, event, daftar tugas, metadata dan diff. File
  dibatasi ke workspace sesi; diff diambil per file dengan batas ukuran dan
  penanda truncation agar HP tidak memuat seluruh repo sekaligus.
- Mobile menampilkan loading, kosong, error, offline dan coba lagi melalui
  pola existing. Capability yang belum ada mempertahankan fallback saat ini.
- Source Buddy berada di proyek lain. Rancangan ini mencakup kontrak integrasi;
  perubahan PC baru dilakukan setelah inspeksi serta pengecekan instruksi
  proyek tersebut. Jangan restart Buddy atau memutus sesi aktif otomatis.

## Urutan implementasi setelah rancangan disetujui

1. Periksa handler Buddy, tetapkan kontrak izin/event/file/todo dan fallback.
2. Implementasikan izin terstruktur dengan validasi dan konfirmasi PC.
3. Hubungkan kartu existing, aksi beranda dan notifikasi Android.
4. Tambahkan detail diff, konteks revisi dan todo pada tampilan existing.
5. Verifikasi jalur utama dan kompatibilitas; owner tetap menjalankan build
   sesuai arahan yang tercatat di PROGRESS.md.

## Kriteria verifikasi

- Tes perilaku protokol: izin aktif, ditolak, kedaluwarsa, jawaban ganda,
  dua permintaan berurutan, respons terlambat dan reconnect tanpa replay.
- Tes pemetaan data: event berulang/baseline, todo tanpa data, diff teks,
  biner, rename, file baru dan truncation; tanpa data contoh di UI produksi.
- Analyzer serta tes core relevan; hindari tes yang hanya meniru widget.
- Uji perangkat owner: tap notifikasi ketika app aktif/latar/cold start,
  jawaban bersamaan PC/HP, jaringan putus, buka diff dan kembali ke draft.
- Review dark/light terhadap aplikasi existing: tema, composer, menu,
  pairing dan navigasi tetap; komponen tambahan mengikuti gaya saat ini.

## Hasil tahap rancangan

Rancangan disetujui dan dilanjutkan ke implementasi pada source mobile,
Android dan Buddy. Bukti verifikasi serta batas uji perangkat tercatat di
PROGRESS.md; kontrak integrasi ada di docs/REMOTE_MONITORING_PROTOCOL.md.
