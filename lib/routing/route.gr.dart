// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:typed_data' as _i47;

import 'package:auto_route/auto_route.dart' as _i41;
import 'package:collection/collection.dart' as _i49;
import 'package:flutter/material.dart' as _i42;
import 'package:jarwo_terminal_mobile/bloc/github/pull_cubit.dart' as _i43;
import 'package:jarwo_terminal_mobile/core/utils/json.dart' as _i56;
import 'package:jarwo_terminal_mobile/domain/models/github/github.dart' as _i44;
import 'package:jarwo_terminal_mobile/domain/models/session/design.dart'
    as _i46;
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart'
    as _i54;
import 'package:jarwo_terminal_mobile/presentation/github/commit_screen.dart'
    as _i5;
import 'package:jarwo_terminal_mobile/presentation/github/github_screen.dart'
    as _i11;
import 'package:jarwo_terminal_mobile/presentation/github/issue_screen.dart'
    as _i14;
import 'package:jarwo_terminal_mobile/presentation/github/new_issue_screen.dart'
    as _i18;
import 'package:jarwo_terminal_mobile/presentation/github/patch_screen.dart'
    as _i21;
import 'package:jarwo_terminal_mobile/presentation/github/pull_screen.dart'
    as _i23;
import 'package:jarwo_terminal_mobile/presentation/home/home_screen.dart'
    as _i12;
import 'package:jarwo_terminal_mobile/presentation/main/main_screen.dart'
    as _i15;
import 'package:jarwo_terminal_mobile/presentation/more/more_screen.dart'
    as _i16;
import 'package:jarwo_terminal_mobile/presentation/pairing/pair_screen.dart'
    as _i20;
import 'package:jarwo_terminal_mobile/presentation/pairing/qr_scanner_screen.dart'
    as _i26;
import 'package:jarwo_terminal_mobile/presentation/pipeline/blueprint_list_screen.dart'
    as _i1;
import 'package:jarwo_terminal_mobile/presentation/pipeline/blueprint_screen.dart'
    as _i2;
import 'package:jarwo_terminal_mobile/presentation/pipeline/design_image_screen.dart'
    as _i7;
import 'package:jarwo_terminal_mobile/presentation/pipeline/document_screen.dart'
    as _i9;
import 'package:jarwo_terminal_mobile/presentation/pipeline/flow_diagram_screen.dart'
    as _i10;
import 'package:jarwo_terminal_mobile/presentation/pipeline/interview_screen.dart'
    as _i13;
import 'package:jarwo_terminal_mobile/presentation/pipeline/new_blueprint_screen.dart'
    as _i17;
import 'package:jarwo_terminal_mobile/presentation/pipeline/review_screen.dart'
    as _i27;
import 'package:jarwo_terminal_mobile/presentation/pipeline/road_screen.dart'
    as _i28;
import 'package:jarwo_terminal_mobile/presentation/pipeline/stage_screen.dart'
    as _i30;
import 'package:jarwo_terminal_mobile/presentation/pipeline/task_screen.dart'
    as _i31;
import 'package:jarwo_terminal_mobile/presentation/session/changes_screen.dart'
    as _i4;
import 'package:jarwo_terminal_mobile/presentation/session/design_compare_screen.dart'
    as _i6;
import 'package:jarwo_terminal_mobile/presentation/session/design_preview_screen.dart'
    as _i8;
import 'package:jarwo_terminal_mobile/presentation/session/open_chat_screen.dart'
    as _i19;
import 'package:jarwo_terminal_mobile/presentation/session/permission_screen.dart'
    as _i22;
import 'package:jarwo_terminal_mobile/presentation/session/qa_detail_screen.dart'
    as _i24;
import 'package:jarwo_terminal_mobile/presentation/session/qa_player_screen.dart'
    as _i25;
import 'package:jarwo_terminal_mobile/presentation/session/session_screen.dart'
    as _i29;
import 'package:jarwo_terminal_mobile/presentation/session/test_full_screen.dart'
    as _i32;
import 'package:jarwo_terminal_mobile/presentation/session/test_watch_screen.dart'
    as _i33;
import 'package:jarwo_terminal_mobile/presentation/session/turn_comment_screen.dart'
    as _i36;
import 'package:jarwo_terminal_mobile/presentation/session/turn_restore_screen.dart'
    as _i37;
import 'package:jarwo_terminal_mobile/presentation/session/turn_review_screen.dart'
    as _i38;
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_images.dart'
    as _i45;
import 'package:jarwo_terminal_mobile/presentation/session/widgets/design_parts.dart'
    as _i48;
import 'package:jarwo_terminal_mobile/presentation/session/widgets/file_card.dart'
    as _i53;
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_feed.dart'
    as _i50;
import 'package:jarwo_terminal_mobile/presentation/session/widgets/test_feed.dart'
    as _i52;
import 'package:jarwo_terminal_mobile/presentation/session/widgets/turn_reviews.dart'
    as _i55;
import 'package:jarwo_terminal_mobile/presentation/usage/token_usage_screen.dart'
    as _i35;
import 'package:jarwo_terminal_mobile/presentation/work/card_test_screen.dart'
    as _i3;
import 'package:jarwo_terminal_mobile/presentation/work/tests_screen.dart'
    as _i34;
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_item.dart'
    as _i57;
import 'package:jarwo_terminal_mobile/presentation/work/work_item_screen.dart'
    as _i39;
import 'package:jarwo_terminal_mobile/presentation/work/work_screen.dart'
    as _i40;
import 'package:video_player/video_player.dart' as _i51;

