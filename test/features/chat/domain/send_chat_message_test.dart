import 'package:flutter_test/flutter_test.dart';
import 'package:openrouter_free_chat/core/error/app_failure.dart';
import 'package:openrouter_free_chat/core/result/result.dart';
import 'package:openrouter_free_chat/features/chat/domain/entities/chat_message.dart';
import 'package:openrouter_free_chat/features/chat/domain/entities/model_modality.dart';
import 'package:openrouter_free_chat/features/chat/domain/entities/model_selection.dart';
import 'package:openrouter_free_chat/features/chat/domain/entities/routing_strategy.dart';
import 'package:openrouter_free_chat/features/chat/domain/services/latency_ranker.dart';
import 'package:openrouter_free_chat/features/chat/domain/usecases/send_chat_message.dart';

import '../../../helpers/fakes.dart';

void main() {
  late FakeChatRepository repository;
  late LatencyRanker ranker;
  late SendChatMessage sendChatMessage;

  setUp(() {
    repository = FakeChatRepository(
      latencies: {modelB.id: const Duration(milliseconds: 120)},
    );
    ranker = LatencyRanker();
    sendChatMessage = SendChatMessage(
      repository: repository,
      ranker: ranker,
      maxHistoryMessages: 2,
    );
  });

  test(
    'estratégia mais rápida envia candidatos ordenados por latência',
    () async {
      ranker
        ..record(modelA.id, const Duration(seconds: 3))
        ..record(modelB.id, const Duration(milliseconds: 400));

      await sendChatMessage(
        history: [ChatMessage.user('oi')],
        strategy: const FastestFreeStrategy(),
        freeModels: const [modelA, modelB, modelC],
      );

      final selection = repository.calls.single.selection;
      expect(idsOf(selection), [modelB.id, modelA.id, modelC.id]);
      expect(selection.preferLowLatency, isTrue);
    },
  );

  test(
    'sem modelos gratuitos carregados, usa o roteador do provedor',
    () async {
      await sendChatMessage(
        history: [ChatMessage.user('oi')],
        strategy: const FastestFreeStrategy(),
        freeModels: const [],
      );

      expect(repository.calls.single.selection, isA<ProviderFreeRouting>());
    },
  );

  test('modelo fixo envia só esse modelo', () async {
    await sendChatMessage(
      history: [ChatMessage.user('oi')],
      strategy: const FixedModelStrategy(modelC),
      freeModels: const [modelA, modelB, modelC],
    );

    expect(idsOf(repository.calls.single.selection), [modelC.id]);
  });

  test('registra a latência do modelo que respondeu', () async {
    final result = await sendChatMessage(
      history: [ChatMessage.user('oi')],
      strategy: const FixedModelStrategy(modelB),
      freeModels: const [modelB],
    );

    expect(result, isA<Ok<Object?>>());
    expect(
      ranker.statsFor(modelB.id)?.average,
      const Duration(milliseconds: 120),
    );
  });

  test('adiciona system prompt e corta o histórico antigo', () async {
    await sendChatMessage(
      history: [
        ChatMessage.user('1'),
        ChatMessage.user('2'),
        ChatMessage.user('3'),
      ],
      strategy: const FreeRouterStrategy(),
      freeModels: const [],
    );

    final messages = repository.calls.single.messages;
    expect(messages.first.role, ChatRole.system);
    expect(messages.skip(1).map((m) => m.content), ['2', '3']);
  });

  test('falha não altera o ranking', () async {
    repository.failure = const RateLimitFailure();

    final result = await sendChatMessage(
      history: [ChatMessage.user('oi')],
      strategy: const FixedModelStrategy(modelA),
      freeModels: const [modelA],
    );

    expect(result, isA<Err<Object?>>());
    expect(ranker.ranking, isEmpty);
  });

  test('com modalidade exigida, só usa modelos compatíveis', () async {
    await sendChatMessage(
      history: [ChatMessage.user('oi')],
      strategy: const FastestFreeStrategy(),
      freeModels: const [modelA, visionModel, modelB],
      requiredModalities: const {ModelModality.text, ModelModality.image},
    );

    expect(idsOf(repository.calls.single.selection), [visionModel.id]);
  });

  test('só texto usa todos, inclusive os multimodais', () async {
    await sendChatMessage(
      history: [ChatMessage.user('oi')],
      strategy: const FastestFreeStrategy(),
      freeModels: const [modelA, visionModel],
    );

    expect(idsOf(repository.calls.single.selection), [
      modelA.id,
      visionModel.id,
    ]);
  });

  test('roteador do provedor não cita nenhum id', () async {
    await sendChatMessage(
      history: [ChatMessage.user('oi')],
      strategy: const FreeRouterStrategy(),
      freeModels: const [modelA],
    );

    expect(repository.calls.single.selection, isA<ProviderFreeRouting>());
    expect(ranker.statsFor(routedModelId), isNotNull);
  });
}
