import 'package:flutter/material.dart';

/// Mostrada quando o app foi compilado sem a chave ou com config inválida.
class ConfigErrorPage extends StatelessWidget {
  const ConfigErrorPage({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.key_off_outlined,
                  size: 48,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  'Configuração ausente',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(message),
                const SizedBox(height: 16),
                const SelectableText(
                  'cp .env.example .env\n'
                  '# edite OPENROUTER_API_KEY no .env\n'
                  'flutter run --dart-define-from-file=.env',
                  style: TextStyle(fontFamily: 'monospace'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
