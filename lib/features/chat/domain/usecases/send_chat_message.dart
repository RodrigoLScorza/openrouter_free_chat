import '../../../../core/result/result.dart';
import '../entities/ai_model.dart';
import '../entities/chat_message.dart';
import '../entities/chat_reply.dart';
import '../entities/model_modality.dart';
import '../entities/model_selection.dart';
import '../entities/routing_strategy.dart';
import '../repositories/chat_repository.dart';
import '../services/latency_ranker.dart';

/// Envia a conversa, escolhendo os modelos pela estratégia, e alimenta o
/// ranking de latência com a resposta.
final class SendChatMessage {
  SendChatMessage({
    required this._repository,
    required this._ranker,
    this.maxFallbackModels = 3,
    this.maxHistoryMessages = 20,
    this.systemPrompt = defaultSystemPrompt,
  });

  static const defaultSystemPrompt =
      'Você é um assistente útil. Responda em português do Brasil, de forma '
      'clara e objetiva.';

  final ChatRepository _repository;
  final LatencyRanker _ranker;

  /// Quantos modelos vão no fallback `models` da estratégia "mais rápido".
  final int maxFallbackModels;

  /// Limita o histórico enviado, para controlar tokens e contexto.
  final int maxHistoryMessages;

  final String systemPrompt;

  Future<Result<ChatReply>> call({
    required List<ChatMessage> history,
    required RoutingStrategy strategy,
    required List<AiModel> freeModels,
    Set<ModelModality> requiredModalities = const {ModelModality.text},
  }) async {
    final result = await _repository.complete(
      messages: [ChatMessage.system(systemPrompt), ..._recent(history)],
      selection: selectionFor(
        strategy,
        freeModels,
        requiredModalities: requiredModalities,
      ),
    );
    if (result case Ok(:final value)) {
      _ranker.record(value.metrics.modelId, value.metrics.latency);
    }
    return result;
  }

  /// [requiredModalities] restringe a estratégia automática aos modelos que
  /// aceitam o que a mensagem contém. Hoje o app só envia texto, então todos
  /// os modelos de chat servem; com anexos, basta passar `{text, image}`.
  ModelSelection selectionFor(
    RoutingStrategy strategy,
    List<AiModel> freeModels, {
    Set<ModelModality> requiredModalities = const {ModelModality.text},
  }) => switch (strategy) {
    FastestFreeStrategy() => _fastest(
      freeModels.where((m) => m.supportsAll(requiredModalities)).toList(),
    ),
    FreeRouterStrategy() => const ProviderFreeRouting(),
    FixedModelStrategy(:final model) => CandidateModels([model.id]),
  };

  /// Sem modelos compatíveis carregados, deixa o roteador do provedor
  /// escolher em vez de falhar.
  ModelSelection _fastest(List<AiModel> freeModels) {
    final candidates = _ranker.pickCandidates(
      freeModels,
      count: maxFallbackModels,
    );
    return candidates.isEmpty
        ? const ProviderFreeRouting()
        : CandidateModels(candidates);
  }

  Iterable<ChatMessage> _recent(List<ChatMessage> history) {
    final conversation = history
        .where((m) => m.role != ChatRole.system)
        .toList();
    final skip = conversation.length - maxHistoryMessages;
    return skip > 0 ? conversation.skip(skip) : conversation;
  }
}
