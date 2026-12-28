// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:typed_data' as _i37;

import 'package:auto_route/auto_route.dart' as _i33;
import 'package:collection/collection.dart' as _i39;
import 'package:flutter/foundation.dart' as _i42;
import 'package:flutter/material.dart' as _i34;
import 'package:jarwo_terminal_mobile/core/utils/json.dart' as _i47;
import 'package:jarwo_terminal_mobile/domain/models/session/design.dart'
    as _i36;
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart'
    as _i45;
import 'package:jarwo_terminal_mobile/presentation/activity/activity_screen.dart'
    as _i1;
import 'package:jarwo_terminal_mobile/presentation/home/home_screen.dart'
    as _i12;
import 'package:jarwo_terminal_mobile/presentation/main/main_screen.dart'
    as _i14;
import 'package:jarwo_terminal_mobile/presentation/more/more_screen.dart'
    as _i15;
import 'package:jarwo_terminal_mobile/presentation/pairing/pair_screen.dart'
    as _i18;
import 'package:jarwo_terminal_mobile/presentation/pairing/qr_scanner_screen.dart'
    as _i22;
import 'package:jarwo_terminal_mobile/presentation/pipeline/agent_settings_screen.dart'
    as _i2;
import 'package:jarwo_terminal_mobile/presentation/pipeline/blueprint_list_screen.dart'
    as _i3;
import 'package:jarwo_terminal_mobile/presentation/pipeline/blueprint_screen.dart'
    as _i4;
import 'package:jarwo_terminal_mobile/presentation/pipeline/design_image_screen.dart'
    as _i7;
import 'package:jarwo_terminal_mobile/presentation/pipeline/document_screen.dart'
    as _i9;
import 'package:jarwo_terminal_mobile/presentation/pipeline/flow_diagram_screen.dart'
    as _i11;
import 'package:jarwo_terminal_mobile/presentation/pipeline/interview_screen.dart'
    as _i13;
import 'package:jarwo_terminal_mobile/presentation/pipeline/new_blueprint_screen.dart'
    as _i16;
import 'package:jarwo_terminal_mobile/presentation/pipeline/review_screen.dart'
    as _i23;
import 'package:jarwo_terminal_mobile/presentation/pipeline/task_list_screen.dart'
    as _i25;
import 'package:jarwo_terminal_mobile/presentation/pipeline/tasks_screen.dart'
    as _i26;
import 'package:jarwo_terminal_mobile/presentation/session/changes_screen.dart'
    as _i5;
import 'package:jarwo_terminal_mobile/presentation/session/design_compare_screen.dart'
    as _i6;
import 'package:jarwo_terminal_mobile/presentation/session/design_preview_screen.dart'
    as _i8;
import 'package:jarwo_terminal_mobile/presentation/session/file_diff_screen.dart'
    as _i10;
import 'package:jarwo_terminal_mobile/presentation/session/open_chat_screen.dart'
    as _i17;
import 'package:jarwo_terminal_mobile/presentation/session/permission_screen.dart'
    as _i19;
import 'package:jarwo_terminal_mobile/presentation/session/qa_detail_screen.dart'
    as _i20;
import 'package:jarwo_terminal_mobile/presentation/session/qa_player_screen.dart'
    as _i21;
import 'package:jarwo_terminal_mobile/presentation/session/session_screen.dart'
    as _i24;
import 'package:jarwo_terminal_mobile/presentation/session/test_full_screen.dart'
    as _i27;
import 'package:jarwo_terminal_mobile/presentation/session/test_watch_screen.dart'
    as _i28;
import 'package:jarwo_terminal_mobile/presentation/session/turn_comment_screen.dart'
    as _i30;
import 'package:jarwo_terminal_mobile/presentation/session/turn_restore_screen.dart'
    as _i31;
import 'package:jarwo_terminal_mobile/presentation/session/turn_review_screen.dart'
    as _i32;
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_images.dart'
    as _i35;
