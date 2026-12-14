import '../../domain/entities/chat_message.dart';

final class MessageDto {
  const MessageDto({required this.role, required this.content});

  factory MessageDto.fromEntity(ChatMessage message) =>
      MessageDto(role: message.role.name, content: message.content);

  final String role;
  final String content;

  Map<String, Object?> toJson() => {'role': role, 'content': content};
}

/// Corpo de `POST /chat/completions` no formato da OpenRouter.
final class ChatCompletionRequestDto {
  const ChatCompletionRequestDto({
    required this.messages,
    required this.models,
    required this.preferLowLatency,
    this.maxTokens,
  });

  final List<MessageDto> messages;
  final List<String> models;
  final bool preferLowLatency;
  final int? maxTokens;

  Map<String, Object?> toJson() => {
    // Um modelo vai em `model`; vários viram a lista de fallback `models`.
    if (models.length == 1) 'model': models.single else 'models': models,
    'messages': [for (final message in messages) message.toJson()],
    'max_tokens': ?maxTokens,
    if (preferLowLatency)
      'provider': {
        // `partition: none` ordena os endpoints de todos os modelos
        // candidatos juntos, então ganha o mais rápido de todos.
        'sort': {'by': 'latency', 'partition': 'none'},
        'allow_fallbacks': true,
      },
  };
}
