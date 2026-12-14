import 'package:flutter_test/flutter_test.dart';
import 'package:openrouter_free_chat/core/error/app_failure.dart';
import 'package:openrouter_free_chat/core/result/result.dart';
import 'package:openrouter_free_chat/features/chat/data/errors/data_exceptions.dart';
import 'package:openrouter_free_chat/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:openrouter_free_chat/features/chat/domain/entities/chat_message.dart';
import 'package:openrouter_free_chat/features/chat/domain/entities/chat_reply.dart';
import 'package:openrouter_free_chat/features/chat/domain/entities/model_selection.dart';

import 'fake_chat_remote_data_source.dart';

void main() {
  late FakeChatRemoteDataSource remote;
  late ChatRepositoryImpl repository;

  setUp(() {
    remote = FakeChatRemoteDataSource();
    repository = ChatRepositoryImpl(remote);
  });

  Future<Result<ChatReply>> complete(ModelSelection selection) => repository
      .complete(messages: [ChatMessage.user('oi')], selection: selection);

  ChatReply replyOf(Result<ChatReply> result) =>
      (result as Ok<ChatReply>).value;

  test('candidatos viram a lista de modelos do pedido', () async {
    remote.response = responseFrom('vendor/b:free', provider: 'Chutes');

    final result = await complete(
      const CandidateModels(['vendor/a:free', 'vendor/b:free']),
    );

    final request = remote.requests.single;
    expect(request.models, ['vendor/a:free', 'vendor/b:free']);
    expect(request.preferLowLatency, isTrue);

    final metrics = replyOf(result).metrics;
    expect(metrics.modelId, 'vendor/b:free');
    expect(metrics.provider, 'Chutes');
    expect(metrics.usage.totalTokens, 15);
    expect(metrics.requestedModels, ['vendor/a:free', 'vendor/b:free']);
  });

  test('roteamento gratuito do domínio vira openrouter/free', () async {
    remote.response = responseFrom('vendor/x:free');

    await complete(const ProviderFreeRouting());

    expect(remote.requests.single.models, ['openrouter/free']);
  });

  test('id sem :free na resposta volta ao id pedido', () async {
    remote.response = responseFrom('vendor/a');

    final result = await complete(const CandidateModels(['vendor/a:free']));

    expect(replyOf(result).metrics.modelId, 'vendor/a:free');
  });

  test('modelo escolhido pelo roteador ganha a variante :free', () async {
    remote.response = responseFrom('vendor/x');

    final result = await complete(const ProviderFreeRouting());

    expect(replyOf(result).metrics.modelId, 'vendor/x:free');
  });

  test('exceções da fonte viram falhas de negócio', () async {
    final cases = <Exception, Type>{
      const OpenRouterApiException(statusCode: 401, message: 'x'):
          UnauthorizedFailure,
      const OpenRouterApiException(statusCode: 402, message: 'x'):
          InsufficientCreditsFailure,
      const OpenRouterApiException(statusCode: 404, message: 'x'):
          NoEndpointFailure,
      const OpenRouterApiException(statusCode: 429, message: 'x'):
          RateLimitFailure,
      const OpenRouterApiException(statusCode: 502, message: 'x'):
          ServerFailure,
      const NetworkException('offline'): NetworkFailure,
      const InvalidResponseException('x'): UnexpectedFailure,
    };

    for (final MapEntry(key: error, value: type) in cases.entries) {
      remote.error = error;
      final result = await complete(const CandidateModels(['x']));
      expect((result as Err<ChatReply>).failure.runtimeType, type);
    }
  });

  test('detalhe da falha inclui o provedor quando a API informa', () async {
    remote.error = const OpenRouterApiException(
      statusCode: 429,
      message: 'Rate limit exceeded',
      providerName: 'Chutes',
    );

    final result = await complete(const CandidateModels(['x']));

    expect(
      (result as Err<ChatReply>).failure.detail,
      'Rate limit exceeded (provedor: Chutes)',
    );
  });
}