/// generated route for
/// [_i1.BlueprintListScreen]
class BlueprintListRoute extends _i41.PageRouteInfo<BlueprintListRouteArgs> {
  BlueprintListRoute({
    _i42.Key? key,
    bool log = false,
    String blueprint = '',
    List<_i41.PageRouteInfo>? children,
  }) : super(
         BlueprintListRoute.name,
         args: BlueprintListRouteArgs(key: key, log: log, blueprint: blueprint),
         initialChildren: children,
       );

  static const String name = 'BlueprintListRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<BlueprintListRouteArgs>(
        orElse: () => const BlueprintListRouteArgs(),
      );
      return _i1.BlueprintListScreen(
        key: args.key,
        log: args.log,
        blueprint: args.blueprint,
      );
    },
  );
}

class BlueprintListRouteArgs {
  const BlueprintListRouteArgs({
    this.key,
    this.log = false,
    this.blueprint = '',
  });

  final _i42.Key? key;

  final bool log;

  final String blueprint;

  @override
  String toString() {
    return 'BlueprintListRouteArgs{key: $key, log: $log, blueprint: $blueprint}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! BlueprintListRouteArgs) return false;
    return key == other.key && log == other.log && blueprint == other.blueprint;
  }

  @override
  int get hashCode => key.hashCode ^ log.hashCode ^ blueprint.hashCode;
}

/// generated route for
/// [_i2.BlueprintScreen]
class BlueprintRoute extends _i41.PageRouteInfo<BlueprintRouteArgs> {
  BlueprintRoute({
    _i42.Key? key,
    required String name,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         BlueprintRoute.name,
         args: BlueprintRouteArgs(key: key, name: name),
         initialChildren: children,
       );

  static const String name = 'BlueprintRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<BlueprintRouteArgs>();
      return _i2.BlueprintScreen(key: args.key, name: args.name);
    },
  );
}

class BlueprintRouteArgs {
  const BlueprintRouteArgs({this.key, required this.name});

  final _i42.Key? key;

  final String name;

  @override
  String toString() {
    return 'BlueprintRouteArgs{key: $key, name: $name}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! BlueprintRouteArgs) return false;
    return key == other.key && name == other.name;
  }

  @override
  int get hashCode => key.hashCode ^ name.hashCode;
}

/// generated route for
/// [_i3.CardTestScreen]
class CardTestRoute extends _i41.PageRouteInfo<CardTestRouteArgs> {
  CardTestRoute({
    _i42.Key? key,
    required String name,
    required String id,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         CardTestRoute.name,
         args: CardTestRouteArgs(key: key, name: name, id: id),
         initialChildren: children,
       );

  static const String name = 'CardTestRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<CardTestRouteArgs>();
      return _i3.CardTestScreen(key: args.key, name: args.name, id: args.id);
    },
  );
}

class CardTestRouteArgs {
  const CardTestRouteArgs({this.key, required this.name, required this.id});

  final _i42.Key? key;

  final String name;

  final String id;

  @override
  String toString() {
    return 'CardTestRouteArgs{key: $key, name: $name, id: $id}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! CardTestRouteArgs) return false;
    return key == other.key && name == other.name && id == other.id;
  }

  @override
  int get hashCode => key.hashCode ^ name.hashCode ^ id.hashCode;
}

/// generated route for
/// [_i4.ChangesScreen]
class ChangesRoute extends _i41.PageRouteInfo<ChangesRouteArgs> {
  ChangesRoute({
    _i42.Key? key,
    required String sessionId,
    void Function(String?, bool)? onDraft,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         ChangesRoute.name,
         args: ChangesRouteArgs(
           key: key,
           sessionId: sessionId,
           onDraft: onDraft,
         ),
         initialChildren: children,
       );

  static const String name = 'ChangesRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<ChangesRouteArgs>();
      return _i4.ChangesScreen(
        key: args.key,
        sessionId: args.sessionId,
        onDraft: args.onDraft,
      );
    },
  );
}

class ChangesRouteArgs {
  const ChangesRouteArgs({this.key, required this.sessionId, this.onDraft});

  final _i42.Key? key;

  final String sessionId;

  final void Function(String?, bool)? onDraft;

  @override
  String toString() {
    return 'ChangesRouteArgs{key: $key, sessionId: $sessionId, onDraft: $onDraft}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ChangesRouteArgs) return false;
    return key == other.key && sessionId == other.sessionId;
  }

  @override
  int get hashCode => key.hashCode ^ sessionId.hashCode;
}

/// generated route for
/// [_i5.CommitScreen]
class CommitRoute extends _i41.PageRouteInfo<CommitRouteArgs> {
  CommitRoute({
    _i42.Key? key,
    required _i43.PullCubit pull,
    required _i44.PullCommit commit,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         CommitRoute.name,
         args: CommitRouteArgs(key: key, pull: pull, commit: commit),
         initialChildren: children,
       );

  static const String name = 'CommitRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<CommitRouteArgs>();
      return _i5.CommitScreen(
        key: args.key,
        pull: args.pull,
        commit: args.commit,
      );
    },
  );
}

class CommitRouteArgs {
  const CommitRouteArgs({this.key, required this.pull, required this.commit});

  final _i42.Key? key;

  final _i43.PullCubit pull;

  final _i44.PullCommit commit;

  @override
  String toString() {
    return 'CommitRouteArgs{key: $key, pull: $pull, commit: $commit}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! CommitRouteArgs) return false;
    return key == other.key && pull == other.pull && commit == other.commit;
  }

  @override
  int get hashCode => key.hashCode ^ pull.hashCode ^ commit.hashCode;
}

