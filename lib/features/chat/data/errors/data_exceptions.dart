/// Exceções técnicas da camada de dados. Nunca saem dela: os repositórios
/// convertem em `AppFailure`.
final class OpenRouterApiException implements Exception {
  const OpenRouterApiException({
    required this.statusCode,
    required this.message,
    this.providerName,
  });

  final int statusCode;
  final String message;
  final String? providerName;

  @override
  String toString() => 'OpenRouterApiException($statusCode): $message';
}

final class NetworkException implements Exception {
  const NetworkException(this.message);

  final String message;

  @override
  String toString() => 'NetworkException: $message';
}

final class InvalidResponseException implements Exception {
  const InvalidResponseException(this.message);

  final String message;

  @override
  String toString() => 'InvalidResponseException: $message';
}
