import '../../../../core/result/result.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/chat_reply.dart';
import '../../domain/entities/model_selection.dart';
import '../../domain/entities/response_metrics.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/chat_remote_data_source.dart';
import '../errors/failure_mapper.dart';
import '../models/chat_completion_request_dto.dart';
import '../openrouter_ids.dart';

/// Traduz o pedido do domínio para a OpenRouter e mede o tempo de resposta.
final class ChatRepositoryImpl implements ChatRepository {
  ChatRepositoryImpl(
    this._remote, {
    Stopwatch Function() stopwatchFactory = Stopwatch.new,
  }) : _newStopwatch = stopwatchFactory;

  final ChatRemoteDataSource _remote;
  final Stopwatch Function() _newStopwatch;

  @override
  Future<Result<ChatReply>> complete({
    required List<ChatMessage> messages,
    required ModelSelection selection,
    int? maxTokens,
  }) async {
    final requested = _requestedModels(selection);
    final request = ChatCompletionRequestDto(
      messages: messages.map(MessageDto.fromEntity).toList(),
      models: requested,
      preferLowLatency: selection.preferLowLatency,
      maxTokens: maxTokens,
    );

    final stopwatch = _newStopwatch()..start();
    try {
      final response = await _remote.createChatCompletion(request);
      stopwatch.stop();
      return Ok(
        ChatReply(
          content: response.content,
          metrics: ResponseMetrics(
            modelId: OpenRouterIds.resolveResponded(
              response.model,
              requested: requested,
              viaFreeRouter: selection is ProviderFreeRouting,
            ),
            provider: response.provider,
            latency: stopwatch.elapsed,
            usage: response.usage.toEntity(),
            requestedModels: requested,
          ),
        ),
      );
    } on Exception catch (error) {
      return Err(mapToFailure(error));
    }
  }

  static List<String> _requestedModels(ModelSelection selection) =>
      switch (selection) {
        CandidateModels(:final modelIds) => modelIds,
        ProviderFreeRouting() => const [OpenRouterIds.freeRouter],
      };
}
