import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/config/env_config.dart';
import '../errors/data_exceptions.dart';
import '../models/chat_completion_request_dto.dart';
import '../models/chat_completion_response_dto.dart';
import '../models/json_reader.dart';
import '../models/openrouter_model_dto.dart';
import 'chat_remote_data_source.dart';

/// Implementação HTTP de [ChatRemoteDataSource] para a OpenRouter. É o
/// único ponto do app que faz requisições.
///
/// Não registra requisições, cabeçalhos ou corpos em log, para a chave
/// nunca aparecer no console.
final class OpenRouterRemoteDataSource implements ChatRemoteDataSource {
  OpenRouterRemoteDataSource({
    required this._client,
    required this._config,
    this.chatTimeout = const Duration(seconds: 90),
    this.modelsTimeout = const Duration(seconds: 20),
  });

  final http.Client _client;
  final EnvConfig _config;
  final Duration chatTimeout;
  final Duration modelsTimeout;

  @override
  Future<ChatCompletionResponseDto> createChatCompletion(
    ChatCompletionRequestDto request,
  ) async {
    final json = await _send(
      () => _client.post(
        _config.endpoint('chat/completions'),
        headers: _headers,
        body: jsonEncode(request.toJson()),
      ),
      chatTimeout,
    );
    return ChatCompletionResponseDto.fromJson(json);
  }

  @override
  Future<List<OpenRouterModelDto>> listModels() async {
    final json = await _send(
      () => _client.get(_config.endpoint('models'), headers: _headers),
      modelsTimeout,
    );
    final data = json['data'];
    if (data is! List) {
      throw const InvalidResponseException('Lista de modelos sem "data".');
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(OpenRouterModelDto.fromJson)
        .toList();
  }

  Map<String, String> get _headers => {
    'Authorization': 'Bearer ${_config.apiKey}',
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'X-Title': _config.appTitle,
    'HTTP-Referer': ?_config.appReferer,
  };

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request,
    Duration timeout,
  ) async {
    final http.Response response;
    try {
      response = await request().timeout(timeout);
    } on TimeoutException {
      throw const NetworkException('Tempo de resposta esgotado.');
    } on http.ClientException catch (error) {
      throw NetworkException(error.message);
    }

    final body = _decode(response);
    // A OpenRouter pode devolver 200 com um objeto "error" no corpo.
    final error = asJsonMap(body?['error']);
    if (response.statusCode >= 400 || error != null) {
      throw _apiException(response, error);
    }
    if (body == null) {
      throw const InvalidResponseException('Corpo da resposta não é JSON.');
    }
    return body;
  }

  Map<String, dynamic>? _decode(http.Response response) {
    try {
      return asJsonMap(jsonDecode(utf8.decode(response.bodyBytes)));
    } on FormatException {
      return null;
    }
  }

  OpenRouterApiException _apiException(
    http.Response response,
    Map<String, dynamic>? error,
  ) {
    final metadata = asJsonMap(error?['metadata']);
    final code = readInt(error, 'code');
    return OpenRouterApiException(
      statusCode: response.statusCode >= 400
          ? response.statusCode
          : (code ?? response.statusCode),
      message:
          readString(error, 'message') ??
          response.reasonPhrase ??
          'Erro desconhecido',
      providerName: readString(metadata, 'provider_name'),
    );
  }
}
