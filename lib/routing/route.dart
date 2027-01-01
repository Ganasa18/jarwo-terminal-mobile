import 'package:auto_route/auto_route.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/road_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/work/work_item_screen.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

/// Every page of the app. `make runner-build` writes `route.gr.dart` from the
/// `@RoutePage()` classes.
@AutoRouterConfig(replaceInRouteName: 'Screen|Page,Route')
class AppRouter extends RootStackRouter {
  static const homeTab = EmptyShellRoute('HomeTab');
  static const workTab = EmptyShellRoute('WorkTab');
  static const githubTab = EmptyShellRoute('GithubTab');
  static const moreTab = EmptyShellRoute('MoreTab');

  @override
  RouteType get defaultRouteType => const RouteType.material();

  @override
  List<AutoRoute> get routes => [
    AutoRoute(
      page: MainRoute.page,
      initial: true,
      children: [
        for (final (tab, first) in [
          (homeTab, HomeRoute.page),
          (workTab, WorkRoute.page),
          (githubTab, GithubRoute.page),
          (moreTab, MoreRoute.page),
        ])
          AutoRoute(
            page: tab.page,
            children: [
              AutoRoute(page: first, initial: true),
              ...tabPages(),
            ],
          ),
      ],
    ),
    // Above a page that covers the tabs, so Back returns to it.
    ...tabPages(),
    ...fullScreenPages(),
  ];

  /// Pages that open inside the current tab and keep its stack below them.
  static List<AutoRoute> tabPages() => [
    // Cupertino: a swipe from the left edge goes back.
    AutoRoute(page: OpenChatRoute.page, type: const RouteType.cupertino()),
    AutoRoute(page: SessionRoute.page),
    AutoRoute(page: PermissionRoute.page),
    AutoRoute(page: ChangesRoute.page),
    AutoRoute(page: TurnReviewRoute.page),
    AutoRoute(page: TurnRestoreRoute.page),
    AutoRoute(page: TurnCommentRoute.page),
    AutoRoute(page: QaDetailRoute.page),
    AutoRoute(page: QaPlayerRoute.page),
    AutoRoute(page: TestWatchRoute.page),
    AutoRoute(page: TestFullRoute.page),
    AutoRoute(page: TokenUsageRoute.page),
    AutoRoute(page: BlueprintListRoute.page),
    AutoRoute(page: NewBlueprintRoute.page),
    AutoRoute(page: BlueprintRoute.page),
    AutoRoute(page: InterviewRoute.page),
    AutoRoute(page: ReviewRoute.page),
    AutoRoute(page: TaskRoute.page),
    CustomRoute<void>(
      page: RoadRoute.page,
      transitionsBuilder: RoadScreen.transition,
      duration: const Duration(milliseconds: 320),
      reverseDuration: const Duration(milliseconds: 220),
    ),
    AutoRoute(page: StageRoute.page),
    AutoRoute(page: CardTestRoute.page),
    AutoRoute(page: TestsRoute.page),
    AutoRoute(page: PullRoute.page),
    AutoRoute(page: CommitRoute.page),
    AutoRoute(page: PatchRoute.page),
    AutoRoute(page: IssueRoute.page),
    AutoRoute(page: NewIssueRoute.page),
    AutoRoute(page: DocumentRoute.page),
    AutoRoute(page: FlowDiagramRoute.page),
    AutoRoute(page: DesignImageRoute.page),
  ];

  /// Pages that cover the tabs too.
  static List<AutoRoute> fullScreenPages() => [
    AutoRoute(page: PairRoute.page),
    AutoRoute(page: QrScannerRoute.page),
    CustomRoute<void>(
      page: WorkItemRoute.page,
      transitionsBuilder: WorkItemScreen.transition,
      duration: WorkItemScreen.opens,
      reverseDuration: WorkItemScreen.closes,
    ),
    AutoRoute(page: DesignPreviewRoute.page, fullscreenDialog: true),
    AutoRoute(page: DesignCompareRoute.page, fullscreenDialog: true),
  ];
}