import 'package:jarwo_terminal_mobile/presentation/session/widgets/design_parts.dart'
    as _i38;
import 'package:jarwo_terminal_mobile/presentation/session/widgets/file_card.dart'
    as _i44;
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_feed.dart'
    as _i40;
import 'package:jarwo_terminal_mobile/presentation/session/widgets/test_feed.dart'
    as _i43;
import 'package:jarwo_terminal_mobile/presentation/session/widgets/turn_reviews.dart'
    as _i46;
import 'package:jarwo_terminal_mobile/presentation/usage/token_usage_screen.dart'
    as _i29;
import 'package:video_player/video_player.dart' as _i41;

/// generated route for
/// [_i1.ActivityScreen]
class ActivityRoute extends _i33.PageRouteInfo<void> {
  const ActivityRoute({List<_i33.PageRouteInfo>? children})
    : super(ActivityRoute.name, initialChildren: children);

  static const String name = 'ActivityRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      return const _i1.ActivityScreen();
    },
  );
}

/// generated route for
/// [_i2.AgentSettingsScreen]
class AgentSettingsRoute extends _i33.PageRouteInfo<AgentSettingsRouteArgs> {
  AgentSettingsRoute({
    _i34.Key? key,
    required String name,
    List<_i33.PageRouteInfo>? children,
  }) : super(
         AgentSettingsRoute.name,
         args: AgentSettingsRouteArgs(key: key, name: name),
         initialChildren: children,
       );

  static const String name = 'AgentSettingsRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<AgentSettingsRouteArgs>();
      return _i2.AgentSettingsScreen(key: args.key, name: args.name);
    },
  );
}

class AgentSettingsRouteArgs {
  const AgentSettingsRouteArgs({this.key, required this.name});

  final _i34.Key? key;

  final String name;

  @override
  String toString() {
    return 'AgentSettingsRouteArgs{key: $key, name: $name}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! AgentSettingsRouteArgs) return false;
    return key == other.key && name == other.name;
  }

  @override
  int get hashCode => key.hashCode ^ name.hashCode;
}

/// generated route for
/// [_i3.BlueprintListScreen]
class BlueprintListRoute extends _i33.PageRouteInfo<void> {
  const BlueprintListRoute({List<_i33.PageRouteInfo>? children})
    : super(BlueprintListRoute.name, initialChildren: children);

  static const String name = 'BlueprintListRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      return const _i3.BlueprintListScreen();
    },
  );
}

/// generated route for
/// [_i4.BlueprintScreen]
class BlueprintRoute extends _i33.PageRouteInfo<BlueprintRouteArgs> {
  BlueprintRoute({
    _i34.Key? key,
    required String name,
    List<_i33.PageRouteInfo>? children,
  }) : super(
         BlueprintRoute.name,
         args: BlueprintRouteArgs(key: key, name: name),
         initialChildren: children,
       );

  static const String name = 'BlueprintRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<BlueprintRouteArgs>();
      return _i4.BlueprintScreen(key: args.key, name: args.name);
    },
  );
}

class BlueprintRouteArgs {
  const BlueprintRouteArgs({this.key, required this.name});

  final _i34.Key? key;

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
/// [_i5.ChangesScreen]
class ChangesRoute extends _i33.PageRouteInfo<ChangesRouteArgs> {
  ChangesRoute({
    _i34.Key? key,
    required String sessionId,
    void Function(String?, bool)? onDraft,
    List<_i33.PageRouteInfo>? children,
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

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<ChangesRouteArgs>();
      return _i5.ChangesScreen(
        key: args.key,
        sessionId: args.sessionId,
        onDraft: args.onDraft,
      );
    },
  );
}

class ChangesRouteArgs {
  const ChangesRouteArgs({this.key, required this.sessionId, this.onDraft});

