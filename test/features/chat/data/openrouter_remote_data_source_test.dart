import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openrouter_free_chat/core/config/env_config.dart';
import 'package:openrouter_free_chat/features/chat/data/datasources/openrouter_remote_data_source.dart';
import 'package:openrouter_free_chat/features/chat/data/errors/data_exceptions.dart';
import 'package:openrouter_free_chat/features/chat/data/models/chat_completion_request_dto.dart';

final _config = EnvConfig.parse(
  apiKey: 'sk-or-v1-test-key-1234567890',
  baseUrl: 'https://openrouter.ai/api/v1/',
  appTitle: 'Teste',
);

http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json'},
);

OpenRouterRemoteDataSource _source(MockClientHandler handler) =>
    OpenRouterRemoteDataSource(client: MockClient(handler), config: _config);

ChatCompletionRequestDto _request(
  List<String> models, {
  bool preferLowLatency = true,
  int? maxTokens,
}) => ChatCompletionRequestDto(
  messages: const [MessageDto(role: 'user', content: 'oi')],
  models: models,
  preferLowLatency: preferLowLatency,
  maxTokens: maxTokens,
);

const _okResponse = {
  'model': 'vendor/b:free',
  'provider': 'Chutes',
  'choices': [
    {
      'message': {'role': 'assistant', 'content': 'Olá!'},
    },
  ],
  'usage': {
    'prompt_tokens': 12,
    'completion_tokens': 3,
    'total_tokens': 15,
    'cost': 0,
  },
};

void main() {
  group('createChatCompletion', () {
    test('envia fallback, sort por latência e cabeçalhos', () async {
      late http.Request captured;
      final source = _source((request) async {
        captured = request;
        return _json(_okResponse);
      });

      final response = await source.createChatCompletion(
        _request(['vendor/a:free', 'vendor/b:free']),
      );

      expect(
        captured.url.toString(),
        'https://openrouter.ai/api/v1/chat/completions',
      );
      expect(
        captured.headers['Authorization'],
        'Bearer sk-or-v1-test-key-1234567890',
      );
      expect(captured.headers['X-Title'], 'Teste');
      expect(captured.headers.containsKey('HTTP-Referer'), isFalse);

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(body['models'], ['vendor/a:free', 'vendor/b:free']);
      expect(body.containsKey('model'), isFalse);
      expect(body['provider'], {
        'sort': {'by': 'latency', 'partition': 'none'},
        'allow_fallbacks': true,
      });

      expect(response.model, 'vendor/b:free');
      expect(response.provider, 'Chutes');
      expect(response.content, 'Olá!');
      expect(response.usage.totalTokens, 15);
      expect(response.usage.cost, 0);
    });

    test('um único modelo vai em model; sem usage os tokens zeram', () async {
      late Map<String, dynamic> body;
      final source = _source((request) async {
        body = jsonDecode(request.body) as Map<String, dynamic>;
        return _json({
          'model': 'vendor/a:free',
          'choices': [
            {
              'message': {'content': 'ok'},
            },
          ],
        });
      });

      final response = await source.createChatCompletion(
        _request(['vendor/a:free'], preferLowLatency: false, maxTokens: 16),
      );

      expect(body['model'], 'vendor/a:free');
      expect(body['max_tokens'], 16);
      expect(body.containsKey('provider'), isFalse);
      expect(response.usage.totalTokens, 0);
    });

    test('erro HTTP vira OpenRouterApiException com provedor', () async {
      final source = _source(
        (_) async => _json({
          'error': {
            'code': 429,
            'message': 'Rate limit exceeded',
            'metadata': {'provider_name': 'Chutes'},
          },
        }, 429),
      );

      expect(
        () => source.createChatCompletion(_request(['x'])),
        throwsA(
          isA<OpenRouterApiException>()
              .having((e) => e.statusCode, 'statusCode', 429)
              .having((e) => e.message, 'message', 'Rate limit exceeded')
              .having((e) => e.providerName, 'providerName', 'Chutes'),
        ),
      );
    });

    test('200 com objeto error no corpo também é erro', () async {
      final source = _source(
        (_) async => _json({
          'error': {'code': 502, 'message': 'Upstream error'},
        }),
      );

      expect(
        () => source.createChatCompletion(_request(['x'])),
        throwsA(
          isA<OpenRouterApiException>().having(
            (e) => e.statusCode,
            'statusCode',
            502,
          ),
        ),
      );
    });

    test('falha de conexão vira NetworkException', () async {
      final source = _source((_) async => throw http.ClientException('off'));

      expect(
        () => source.createChatCompletion(_request(['x'])),
        throwsA(isA<NetworkException>()),
      );
    });

    test('corpo que não é JSON vira InvalidResponseException', () async {
      final source = _source((_) async => http.Response('<html>', 200));

      expect(
        () => source.createChatCompletion(_request(['x'])),
        throwsA(isA<InvalidResponseException>()),
      );
    });
  });

  group('listModels', () {
    test('lê id, preço e modalidades de /models', () async {
      late Uri url;
      final source = _source((request) async {
        url = request.url;
        return _json({
          'data': [
            {
              'id': 'a/alpha:free',
              'name': 'Alpha',
              'context_length': 8192,
              'pricing': {'prompt': '0', 'completion': '0'},
              'architecture': {
                'input_modalities': ['text', 'image'],
                'output_modalities': ['text'],
              },
            },
          ],
        });
      });

      final models = await source.listModels();

      expect(url.toString(), 'https://openrouter.ai/api/v1/models');
      expect(models.single.id, 'a/alpha:free');
      expect(models.single.contextLength, 8192);
      expect(models.single.inputModalities, ['text', 'image']);
      expect(models.single.isFreeChatModel, isTrue);
    });

    test('resposta sem data vira InvalidResponseException', () async {
      final source = _source((_) async => _json({'items': <Object>[]}));

      expect(source.listModels, throwsA(isA<InvalidResponseException>()));
    });
  });
}
