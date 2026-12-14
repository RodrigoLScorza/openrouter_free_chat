/// Falhas de negócio expostas às camadas de domínio e apresentação.
///
/// A camada de dados converte exceções técnicas (HTTP, rede, JSON) nestes
/// tipos, então a UI nunca depende de `http` ou de códigos de status.
sealed class AppFailure {
  const AppFailure({this.detail});

  /// Mensagem vinda da API, quando houver. Nunca contém a chave.
  final String? detail;

  /// Mensagem amigável para o usuário.
  String get message;
}

final class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure({super.detail});

  @override
  String get message =>
      'Chave da OpenRouter inválida ou revogada. Gere outra e recompile.';
}

final class InsufficientCreditsFailure extends AppFailure {
  const InsufficientCreditsFailure({super.detail});

  @override
  String get message =>
      'Saldo negativo ou insuficiente na OpenRouter. Até modelos gratuitos '
      'exigem saldo maior ou igual a zero.';
}

final class RateLimitFailure extends AppFailure {
  const RateLimitFailure({super.detail});

  @override
  String get message =>
      'Limite dos modelos gratuitos atingido (20 por minuto; 50 por dia sem '
      'créditos comprados). Aguarde ou troque de modelo.';
}

final class NoEndpointFailure extends AppFailure {
  const NoEndpointFailure({super.detail});

  @override
  String get message =>
      'Nenhum provedor disponível para esse modelo. Confira as configurações '
      'de privacidade da conta (modelos gratuitos podem exigir permitir o uso '
      'dos prompts).';
}

final class NetworkFailure extends AppFailure {
  const NetworkFailure({super.detail});

  @override
  String get message => 'Sem conexão ou o tempo de resposta esgotou.';
}

final class ServerFailure extends AppFailure {
  const ServerFailure({required this.statusCode, super.detail});

  final int statusCode;

  @override
  String get message => 'A OpenRouter retornou erro $statusCode.';
}

final class UnexpectedFailure extends AppFailure {
  const UnexpectedFailure({super.detail});

  @override
  String get message => 'Resposta inesperada da API.';
}
