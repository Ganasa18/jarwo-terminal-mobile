import 'package:jarwo_terminal_mobile/core/utils/json.dart';

/// Pull requests and issues as the PC reads them from GitHub.
/// Contract: the PC repo's docs/mobile/github.md.

int _time(Json j, String key) =>
    DateTime.tryParse(text(j, key))?.millisecondsSinceEpoch ?? 0;

/// A pull request or an issue in a list.
class GithubRow {
  const GithubRow({
    required this.number,
    required this.title,
    required this.state,
    required this.author,
    this.mine = false,
    this.updated = 0,
    this.talk = 0,
    this.draft = false,
    this.asked = false,
    this.assigned = false,
    this.review = '',
    this.checks = '',
    this.conflicts,
  });

  GithubRow.fromJson(Json j)
    : number = _int(j, 'number'),
      title = text(j, 'title'),
      state = text(j, 'state'),
      author = text(j, 'author'),
      mine = j['mine'] == true,
      updated = _time(j, 'updated'),
      talk = _int(j, 'talk'),
      draft = j['draft'] == true,
      asked = j['asked'] == true,
      assigned = j['assigned'] == true,
      review = text(j, 'review'),
      checks = j['checks'] is Json
          ? PullChecks.fromJson(j['checks'] as Json).sum
          : text(j, 'checks'),
      conflicts = j['conflicts'] as bool?;

  final int number, updated, talk;
  final String title;

  /// "open", "merged" or "closed".
  final String state;
  final String author;
  final bool mine, draft;

  /// The owner's review was asked for.
  final bool asked;
  final bool assigned;

  /// "approved", "changes", "needed", or "" when the repository asks for none.
  final String review;

  /// "pass", "fail", "wait", or "" without checks.
  final String checks;

  /// Null: GitHub does not know yet.
  final bool? conflicts;

  bool get open => state == 'open';

  /// Nothing GitHub knows of stands in the way of merging it.
  bool get ready =>
      open &&
      !draft &&
      conflicts == false &&
      (checks == 'pass' || checks.isEmpty) &&
      (review == 'approved' || review.isEmpty);

  /// It does not go on without the owner.
  bool get needsReview => open && asked && !mine && !draft;
  bool get needsYou =>
      needsReview || open && mine && (ready || review == 'changes' && !draft);

  /// For an issue.
  bool get forYou => assigned || mine;
}

int _int(Json j, String key) => number(j, key);

class GithubCounts {
  const GithubCounts({
    this.pulls = 0,
    this.merged = 0,
    this.issues = 0,
    this.closed = 0,
  });

  GithubCounts.fromJson(Json j)
    : pulls = number(j, 'pulls'),
      merged = number(j, 'merged'),
      issues = number(j, 'issues'),
      closed = number(j, 'closed');

  final int pulls, merged, issues, closed;
}

class PullChecks {
  PullChecks.fromJson(Json j)
    : pass = number(j, 'pass'),
      wait = number(j, 'wait'),
      failed = _names(j['failed']);

  final int pass, wait;

  /// The names of those that failed.
  final List<String> failed;

  String get sum => failed.isNotEmpty
      ? 'fail'
      : wait > 0
      ? 'wait'
      : pass > 0
      ? 'pass'
      : '';
}

List<String> _names(Object? value) =>
    value is List ? value.whereType<String>().toList() : const [];

class GithubComment {
  GithubComment.fromJson(Json j)
    : id = number(j, 'id'),
      author = text(j, 'author'),
      mine = j['mine'] == true,
      // What a bot hides in its comment is not for reading.
      body = text(
        j,
        'text',
      ).replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '').trim(),
      at = _time(j, 'at'),
      verdict = text(j, 'verdict');

  final int id, at;
  final String author, body;
  final bool mine;

  /// Of a review: "approved", "changes" or "comment".
  final String verdict;
}

