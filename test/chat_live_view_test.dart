import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_images.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_view.dart';

void main() {
  testWidgets('transcript shows activity in order and keeps tool drill-down', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatView(
            items: [
              ChatItem(
                ChatKind.tool,
                '{"file_path":"lib/a.dart"}',
                name: 'Read',
              ),
              ChatItem(
                ChatKind.tool,
                '{"command":"flutter test"}',
                name: 'Bash',
              ),
            ],
            images: ChatImages((_) async => null),
            busy: false,
            status: '',
            elapsed: '',
            empty: '',
          ),
        ),
      ),
    );
    final read = find.text('Membaca lib/a.dart');
    final run = find.text('Menjalankan flutter test');
    expect(find.text('Aktivitas'), findsOneWidget);
    expect(tester.getTopLeft(read).dy, lessThan(tester.getTopLeft(run).dy));
    await tester.tap(run);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.textContaining('lib/a.dart', findRichText: true), findsWidgets);
  });

  testWidgets('chat follows a new reply in a transcript of the same size', (
    tester,
  ) async {
    final history = List.generate(
      40,
      (index) => ChatItem(ChatKind.agent, 'Old reply $index'),
    );
    final images = ChatImages((_) async => null);

    Widget chat(List<ChatItem> items) => MaterialApp(
      home: Scaffold(
        body: SizedBox(
          height: 280,
          child: ChatView(
            items: items,
            images: images,
            busy: false,
            status: '',
            elapsed: '',
            empty: '',
          ),
        ),
      ),
    );

    await tester.pumpWidget(chat(history));
    final scroll = tester.widget<ListView>(find.byType(ListView)).controller!;
    scroll.jumpTo(180);
    await tester.pump();
    expect(scroll.offset, 180);

    final next = [...history.skip(1), ChatItem(ChatKind.agent, 'New reply')];
    await tester.pumpWidget(chat(next));
    await tester.pumpAndSettle();
    expect(scroll.offset, 0);
    expect(find.text('New reply'), findsOneWidget);

    scroll.jumpTo(550);
    await tester.pump();
    await tester.pumpWidget(
      chat([...next.skip(1), ChatItem(ChatKind.agent, 'Another reply')]),
    );
    await tester.pumpAndSettle();
    expect(scroll.offset, 550);
    expect(find.byTooltip('Ke pesan terbaru'), findsOneWidget);
  });
}
