import '../../../../core/result/result.dart';
import '../entities/chat_message.dart';
import '../entities/chat_reply.dart';
import '../entities/model_selection.dart';

abstract interface class ChatRepository {
  Future<Result<ChatReply>> complete({
    required List<ChatMessage> messages,
    required ModelSelection selection,
    int? maxTokens,
  });
}
