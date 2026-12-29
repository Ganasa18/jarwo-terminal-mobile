import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/workspace.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';

class _Store extends Fake implements CredentialRepository {}

/// A connected PC with one project, its tests and its GitHub.
class WorkPc extends TerminalCubit {
  WorkPc({
    Set<String> capabilities = const {
      'github_v1',
      'tests_list_v1',
      'pipeline_read_v1',
      'pipeline_control_v1',
      'permissions',
    },
  }) : super(_Store()) {
    emit(
      state.copyWith(
        phase: ConnectionPhase.connected,
        capabilities: capabilities,
        workspaces: [
          Workspace.fromJson({'name': 'toko-merchant', 'path': '/toko'}),
        ],
        error: null,
      ),
    );
  }

  final calls = <(String, Json)>[];

  /// The next requests of this type fail like this.
  final broken = <String, Object>{};
  Json tests = {'items': <Json>[], 'chat': <Json>[], 'cards': <Json>[]};
  late Json pull = pullJson();

  @override
  void send(Json frame) {}

  List<Json> of(String type) => [
    for (final (t, p) in calls)
      if (t == type) p,
  ];

  @override
  Future<Json> request(
    String type, [
    Json params = const {},
    Duration timeout = const Duration(seconds: 30),
  ]) async {
    calls.add((type, params));
    if (broken[type] case final error?) throw error;
    return switch (type) {
      'permission_answer' => {'accepted': true},
      'uji_runs' => tests,
      'github_list' => {
        'me': 'aku',
        'counts': {'pulls': 4, 'merged': 34, 'issues': 2, 'closed': 58},
        'items': _items(params),
      },
      'github_pr' => {'me': 'aku', 'pr': pull},
      'github_issue' => {'me': 'aku', 'issue': issueJson()},
      'github_files' => {'items': filesJson()},
      'github_issue_new' => {'number': 132},
      _ => <String, dynamic>{},
    };
  }

  static List<Json> _items(Json params) {
    if (params['query'] != null) return [_pulls[2]];
    if (params['kind'] == 'issue') {
      return params['state'] == 'closed' ? const [] : _issues;
    }
    return params['state'] == 'closed'
        ? [
            row(120, 'Halaman masuk', {'state': 'merged', 'mine': true}),
          ]
        : _pulls;
  }
}

String ago(Duration d) => DateTime.now().subtract(d).toUtc().toIso8601String();

Json row(int number, String title, [Json more = const {}]) => {
  'number': number,
  'title': title,
  'state': 'open',
  'author': 'rani-dev',
  'mine': false,
  'updated': ago(const Duration(minutes: 5)),
  'talk': 0,
  'draft': false,
  'asked': false,
  'review': '',
  'conflicts': false,
  'checks': 'pass',
  ...more,
};

final _pulls = [
  row(128, 'Pendaftaran merchant dengan nomor telepon', {
    'asked': true,
    'review': 'needed',
    'talk': 4,
  }),
  row(127, 'Batas transaksi harian', {
    'mine': true,
    'author': 'aku',
    'checks': 'fail',
  }),
  row(126, 'Perbaiki total di laporan bulanan', {
    'mine': true,
    'author': 'aku',
    'talk': 1,
  }),
  row(125, 'Menu kasir versi baru', {
    'draft': true,
    'author': 'dimas-ui',
    'talk': 2,
  }),
];

final _issues = [
  row(131, 'Nomor telepon ganda masih diterima', {'assigned': true, 'talk': 3}),
  row(117, 'Tombol bayar tertutup keyboard', {'author': 'dimas-ui'}),
];

Json said(int id, String author, String text, {bool mine = false}) => {
  'id': id,
  'author': author,
  'mine': mine,
  'text': text,
  'at': ago(Duration(minutes: 200 - id)),
};

const patch =
    '@@ -40,6 +40,8 @@ import x\n'
    ' export async function daftar(\n'
    '   phone: string, name: string\n'
    ' ) {\n'
    '-  if (await used(name)) {\n'
    '+  if (await used(phone)) {\n'
    "+    throw new Error('Nomor sudah dipakai')\n"
    '   }\n'
    '+  const tel = normal(phone)\n'
    ' }';

List<Json> filesJson() => [
  {
    'path': 'src/daftar/merchant.ts',
    'status': 'modified',
    'add': 3,
    'del': 1,
    'patch': patch,
    'large': false,
  },
  {
    'path': 'src/daftar/tes/merchant.test.ts',
    'status': 'added',
    'add': 58,
    'del': 0,
    'patch': '',
    'large': true,
  },
];

const sha = 'a3f9c21a3f9c21a3f9c21a3f9c21a3f9c21a3f9c';

Json pullJson({bool mine = false, Json more = const {}}) => {
  ...said(
    1,
    mine ? 'aku' : 'rani-dev',
    'Merchant sekarang bisa daftar dengan nomor telepon.<!-- bot -->',
    mine: mine,
  ),
  'number': 128,
  'title': 'Pendaftaran merchant dengan nomor telepon',
  'state': 'open',
  'draft': false,
  'url': 'https://github.com/toko/merchant/pull/128',
  'base': 'main',
  'head': 'daftar-telepon',
  'sha': sha,
  'asked': !mine,
  'review': mine ? '' : 'needed',
  'checks': {'pass': 5, 'wait': 0, 'failed': <String>[]},
  'conflicts': false,
  'blocked': false,
  'ways': ['merge', 'squash'],
  'files': 2,
  'commits_total': 2,
  'commits': [
    {
      'sha': 'c08d5e7c08d5e7',
      'title': 'Form pendaftaran memakai nomor telepon',
      'author': 'rani-dev',
      'at': ago(const Duration(days: 1)),
      'add': 112,
      'del': 41,
    },
    {
      'sha': sha,
      'title': 'Tolak nomor telepon yang sudah dipakai',
      'author': 'rani-dev',
      'at': ago(Duration.zero),
      'add': 34,
      'del': 6,
    },
  ],
  'comments': [said(20, 'dimas-ui', 'Pesan galatnya sudah **jelas**.')],
  'reviews': [
    {...said(30, 'dimas-ui', ''), 'verdict': 'approved'},
  ],
  'threads': [
    {
      'id': 'T1',
      'path': 'src/daftar/merchant.ts',
      'line': 43,
      'old': false,
      'solved': false,
      'can_solve': true,
      'hunk': '@@ -42,2 +42,2 @@\n ) {\n+  if (await used(phone)) {',
      'at': ago(const Duration(minutes: 100)),
      'comments': [
        said(100, 'aku', 'Bagaimana kalau ditulis dengan +62?', mine: true),
        said(110, 'rani-dev', 'Sudah disamakan di baris 46.'),
      ],
    },
  ],
  ...more,
};

Json issueJson() => {
  ...said(1, 'rani-dev', 'Dua merchant bisa memakai nomor yang sama.'),
  'number': 131,
  'title': 'Nomor telepon ganda masih diterima',
  'state': 'open',
  'url': 'https://github.com/toko/merchant/issues/131',
  'labels': ['bug'],
  'comments': [said(20, 'dimas-ui', 'Terjadi juga di HP.')],
};