/// generated route for
/// [_i6.DesignCompareScreen]
class DesignCompareRoute extends _i41.PageRouteInfo<DesignCompareRouteArgs> {
  DesignCompareRoute({
    _i42.Key? key,
    required String screen,
    required _i45.ChatImages images,
    required (_i46.DesignSet, _i46.DesignImage) before,
    required (_i46.DesignSet, _i46.DesignImage) after,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         DesignCompareRoute.name,
         args: DesignCompareRouteArgs(
           key: key,
           screen: screen,
           images: images,
           before: before,
           after: after,
         ),
         initialChildren: children,
       );

  static const String name = 'DesignCompareRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<DesignCompareRouteArgs>();
      return _i6.DesignCompareScreen(
        key: args.key,
        screen: args.screen,
        images: args.images,
        before: args.before,
        after: args.after,
      );
    },
  );
}

class DesignCompareRouteArgs {
  const DesignCompareRouteArgs({
    this.key,
    required this.screen,
    required this.images,
    required this.before,
    required this.after,
  });

  final _i42.Key? key;

  final String screen;

  final _i45.ChatImages images;

  final (_i46.DesignSet, _i46.DesignImage) before;

  final (_i46.DesignSet, _i46.DesignImage) after;

  @override
  String toString() {
    return 'DesignCompareRouteArgs{key: $key, screen: $screen, images: $images, before: $before, after: $after}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! DesignCompareRouteArgs) return false;
    return key == other.key &&
        screen == other.screen &&
        images == other.images &&
        before == other.before &&
        after == other.after;
  }

  @override
  int get hashCode =>
      key.hashCode ^
      screen.hashCode ^
      images.hashCode ^
      before.hashCode ^
      after.hashCode;
}

/// generated route for
/// [_i7.DesignImageScreen]
class DesignImageRoute extends _i41.PageRouteInfo<DesignImageRouteArgs> {
  DesignImageRoute({
    _i42.Key? key,
    required String title,
    required _i47.Uint8List bytes,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         DesignImageRoute.name,
         args: DesignImageRouteArgs(key: key, title: title, bytes: bytes),
         initialChildren: children,
       );

  static const String name = 'DesignImageRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<DesignImageRouteArgs>();
      return _i7.DesignImageScreen(
        key: args.key,
        title: args.title,
        bytes: args.bytes,
      );
    },
  );
}

class DesignImageRouteArgs {
  const DesignImageRouteArgs({
    this.key,
    required this.title,
    required this.bytes,
  });

  final _i42.Key? key;

  final String title;

  final _i47.Uint8List bytes;

  @override
  String toString() {
    return 'DesignImageRouteArgs{key: $key, title: $title, bytes: $bytes}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! DesignImageRouteArgs) return false;
    return key == other.key && title == other.title && bytes == other.bytes;
  }

  @override
  int get hashCode => key.hashCode ^ title.hashCode ^ bytes.hashCode;
}

/// generated route for
/// [_i8.DesignPreviewScreen]
class DesignPreviewRoute extends _i41.PageRouteInfo<DesignPreviewRouteArgs> {
  DesignPreviewRoute({
    _i42.Key? key,
    required _i46.DesignSet set,
    required _i45.ChatImages images,
    required _i48.DesignActions actions,
    required int start,
    required String theme,
    required Iterable<_i46.DesignSet> history,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         DesignPreviewRoute.name,
         args: DesignPreviewRouteArgs(
           key: key,
           set: set,
           images: images,
           actions: actions,
           start: start,
           theme: theme,
           history: history,
         ),
         initialChildren: children,
       );

  static const String name = 'DesignPreviewRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<DesignPreviewRouteArgs>();
      return _i8.DesignPreviewScreen(
        key: args.key,
        set: args.set,
        images: args.images,
        actions: args.actions,
        start: args.start,
        theme: args.theme,
        history: args.history,
      );
    },
  );
}

class DesignPreviewRouteArgs {
  const DesignPreviewRouteArgs({
    this.key,
    required this.set,
    required this.images,
    required this.actions,
    required this.start,
    required this.theme,
    required this.history,
  });

  final _i42.Key? key;

  final _i46.DesignSet set;

  final _i45.ChatImages images;

  final _i48.DesignActions actions;

  final int start;

  final String theme;

  final Iterable<_i46.DesignSet> history;

  @override
  String toString() {
    return 'DesignPreviewRouteArgs{key: $key, set: $set, images: $images, actions: $actions, start: $start, theme: $theme, history: $history}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! DesignPreviewRouteArgs) return false;
    return key == other.key &&
        set == other.set &&
        images == other.images &&
        actions == other.actions &&
        start == other.start &&
        theme == other.theme &&
        const _i49.IterableEquality<_i46.DesignSet>().equals(
          history,
          other.history,
        );
  }

  @override
  int get hashCode =>
      key.hashCode ^
      set.hashCode ^
      images.hashCode ^
      actions.hashCode ^
      start.hashCode ^
      theme.hashCode ^
      const _i49.IterableEquality<_i46.DesignSet>().hash(history);
}

/// generated route for
/// [_i9.DocumentScreen]
class DocumentRoute extends _i41.PageRouteInfo<DocumentRouteArgs> {
  DocumentRoute({
    _i42.Key? key,
    required String name,
    required String file,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         DocumentRoute.name,
         args: DocumentRouteArgs(key: key, name: name, file: file),
         initialChildren: children,
       );

  static const String name = 'DocumentRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<DocumentRouteArgs>();
      return _i9.DocumentScreen(
        key: args.key,
        name: args.name,
        file: args.file,
      );
    },
  );
}

class DocumentRouteArgs {
  const DocumentRouteArgs({this.key, required this.name, required this.file});

  final _i42.Key? key;

  final String name;

  final String file;

