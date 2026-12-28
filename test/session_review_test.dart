import 'dart:convert';

import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';
import 'package:test/test.dart';

ChatItem plan(String name, Object args, {String result = ''}) =>
    ChatItem(ChatKind.tool, jsonEncode(args), name: name, result: result);

void main() {
  test('uses latest structured plan and counts completed tasks', () {
    final tasks = sessionTasks([
      plan('TodoWrite', {
        'todos': [
          {'content': 'Old', 'status': 'pending'},
        ],
      }),
      plan('update_plan', {
        'plan': [
          {'step': 'Check mobile', 'status': 'completed'},
          {'step': 'Review desktop', 'status': 'in_progress'},
        ],
      }),
    ]);
    expect(tasks.map((t) => t.title), ['Check mobile', 'Review desktop']);
    expect(tasks.where((t) => t.done).length, 1);
    expect(tasks.last.status, TaskStatus.running);
  });

  test('valid empty plan clears previous tasks', () {
    expect(
      sessionTasks([
        plan('TodoWrite', {
          'todos': [
            {'content': 'Old', 'status': 'pending'},
          ],
        }),
        plan('TodoWrite', {'todos': <Object>[]}),
      ]),
      isEmpty,
    );
  });

  test('malformed or failed plan does not overwrite last valid tasks', () {
    final tasks = sessionTasks([
      plan('TodoWrite', {
        'todos': [
          {'content': 'Keep', 'status': 'pending'},
        ],
      }),
      ChatItem(ChatKind.tool, 'not json', name: 'TodoWrite'),
      plan('TodoWrite', {
        'todos': [
          {'content': 'Bad', 'status': 'invented'},
        ],
      }),
      plan('TodoWrite', {
        'todos': [42],
      }),
      plan('read', {'todos': <Object>[]}),
    ]);
    expect(tasks.single.title, 'Keep');
    expect(tasks.single.status, TaskStatus.pending);
  });

  test('normalizes namespaced plan tools without guessing free text', () {
    expect(
      sessionTasks([
        plan('functions.update_plan', {
          'plan': [
            {'step': 'A', 'status': 'pending'},
          ],
        }),
        ChatItem(ChatKind.agent, '- [x] This is prose'),
      ]).single.title,
      'A',
    );
  });

  test('revision draft preserves existing text and names exact file', () {
    final draft = reviewDraft('Draft owner', path: 'web/pricing.css');
    expect(draft, startsWith('Draft owner\n\n'));
    expect(draft, contains('web/pricing.css'));
    expect(reviewDraft('', path: 'a.dart'), isNot(startsWith('\n')));
  });

  test('unified diff marks only content lines and preserves headers', () {
    const patch =
        'diff --git a/a b/a\n--- a/a\n+++ b/a\n@@ -1 +1 @@\n-old\n+new\n same\n';
    final lines = diffLines(patch);
    expect(lines.map((l) => l.mark), [' ', ' ', ' ', ' ', '-', '+', ' ']);
    expect(lines[1].text, '--- a/a');
    expect(lines[4].text, 'old');
    expect(lines[6].text, 'same');
  });
}
