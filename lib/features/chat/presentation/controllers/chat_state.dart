import '../../../../core/error/app_failure.dart';
import '../../domain/entities/ai_model.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/model_latency_stats.dart';
import '../../domain/entities/routing_strategy.dart';

final class BenchmarkProgress {
  const BenchmarkProgress({
    this.isRunning = false,
    this.completed = 0,
    this.total = 0,
    this.failures = 0,
    this.currentModel,
  });

  final bool isRunning;
  final int completed;
  final int total;
  final int failures;
  final String? currentModel;
}

/// Estado imutável da tela de chat.
final class ChatState {
  const ChatState({
    this.messages = const [],
    this.freeModels = const [],
    this.ranking = const [],
    this.strategy = const FastestFreeStrategy(),
    this.isSending = false,
    this.isLoadingModels = false,
    this.failure,
    this.benchmark = const BenchmarkProgress(),
  });

  final List<ChatMessage> messages;
  final List<AiModel> freeModels;
  final List<ModelLatencyStats> ranking;
  final RoutingStrategy strategy;
  final bool isSending;
  final bool isLoadingModels;
  final AppFailure? failure;
  final BenchmarkProgress benchmark;

  /// Há uma mensagem do usuário sem resposta por causa de um erro.
  bool get canRetry =>
      failure != null &&
      !isSending &&
      messages.isNotEmpty &&
      messages.last.role == ChatRole.user;

  ChatState copyWith({
    List<ChatMessage>? messages,
    List<AiModel>? freeModels,
    List<ModelLatencyStats>? ranking,
    RoutingStrategy? strategy,
    bool? isSending,
    bool? isLoadingModels,
    AppFailure? failure,
    bool clearFailure = false,
    BenchmarkProgress? benchmark,
  }) => ChatState(
    messages: messages ?? this.messages,
    freeModels: freeModels ?? this.freeModels,
    ranking: ranking ?? this.ranking,
    strategy: strategy ?? this.strategy,
    isSending: isSending ?? this.isSending,
    isLoadingModels: isLoadingModels ?? this.isLoadingModels,
    failure: clearFailure ? null : (failure ?? this.failure),
    benchmark: benchmark ?? this.benchmark,
  );
}