  final _i34.Key? key;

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
/// [_i6.DesignCompareScreen]
class DesignCompareRoute extends _i33.PageRouteInfo<DesignCompareRouteArgs> {
  DesignCompareRoute({
    _i34.Key? key,
    required String screen,
    required _i35.ChatImages images,
    required (_i36.DesignSet, _i36.DesignImage) before,
    required (_i36.DesignSet, _i36.DesignImage) after,
    List<_i33.PageRouteInfo>? children,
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

  static _i33.PageInfo page = _i33.PageInfo(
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

  final _i34.Key? key;

  final String screen;

  final _i35.ChatImages images;

  final (_i36.DesignSet, _i36.DesignImage) before;

  final (_i36.DesignSet, _i36.DesignImage) after;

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
class DesignImageRoute extends _i33.PageRouteInfo<DesignImageRouteArgs> {
  DesignImageRoute({
    _i34.Key? key,
    required String title,
    required _i37.Uint8List bytes,
    List<_i33.PageRouteInfo>? children,
  }) : super(
         DesignImageRoute.name,
         args: DesignImageRouteArgs(key: key, title: title, bytes: bytes),
         initialChildren: children,
       );

  static const String name = 'DesignImageRoute';

  static _i33.PageInfo page = _i33.PageInfo(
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

  final _i34.Key? key;

  final String title;

  final _i37.Uint8List bytes;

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
class DesignPreviewRoute extends _i33.PageRouteInfo<DesignPreviewRouteArgs> {
  DesignPreviewRoute({
    _i34.Key? key,
    required _i36.DesignSet set,
    required _i35.ChatImages images,
    required _i38.DesignActions actions,
    required int start,
    required String theme,
    required Iterable<_i36.DesignSet> history,
    List<_i33.PageRouteInfo>? children,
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

  static _i33.PageInfo page = _i33.PageInfo(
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

  final _i34.Key? key;

  final _i36.DesignSet set;

  final _i35.ChatImages images;

  final _i38.DesignActions actions;

  final int start;

  final String theme;

  final Iterable<_i36.DesignSet> history;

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
        const _i39.IterableEquality<_i36.DesignSet>().equals(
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
      const _i39.IterableEquality<_i36.DesignSet>().hash(history);
}

/// generated route for
/// [_i9.DocumentScreen]
class DocumentRoute extends _i33.PageRouteInfo<DocumentRouteArgs> {
  DocumentRoute({
    _i34.Key? key,
    required String name,
    required String file,
    List<_i33.PageRouteInfo>? children,
  }) : super(
         DocumentRoute.name,
         args: DocumentRouteArgs(key: key, name: name, file: file),
         initialChildren: children,
       );

  static const String name = 'DocumentRoute';

  static _i33.PageInfo page = _i33.PageInfo(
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

  final _i34.Key? key;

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
/// [_i10.FileDiffScreen]
class FileDiffRoute extends _i33.PageRouteInfo<FileDiffRouteArgs> {
  FileDiffRoute({
    _i34.Key? key,
    required String sessionId,
    required String path,
    required void Function(String?, bool) onDraft,
    List<_i33.PageRouteInfo>? children,
  }) : super(
         FileDiffRoute.name,
         args: FileDiffRouteArgs(
           key: key,
           sessionId: sessionId,
           path: path,
           onDraft: onDraft,
         ),
         initialChildren: children,
       );

  static const String name = 'FileDiffRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<FileDiffRouteArgs>();
      return _i10.FileDiffScreen(
        key: args.key,
        sessionId: args.sessionId,
        path: args.path,
        onDraft: args.onDraft,
      );
    },
  );
}

class FileDiffRouteArgs {
  const FileDiffRouteArgs({
    this.key,
    required this.sessionId,
    required this.path,
    required this.onDraft,
  });

  final _i34.Key? key;

  final String sessionId;

  final String path;

  final void Function(String?, bool) onDraft;

  @override
  String toString() {
    return 'FileDiffRouteArgs{key: $key, sessionId: $sessionId, path: $path, onDraft: $onDraft}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! FileDiffRouteArgs) return false;
    return key == other.key &&
        sessionId == other.sessionId &&
        path == other.path;
  }

  @override
  int get hashCode => key.hashCode ^ sessionId.hashCode ^ path.hashCode;
}

/// generated route for
/// [_i11.FlowDiagramScreen]
class FlowDiagramRoute extends _i33.PageRouteInfo<FlowDiagramRouteArgs> {
  FlowDiagramRoute({
    _i34.Key? key,
    required String blueprint,
    required String diagram,
    List<_i33.PageRouteInfo>? children,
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

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<FlowDiagramRouteArgs>();
      return _i11.FlowDiagramScreen(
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

  final _i34.Key? key;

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
/// [_i12.HomeScreen]
class HomeRoute extends _i33.PageRouteInfo<void> {
  const HomeRoute({List<_i33.PageRouteInfo>? children})
    : super(HomeRoute.name, initialChildren: children);

  static const String name = 'HomeRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      return const _i12.HomeScreen();
    },
  );
}

/// generated route for
/// [_i13.InterviewScreen]
class InterviewRoute extends _i33.PageRouteInfo<InterviewRouteArgs> {
  InterviewRoute({
    _i34.Key? key,
    required String name,
    List<_i33.PageRouteInfo>? children,
  }) : super(
         InterviewRoute.name,
         args: InterviewRouteArgs(key: key, name: name),
         initialChildren: children,
       );

  static const String name = 'InterviewRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<InterviewRouteArgs>();
      return _i13.InterviewScreen(key: args.key, name: args.name);
    },
  );
}

class InterviewRouteArgs {
  const InterviewRouteArgs({this.key, required this.name});

  final _i34.Key? key;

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
/// [_i14.MainScreen]
class MainRoute extends _i33.PageRouteInfo<void> {
  const MainRoute({List<_i33.PageRouteInfo>? children})
    : super(MainRoute.name, initialChildren: children);

  static const String name = 'MainRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      return const _i14.MainScreen();
    },
  );
}

/// generated route for
/// [_i15.MoreScreen]
class MoreRoute extends _i33.PageRouteInfo<void> {
  const MoreRoute({List<_i33.PageRouteInfo>? children})
    : super(MoreRoute.name, initialChildren: children);

  static const String name = 'MoreRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      return const _i15.MoreScreen();
    },
  );
}

/// generated route for
/// [_i16.NewBlueprintScreen]
class NewBlueprintRoute extends _i33.PageRouteInfo<void> {
  const NewBlueprintRoute({List<_i33.PageRouteInfo>? children})
    : super(NewBlueprintRoute.name, initialChildren: children);

  static const String name = 'NewBlueprintRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      return const _i16.NewBlueprintScreen();
    },
  );
}

/// generated route for
/// [_i17.OpenChatScreen]
class OpenChatRoute extends _i33.PageRouteInfo<void> {
  const OpenChatRoute({List<_i33.PageRouteInfo>? children})
    : super(OpenChatRoute.name, initialChildren: children);

  static const String name = 'OpenChatRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      return const _i17.OpenChatScreen();
    },
  );
}

/// generated route for
/// [_i18.PairScreen]
class PairRoute extends _i33.PageRouteInfo<void> {
  const PairRoute({List<_i33.PageRouteInfo>? children})
    : super(PairRoute.name, initialChildren: children);

  static const String name = 'PairRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      return const _i18.PairScreen();
    },
  );
}

/// generated route for
/// [_i19.PermissionScreen]
class PermissionRoute extends _i33.PageRouteInfo<PermissionRouteArgs> {
  PermissionRoute({
    _i34.Key? key,
    required String sessionId,
    required String permissionId,
    List<_i33.PageRouteInfo>? children,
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

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<PermissionRouteArgs>();
      return _i19.PermissionScreen(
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

  final _i34.Key? key;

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
/// [_i20.QaDetailScreen]
class QaDetailRoute extends _i33.PageRouteInfo<QaDetailRouteArgs> {
  QaDetailRoute({
    _i34.Key? key,
    required _i40.QaFeed feed,
    required String id,
    required String cwd,
    required _i34.ValueChanged<String> draft,
    List<_i33.PageRouteInfo>? children,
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

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<QaDetailRouteArgs>();
      return _i20.QaDetailScreen(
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

  final _i34.Key? key;

  final _i40.QaFeed feed;

  final String id;

  final String cwd;

  final _i34.ValueChanged<String> draft;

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
/// [_i21.QaPlayerScreen]
class QaPlayerRoute extends _i33.PageRouteInfo<QaPlayerRouteArgs> {
  QaPlayerRoute({
    _i34.Key? key,
    required _i41.VideoPlayerController player,
    List<_i33.PageRouteInfo>? children,
  }) : super(
         QaPlayerRoute.name,
         args: QaPlayerRouteArgs(key: key, player: player),
         initialChildren: children,
       );

  static const String name = 'QaPlayerRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<QaPlayerRouteArgs>();
      return _i21.QaPlayerScreen(key: args.key, player: args.player);
    },
  );
}

class QaPlayerRouteArgs {
  const QaPlayerRouteArgs({this.key, required this.player});

  final _i34.Key? key;

  final _i41.VideoPlayerController player;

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
/// [_i22.QrScannerScreen]
class QrScannerRoute extends _i33.PageRouteInfo<void> {
  const QrScannerRoute({List<_i33.PageRouteInfo>? children})
    : super(QrScannerRoute.name, initialChildren: children);

  static const String name = 'QrScannerRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      return const _i22.QrScannerScreen();
    },
  );
}

/// generated route for
/// [_i23.ReviewScreen]
class ReviewRoute extends _i33.PageRouteInfo<ReviewRouteArgs> {
  ReviewRoute({
    _i34.Key? key,
    required String name,
    required String stage,
    List<_i33.PageRouteInfo>? children,
  }) : super(
         ReviewRoute.name,
         args: ReviewRouteArgs(key: key, name: name, stage: stage),
         initialChildren: children,
       );

  static const String name = 'ReviewRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<ReviewRouteArgs>();
      return _i23.ReviewScreen(
        key: args.key,
        name: args.name,
        stage: args.stage,
      );
    },
  );
}

class ReviewRouteArgs {
  const ReviewRouteArgs({this.key, required this.name, required this.stage});

  final _i34.Key? key;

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
/// [_i24.SessionScreen]
class SessionRoute extends _i33.PageRouteInfo<SessionRouteArgs> {
  SessionRoute({
    _i42.Key? key,
    required String id,
    String initialPrompt = '',
    bool sendInitialPrompt = false,
    _i42.VoidCallback? onMenu,
    List<_i33.PageRouteInfo>? children,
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

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<SessionRouteArgs>();
      return _i24.SessionScreen(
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
/// [_i25.TaskListScreen]
class TaskListRoute extends _i33.PageRouteInfo<void> {
  const TaskListRoute({List<_i33.PageRouteInfo>? children})
    : super(TaskListRoute.name, initialChildren: children);

  static const String name = 'TaskListRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      return const _i25.TaskListScreen();
    },
  );
}

/// generated route for
/// [_i26.TasksScreen]
class TasksRoute extends _i33.PageRouteInfo<TasksRouteArgs> {
  TasksRoute({
    _i34.Key? key,
    required String name,
    List<_i33.PageRouteInfo>? children,
  }) : super(
         TasksRoute.name,
         args: TasksRouteArgs(key: key, name: name),
         initialChildren: children,
       );

  static const String name = 'TasksRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<TasksRouteArgs>();
      return _i26.TasksScreen(key: args.key, name: args.name);
    },
  );
}

class TasksRouteArgs {
  const TasksRouteArgs({this.key, required this.name});

  final _i34.Key? key;

  final String name;

  @override
  String toString() {
    return 'TasksRouteArgs{key: $key, name: $name}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TasksRouteArgs) return false;
    return key == other.key && name == other.name;
  }

  @override
  int get hashCode => key.hashCode ^ name.hashCode;
}

/// generated route for
/// [_i27.TestFullScreen]
class TestFullRoute extends _i33.PageRouteInfo<TestFullRouteArgs> {
  TestFullRoute({
    _i34.Key? key,
    required _i43.TestFeed feed,
    required String id,
    required int worker,
    required _i34.ValueChanged<bool> pause,
    List<_i33.PageRouteInfo>? children,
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

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<TestFullRouteArgs>();
      return _i27.TestFullScreen(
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

  final _i34.Key? key;

  final _i43.TestFeed feed;

  final String id;

  final int worker;

  final _i34.ValueChanged<bool> pause;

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
/// [_i28.TestWatchScreen]
class TestWatchRoute extends _i33.PageRouteInfo<TestWatchRouteArgs> {
  TestWatchRoute({
    _i34.Key? key,
    required _i43.TestFeed feed,
    required String id,
    required String project,
    required _i44.FileActions? files,
    required _i34.ValueChanged<String> draft,
    List<_i33.PageRouteInfo>? children,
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

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<TestWatchRouteArgs>();
      return _i28.TestWatchScreen(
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

  final _i34.Key? key;

  final _i43.TestFeed feed;

  final String id;

  final String project;

  final _i44.FileActions? files;

  final _i34.ValueChanged<String> draft;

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
/// [_i29.TokenUsageScreen]
class TokenUsageRoute extends _i33.PageRouteInfo<void> {
  const TokenUsageRoute({List<_i33.PageRouteInfo>? children})
    : super(TokenUsageRoute.name, initialChildren: children);

  static const String name = 'TokenUsageRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      return const _i29.TokenUsageScreen();
    },
  );
}

/// generated route for
/// [_i30.TurnCommentScreen]
class TurnCommentRoute extends _i33.PageRouteInfo<TurnCommentRouteArgs> {
  TurnCommentRoute({
    _i34.Key? key,
    required String path,
    required _i45.HunkLine? line,
    required int? number,
    List<_i33.PageRouteInfo>? children,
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

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<TurnCommentRouteArgs>();
      return _i30.TurnCommentScreen(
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

  final _i34.Key? key;

  final String path;

  final _i45.HunkLine? line;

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
/// [_i31.TurnRestoreScreen]
class TurnRestoreRoute extends _i33.PageRouteInfo<TurnRestoreRouteArgs> {
  TurnRestoreRoute({
    _i34.Key? key,
    required _i46.ReviewTurn turn,
    _i47.Json? initial,
    List<_i33.PageRouteInfo>? children,
  }) : super(
         TurnRestoreRoute.name,
         args: TurnRestoreRouteArgs(key: key, turn: turn, initial: initial),
         initialChildren: children,
       );

  static const String name = 'TurnRestoreRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<TurnRestoreRouteArgs>();
      return _i31.TurnRestoreScreen(
        key: args.key,
        turn: args.turn,
        initial: args.initial,
      );
    },
  );
}

class TurnRestoreRouteArgs {
  const TurnRestoreRouteArgs({this.key, required this.turn, this.initial});

  final _i34.Key? key;

  final _i46.ReviewTurn turn;

  final _i47.Json? initial;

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
/// [_i32.TurnReviewScreen]
class TurnReviewRoute extends _i33.PageRouteInfo<TurnReviewRouteArgs> {
  TurnReviewRoute({
    _i34.Key? key,
    required _i46.ReviewTurn turn,
    List<_i33.PageRouteInfo>? children,
  }) : super(
         TurnReviewRoute.name,
         args: TurnReviewRouteArgs(key: key, turn: turn),
         initialChildren: children,
       );

  static const String name = 'TurnReviewRoute';

  static _i33.PageInfo page = _i33.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<TurnReviewRouteArgs>();
      return _i32.TurnReviewScreen(key: args.key, turn: args.turn);
    },
  );
}

class TurnReviewRouteArgs {
  const TurnReviewRouteArgs({this.key, required this.turn});

  final _i34.Key? key;

  final _i46.ReviewTurn turn;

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
