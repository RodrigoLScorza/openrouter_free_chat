import 'package:openrouter_free_chat/features/chat/data/datasources/chat_remote_data_source.dart';
import 'package:openrouter_free_chat/features/chat/data/models/chat_completion_request_dto.dart';
import 'package:openrouter_free_chat/features/chat/data/models/chat_completion_response_dto.dart';
import 'package:openrouter_free_chat/features/chat/data/models/openrouter_model_dto.dart';

/// Falso da interface: responde o que o teste configurar e guarda os
/// pedidos. Não faz HTTP.
final class FakeChatRemoteDataSource implements ChatRemoteDataSource {
  FakeChatRemoteDataSource({this.response, this.models = const [], this.error});

  ChatCompletionResponseDto? response;
  List<OpenRouterModelDto> models;
  Exception? error;
  final requests = <ChatCompletionRequestDto>[];

  @override
  Future<ChatCompletionResponseDto> createChatCompletion(
    ChatCompletionRequestDto request,
  ) async {
    requests.add(request);
    if (error case final error?) throw error;
    return response!;
  }

  @override
  Future<List<OpenRouterModelDto>> listModels() async {
    if (error case final error?) throw error;
    return models;
  }
}

ChatCompletionResponseDto responseFrom(String model, {String? provider}) =>
    ChatCompletionResponseDto(
      model: model,
      provider: provider,
      content: 'Olá!',
      usage: const UsageDto(
        promptTokens: 12,
        completionTokens: 3,
        totalTokens: 15,
        cost: 0,
      ),
    );
