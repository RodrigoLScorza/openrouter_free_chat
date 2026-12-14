import 'package:flutter_test/flutter_test.dart';
import 'package:openrouter_free_chat/core/error/app_failure.dart';
import 'package:openrouter_free_chat/core/result/result.dart';
import 'package:openrouter_free_chat/features/chat/data/errors/data_exceptions.dart';
import 'package:openrouter_free_chat/features/chat/data/models/openrouter_model_dto.dart';
import 'package:openrouter_free_chat/features/chat/data/repositories/model_repository_impl.dart';
import 'package:openrouter_free_chat/features/chat/domain/entities/ai_model.dart';
import 'package:openrouter_free_chat/features/chat/domain/entities/model_modality.dart';

import 'fake_chat_remote_data_source.dart';

/// Monta o DTO a partir do JSON, como a API devolve.
OpenRouterModelDto model(
  String id, {
  String price = '0',
  List<String> input = const ['text'],
  List<String> output = const ['text'],
  int? contextLength,
}) => OpenRouterModelDto.fromJson({
  'id': id,
  'name': id.split('/').last,
  'context_length': ?contextLength,
  'pricing': {'prompt': price, 'completion': price},
  'architecture': {'input_modalities': input, 'output_modalities': output},
});

void main() {
  Future<List<AiModel>> freeModelsFrom(List<OpenRouterModelDto> models) async {
    final repository = ModelRepositoryImpl(
      FakeChatRemoteDataSource(models: models),
    );
    return ((await repository.getFreeModels()) as Ok<List<AiModel>>).value;
  }

  test('mantém só modelos :free de chat e ignora o resto', () async {
    final models = await freeModelsFrom([
      model('z/zeta:free'),
      model(
        'a/alpha:free',
        input: ['text', 'image', 'video'],
        contextLength: 8192,
      ),
      // Preço zero por token, mas cobra por mídia: não é gratuito.
      model(
        'google/lyria-3-pro',
        input: ['text', 'image'],
        output: ['text', 'audio'],
      ),
      model('vendor/image-gen', input: ['text', 'image'], output: ['image']),
      // Gratuitos, mas não respondem texto.
      model('vendor/decider:free', output: ['decisions']),
      model('vendor/embed:free', output: ['embeddings']),
      model(
        'vendor/transcribe:free',
        input: ['audio'],
        output: ['transcription'],
      ),
      // Pago e roteador.
      model('paid/model:free', price: '0.000001'),
      model('openrouter/free'),
      OpenRouterModelDto.fromJson({'id': 'sem/preco:free', 'name': 'x'}),
    ]);

    expect(models.map((m) => m.id), ['a/alpha:free', 'z/zeta:free']);
    expect(models.first.contextLength, 8192);
  });

  test('converte modalidades e ignora as desconhecidas', () async {
    final models = await freeModelsFrom([
      model('a/omni:free', input: ['text', 'image', 'audio', 'hologram']),
      // Sem "architecture": assume só texto.
      OpenRouterModelDto.fromJson({
        'id': 'b/plain:free',
        'name': 'plain',
        'pricing': {'prompt': '0', 'completion': '0'},
      }),
    ]);

    expect(models.first.inputModalities, {
      ModelModality.text,
      ModelModality.image,
      ModelModality.audio,
    });
    expect(models.first.isMultimodal, isTrue);
    expect(models.last.inputModalities, {ModelModality.text});
    expect(models.last.isMultimodal, isFalse);
  });

  test('erro da fonte vira falha', () async {
    final repository = ModelRepositoryImpl(
      FakeChatRemoteDataSource(
        error: const OpenRouterApiException(statusCode: 401, message: 'x'),
      ),
    );

    final result = await repository.getFreeModels();

    expect((result as Err<List<AiModel>>).failure, isA<UnauthorizedFailure>());
  });
}
