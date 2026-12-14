import 'package:flutter_test/flutter_test.dart';
import 'package:openrouter_free_chat/core/config/env_config.dart';

void main() {
  const key = 'sk-or-v1-abcdef1234567890';

  test('aceita configuração válida e normaliza a base', () {
    final config = EnvConfig.parse(
      apiKey: '  $key ',
      baseUrl: 'https://openrouter.ai/api/v1/',
    );

    expect(config.apiKey, key);
    expect(
      config.endpoint('models').toString(),
      'https://openrouter.ai/api/v1/models',
    );
    expect(config.appTitle, 'OpenRouter Free Chat');
    expect(config.appReferer, isNull);
  });

  test('rejeita chave ausente', () {
    expect(
      () => EnvConfig.parse(apiKey: '', baseUrl: 'https://openrouter.ai'),
      throwsA(isA<EnvConfigException>()),
    );
  });

  test('rejeita a chave de exemplo do .env.example', () {
    expect(
      () => EnvConfig.parse(
        apiKey: 'sk-or-v1-coloque-sua-chave-aqui',
        baseUrl: 'https://openrouter.ai',
      ),
      throwsA(isA<EnvConfigException>()),
    );
  });

  test('rejeita http fora de localhost', () {
    expect(
      () => EnvConfig.parse(apiKey: key, baseUrl: 'http://example.com/api'),
      throwsA(isA<EnvConfigException>()),
    );
    expect(
      EnvConfig.parse(apiKey: key, baseUrl: 'http://localhost:8080').baseUrl,
      Uri.parse('http://localhost:8080'),
    );
  });

  test('toString nunca expõe a chave inteira', () {
    final config = EnvConfig.parse(
      apiKey: key,
      baseUrl: 'https://openrouter.ai/api/v1',
    );

    expect(config.toString(), isNot(contains(key)));
    expect(config.toString(), contains('sk-or-…7890'));
  });
}
