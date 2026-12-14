import 'package:flutter/material.dart';

import '../../domain/entities/response_metrics.dart';
import '../formatters.dart';

/// Mostra quem respondeu, quanto demorou e quantos tokens foram usados.
class ResponseMetricsBar extends StatelessWidget {
  const ResponseMetricsBar({required this.metrics, super.key});

  final ResponseMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final usage = metrics.usage;
    final tokensPerSecond = metrics.outputTokensPerSecond;

    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        _Metric(
          icon: Icons.smart_toy_outlined,
          text: metrics.modelId,
          tooltip: metrics.requestedModels.length > 1
              ? 'Candidatos: ${metrics.requestedModels.join(', ')}'
              : 'Modelo que respondeu',
          emphasized: true,
        ),
        if (metrics.provider != null)
          _Metric(
            icon: Icons.dns_outlined,
            text: metrics.provider!,
            tooltip: 'Provedor',
          ),
        _Metric(
          icon: Icons.timer_outlined,
          text: formatLatency(metrics.latency),
          tooltip: 'Tempo total da resposta',
        ),
        _Metric(
          icon: Icons.data_usage,
          text:
              '${usage.promptTokens} entrada · ${usage.completionTokens} saída'
              ' · ${usage.totalTokens} total',
          tooltip: 'Tokens usados',
        ),
        if (tokensPerSecond != null)
          _Metric(
            icon: Icons.speed,
            text: formatTokensPerSecond(tokensPerSecond),
            tooltip: 'Tokens de saída por segundo',
          ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.icon,
    required this.text,
    required this.tooltip,
    this.emphasized = false,
  });

  final IconData icon;
  final String text;
  final String tooltip;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = emphasized
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    final style = theme.textTheme.labelSmall?.copyWith(
      color: color,
      fontWeight: emphasized ? FontWeight.w600 : null,
    );

    return Tooltip(
      message: tooltip,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Flexible(child: Text(text, style: style)),
        ],
      ),
    );
  }
}
