import '../models/chat_completion_request_dto.dart';
import '../models/chat_completion_response_dto.dart';
import '../models/openrouter_model_dto.dart';

/// Contrato da fonte remota usada pelos repositórios.
///
/// Os repositórios dependem desta interface, não da implementação HTTP, e
/// nos testes recebem um falso.
///
/// Lança apenas as exceções de `data_exceptions.dart`:
/// `OpenRouterApiException`, `NetworkException` e `InvalidResponseException`.
abstract interface class ChatRemoteDataSource {
  Future<ChatCompletionResponseDto> createChatCompletion(
    ChatCompletionRequestDto request,
  );

  Future<List<OpenRouterModelDto>> listModels();
}
