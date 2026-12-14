import '../domain/entities/routing_strategy.dart';

String formatLatency(Duration latency) {
  final ms = latency.inMilliseconds;
  if (ms < 1000) return '$ms ms';
  return '${(ms / 1000).toStringAsFixed(2).replaceAll('.', ',')} s';
}

String formatTokensPerSecond(double value) =>
    '${value.toStringAsFixed(1).replaceAll('.', ',')} tok/s';

/// Nome curto do modelo, sem o prefixo do fornecedor.
String shortModelId(String id) {
  final slash = id.indexOf('/');
  return slash == -1 ? id : id.substring(slash + 1);
}

extension RoutingStrategyLabel on RoutingStrategy {
  String get label => switch (this) {
    FastestFreeStrategy() => 'Mais rápido (automático)',
    FreeRouterStrategy() => 'Roteador gratuito do provedor',
    FixedModelStrategy(:final model) => model.name,
  };

  String get description => switch (this) {
    FastestFreeStrategy() =>
      'Envia os gratuitos mais rápidos medidos como fallback e pede ao '
          'provedor para priorizar a menor latência.',
    FreeRouterStrategy() =>
      'O provedor escolhe entre os modelos gratuitos, priorizando latência.',
    FixedModelStrategy(:final model) => model.id,
  };
}
