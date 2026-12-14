final class TokenUsage {
  const TokenUsage({
    required this.promptTokens,
    required this.completionTokens,
    required this.totalTokens,
    this.cost,
  });

  static const zero = TokenUsage(
    promptTokens: 0,
    completionTokens: 0,
    totalTokens: 0,
  );

  final int promptTokens;
  final int completionTokens;
  final int totalTokens;

  /// Custo em créditos informado pela OpenRouter (0 nos modelos gratuitos).
  final double? cost;
}

/// O que aconteceu em uma resposta: quem respondeu, quanto demorou e
/// quantos tokens foram usados.
final class ResponseMetrics {
  const ResponseMetrics({
    required this.modelId,
    required this.latency,
    required this.usage,
    this.provider,
    this.requestedModels = const [],
  });

  /// Modelo que de fato respondeu (pode diferir do pedido por causa do
  /// fallback).
  final String modelId;

  /// Provedor que serviu o modelo (ex.: "Chutes", "Together").
  final String? provider;

  /// Tempo total da requisição, do envio até a resposta completa.
  final Duration latency;

  final TokenUsage usage;

  /// Modelos enviados como candidatos nessa requisição.
  final List<String> requestedModels;

  /// Tokens gerados por segundo, considerando o tempo total.
  double? get outputTokensPerSecond {
    final seconds = latency.inMicroseconds / Duration.microsecondsPerSecond;
    if (seconds <= 0 || usage.completionTokens == 0) return null;
    return usage.completionTokens / seconds;
  }
}
