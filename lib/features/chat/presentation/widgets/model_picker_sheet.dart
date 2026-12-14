import 'package:flutter/material.dart';

import '../../domain/entities/ai_model.dart';
import '../../domain/entities/model_latency_stats.dart';
import '../../domain/entities/routing_strategy.dart';
import '../formatters.dart';
import 'modality_badges.dart';

/// Estratégias automáticas e modelos gratuitos separados por tipo de
/// entrada, com a latência média medida quando houver.
class ModelPickerSheet extends StatelessWidget {
  const ModelPickerSheet({
    required this.current,
    required this.models,
    required this.ranking,
    required this.onSelected,
    super.key,
  });

  final RoutingStrategy current;
  final List<AiModel> models;
  final List<ModelLatencyStats> ranking;
  final ValueChanged<RoutingStrategy> onSelected;

  @override
  Widget build(BuildContext context) {
    final averages = {for (final s in ranking) s.modelId: s.average};
    final textOnly = models.where((m) => !m.isMultimodal).toList();
    final multimodal = models.where((m) => m.isMultimodal).toList();
    const automatic = <RoutingStrategy>[
      FastestFreeStrategy(),
      FreeRouterStrategy(),
    ];

    List<Widget> section(String title, String hint, List<AiModel> items) => [
      _Header(title: '$title (${items.length})', hint: hint),
      if (items.isEmpty)
        const ListTile(
          dense: true,
          title: Text('Nenhum modelo nesta categoria.'),
        ),
      for (final model in items)
        _StrategyTile(
          strategy: FixedModelStrategy(model),
          selected: FixedModelStrategy(model) == current,
          latency: _latencyFor(averages, model),
          model: model,
          onTap: () => onSelected(FixedModelStrategy(model)),
        ),
    ];

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, scrollController) => ListView(
        controller: scrollController,
        children: [
          const _Header(title: 'Automático'),
          for (final strategy in automatic)
            _StrategyTile(
              strategy: strategy,
              selected: strategy == current,
              onTap: () => onSelected(strategy),
            ),
          if (models.isEmpty)
            const ListTile(title: Text('Nenhum modelo gratuito carregado.'))
          else ...[
            ...section('Texto', 'Aceitam só texto.', textOnly),
            ...section(
              'Multimodal',
              'Aceitam texto e também imagem, vídeo, áudio ou arquivo. '
                  'Todos respondem em texto.',
              multimodal,
            ),
          ],
        ],
      ),
    );
  }

  String? _latencyFor(Map<String, Duration> averages, AiModel model) {
    final average = averages[model.id];
    return average == null ? null : formatLatency(average);
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, this.hint});

  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleSmall),
          if (hint != null) Text(hint!, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _StrategyTile extends StatelessWidget {
  const _StrategyTile({
    required this.strategy,
    required this.selected,
    required this.onTap,
    this.model,
    this.latency,
  });

  final RoutingStrategy strategy;
  final bool selected;
  final VoidCallback onTap;
  final AiModel? model;
  final String? latency;

  @override
  Widget build(BuildContext context) {
    final model = this.model;
    return ListTile(
      selected: selected,
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_off,
      ),
      title: Text(
        strategy.label,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      subtitle: Text(
        strategy.description,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (model != null) ModalityBadges(modalities: model.inputModalities),
          if (latency != null) ...[const SizedBox(width: 8), Text(latency!)],
        ],
      ),
      onTap: onTap,
    );
  }
}
