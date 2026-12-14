import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openrouter_free_chat/app/app.dart';

void main() {
  testWidgets('limita a fonte do sistema a 130%', (tester) async {
    // Simula o aparelho com a fonte de acessibilidade em 200%.
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(const ConfigErrorApp(message: 'x'));

    final context = tester.element(find.text('Configuração ausente'));
    expect(MediaQuery.textScalerOf(context).scale(10), 13);
  });

  testWidgets('fonte do sistema até 130% é respeitada', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(const ConfigErrorApp(message: 'x'));

    final context = tester.element(find.text('Configuração ausente'));
    expect(MediaQuery.textScalerOf(context).scale(10), closeTo(12, 0.001));
  });

  testWidgets('fontes do tema são 10% menores que o padrão', (tester) async {
    await tester.pumpWidget(const ConfigErrorApp(message: 'x'));

    final context = tester.element(find.text('Configuração ausente'));
    // bodyMedium do Material 3 tem 14; com o fator 0,9 fica 12,6.
    expect(
      Theme.of(context).textTheme.bodyMedium?.fontSize,
      closeTo(12.6, 0.001),
    );
  });
}
