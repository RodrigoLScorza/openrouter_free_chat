import 'response_metrics.dart';

enum ChatRole { system, user, assistant }

final class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
    this.metrics,
  });

  factory ChatMessage.system(String content) =>
      ChatMessage._now(ChatRole.system, content);

  factory ChatMessage.user(String content) =>
      ChatMessage._now(ChatRole.user, content);

  factory ChatMessage.assistant(String content, ResponseMetrics metrics) =>
      ChatMessage._now(ChatRole.assistant, content, metrics: metrics);

  factory ChatMessage._now(
    ChatRole role,
    String content, {
    ResponseMetrics? metrics,
  }) {
    final now = DateTime.now();
    return ChatMessage(
      id: '${now.microsecondsSinceEpoch}-${_sequence++}',
      role: role,
      content: content,
      createdAt: now,
      metrics: metrics,
    );
  }

  static int _sequence = 0;

  final String id;
  final ChatRole role;
  final String content;
  final DateTime createdAt;

  /// Presente só nas respostas do assistente.
  final ResponseMetrics? metrics;
}
