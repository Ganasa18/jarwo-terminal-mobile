import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/attachment.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/shared_file.dart';
import 'package:jarwo_terminal_mobile/infrastructure/services/file_transfer_service.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _path =
    r'D:\Toko Baru\.jarwo\attachments\1798122885495-Syarat - baru.docx';

/// The PC's side of the contract, for one file.
class _Pc {
  _Pc(this.data);
  Uint8List data;
  String stamp = 'v1';
  final asked = <int>[];
  final received = BytesBuilder();

  /// Throws at this many `file_get` requests from now.
  int failAfter = -1;
  void Function()? onGet;

  Future<Json> call(String type, Json r, Duration _) async {
    if (type == 'file_put') {
      expect(r['offset'], received.length);
      expect(r.containsKey('name'), received.isEmpty);
      received.add(base64Decode(r['data'] as String));
      return {
        'upload': 'k1',
        if (received.length == data.length) 'path': _path,
      };
    }
    if (failAfter-- == 0) throw StateError('Koneksi terputus.');
    final asked = r['stamp'] as String, at = r['offset'] as int;
    if (asked.isNotEmpty && asked != stamp) {
      throw StateError('File berubah saat diunduh. Coba lagi.');
    }
    this.asked.add(at);
    onGet?.call();
    final end = (at + 4).clamp(0, data.length);
    return {
      'size': data.length,
      'stamp': stamp,
      'data': base64Encode(data.sublist(at, end)),
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory folder;
  late List<List<int>> kept;
  final data = Uint8List.fromList(List.generate(11, (i) => i * 7));
  final file = SharedFile(r'D:\ws\a.xlsx', 'a.xlsx', size: 11, stamp: 'v1');

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    folder = Directory.systemTemp.createTempSync('jarwo-files');
    kept = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('id.jarwo.terminal/files'),
          (call) async {
            if (call.method == 'open') {
              throw PlatformException(
                code: 'gone',
                message: 'File sudah tidak ada di HP.',
              );
            }
            final part = File((call.arguments as Map)['path'] as String);
            kept.add(part.readAsBytesSync());
            part.deleteSync();
            return 'content://unduhan/1';
          },
        );
  });
  tearDown(() => folder.deleteSync(recursive: true));

  test('a file is sent in pieces and named by its path on the PC', () async {
    final pc = _Pc(data);
    final local = File('${folder.path}/x.tmp')..writeAsBytesSync(data);
    final pending = PendingFile('Syarat - baru.docx', 11, local: local.path);
    final seen = <double?>[];
    final path = await FileTransfers(
      pc.call,
      folder: folder,
      piece: 4,
    ).send('s', pending, () => seen.add(pending.progress));
    expect(path, _path);
    expect(pc.received.toBytes(), data);
    expect(seen.first, 0);
    expect(seen.last, 1);
    expect(seen, hasLength(4));
  });

  test('a download arrives whole and is remembered', () async {
    final pc = _Pc(data);
    final transfers = FileTransfers(pc.call, folder: folder);
    expect(await transfers.download('s', file), 'content://unduhan/1');
    expect(kept, [data]);
    expect(transfers.state(file).state, TransferState.saved);
    await transfers.download('s', file);
    expect(kept, hasLength(1), reason: 'not fetched twice');

    final later = FileTransfers(pc.call, folder: folder);
    await pumpEventQueue();
    expect(later.state(file).state, TransferState.saved);
  });

  test('a broken download goes on where it stopped', () async {
    final pc = _Pc(data)..failAfter = 2;
    final transfers = FileTransfers(pc.call, folder: folder);
    expect(await transfers.download('s', file), isNull);
    expect(transfers.state(file).state, TransferState.failed);
    await transfers.download('s', file);
    expect(pc.asked, [0, 4, 8]);
    expect(kept, [data]);
  });

  test('a file saved anew in between is fetched from its start', () async {
    final pc = _Pc(data)..failAfter = 2;
    final transfers = FileTransfers(pc.call, folder: folder);
    await transfers.download('s', file);
    pc
      ..data = Uint8List.fromList([1, 2, 3, 4, 5])
      ..stamp = 'v2';
    await transfers.download('s', file);
    expect(kept, [
      [1, 2, 3, 4, 5],
    ]);
  });

  test('cancelling leaves nothing behind', () async {
    final pc = _Pc(data);
    final transfers = FileTransfers(pc.call, folder: folder);
    pc.onGet = () => transfers.cancel(file);
    expect(await transfers.download('s', file), isNull);
    expect(transfers.state(file).state, TransferState.none);
    expect(folder.listSync(), isEmpty);
    expect(kept, isEmpty);
  });

  test('one deleted from the phone can be downloaded again', () async {
    final transfers = FileTransfers(_Pc(data).call, folder: folder);
    await transfers.download('s', file);
    await expectLater(transfers.show(file), throwsStateError);
    expect(transfers.state(file).state, TransferState.none);
  });

  test('sent files leave the words and keep their name', () {
    final item = ChatItem(ChatKind.user, 'cek ini\n\n${fileText(_path)}');
    expect(item.words, 'cek ini');
    expect(item.files.single.name, 'Syarat - baru.docx');
    // A CLI that puts the pasted lines on one.
    final flat = ChatItem(
      ChatKind.user,
      'cek ini ${attachmentText(r'D:\a\.jarwo\attachments\1-x.png')} ${fileText(_path)}',
    );
    expect(flat.words, 'cek ini');
    expect(flat.images, [r'D:\a\.jarwo\attachments\1-x.png']);
    expect(flat.files.single.path, _path);
  });

  test('the PC says which documents a reply names', () {
    final items = transcriptItems({
      'items': [
        {
          'k': 'agent',
          'text': 'Selesai.',
          'files': [
            {
              'path': r'D:\ws\a.xlsx',
              'name': 'a.xlsx',
              'size': 11,
              'stamp': 'v1',
            },
          ],
        },
      ],
    });
    expect(items.single.files, [file]);
  });

  testWidgets('every file error has English words', (tester) async {
    // What files.rs, PhoneFiles.kt and the transfers can say.
    const said = [
      'Aplikasi file tidak ditemukan.',
      'Data file tidak valid.',
      'File berubah saat diunduh. Coba lagi.',
      'File kosong.',
      'File lebih dari 200 MB. Ambil di PC.',
      'File sudah tidak ada di HP.',
      'File tidak ada lagi di PC, atau di luar workspace sesi.',
      'File tidak bisa dibaca.',
      'File tidak bisa dibaca: Access is denied. (os error 5)',
      'File tidak bisa disimpan di HP.',
      'File tidak bisa disimpan: Access is denied. (os error 5)',
      'File tidak bisa diunduh.',
      'Folder Unduhan tidak bisa ditulis.',
      'Folder lampiran tidak bisa dibuat: Access is denied. (os error 5)',
      'Jenis file ini tidak bisa dikirim ke agen.',
      'Lampiran file tersedia di Android.',
      'Pemilih file masih terbuka.',
      'Pengiriman file terputus. Kirim ulang.',
      'Penyimpanan HP tidak tersedia.',
      'Potongan file terlalu besar.',
      'Potongan file tidak ada.',
      'Sesi tidak berjalan.',
      'Sesi tidak ditemukan.',
      'Terlalu banyak file sedang dikirim. Tunggu sebentar.',
      'Tidak ada aplikasi untuk membuka file ini.',
      'Tidak ada file dipilih.',
      'Ukuran file maksimal 25 MB.',
      'Clipboard tidak berisi gambar.',
      'File yang dipilih bukan gambar.',
      'Izin kamera ditolak.',
      'Unduhan terputus. Ketuk ulangi untuk melanjutkan.',
    ];
    late BuildContext english;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: const [InterfaceLanguage.delegate],
        home: Builder(
          builder: (context) {
            english = context;
            return const SizedBox();
          },
        ),
      ),
    );
    final indonesian = RegExp(
      r'\b(tidak|bisa|file ini|sedang|masih|lagi|dari|dikirim|ulang)\b',
    );
    for (final message in said) {
      final shown = uiErrorText(english, StateError(message));
      expect(shown, isNot(contains(message)), reason: message);
      expect(indonesian.hasMatch(shown), isFalse, reason: shown);
    }
  });

  test('sizes and kinds', () {
    expect(fileSize(1468006, indonesian: true), '1,4 MB');
    expect(fileSize(186368, indonesian: false), '182 KB');
    expect(canSendFile('Data.XLSX'), isTrue);
    expect(canSendFile('setup.exe'), isFalse);
    expect(canSendFile('tanpa-akhiran'), isFalse);
    // An app comes from the PC, never the other way.
    expect(fileLook('jarwo-0.1.0.apk'), FileLook.app);
    expect(canSendFile('jarwo-0.1.0.apk'), isFalse);
  });
}
