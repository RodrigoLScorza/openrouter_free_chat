import 'package:http/http.dart' as http;

import '../core/config/env_config.dart';
import '../features/chat/data/datasources/openrouter_remote_data_source.dart';
import '../features/chat/data/repositories/chat_repository_impl.dart';
import '../features/chat/data/repositories/model_repository_impl.dart';
import '../features/chat/domain/services/latency_ranker.dart';
import '../features/chat/domain/usecases/benchmark_free_models.dart';
import '../features/chat/domain/usecases/load_free_models.dart';
import '../features/chat/domain/usecases/send_chat_message.dart';
import '../features/chat/presentation/controllers/chat_controller.dart';

/// Composition root: o único lugar que conhece as implementações concretas.
final class AppDependencies {
  AppDependencies._(this._httpClient, this._buildChatController);

  factory AppDependencies.create(EnvConfig config) {
    final httpClient = http.Client();
    final remote = OpenRouterRemoteDataSource(
      client: httpClient,
      config: config,
    );
    final chatRepository = ChatRepositoryImpl(remote);
    final modelRepository = ModelRepositoryImpl(remote);
    final ranker = LatencyRanker();

    return AppDependencies._(
      httpClient,
      () => ChatController(
        sendChatMessage: SendChatMessage(
          repository: chatRepository,
          ranker: ranker,
        ),
        loadFreeModels: LoadFreeModels(modelRepository),
        benchmarkFreeModels: BenchmarkFreeModels(
          repository: chatRepository,
          ranker: ranker,
        ),
        ranker: ranker,
      ),
    );
  }

  final http.Client _httpClient;
  final ChatController Function() _buildChatController;

  ChatController createChatController() => _buildChatController();

  void dispose() => _httpClient.close();
}
