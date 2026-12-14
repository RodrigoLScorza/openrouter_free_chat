import 'ai_model.dart';

/// Como o app escolhe o modelo de cada mensagem.
sealed class RoutingStrategy {
  const RoutingStrategy();
}

/// Envia os modelos gratuitos mais rápidos medidos como candidatos e pede ao
/// provedor para priorizar a menor latência.
final class FastestFreeStrategy extends RoutingStrategy {
  const FastestFreeStrategy();

  @override
  bool operator ==(Object other) => other is FastestFreeStrategy;

  @override
  int get hashCode => (FastestFreeStrategy).hashCode;
}

/// Deixa o roteador de modelos gratuitos do provedor escolher.
final class FreeRouterStrategy extends RoutingStrategy {
  const FreeRouterStrategy();

  @override
  bool operator ==(Object other) => other is FreeRouterStrategy;

  @override
  int get hashCode => (FreeRouterStrategy).hashCode;
}

/// Sempre usa um modelo escolhido pelo usuário.
final class FixedModelStrategy extends RoutingStrategy {
  const FixedModelStrategy(this.model);

  final AiModel model;

  @override
  bool operator ==(Object other) =>
      other is FixedModelStrategy && other.model == model;

  @override
  int get hashCode => model.hashCode;
}
