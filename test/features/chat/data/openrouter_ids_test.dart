import 'package:flutter_test/flutter_test.dart';
import 'package:openrouter_free_chat/features/chat/data/openrouter_ids.dart';

void main() {
  test('remove só o sufixo :free', () {
    expect(OpenRouterIds.withoutFreeSuffix('vendor/a:free'), 'vendor/a');
    expect(OpenRouterIds.withoutFreeSuffix('vendor/a'), 'vendor/a');
  });

  group('resolveResponded', () {
    test('casa com o id pedido, com ou sem :free', () {
      expect(
        OpenRouterIds.resolveResponded(
          'vendor/b',
          requested: ['vendor/a:free', 'vendor/b:free'],
          viaFreeRouter: false,
        ),
        'vendor/b:free',
      );
    });

    test('via roteador gratuito, usa a variante :free', () {
      expect(
        OpenRouterIds.resolveResponded(
          'vendor/x',
          requested: [OpenRouterIds.freeRouter],
          viaFreeRouter: true,
        ),
        'vendor/x:free',
      );
    });

    test('fora da lista e sem roteador, mantém o id da resposta', () {
      expect(
        OpenRouterIds.resolveResponded(
          'vendor/other',
          requested: ['vendor/a:free'],
          viaFreeRouter: false,
        ),
        'vendor/other',
      );
    });
  });
}
