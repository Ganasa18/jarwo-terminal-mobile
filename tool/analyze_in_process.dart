// Run with the Flutter tool's package_config when subprocess execution is
// unavailable. This uses the real analyzer, not a substitute type checker.
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';

Future<void> main(List<String> args) async {
  final root = Directory(args.single).absolute.path;
  final collection = AnalysisContextCollection(includedPaths: [root]);
  var issues = 0;
  for (final context in collection.contexts) {
    for (final path in context.contextRoot.analyzedFiles()) {
      if (!path.endsWith('.dart')) continue;
      final result = await context.currentSession.getErrors(path);
      if (result is ErrorsResult) {
        for (final error in result.errors) {
          stdout.writeln(
            '$path:${error.offset}: ${error.errorCode.name}: ${error.message}',
          );
          issues++;
        }
      }
    }
  }
  await collection.dispose();
  stdout.writeln('$issues analyzer findings');
  exitCode = issues == 0 ? 0 : 1;
}
