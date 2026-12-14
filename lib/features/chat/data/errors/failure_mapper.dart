import '../../../../core/error/app_failure.dart';
import 'data_exceptions.dart';

/// Traduz exceções técnicas para falhas de negócio.
AppFailure mapToFailure(Object error) => switch (error) {
  OpenRouterApiException(statusCode: 401 || 403) => UnauthorizedFailure(
    detail: _detail(error),
  ),
  OpenRouterApiException(statusCode: 402) => InsufficientCreditsFailure(
    detail: _detail(error),
  ),
  OpenRouterApiException(statusCode: 404) => NoEndpointFailure(
    detail: _detail(error),
  ),
  OpenRouterApiException(statusCode: 429) => RateLimitFailure(
    detail: _detail(error),
  ),
  OpenRouterApiException(:final statusCode) => ServerFailure(
    statusCode: statusCode,
    detail: _detail(error),
  ),
  NetworkException(:final message) => NetworkFailure(detail: message),
  InvalidResponseException(:final message) => UnexpectedFailure(
    detail: message,
  ),
  _ => const UnexpectedFailure(),
};

String _detail(OpenRouterApiException error) => error.providerName == null
    ? error.message
    : '${error.message} (provedor: ${error.providerName})';
