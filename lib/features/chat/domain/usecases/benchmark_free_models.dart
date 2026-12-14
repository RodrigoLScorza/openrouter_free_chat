import '../../../../core/result/result.dart';
import '../entities/ai_model.dart';
import '../entities/chat_message.dart';
import '../entities/chat_reply.dart';
import '../entities/model_selection.dart';
import '../repositories/chat_repository.dart';
import '../services/latency_ranker.dart';

final class BenchmarkResult {
  const BenchmarkResult({
    required this.model,
    required this.result,
    required this.index,
    required this.total,
  });

  final AiModel model;
  final Result<ChatReply> result;

  /// Posição (1-based) deste modelo no benchmark.
  final int index;
  final int total;
}

/// Mede a latência de vários modelos gratuitos com o mesmo prompt curto.
///
/// Cada modelo gasta uma requisição da cota diária gratuita, por isso há um
/// [limit] e uma pausa entre chamadas para respeitar 20 requisições/minuto.
final class BenchmarkFreeModels {
  BenchmarkFreeModels({
    required this._repository,
    required this._ranker,
    this.pauseBetweenRequests = const Duration(seconds: 4),
  });

  static const probePrompt = 'Responda apenas com a palavra: ok';
  static const probeMaxTokens = 16;

  final ChatRepository _repository;
  final LatencyRanker _ranker;
  final Duration pauseBetweenRequests;

  Stream<BenchmarkResult> call(List<AiModel> models, {int limit = 8}) async* {
    final targets = _ranker.benchmarkOrder(models).take(limit).toList();
    for (var i = 0; i < targets.length; i++) {
      if (i > 0) await Future<void>.delayed(pauseBetweenRequests);

      final model = targets[i];
      final result = await _repository.complete(
        messages: [ChatMessage.user(probePrompt)],
        // Modelo fixo, sem fallback: a medição precisa ser desse modelo.
        selection: CandidateModels([model.id]),
        maxTokens: probeMaxTokens,
      );
      if (result case Ok(:final value)) {
        _ranker.record(value.metrics.modelId, value.metrics.latency);
      }
      yield BenchmarkResult(
        model: model,
        result: result,
        index: i + 1,
        total: targets.length,
      );
    }
  }
}