  @override
  String toString() {
    return 'DocumentRouteArgs{key: $key, name: $name, file: $file}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! DocumentRouteArgs) return false;
    return key == other.key && name == other.name && file == other.file;
  }

  @override
  int get hashCode => key.hashCode ^ name.hashCode ^ file.hashCode;
}

/// generated route for
/// [_i10.FlowDiagramScreen]
class FlowDiagramRoute extends _i41.PageRouteInfo<FlowDiagramRouteArgs> {
  FlowDiagramRoute({
    _i42.Key? key,
    required String blueprint,
    required String diagram,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         FlowDiagramRoute.name,
         args: FlowDiagramRouteArgs(
           key: key,
           blueprint: blueprint,
           diagram: diagram,
         ),
         initialChildren: children,
       );

  static const String name = 'FlowDiagramRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<FlowDiagramRouteArgs>();
      return _i10.FlowDiagramScreen(
        key: args.key,
        blueprint: args.blueprint,
        diagram: args.diagram,
      );
    },
  );
}

class FlowDiagramRouteArgs {
  const FlowDiagramRouteArgs({
    this.key,
    required this.blueprint,
    required this.diagram,
  });

  final _i42.Key? key;

  final String blueprint;

  final String diagram;

  @override
  String toString() {
    return 'FlowDiagramRouteArgs{key: $key, blueprint: $blueprint, diagram: $diagram}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! FlowDiagramRouteArgs) return false;
    return key == other.key &&
        blueprint == other.blueprint &&
        diagram == other.diagram;
  }

  @override
  int get hashCode => key.hashCode ^ blueprint.hashCode ^ diagram.hashCode;
}

/// generated route for
/// [_i11.GithubScreen]
class GithubRoute extends _i41.PageRouteInfo<void> {
  const GithubRoute({List<_i41.PageRouteInfo>? children})
    : super(GithubRoute.name, initialChildren: children);

  static const String name = 'GithubRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      return const _i11.GithubScreen();
    },
  );
}

/// generated route for
/// [_i12.HomeScreen]
class HomeRoute extends _i41.PageRouteInfo<void> {
  const HomeRoute({List<_i41.PageRouteInfo>? children})
    : super(HomeRoute.name, initialChildren: children);

  static const String name = 'HomeRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      return const _i12.HomeScreen();
    },
  );
}

/// generated route for
/// [_i13.InterviewScreen]
class InterviewRoute extends _i41.PageRouteInfo<InterviewRouteArgs> {
  InterviewRoute({
    _i42.Key? key,
    required String name,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         InterviewRoute.name,
         args: InterviewRouteArgs(key: key, name: name),
         initialChildren: children,
       );

  static const String name = 'InterviewRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<InterviewRouteArgs>();
      return _i13.InterviewScreen(key: args.key, name: args.name);
    },
  );
}

class InterviewRouteArgs {
  const InterviewRouteArgs({this.key, required this.name});

  final _i42.Key? key;

  final String name;

  @override
  String toString() {
    return 'InterviewRouteArgs{key: $key, name: $name}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! InterviewRouteArgs) return false;
    return key == other.key && name == other.name;
  }

  @override
  int get hashCode => key.hashCode ^ name.hashCode;
}

/// generated route for
/// [_i14.IssueScreen]
class IssueRoute extends _i41.PageRouteInfo<IssueRouteArgs> {
  IssueRoute({
    _i42.Key? key,
    required int number,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         IssueRoute.name,
         args: IssueRouteArgs(key: key, number: number),
         initialChildren: children,
       );

  static const String name = 'IssueRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<IssueRouteArgs>();
      return _i14.IssueScreen(key: args.key, number: args.number);
    },
  );
}

class IssueRouteArgs {
  const IssueRouteArgs({this.key, required this.number});

  final _i42.Key? key;

  final int number;

  @override
  String toString() {
    return 'IssueRouteArgs{key: $key, number: $number}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! IssueRouteArgs) return false;
    return key == other.key && number == other.number;
  }

  @override
  int get hashCode => key.hashCode ^ number.hashCode;
}

/// generated route for
/// [_i15.MainScreen]
class MainRoute extends _i41.PageRouteInfo<void> {
  const MainRoute({List<_i41.PageRouteInfo>? children})
    : super(MainRoute.name, initialChildren: children);

  static const String name = 'MainRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      return const _i15.MainScreen();
    },
  );
}

/// generated route for
/// [_i16.MoreScreen]
class MoreRoute extends _i41.PageRouteInfo<void> {
  const MoreRoute({List<_i41.PageRouteInfo>? children})
    : super(MoreRoute.name, initialChildren: children);

  static const String name = 'MoreRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      return const _i16.MoreScreen();
    },
  );
}

/// generated route for
/// [_i17.NewBlueprintScreen]
class NewBlueprintRoute extends _i41.PageRouteInfo<void> {
  const NewBlueprintRoute({List<_i41.PageRouteInfo>? children})
    : super(NewBlueprintRoute.name, initialChildren: children);

  static const String name = 'NewBlueprintRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      return const _i17.NewBlueprintScreen();
    },
  );
}

/// generated route for
/// [_i18.NewIssueScreen]
class NewIssueRoute extends _i41.PageRouteInfo<void> {
  const NewIssueRoute({List<_i41.PageRouteInfo>? children})
    : super(NewIssueRoute.name, initialChildren: children);

  static const String name = 'NewIssueRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      return const _i18.NewIssueScreen();
    },
  );
}

/// generated route for
/// [_i19.OpenChatScreen]
class OpenChatRoute extends _i41.PageRouteInfo<void> {
  const OpenChatRoute({List<_i41.PageRouteInfo>? children})
    : super(OpenChatRoute.name, initialChildren: children);

