import '../../domain/entities/response_metrics.dart';
import '../errors/data_exceptions.dart';
import 'json_reader.dart';

final class UsageDto {
  const UsageDto({
    required this.promptTokens,
    required this.completionTokens,
    required this.totalTokens,
    this.cost,
  });

  factory UsageDto.fromJson(Map<String, dynamic>? json) {
    final prompt = readInt(json, 'prompt_tokens') ?? 0;
    final completion = readInt(json, 'completion_tokens') ?? 0;
    return UsageDto(
      promptTokens: prompt,
      completionTokens: completion,
      totalTokens: readInt(json, 'total_tokens') ?? prompt + completion,
      cost: readDouble(json, 'cost'),
    );
  }

  final int promptTokens;
  final int completionTokens;
  final int totalTokens;
  final double? cost;

  TokenUsage toEntity() => TokenUsage(
    promptTokens: promptTokens,
    completionTokens: completionTokens,
    totalTokens: totalTokens,
    cost: cost,
  );
}

final class ChatCompletionResponseDto {
  const ChatCompletionResponseDto({
    required this.model,
    required this.content,
    required this.usage,
    this.provider,
  });

  factory ChatCompletionResponseDto.fromJson(Map<String, dynamic> json) {
    final choices = json['choices'];
    if (choices is! List || choices.isEmpty) {
      throw const InvalidResponseException('Resposta sem "choices".');
    }
    final firstChoice = asJsonMap(choices.first);
    final message = asJsonMap(firstChoice?['message']);

    final model = readString(json, 'model');
    if (model == null) {
      throw const InvalidResponseException('Resposta sem "model".');
    }

    return ChatCompletionResponseDto(
      model: model,
      provider: readString(json, 'provider'),
      content: readString(message, 'content') ?? '',
      usage: UsageDto.fromJson(asJsonMap(json['usage'])),
    );
  }

  /// Modelo que de fato respondeu.
  final String model;
  final String? provider;
  final String content;
  final UsageDto usage;
}
