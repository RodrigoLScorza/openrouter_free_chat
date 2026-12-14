import 'model_modality.dart';

final class AiModel {
  const AiModel({
    required this.id,
    required this.name,
    this.contextLength,
    this.inputModalities = const {ModelModality.text},
  });

  /// Slug roteável na OpenRouter (ex.: `meta-llama/llama-3.3-70b-instruct:free`).
  final String id;
  final String name;
  final int? contextLength;

  /// O que o modelo aceita de entrada. Todo modelo de chat aceita texto.
  final Set<ModelModality> inputModalities;

  /// Aceita algo além de texto (imagem, vídeo, áudio ou arquivo).
  bool get isMultimodal => inputModalities.any((m) => m != ModelModality.text);

  bool supportsAll(Set<ModelModality> required) =>
      inputModalities.containsAll(required);

  @override
  bool operator ==(Object other) => other is AiModel && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