  static const String name = 'OpenChatRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      return const _i19.OpenChatScreen();
    },
  );
}

/// generated route for
/// [_i20.PairScreen]
class PairRoute extends _i41.PageRouteInfo<void> {
  const PairRoute({List<_i41.PageRouteInfo>? children})
    : super(PairRoute.name, initialChildren: children);

  static const String name = 'PairRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      return const _i20.PairScreen();
    },
  );
}

/// generated route for
/// [_i21.PatchScreen]
class PatchRoute extends _i41.PageRouteInfo<PatchRouteArgs> {
  PatchRoute({
    _i42.Key? key,
    required List<_i44.PatchFile> files,
    required int at,
    _i43.PullCubit? pull,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         PatchRoute.name,
         args: PatchRouteArgs(key: key, files: files, at: at, pull: pull),
         initialChildren: children,
       );

  static const String name = 'PatchRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<PatchRouteArgs>();
      return _i21.PatchScreen(
        key: args.key,
        files: args.files,
        at: args.at,
        pull: args.pull,
      );
    },
  );
}

class PatchRouteArgs {
  const PatchRouteArgs({
    this.key,
    required this.files,
    required this.at,
    this.pull,
  });

  final _i42.Key? key;

  final List<_i44.PatchFile> files;

  final int at;

  final _i43.PullCubit? pull;

  @override
  String toString() {
    return 'PatchRouteArgs{key: $key, files: $files, at: $at, pull: $pull}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! PatchRouteArgs) return false;
    return key == other.key &&
        const _i49.ListEquality<_i44.PatchFile>().equals(files, other.files) &&
        at == other.at &&
        pull == other.pull;
  }

  @override
  int get hashCode =>
      key.hashCode ^
      const _i49.ListEquality<_i44.PatchFile>().hash(files) ^
      at.hashCode ^
      pull.hashCode;
}

/// generated route for
/// [_i22.PermissionScreen]
class PermissionRoute extends _i41.PageRouteInfo<PermissionRouteArgs> {
  PermissionRoute({
    _i42.Key? key,
    required String sessionId,
    required String permissionId,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         PermissionRoute.name,
         args: PermissionRouteArgs(
           key: key,
           sessionId: sessionId,
           permissionId: permissionId,
         ),
         initialChildren: children,
       );

  static const String name = 'PermissionRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<PermissionRouteArgs>();
      return _i22.PermissionScreen(
        key: args.key,
        sessionId: args.sessionId,
        permissionId: args.permissionId,
      );
    },
  );
}

class PermissionRouteArgs {
  const PermissionRouteArgs({
    this.key,
    required this.sessionId,
    required this.permissionId,
  });

  final _i42.Key? key;

  final String sessionId;

  final String permissionId;

  @override
  String toString() {
    return 'PermissionRouteArgs{key: $key, sessionId: $sessionId, permissionId: $permissionId}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! PermissionRouteArgs) return false;
    return key == other.key &&
        sessionId == other.sessionId &&
        permissionId == other.permissionId;
  }

  @override
  int get hashCode => key.hashCode ^ sessionId.hashCode ^ permissionId.hashCode;
}

/// generated route for
/// [_i23.PullScreen]
class PullRoute extends _i41.PageRouteInfo<PullRouteArgs> {
  PullRoute({
    _i42.Key? key,
    required int number,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         PullRoute.name,
         args: PullRouteArgs(key: key, number: number),
         initialChildren: children,
       );

  static const String name = 'PullRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<PullRouteArgs>();
      return _i23.PullScreen(key: args.key, number: args.number);
    },
  );
}

class PullRouteArgs {
  const PullRouteArgs({this.key, required this.number});

  final _i42.Key? key;

  final int number;

  @override
  String toString() {
    return 'PullRouteArgs{key: $key, number: $number}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! PullRouteArgs) return false;
    return key == other.key && number == other.number;
  }

  @override
  int get hashCode => key.hashCode ^ number.hashCode;
}

/// generated route for
/// [_i24.QaDetailScreen]
class QaDetailRoute extends _i41.PageRouteInfo<QaDetailRouteArgs> {
  QaDetailRoute({
    _i42.Key? key,
    required _i50.QaFeed feed,
    required String id,
    required String cwd,
    required _i42.ValueChanged<String>? draft,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         QaDetailRoute.name,
         args: QaDetailRouteArgs(
           key: key,
           feed: feed,
           id: id,
           cwd: cwd,
           draft: draft,
         ),
         initialChildren: children,
       );

  static const String name = 'QaDetailRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<QaDetailRouteArgs>();
      return _i24.QaDetailScreen(
        key: args.key,
        feed: args.feed,
        id: args.id,
        cwd: args.cwd,
        draft: args.draft,
      );
    },
  );
}

class QaDetailRouteArgs {
  const QaDetailRouteArgs({
    this.key,
    required this.feed,
    required this.id,
    required this.cwd,
    required this.draft,
  });

  final _i42.Key? key;

  final _i50.QaFeed feed;

  final String id;

  final String cwd;

  final _i42.ValueChanged<String>? draft;

  @override
  String toString() {
    return 'QaDetailRouteArgs{key: $key, feed: $feed, id: $id, cwd: $cwd, draft: $draft}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! QaDetailRouteArgs) return false;
    return key == other.key &&
        feed == other.feed &&
        id == other.id &&
        cwd == other.cwd &&
        draft == other.draft;
  }

  @override
  int get hashCode =>
      key.hashCode ^
      feed.hashCode ^
      id.hashCode ^
      cwd.hashCode ^
      draft.hashCode;
}

