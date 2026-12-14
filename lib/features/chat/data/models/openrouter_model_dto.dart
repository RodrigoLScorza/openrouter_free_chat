import '../../domain/entities/ai_model.dart';
import '../../domain/entities/model_modality.dart';
import '../openrouter_ids.dart';
import 'json_reader.dart';

/// Item de `GET /models`.
final class OpenRouterModelDto {
  const OpenRouterModelDto({
    required this.id,
    required this.name,
    this.contextLength,
    this.promptPrice,
    this.completionPrice,
    this.inputModalities = const ['text'],
    this.outputModalities = const ['text'],
  });

  factory OpenRouterModelDto.fromJson(Map<String, dynamic> json) {
    final pricing = asJsonMap(json['pricing']);
    final architecture = asJsonMap(json['architecture']);
    final id = readString(json, 'id') ?? '';
    return OpenRouterModelDto(
      id: id,
      name: readString(json, 'name') ?? id,
      contextLength: readInt(json, 'context_length'),
      promptPrice: readDouble(pricing, 'prompt'),
      completionPrice: readDouble(pricing, 'completion'),
      inputModalities:
          readStringList(architecture, 'input_modalities') ?? const ['text'],
      outputModalities:
          readStringList(architecture, 'output_modalities') ?? const ['text'],
    );
  }

  final String id;
  final String name;
  final int? contextLength;
  final double? promptPrice;
  final double? completionPrice;
  final List<String> inputModalities;
  final List<String> outputModalities;

  /// Modelo gratuito de chat. Precisa cumprir tudo:
  ///
  /// - sufixo `:free`, que é como a OpenRouter marca a variante gratuita.
  ///   Só o preço zero por token não basta: geradores de imagem, vídeo e
  ///   música também mostram zero por token, mas cobram por mídia gerada;
  /// - preço zero de entrada e saída;
  /// - aceita e devolve texto, o que exclui embeddings, rerank,
  ///   transcrição e classificadores;
  /// - não é um roteador (`openrouter/*`).
  bool get isFreeChatModel =>
      OpenRouterIds.isFreeVariant(id) &&
      !id.startsWith(OpenRouterIds.routerPrefix) &&
      promptPrice == 0 &&
      completionPrice == 0 &&
      inputModalities.contains('text') &&
      outputModalities.contains('text');

  AiModel toEntity() => AiModel(
    id: id,
    name: name,
    contextLength: contextLength,
    inputModalities: {
      ModelModality.text,
      ...inputModalities.map(ModelModality.tryParse).nonNulls,
    },
  );
}
