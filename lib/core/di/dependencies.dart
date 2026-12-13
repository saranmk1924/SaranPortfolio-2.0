import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../features/assistant/data/assistant_repositories.dart';
import '../../features/assistant/domain/assistant_repository.dart';
import '../../features/assistant/presentation/assistant_bloc.dart';
import '../../features/contact/data/worker_contact_repository.dart';
import '../../features/contact/domain/contact_repository.dart';
import '../../features/contact/presentation/contact_bloc.dart';
import '../routing/portfolio_router.dart';
import '../theme/theme_bloc.dart';

final dependencies = GetIt.instance;

void initDependencies() {
  dependencies.registerLazySingleton<GoRouter>(
    createPortfolioRouter,
    dispose: (router) => router.dispose(),
  );
  dependencies.registerFactory<ThemeBloc>(ThemeBloc.new);
  dependencies.registerLazySingleton<AssistantRepository>(() {
    final uri = _publicEndpoint(
      const String.fromEnvironment('ASSISTANT_ENDPOINT'),
    );
    return uri != null
        ? WorkerAssistantRepository(uri)
        : const CuratedAssistantRepository();
  });
  dependencies.registerFactory(
    () => AssistantBloc(
      dependencies<AssistantRepository>(),
      offlineRepository: const CuratedAssistantRepository(),
    ),
  );
  dependencies.registerLazySingleton<ContactRepository>(
    () => WorkerContactRepository(
      _publicEndpoint(const String.fromEnvironment('CONTACT_ENDPOINT')),
    ),
  );
  dependencies.registerFactory(
    () => ContactBloc(dependencies<ContactRepository>()),
  );
}

Uri? _publicEndpoint(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null || uri.host.isEmpty) return null;
  if (uri.scheme == 'https' ||
      (uri.scheme == 'http' && ['localhost', '127.0.0.1'].contains(uri.host))) {
    return uri;
  }
  return null;
}
