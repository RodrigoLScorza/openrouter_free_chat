/// Configuração lida em tempo de compilação via `--dart-define-from-file=.env`.
///
/// Os valores ficam embutidos no binário. Por isso não há valor padrão para a
/// chave e o README recomenda uma chave com limite de crédito (ou um proxy).
final class EnvConfig {
  const EnvConfig._({
    required this.apiKey,
    required this.baseUrl,
    required this.appTitle,
    this.appReferer,
  });

  /// Lê as variáveis injetadas pelo `flutter run/build`.
  factory EnvConfig.fromEnvironment() => EnvConfig.parse(
    apiKey: _rawApiKey,
    baseUrl: _rawBaseUrl,
    appTitle: _rawAppTitle,
    appReferer: _rawAppReferer,
  );

  /// Valida valores crus. Separado de [EnvConfig.fromEnvironment] para teste.
  factory EnvConfig.parse({
    required String apiKey,
    required String baseUrl,
    String appTitle = '',
    String appReferer = '',
  }) {
    final key = apiKey.trim();
    if (key.isEmpty) {
      throw const EnvConfigException(
        'OPENROUTER_API_KEY não foi definida. Compile com '
        '--dart-define-from-file=.env',
      );
    }
    if (key.contains(_placeholderMarker)) {
      throw const EnvConfigException(
        'OPENROUTER_API_KEY ainda tem o valor de exemplo do .env.example.',
      );
    }

    final uri = Uri.tryParse(_stripTrailingSlash(baseUrl.trim()));
    if (uri == null || !uri.hasAuthority) {
      throw const EnvConfigException('OPENROUTER_BASE_URL é inválida.');
    }
    if (uri.scheme != 'https' && !_localHosts.contains(uri.host)) {
      throw const EnvConfigException(
        'OPENROUTER_BASE_URL precisa usar https (http só para localhost).',
      );
    }

    final title = appTitle.trim();
    final referer = appReferer.trim();
    return EnvConfig._(
      apiKey: key,
      baseUrl: uri,
      appTitle: title.isEmpty ? _defaultAppTitle : title,
      appReferer: referer.isEmpty ? null : referer,
    );
  }

  static const _rawApiKey = String.fromEnvironment('OPENROUTER_API_KEY');
  static const _rawBaseUrl = String.fromEnvironment(
    'OPENROUTER_BASE_URL',
    defaultValue: 'https://openrouter.ai/api/v1',
  );
  static const _rawAppTitle = String.fromEnvironment('APP_TITLE');
  static const _rawAppReferer = String.fromEnvironment('APP_REFERER');

  static const _defaultAppTitle = 'OpenRouter Free Chat';
  static const _placeholderMarker = 'coloque-sua-chave';
  static const _localHosts = {'localhost', '127.0.0.1', '10.0.2.2'};

  final String apiKey;
  final Uri baseUrl;
  final String appTitle;
  final String? appReferer;

  /// Monta a URL de um endpoint relativo à base (ex.: `chat/completions`).
  Uri endpoint(String path) => Uri.parse('$baseUrl/$path');

  static String _stripTrailingSlash(String value) =>
      value.endsWith('/') ? value.substring(0, value.length - 1) : value;

  /// Nunca expõe a chave em logs ou mensagens de erro.
  @override
  String toString() =>
      'EnvConfig(baseUrl: $baseUrl, apiKey: ${maskSecret(apiKey)})';
}

/// Mascara um segredo mantendo só prefixo e sufixo para identificação.
String maskSecret(String secret) => secret.length <= 12
    ? '****'
    : '${secret.substring(0, 6)}…${secret.substring(secret.length - 4)}';

final class EnvConfigException implements Exception {
  const EnvConfigException(this.message);

  final String message;

  @override
  String toString() => 'EnvConfigException: $message';
}
