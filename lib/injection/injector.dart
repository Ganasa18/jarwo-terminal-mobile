import 'package:get_it/get_it.dart';
import 'package:jarwo_terminal_mobile/bloc/activity/decision_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/github/github_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/locale/locale_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/theme/theme_cubit.dart';
import 'package:jarwo_terminal_mobile/core/services/alert/notification_service.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/activity/decision_repository.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/draft/draft_repository.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/photos/photos_repository.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pipeline/pipeline_repository.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/review/review_progress_repository.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/settings/settings_repository.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/activity/decision_repository_impl.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/credential/credential_repository_impl.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/draft/draft_repository_impl.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/photos/photos_repository_impl.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/pipeline/demo_pipeline_repository.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/pipeline/pipeline_repository_impl.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/review/review_progress_repository_impl.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/settings/settings_repository_impl.dart';
import 'package:jarwo_terminal_mobile/routing/route.dart';

final inject = GetIt.instance;

/// Sample Pipeline data until the PC supports it:
/// `--dart-define=JARWO_PIPELINE_DEMO=true`.
const _pipelineDemo = bool.fromEnvironment('JARWO_PIPELINE_DEMO');

/// Everything that lives as long as the app, each built when first used.
void setupInjector() {
  // Repositories
  inject
    ..registerLazySingleton<CredentialRepository>(
      () => const CredentialRepositoryImpl(),
    )
    ..registerLazySingleton<SettingsRepository>(
      () => const SettingsRepositoryImpl(),
    )
    ..registerLazySingleton<DraftRepository>(() => const DraftRepositoryImpl())
    ..registerLazySingleton<PhotosRepository>(
      () => const PhotosRepositoryImpl(),
    )
    ..registerLazySingleton<DecisionRepository>(
      () => const DecisionRepositoryImpl(),
    )
    ..registerLazySingleton<ReviewProgressRepository>(
      () => const ReviewProgressRepositoryImpl(),
    )
    ..registerLazySingleton<PipelineRepository>(
      () => _pipelineDemo
          ? DemoPipelineRepository()
          : PipelineRepositoryImpl(inject<TerminalCubit>()),
    )
    // Cubits the whole app shares
    ..registerLazySingleton<TerminalCubit>(() => TerminalCubit(inject()))
    ..registerLazySingleton<PipelineCubit>(
      () => PipelineCubit(inject(), inject()),
    )
    ..registerLazySingleton<DecisionCubit>(
      () => DecisionCubit(inject(), inject(), inject()),
    )
    ..registerLazySingleton<GithubCubit>(
      () => GithubCubit(inject<TerminalCubit>(), inject()),
    )
    ..registerLazySingleton<ShellCubit>(() => ShellCubit(inject()))
    ..registerLazySingleton<LocaleCubit>(() => LocaleCubit(inject()))
    ..registerLazySingleton<ThemeCubit>(ThemeCubit.new)
    // Services
    ..registerLazySingleton<NotificationService>(
      () => NotificationService(
        terminal: inject(),
        pipeline: inject(),
        locale: inject(),
      ),
    )
    ..registerLazySingleton<AppRouter>(AppRouter.new);
}
