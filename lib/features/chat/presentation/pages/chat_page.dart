import 'package:flutter/material.dart';

import '../../domain/entities/routing_strategy.dart';
import '../controllers/chat_controller.dart';
import '../controllers/chat_state.dart';
import '../formatters.dart';
import '../widgets/chat_composer.dart';
import '../widgets/failure_banner.dart';
import '../widgets/latency_ranking_sheet.dart';
import '../widgets/message_bubble.dart';
import '../widgets/model_picker_sheet.dart';

class ChatPage extends StatelessWidget {
  const ChatPage({required this.controller, super.key});

  final ChatController controller;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ChatState>(
    valueListenable: controller.state,
    builder: (context, state, _) {
      return Scaffold(
        appBar: AppBar(
          title: _StrategyTitle(state: state),
          actions: [
            IconButton(
              tooltip: 'Escolher modelo',
              onPressed: () => _openModelPicker(context, state),
              icon: const Icon(Icons.tune),
            ),
            IconButton(
              tooltip: 'Ranking de latência',
              onPressed: () => _openRanking(context),
              icon: const Icon(Icons.leaderboard_outlined),
            ),
            IconButton(
              tooltip: 'Limpar conversa',
              onPressed: state.messages.isEmpty || state.isSending
                  ? null
                  : controller.clearConversation,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
          ],
        ),
        body: Column(
          children: [
            if (state.isLoadingModels) const LinearProgressIndicator(),
            if (state.failure case final failure?)
              FailureBanner(
                failure: failure,
                onDismiss: controller.dismissFailure,
                onRetry: state.canRetry ? controller.retry : null,
              ),
            Expanded(child: _MessageList(state: state)),
            if (state.isSending) const _TypingIndicator(),
            ChatComposer(
              enabled: !state.isSending,
              maxLength: ChatController.maxInputLength,
              onSend: controller.send,
            ),
          ],
        ),
      );
    },
  );

  Future<void> _openModelPicker(BuildContext context, ChatState state) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (sheetContext) => ModelPickerSheet(
          current: state.strategy,
          models: state.freeModels,
          ranking: state.ranking,
          onSelected: (strategy) {
            controller.selectStrategy(strategy);
            Navigator.of(sheetContext).pop();
          },
        ),
      );

  Future<void> _openRanking(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => LatencyRankingSheet(controller: controller),
  );
}

class _StrategyTitle extends StatelessWidget {
  const _StrategyTitle({required this.state});

  final ChatState state;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final icon = state.strategy is FastestFreeStrategy ? '⚡ ' : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'OpenRouter Free Chat',
          style: textTheme.titleMedium,
          overflow: TextOverflow.ellipsis,
        ),
        // Só o nome da estratégia encolhe; a contagem fica sempre visível.
        Row(
          children: [
            Flexible(
              child: Text(
                '$icon${state.strategy.label}',
                style: textTheme.labelMedium,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              ' · ${_countLabel(state.freeModels.length)}',
              style: textTheme.labelMedium,
            ),
          ],
        ),
      ],
    );
  }
}

String _countLabel(int count) => count == 1 ? '1 gratuito' : '$count gratuitos';

class _MessageList extends StatelessWidget {
  const _MessageList({required this.state});

  final ChatState state;

  @override
  Widget build(BuildContext context) {
    final messages = state.messages;
    if (messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Mande uma mensagem. Cada resposta mostra o modelo que '
            'respondeu, o tempo e os tokens usados.\n\n'
            'Estratégia atual: ${state.strategy.label}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }

    // `reverse` mantém a última mensagem sempre visível sem controlar scroll.
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[messages.length - 1 - index];
        return MessageBubble(key: ValueKey(message.id), message: message);
      },
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Row(
      children: [
        SizedBox.square(
          dimension: 14,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        SizedBox(width: 8),
        Text('Aguardando o modelo mais rápido…'),
      ],
    ),
  );
}
