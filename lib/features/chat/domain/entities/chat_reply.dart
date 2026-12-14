import 'response_metrics.dart';

final class ChatReply {
  const ChatReply({required this.content, required this.metrics});

  final String content;
  final ResponseMetrics metrics;
}
