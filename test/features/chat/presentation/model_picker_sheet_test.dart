import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openrouter_free_chat/features/chat/domain/entities/routing_strategy.dart';
import 'package:openrouter_free_chat/features/chat/presentation/widgets/model_picker_sheet.dart';

import '../../../helpers/fakes.dart';

void main() {
  testWidgets('separa modelos em Texto e Multimodal', (tester) async {
    // Tela alta para a lista preguiçosa montar todas as seções.
    tester.view
      ..physicalSize = const Size(800, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    RoutingStrategy? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ModelPickerSheet(
            current: const FastestFreeStrategy(),
            models: const [modelA, visionModel, modelB],
            ranking: const [],
            onSelected: (strategy) => selected = strategy,
          ),
        ),
      ),
    );

    expect(find.text('Texto (2)'), findsOneWidget);
    expect(find.text('Multimodal (1)'), findsOneWidget);
    expect(find.byTooltip('Aceita imagem'), findsOneWidget);

    // A seção multimodal vem depois da de texto.
    final textY = tester.getTopLeft(find.text('Texto (2)')).dy;
    final multimodalY = tester.getTopLeft(find.text('Multimodal (1)')).dy;
    final visionY = tester.getTopLeft(find.text('Vision')).dy;
    expect(textY, lessThan(multimodalY));
    expect(multimodalY, lessThan(visionY));

    await tester.tap(find.text('Vision'));
    expect(selected, const FixedModelStrategy(visionModel));
  });
}