/// generated route for
/// [_i25.QaPlayerScreen]
class QaPlayerRoute extends _i41.PageRouteInfo<QaPlayerRouteArgs> {
  QaPlayerRoute({
    _i42.Key? key,
    required _i51.VideoPlayerController player,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         QaPlayerRoute.name,
         args: QaPlayerRouteArgs(key: key, player: player),
         initialChildren: children,
       );

  static const String name = 'QaPlayerRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<QaPlayerRouteArgs>();
      return _i25.QaPlayerScreen(key: args.key, player: args.player);
    },
  );
}

class QaPlayerRouteArgs {
  const QaPlayerRouteArgs({this.key, required this.player});

  final _i42.Key? key;

  final _i51.VideoPlayerController player;

  @override
  String toString() {
    return 'QaPlayerRouteArgs{key: $key, player: $player}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! QaPlayerRouteArgs) return false;
    return key == other.key && player == other.player;
  }

  @override
  int get hashCode => key.hashCode ^ player.hashCode;
}

/// generated route for
/// [_i26.QrScannerScreen]
class QrScannerRoute extends _i41.PageRouteInfo<void> {
  const QrScannerRoute({List<_i41.PageRouteInfo>? children})
    : super(QrScannerRoute.name, initialChildren: children);

  static const String name = 'QrScannerRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      return const _i26.QrScannerScreen();
    },
  );
}

/// generated route for
/// [_i27.ReviewScreen]
class ReviewRoute extends _i41.PageRouteInfo<ReviewRouteArgs> {
  ReviewRoute({
    _i42.Key? key,
    required String name,
    required String stage,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         ReviewRoute.name,
         args: ReviewRouteArgs(key: key, name: name, stage: stage),
         initialChildren: children,
       );

  static const String name = 'ReviewRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<ReviewRouteArgs>();
      return _i27.ReviewScreen(
        key: args.key,
        name: args.name,
        stage: args.stage,
      );
    },
  );
}

class ReviewRouteArgs {
  const ReviewRouteArgs({this.key, required this.name, required this.stage});

  final _i42.Key? key;

  final String name;

  final String stage;

  @override
  String toString() {
    return 'ReviewRouteArgs{key: $key, name: $name, stage: $stage}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ReviewRouteArgs) return false;
    return key == other.key && name == other.name && stage == other.stage;
  }

  @override
  int get hashCode => key.hashCode ^ name.hashCode ^ stage.hashCode;
}

/// generated route for
/// [_i28.RoadScreen]
class RoadRoute extends _i41.PageRouteInfo<RoadRouteArgs> {
  RoadRoute({
    _i42.Key? key,
    required String root,
    required String name,
    required String id,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         RoadRoute.name,
         args: RoadRouteArgs(key: key, root: root, name: name, id: id),
         initialChildren: children,
       );

  static const String name = 'RoadRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<RoadRouteArgs>();
      return _i28.RoadScreen(
        key: args.key,
        root: args.root,
        name: args.name,
        id: args.id,
      );
    },
  );
}

class RoadRouteArgs {
  const RoadRouteArgs({
    this.key,
    required this.root,
    required this.name,
    required this.id,
  });

  final _i42.Key? key;

  final String root;

  final String name;

  final String id;

  @override
  String toString() {
    return 'RoadRouteArgs{key: $key, root: $root, name: $name, id: $id}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! RoadRouteArgs) return false;
    return key == other.key &&
        root == other.root &&
        name == other.name &&
        id == other.id;
  }

  @override
  int get hashCode =>
      key.hashCode ^ root.hashCode ^ name.hashCode ^ id.hashCode;
}

/// generated route for
/// [_i29.SessionScreen]
class SessionRoute extends _i41.PageRouteInfo<SessionRouteArgs> {
  SessionRoute({
    _i42.Key? key,
    required String id,
    String initialPrompt = '',
    bool sendInitialPrompt = false,
    _i42.VoidCallback? onMenu,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         SessionRoute.name,
         args: SessionRouteArgs(
           key: key,
           id: id,
           initialPrompt: initialPrompt,
           sendInitialPrompt: sendInitialPrompt,
           onMenu: onMenu,
         ),
         initialChildren: children,
       );

  static const String name = 'SessionRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<SessionRouteArgs>();
      return _i29.SessionScreen(
        key: args.key,
        id: args.id,
        initialPrompt: args.initialPrompt,
        sendInitialPrompt: args.sendInitialPrompt,
        onMenu: args.onMenu,
      );
    },
  );
}

class SessionRouteArgs {
  const SessionRouteArgs({
    this.key,
    required this.id,
    this.initialPrompt = '',
    this.sendInitialPrompt = false,
    this.onMenu,
  });

  final _i42.Key? key;

  final String id;

  final String initialPrompt;

  final bool sendInitialPrompt;

  final _i42.VoidCallback? onMenu;

  @override
  String toString() {
    return 'SessionRouteArgs{key: $key, id: $id, initialPrompt: $initialPrompt, sendInitialPrompt: $sendInitialPrompt, onMenu: $onMenu}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SessionRouteArgs) return false;
    return key == other.key &&
        id == other.id &&
        initialPrompt == other.initialPrompt &&
        sendInitialPrompt == other.sendInitialPrompt &&
        onMenu == other.onMenu;
  }

  @override
  int get hashCode =>
      key.hashCode ^
      id.hashCode ^
      initialPrompt.hashCode ^
      sendInitialPrompt.hashCode ^
      onMenu.hashCode;
}

