import 'package:openrouter_free_chat/core/error/app_failure.dart';
import 'package:openrouter_free_chat/core/result/result.dart';
import 'package:openrouter_free_chat/features/chat/domain/entities/ai_model.dart';
import 'package:openrouter_free_chat/features/chat/domain/entities/chat_message.dart';
import 'package:openrouter_free_chat/features/chat/domain/entities/chat_reply.dart';
import 'package:openrouter_free_chat/features/chat/domain/entities/model_modality.dart';
import 'package:openrouter_free_chat/features/chat/domain/entities/model_selection.dart';
import 'package:openrouter_free_chat/features/chat/domain/entities/response_metrics.dart';
import 'package:openrouter_free_chat/features/chat/domain/repositories/chat_repository.dart';
import 'package:openrouter_free_chat/features/chat/domain/repositories/model_repository.dart';

const modelA = AiModel(id: 'vendor/model-a:free', name: 'Model A');
const modelB = AiModel(id: 'vendor/model-b:free', name: 'Model B');
const modelC = AiModel(id: 'vendor/model-c:free', name: 'Model C');
const modelD = AiModel(id: 'vendor/model-d:free', name: 'Model D');
const visionModel = AiModel(
  id: 'vendor/vision:free',
  name: 'Vision',
  inputModalities: {ModelModality.text, ModelModality.image},
);

ChatReply replyFrom(String modelId, Duration latency) => ChatReply(
  content: 'resposta de $modelId',
  metrics: ResponseMetrics(
    modelId: modelId,
    provider: 'FakeProvider',
    latency: latency,
    usage: const TokenUsage(
      promptTokens: 10,
      completionTokens: 5,
      totalTokens: 15,
    ),
  ),
);

/// Modelo que o falso responde quando o pedido vai para o roteador.
const routedModelId = 'vendor/routed:free';

/// Ids pedidos numa seleção, para as asserções dos testes.
List<String> idsOf(ModelSelection selection) => switch (selection) {
  CandidateModels(:final modelIds) => modelIds,
  ProviderFreeRouting() => const [],
};

/// Registra as chamadas e responde com o primeiro modelo pedido.
final class FakeChatRepository implements ChatRepository {
  FakeChatRepository({this.latencies = const {}, this.failure});

  final Map<String, Duration> latencies;
  AppFailure? failure;
  final calls = <({List<ChatMessage> messages, ModelSelection selection})>[];

  @override
  Future<Result<ChatReply>> complete({
    required List<ChatMessage> messages,
    required ModelSelection selection,
    int? maxTokens,
  }) async {
    calls.add((messages: messages, selection: selection));
    final failure = this.failure;
    if (failure != null) return Err(failure);
    final model = switch (selection) {
      CandidateModels(:final modelIds) => modelIds.first,
      ProviderFreeRouting() => routedModelId,
    };
    return Ok(
      replyFrom(model, latencies[model] ?? const Duration(milliseconds: 500)),
    );
  }
}

final class FakeModelRepository implements ModelRepository {
  FakeModelRepository(this.models);

  final List<AiModel> models;

  @override
  Future<Result<List<AiModel>>> getFreeModels() async => Ok(models);
}