/// Comments on one line of a changed file.
class GithubThread {
  GithubThread.fromJson(Json j)
    : id = text(j, 'id'),
      path = text(j, 'path'),
      line = (j['line'] as num?)?.toInt(),
      old = j['old'] == true,
      solved = j['solved'] == true,
      canSolve = j['can_solve'] == true,
      hunk = text(j, 'hunk'),
      at = _time(j, 'at'),
      comments = objects(j['comments']).map(GithubComment.fromJson).toList();

  final String id, path, hunk;

  /// Null once the file moved on without that line.
  final int? line;

  /// On a line that was removed.
  final bool old;
  final bool solved, canSolve;
  final int at;
  final List<GithubComment> comments;
}

class PullCommit {
  PullCommit.fromJson(Json j)
    : sha = text(j, 'sha'),
      title = text(j, 'title'),
      author = text(j, 'author'),
      at = _time(j, 'at'),
      add = number(j, 'add'),
      del = number(j, 'del');

  final String sha, title, author;
  final int at, add, del;
  String get short => sha.length > 7 ? sha.substring(0, 7) : sha;
}

class PullRequest {
  PullRequest.fromJson(Json j)
    : row = GithubRow.fromJson(j),
      body = GithubComment.fromJson(j),
      url = text(j, 'url'),
      base = text(j, 'base'),
      head = text(j, 'head'),
      sha = text(j, 'sha'),
      checks = PullChecks.fromJson(
        j['checks'] is Json ? j['checks'] as Json : const {},
      ),
      blocked = j['blocked'] == true,
      ways = _names(j['ways']),
      files = number(j, 'files'),
      commitsTotal = number(j, 'commits_total'),
      commits = objects(j['commits']).map(PullCommit.fromJson).toList(),
      comments = objects(j['comments']).map(GithubComment.fromJson).toList(),
      reviews = objects(j['reviews']).map(GithubComment.fromJson).toList(),
      threads = objects(j['threads']).map(GithubThread.fromJson).toList();

  final GithubRow row;

  /// What its author wrote about it.
  final GithubComment body;
  final String url, base, head;

  /// The newest commit: a review and a merge are about exactly this one.
  final String sha;
  final PullChecks checks;

  /// A rule of the repository is not met yet.
  final bool blocked;

  /// How the owner may merge it; empty without the right to.
  final List<String> ways;
  final int files, commitsTotal;
  final List<PullCommit> commits;
  final List<GithubComment> comments, reviews;
  final List<GithubThread> threads;

  bool get canMerge => row.open && ways.isNotEmpty;
  bool get mergeable =>
      canMerge && !row.draft && row.conflicts == false && !blocked;
  int get talk =>
      comments.length +
      reviews.length +
      threads.fold(0, (n, t) => n + t.comments.length);
}

class GithubIssue {
  GithubIssue.fromJson(Json j)
    : row = GithubRow.fromJson(j),
      body = GithubComment.fromJson(j),
      url = text(j, 'url'),
      labels = _names(j['labels']),
      comments = objects(j['comments']).map(GithubComment.fromJson).toList();

  final GithubRow row;
  final GithubComment body;
  final String url;
  final List<String> labels;
  final List<GithubComment> comments;
}

/// A changed file of a pull request or a commit.
class PatchFile {
  PatchFile.fromJson(Json j)
    : path = text(j, 'path'),
      was = text(j, 'was'),
      status = text(j, 'status'),
      add = number(j, 'add'),
      del = number(j, 'del'),
      patch = text(j, 'patch'),
      large = j['large'] == true;

  final String path;

  /// Its path before a rename.
  final String was;

  /// "added", "removed", "modified", "renamed"…
  final String status;
  final int add, del;
  final String patch;

  /// Too large to be sent.
  final bool large;

  String get name => path.split('/').last;
  String get folder =>
      path.contains('/') ? path.substring(0, path.lastIndexOf('/')) : '';
}

/// A comment on a line that goes with the owner's next review.
class LineDraft {
  const LineDraft({
    required this.path,
    required this.line,
    required this.old,
    required this.text,
  });
  final String path, text;
  final int line;
  final bool old;

  Json toJson() => {
    'path': path,
    'line': line,
    'side': old ? 'old' : 'new',
    'text': text,
  };
}