/// generated route for
/// [_i30.StageScreen]
class StageRoute extends _i41.PageRouteInfo<StageRouteArgs> {
  StageRoute({
    _i42.Key? key,
    required String root,
    required String name,
    required String id,
    required String stop,
    int? round,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         StageRoute.name,
         args: StageRouteArgs(
           key: key,
           root: root,
           name: name,
           id: id,
           stop: stop,
           round: round,
         ),
         initialChildren: children,
       );

  static const String name = 'StageRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<StageRouteArgs>();
      return _i30.StageScreen(
        key: args.key,
        root: args.root,
        name: args.name,
        id: args.id,
        stop: args.stop,
        round: args.round,
      );
    },
  );
}

class StageRouteArgs {
  const StageRouteArgs({
    this.key,
    required this.root,
    required this.name,
    required this.id,
    required this.stop,
    this.round,
  });

  final _i42.Key? key;

  final String root;

  final String name;

  final String id;

  final String stop;

  final int? round;

  @override
  String toString() {
    return 'StageRouteArgs{key: $key, root: $root, name: $name, id: $id, stop: $stop, round: $round}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! StageRouteArgs) return false;
    return key == other.key &&
        root == other.root &&
        name == other.name &&
        id == other.id &&
        stop == other.stop &&
        round == other.round;
  }

  @override
  int get hashCode =>
      key.hashCode ^
      root.hashCode ^
      name.hashCode ^
      id.hashCode ^
      stop.hashCode ^
      round.hashCode;
}

/// generated route for
/// [_i31.TaskScreen]
class TaskRoute extends _i41.PageRouteInfo<TaskRouteArgs> {
  TaskRoute({
    _i42.Key? key,
    required String name,
    required String id,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         TaskRoute.name,
         args: TaskRouteArgs(key: key, name: name, id: id),
         initialChildren: children,
       );

  static const String name = 'TaskRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<TaskRouteArgs>();
      return _i31.TaskScreen(key: args.key, name: args.name, id: args.id);
    },
  );
}

class TaskRouteArgs {
  const TaskRouteArgs({this.key, required this.name, required this.id});

  final _i42.Key? key;

  final String name;

  final String id;

  @override
  String toString() {
    return 'TaskRouteArgs{key: $key, name: $name, id: $id}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TaskRouteArgs) return false;
    return key == other.key && name == other.name && id == other.id;
  }

  @override
  int get hashCode => key.hashCode ^ name.hashCode ^ id.hashCode;
}

/// generated route for
/// [_i32.TestFullScreen]
class TestFullRoute extends _i41.PageRouteInfo<TestFullRouteArgs> {
  TestFullRoute({
    _i42.Key? key,
    required _i52.TestFeed feed,
    required String id,
    required int worker,
    required _i42.ValueChanged<bool> pause,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         TestFullRoute.name,
         args: TestFullRouteArgs(
           key: key,
           feed: feed,
           id: id,
           worker: worker,
           pause: pause,
         ),
         initialChildren: children,
       );

  static const String name = 'TestFullRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<TestFullRouteArgs>();
      return _i32.TestFullScreen(
        key: args.key,
        feed: args.feed,
        id: args.id,
        worker: args.worker,
        pause: args.pause,
      );
    },
  );
}

class TestFullRouteArgs {
  const TestFullRouteArgs({
    this.key,
    required this.feed,
    required this.id,
    required this.worker,
    required this.pause,
  });

  final _i42.Key? key;

  final _i52.TestFeed feed;

  final String id;

  final int worker;

  final _i42.ValueChanged<bool> pause;

  @override
  String toString() {
    return 'TestFullRouteArgs{key: $key, feed: $feed, id: $id, worker: $worker, pause: $pause}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TestFullRouteArgs) return false;
    return key == other.key &&
        feed == other.feed &&
        id == other.id &&
        worker == other.worker &&
        pause == other.pause;
  }

  @override
  int get hashCode =>
      key.hashCode ^
      feed.hashCode ^
      id.hashCode ^
      worker.hashCode ^
      pause.hashCode;
}

/// generated route for
/// [_i33.TestWatchScreen]
class TestWatchRoute extends _i41.PageRouteInfo<TestWatchRouteArgs> {
  TestWatchRoute({
    _i42.Key? key,
    required _i52.TestFeed feed,
    required String id,
    required String project,
    required _i53.FileActions? files,
    required _i42.ValueChanged<String>? draft,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         TestWatchRoute.name,
         args: TestWatchRouteArgs(
           key: key,
           feed: feed,
           id: id,
           project: project,
           files: files,
           draft: draft,
         ),
         initialChildren: children,
       );

  static const String name = 'TestWatchRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<TestWatchRouteArgs>();
      return _i33.TestWatchScreen(
        key: args.key,
        feed: args.feed,
        id: args.id,
        project: args.project,
        files: args.files,
        draft: args.draft,
      );
    },
  );
}

class TestWatchRouteArgs {
  const TestWatchRouteArgs({
    this.key,
    required this.feed,
    required this.id,
    required this.project,
    required this.files,
    required this.draft,
  });

  final _i42.Key? key;

  final _i52.TestFeed feed;

  final String id;

  final String project;

  final _i53.FileActions? files;

  final _i42.ValueChanged<String>? draft;

  @override
  String toString() {
    return 'TestWatchRouteArgs{key: $key, feed: $feed, id: $id, project: $project, files: $files, draft: $draft}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TestWatchRouteArgs) return false;
    return key == other.key &&
        feed == other.feed &&
        id == other.id &&
        project == other.project &&
        files == other.files &&
        draft == other.draft;
  }

  @override
  int get hashCode =>
      key.hashCode ^
      feed.hashCode ^
      id.hashCode ^
      project.hashCode ^
      files.hashCode ^
      draft.hashCode;
}

/// generated route for
/// [_i34.TestsScreen]
class TestsRoute extends _i41.PageRouteInfo<void> {
  const TestsRoute({List<_i41.PageRouteInfo>? children})
    : super(TestsRoute.name, initialChildren: children);

