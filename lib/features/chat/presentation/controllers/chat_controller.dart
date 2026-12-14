import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/chat_message.dart';
import '../../domain/entities/routing_strategy.dart';
import '../../domain/services/latency_ranker.dart';
import '../../domain/usecases/benchmark_free_models.dart';
import '../../domain/usecases/load_free_models.dart';
import '../../domain/usecases/send_chat_message.dart';
import 'chat_state.dart';

/// Orquestra os casos de uso e publica um [ChatState] imutável.
///
/// O estado fica num [ValueNotifier] privado. A UI recebe só o
/// [ValueListenable] e reage com `ValueListenableBuilder`, sem `setState`
/// e sem poder alterar o estado diretamente.
final class ChatController {
  ChatController({
    required this._sendChatMessage,
    required this._loadFreeModels,
    required this._benchmarkFreeModels,
    required this._ranker,
  });

  /// Limite de caracteres por mensagem, para evitar prompts gigantes.
  static const maxInputLength = 4000;

  /// Quantos modelos o benchmark mede por rodada.
  static const benchmarkLimit = 8;

  final SendChatMessage _sendChatMessage;
  final LoadFreeModels _loadFreeModels;
  final BenchmarkFreeModels _benchmarkFreeModels;
  final LatencyRanker _ranker;

  final ValueNotifier<ChatState> _notifier = ValueNotifier(const ChatState());
  StreamSubscription<BenchmarkResult>? _benchmarkSubscription;
  bool _disposed = false;

  /// Estado observável, somente leitura.
  ValueListenable<ChatState> get state => _notifier;

  ChatState get _state => _notifier.value;

  Future<void> loadModels() async {
    _emit(_state.copyWith(isLoadingModels: true, clearFailure: true));
    final result = await _loadFreeModels();
    _emit(
      result.when(
        ok: (models) =>
            _state.copyWith(isLoadingModels: false, freeModels: models),
        err: (failure) =>
            _state.copyWith(isLoadingModels: false, failure: failure),
      ),
    );
  }

  Future<void> send(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || text.length > maxInputLength || _state.isSending) {
      return;
    }
    _emit(
      _state.copyWith(
        messages: [..._state.messages, ChatMessage.user(text)],
        isSending: true,
        clearFailure: true,
      ),
    );
    await _requestReply();
  }

  Future<void> retry() async {
    if (!_state.canRetry) return;
    _emit(_state.copyWith(isSending: true, clearFailure: true));
    await _requestReply();
  }

  void selectStrategy(RoutingStrategy strategy) =>
      _emit(_state.copyWith(strategy: strategy));

  void clearConversation() =>
      _emit(_state.copyWith(messages: const [], clearFailure: true));

  void dismissFailure() => _emit(_state.copyWith(clearFailure: true));

  void startBenchmark() {
    if (_state.benchmark.isRunning || _state.freeModels.isEmpty) return;

    final total = _state.freeModels.length < benchmarkLimit
        ? _state.freeModels.length
        : benchmarkLimit;
    _emit(
      _state.copyWith(
        benchmark: BenchmarkProgress(isRunning: true, total: total),
      ),
    );

    _benchmarkSubscription = _benchmarkFreeModels(
      _state.freeModels,
      limit: benchmarkLimit,
    ).listen(_onBenchmarkResult, onDone: _finishBenchmark);
  }

  Future<void> cancelBenchmark() async {
    await _benchmarkSubscription?.cancel();
    _finishBenchmark();
  }

  Future<void> _requestReply() async {
    final result = await _sendChatMessage(
      history: _state.messages,
      strategy: _state.strategy,
      freeModels: _state.freeModels,
    );
    _emit(
      result.when(
        ok: (reply) => _state.copyWith(
          isSending: false,
          messages: [
            ..._state.messages,
            ChatMessage.assistant(reply.content, reply.metrics),
          ],
          ranking: _ranker.ranking,
        ),
        err: (failure) => _state.copyWith(isSending: false, failure: failure),
      ),
    );
  }

  void _onBenchmarkResult(BenchmarkResult result) {
    final previous = _state.benchmark;
    final failed = result.result.when(ok: (_) => false, err: (_) => true);
    _emit(
      _state.copyWith(
        ranking: _ranker.ranking,
        benchmark: BenchmarkProgress(
          isRunning: true,
          completed: result.index,
          total: result.total,
          failures: previous.failures + (failed ? 1 : 0),
          currentModel: result.model.name,
        ),
      ),
    );
  }

  void _finishBenchmark() {
    _benchmarkSubscription = null;
    final previous = _state.benchmark;
    _emit(
      _state.copyWith(
        ranking: _ranker.ranking,
        benchmark: BenchmarkProgress(
          completed: previous.completed,
          total: previous.total,
          failures: previous.failures,
        ),
      ),
    );
  }

  void _emit(ChatState next) {
    // Uma resposta pode chegar depois que a tela foi fechada.
    if (_disposed) return;
    _notifier.value = next;
  }

  void dispose() {
    _disposed = true;
    unawaited(_benchmarkSubscription?.cancel());
    _notifier.dispose();
  }
}
