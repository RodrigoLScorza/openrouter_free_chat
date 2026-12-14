import '../entities/ai_model.dart';
import '../entities/model_latency_stats.dart';

/// Aprende quais modelos respondem mais rápido a partir das respostas reais
/// e do benchmark, e escolhe os candidatos de cada requisição.
///
/// Regra pura de domínio: sem IO, fácil de testar. Os ids são opacos e
/// comparados por igualdade; o repositório garante que o id da resposta é o
/// mesmo do modelo pedido. O estado fica em memória e recomeça a cada
/// execução do app.
final class LatencyRanker {
  LatencyRanker({this.smoothing = 0.4, this.explorationSlots = 1})
    : assert(smoothing > 0 && smoothing <= 1, 'smoothing deve estar em (0, 1]'),
      assert(explorationSlots >= 0, 'explorationSlots não pode ser negativo');

  /// Peso da medição nova na média móvel exponencial.
  final double smoothing;

  /// Vagas reservadas para modelos ainda não medidos, para o ranking
  /// continuar aprendendo em vez de ficar preso nos primeiros medidos.
  final int explorationSlots;

  final Map<String, ModelLatencyStats> _stats = {};

  void record(String modelId, Duration latency) {
    final previous = _stats[modelId];
    if (previous == null) {
      _stats[modelId] = ModelLatencyStats(
        modelId: modelId,
        samples: 1,
        average: latency,
        last: latency,
        best: latency,
      );
      return;
    }

    final previousUs = previous.average.inMicroseconds;
    final averageUs =
        previousUs + smoothing * (latency.inMicroseconds - previousUs);
    _stats[modelId] = ModelLatencyStats(
      modelId: modelId,
      samples: previous.samples + 1,
      average: Duration(microseconds: averageUs.round()),
      last: latency,
      best: latency < previous.best ? latency : previous.best,
    );
  }

  ModelLatencyStats? statsFor(String modelId) => _stats[modelId];

  /// Do mais rápido para o mais lento.
  List<ModelLatencyStats> get ranking =>
      _stats.values.toList()..sort((a, b) => a.average.compareTo(b.average));

  /// Os [count] candidatos para a próxima requisição: os mais rápidos já
  /// medidos e, se sobrar modelo sem medição, [explorationSlots] deles.
  List<String> pickCandidates(List<AiModel> available, {required int count}) {
    if (count <= 0 || available.isEmpty) return const [];

    final measured = <(AiModel, ModelLatencyStats)>[];
    final unmeasured = <AiModel>[];
    for (final model in available) {
      final stats = statsFor(model.id);
      if (stats == null) {
        unmeasured.add(model);
      } else {
        measured.add((model, stats));
      }
    }
    measured.sort((a, b) => a.$2.average.compareTo(b.$2.average));

    final explore = unmeasured.isEmpty
        ? 0
        : explorationSlots.clamp(0, count).clamp(0, unmeasured.length);
    final fastest = measured.take(count - explore).map((e) => e.$1.id);
    final candidates = [
      ...fastest,
      ...unmeasured.take(explore).map((m) => m.id),
    ];

    // Completa as vagas que sobraram com qualquer modelo restante.
    for (final model in [
      ...unmeasured.skip(explore),
      ...measured.map((e) => e.$1),
    ]) {
      if (candidates.length >= count) break;
      if (!candidates.contains(model.id)) candidates.add(model.id);
    }
    return candidates;
  }

  /// Modelos sem medição primeiro, para o benchmark cobrir o que falta.
  List<AiModel> benchmarkOrder(List<AiModel> available) => [
    ...available.where((m) => statsFor(m.id) == null),
    ...available.where((m) => statsFor(m.id) != null),
  ];

  void reset() => _stats.clear();
}