  static const String name = 'TestsRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      return const _i34.TestsScreen();
    },
  );
}

/// generated route for
/// [_i35.TokenUsageScreen]
class TokenUsageRoute extends _i41.PageRouteInfo<void> {
  const TokenUsageRoute({List<_i41.PageRouteInfo>? children})
    : super(TokenUsageRoute.name, initialChildren: children);

  static const String name = 'TokenUsageRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      return const _i35.TokenUsageScreen();
    },
  );
}

/// generated route for
/// [_i36.TurnCommentScreen]
class TurnCommentRoute extends _i41.PageRouteInfo<TurnCommentRouteArgs> {
  TurnCommentRoute({
    _i42.Key? key,
    required String path,
    required _i54.HunkLine? line,
    required int? number,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         TurnCommentRoute.name,
         args: TurnCommentRouteArgs(
           key: key,
           path: path,
           line: line,
           number: number,
         ),
         initialChildren: children,
       );

  static const String name = 'TurnCommentRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<TurnCommentRouteArgs>();
      return _i36.TurnCommentScreen(
        key: args.key,
        path: args.path,
        line: args.line,
        number: args.number,
      );
    },
  );
}

class TurnCommentRouteArgs {
  const TurnCommentRouteArgs({
    this.key,
    required this.path,
    required this.line,
    required this.number,
  });

  final _i42.Key? key;

  final String path;

  final _i54.HunkLine? line;

  final int? number;

  @override
  String toString() {
    return 'TurnCommentRouteArgs{key: $key, path: $path, line: $line, number: $number}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TurnCommentRouteArgs) return false;
    return key == other.key &&
        path == other.path &&
        line == other.line &&
        number == other.number;
  }

  @override
  int get hashCode =>
      key.hashCode ^ path.hashCode ^ line.hashCode ^ number.hashCode;
}

/// generated route for
/// [_i37.TurnRestoreScreen]
class TurnRestoreRoute extends _i41.PageRouteInfo<TurnRestoreRouteArgs> {
  TurnRestoreRoute({
    _i42.Key? key,
    required _i55.ReviewTurn turn,
    _i56.Json? initial,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         TurnRestoreRoute.name,
         args: TurnRestoreRouteArgs(key: key, turn: turn, initial: initial),
         initialChildren: children,
       );

  static const String name = 'TurnRestoreRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<TurnRestoreRouteArgs>();
      return _i37.TurnRestoreScreen(
        key: args.key,
        turn: args.turn,
        initial: args.initial,
      );
    },
  );
}

class TurnRestoreRouteArgs {
  const TurnRestoreRouteArgs({this.key, required this.turn, this.initial});

  final _i42.Key? key;

  final _i55.ReviewTurn turn;

  final _i56.Json? initial;

  @override
  String toString() {
    return 'TurnRestoreRouteArgs{key: $key, turn: $turn, initial: $initial}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TurnRestoreRouteArgs) return false;
    return key == other.key && turn == other.turn && initial == other.initial;
  }

  @override
  int get hashCode => key.hashCode ^ turn.hashCode ^ initial.hashCode;
}

/// generated route for
/// [_i38.TurnReviewScreen]
class TurnReviewRoute extends _i41.PageRouteInfo<TurnReviewRouteArgs> {
  TurnReviewRoute({
    _i42.Key? key,
    required _i55.ReviewTurn turn,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         TurnReviewRoute.name,
         args: TurnReviewRouteArgs(key: key, turn: turn),
         initialChildren: children,
       );

  static const String name = 'TurnReviewRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<TurnReviewRouteArgs>();
      return _i38.TurnReviewScreen(key: args.key, turn: args.turn);
    },
  );
}

class TurnReviewRouteArgs {
  const TurnReviewRouteArgs({this.key, required this.turn});

  final _i42.Key? key;

  final _i55.ReviewTurn turn;

  @override
  String toString() {
    return 'TurnReviewRouteArgs{key: $key, turn: $turn}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TurnReviewRouteArgs) return false;
    return key == other.key && turn == other.turn;
  }

  @override
  int get hashCode => key.hashCode ^ turn.hashCode;
}

/// generated route for
/// [_i39.WorkItemScreen]
class WorkItemRoute extends _i41.PageRouteInfo<WorkItemRouteArgs> {
  WorkItemRoute({
    _i42.Key? key,
    required _i57.WorkItem item,
    List<_i41.PageRouteInfo>? children,
  }) : super(
         WorkItemRoute.name,
         args: WorkItemRouteArgs(key: key, item: item),
         initialChildren: children,
       );

  static const String name = 'WorkItemRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<WorkItemRouteArgs>();
      return _i39.WorkItemScreen(key: args.key, item: args.item);
    },
  );
}

class WorkItemRouteArgs {
  const WorkItemRouteArgs({this.key, required this.item});

  final _i42.Key? key;

  final _i57.WorkItem item;

  @override
  String toString() {
    return 'WorkItemRouteArgs{key: $key, item: $item}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! WorkItemRouteArgs) return false;
    return key == other.key && item == other.item;
  }

  @override
  int get hashCode => key.hashCode ^ item.hashCode;
}

/// generated route for
/// [_i40.WorkScreen]
class WorkRoute extends _i41.PageRouteInfo<void> {
  const WorkRoute({List<_i41.PageRouteInfo>? children})
    : super(WorkRoute.name, initialChildren: children);

  static const String name = 'WorkRoute';

  static _i41.PageInfo page = _i41.PageInfo(
    name,
    builder: (data) {
      return const _i40.WorkScreen();
    },
  );
}
