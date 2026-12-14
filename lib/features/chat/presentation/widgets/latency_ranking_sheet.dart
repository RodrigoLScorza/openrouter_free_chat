import 'package:flutter/material.dart';

import '../controllers/chat_controller.dart';
import '../controllers/chat_state.dart';
import '../formatters.dart';
import 'modality_badges.dart';

/// Ranking de latência e controle do benchmark. Escuta o estado do
/// controller para atualizar enquanto o benchmark roda.
class LatencyRankingSheet extends StatelessWidget {
  const LatencyRankingSheet({required this.controller, super.key});

  final ChatController controller;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ChatState>(
    valueListenable: controller.state,
    builder: (context, state, _) {
      final benchmark = state.benchmark;
      final theme = Theme.of(context);
      final modelsById = {
        for (final model in state.freeModels) model.id: model,
      };

      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.95,
        builder: (context, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.all(16),
          children: [
            Text('Ranking de latência', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Média móvel do tempo total de resposta, medida neste '
              'aparelho. O benchmark manda um prompt curto para até '
              '${ChatController.benchmarkLimit} modelos (priorizando os '
              'ainda não medidos), com pausa entre chamadas. Cada chamada '
              'consome a cota diária gratuita.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            if (benchmark.isRunning) ...[
              LinearProgressIndicator(
                value: benchmark.total == 0
                    ? null
                    : benchmark.completed / benchmark.total,
              ),
              const SizedBox(height: 8),
              Text(
                'Medindo ${benchmark.completed}/${benchmark.total}'
                '${benchmark.currentModel == null ? '' : ': ${benchmark.currentModel}'}'
                ' · falhas: ${benchmark.failures}',
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: controller.cancelBenchmark,
                icon: const Icon(Icons.stop),
                label: const Text('Parar benchmark'),
              ),
            ] else
              FilledButton.icon(
                onPressed: state.freeModels.isEmpty
                    ? null
                    : controller.startBenchmark,
                icon: const Icon(Icons.speed),
                label: const Text('Rodar benchmark'),
              ),
            const SizedBox(height: 16),
            if (state.ranking.isEmpty)
              const Text(
                'Nenhuma medição ainda. Mande uma mensagem ou rode '
                'o benchmark.',
              )
            else
              for (final (index, stats) in state.ranking.indexed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 14,
                    child: Text(
                      '${index + 1}',
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          stats.modelId,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      if (modelsById[stats.modelId] case final model?) ...[
                        const SizedBox(width: 6),
                        ModalityBadges(modalities: model.inputModalities),
                      ],
                    ],
                  ),
                  subtitle: Text(
                    '${stats.samples} medição(ões) · melhor '
                    '${formatLatency(stats.best)} · última '
                    '${formatLatency(stats.last)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: Text(
                    formatLatency(stats.average),
                    style: theme.textTheme.labelLarge,
                  ),
                ),
          ],
        ),
      );
    },
  );
}
