final class ModelLatencyStats {
  const ModelLatencyStats({
    required this.modelId,
    required this.samples,
    required this.average,
    required this.last,
    required this.best,
  });

  final String modelId;
  final int samples;

  /// Média móvel exponencial: dá mais peso às medições recentes.
  final Duration average;
  final Duration last;
  final Duration best;
}
