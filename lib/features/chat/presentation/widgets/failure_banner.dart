import 'package:flutter/material.dart';

import '../../../../core/error/app_failure.dart';

class FailureBanner extends StatelessWidget {
  const FailureBanner({
    required this.failure,
    required this.onDismiss,
    this.onRetry,
    super.key,
  });

  final AppFailure failure;
  final VoidCallback onDismiss;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MaterialBanner(
      backgroundColor: scheme.errorContainer,
      leading: Icon(Icons.error_outline, color: scheme.onErrorContainer),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            failure.message,
            style: TextStyle(color: scheme.onErrorContainer),
          ),
          if (failure.detail != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                failure.detail!,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: scheme.onErrorContainer),
              ),
            ),
        ],
      ),
      actions: [
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: const Text('Tentar de novo')),
        TextButton(onPressed: onDismiss, child: const Text('Fechar')),
      ],
    );
  }
}
