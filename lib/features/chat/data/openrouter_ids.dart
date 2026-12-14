/// Convenções de id da OpenRouter. Ficam só na camada de dados: o domínio
/// trata ids como texto opaco.
abstract final class OpenRouterIds {
  /// Roteador que escolhe entre os modelos gratuitos.
  static const freeRouter = 'openrouter/free';

  /// Sufixo da variante gratuita de um modelo.
  static const freeSuffix = ':free';

  /// Prefixo dos roteadores, que não são modelos de verdade.
  static const routerPrefix = 'openrouter/';

  static bool isFreeVariant(String id) => id.endsWith(freeSuffix);

  static String withoutFreeSuffix(String id) =>
      isFreeVariant(id) ? id.substring(0, id.length - freeSuffix.length) : id;

  /// Devolve o id do modelo que respondeu no mesmo formato da lista de
  /// modelos, para o ranking de latência casar os dois.
  ///
  /// A OpenRouter pode responder `vendor/model` quando foi pedido
  /// `vendor/model:free`. Se o modelo veio da lista pedida, usa o id pedido.
  /// Se veio do roteador gratuito, usa a variante `:free`.
  static String resolveResponded(
    String responded, {
    required List<String> requested,
    required bool viaFreeRouter,
  }) {
    final base = withoutFreeSuffix(responded);
    for (final id in requested) {
      if (withoutFreeSuffix(id) == base) return id;
    }
    return viaFreeRouter ? '$base$freeSuffix' : responded;
  }
}
