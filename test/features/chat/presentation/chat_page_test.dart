import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openrouter_free_chat/core/error/app_failure.dart';
import 'package:openrouter_free_chat/features/chat/domain/services/latency_ranker.dart';
import 'package:openrouter_free_chat/features/chat/domain/usecases/benchmark_free_models.dart';
import 'package:openrouter_free_chat/features/chat/domain/usecases/load_free_models.dart';
import 'package:openrouter_free_chat/features/chat/domain/usecases/send_chat_message.dart';
import 'package:openrouter_free_chat/features/chat/presentation/controllers/chat_controller.dart';
import 'package:openrouter_free_chat/features/chat/presentation/pages/chat_page.dart';

import '../../../helpers/fakes.dart';

void main() {
  late FakeChatRepository repository;
  late ChatController controller;

  setUp(() {
    repository = FakeChatRepository(
      latencies: {modelA.id: const Duration(milliseconds: 1500)},
    );
    final ranker = LatencyRanker();
    controller = ChatController(
      sendChatMessage: SendChatMessage(repository: repository, ranker: ranker),
      loadFreeModels: LoadFreeModels(FakeModelRepository(const [modelA])),
      benchmarkFreeModels: BenchmarkFreeModels(
        repository: repository,
        ranker: ranker,
      ),
      ranker: ranker,
    );
  });

  tearDown(() => controller.dispose());

  Future<void> pumpPage(WidgetTester tester) async {
    await controller.loadModels();
    await tester.pumpWidget(
      MaterialApp(home: ChatPage(controller: controller)),
    );
  }

  testWidgets('mostra modelo, tempo e tokens da resposta', (tester) async {
    await pumpPage(tester);

    await tester.enterText(find.byType(TextField), 'Olá');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();

    expect(find.text('Olá'), findsOneWidget);
    expect(find.text('resposta de ${modelA.id}'), findsOneWidget);
    expect(find.text(modelA.id), findsOneWidget);
    expect(find.text('FakeProvider'), findsOneWidget);
    expect(find.text('1,50 s'), findsOneWidget);
    expect(find.text('10 entrada · 5 saída · 15 total'), findsOneWidget);
  });

  testWidgets('subtítulo mostra a estratégia e a contagem de modelos', (
    tester,
  ) async {
    // Tela estreita, como um celular, para forçar o corte do texto.
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpPage(tester);

    expect(find.text(' · 1 gratuito'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('erro mostra banner e permite tentar de novo', (tester) async {
    repository.failure = const RateLimitFailure(detail: 'Rate limit');
    await pumpPage(tester);

    await tester.enterText(find.byType(TextField), 'Olá');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();

    expect(find.textContaining('Limite dos modelos gratuitos'), findsOneWidget);

    repository.failure = null;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('resposta de ${modelA.id}'), findsOneWidget);
    expect(find.textContaining('Limite dos modelos gratuitos'), findsNothing);
  });
}
