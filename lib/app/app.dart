import 'dart:async';

import 'package:flutter/material.dart';

import '../features/chat/presentation/controllers/chat_controller.dart';
import '../features/chat/presentation/pages/chat_page.dart';
import '../features/chat/presentation/pages/config_error_page.dart';
import 'dependencies.dart';

/// Fontes 10% menores que o padrão do Material 3 e componentes mais densos,
/// para caber mais conversa na tela.
///
/// A redução vai na `Typography`, que guarda os tamanhos das fontes. O
/// `textTheme` do `ThemeData` ainda não tem tamanho nessa hora, e aplicar
/// `fontSizeFactor` nele quebra.
ThemeData _theme(Brightness brightness) => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF6467F2),
    brightness: brightness,
  ),
  useMaterial3: true,
  typography: _compactTypography,
  visualDensity: VisualDensity.compact,
  listTileTheme: const ListTileThemeData(
    visualDensity: VisualDensity.compact,
    minVerticalPadding: 6,
  ),
);

const _fontSizeFactor = 0.9;

final _compactTypography = Typography.material2021(
  englishLike: Typography.englishLike2021.apply(
    fontSizeFactor: _fontSizeFactor,
  ),
  dense: Typography.dense2021.apply(fontSizeFactor: _fontSizeFactor),
  tall: Typography.tall2021.apply(fontSizeFactor: _fontSizeFactor),
);

/// Respeita a fonte maior do sistema (acessibilidade), mas até 130%: acima
/// disso o layout do chat quebra. Sem esse limite, um aparelho com fonte em
/// 200% dobra todos os textos.
const _maxTextScale = 1.3;

Widget _clampTextScale(BuildContext context, Widget? child) =>
    MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: child ?? const SizedBox.shrink(),
    );

class OpenRouterChatApp extends StatefulWidget {
  const OpenRouterChatApp({required this.dependencies, super.key});

  final AppDependencies dependencies;

  @override
  State<OpenRouterChatApp> createState() => _OpenRouterChatAppState();
}

class _OpenRouterChatAppState extends State<OpenRouterChatApp> {
  late final ChatController _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.dependencies.createChatController();
    unawaited(_controller.loadModels());
  }

  @override
  void dispose() {
    _controller.dispose();
    widget.dependencies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'OpenRouter Free Chat',
    debugShowCheckedModeBanner: false,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    builder: _clampTextScale,
    home: ChatPage(controller: _controller),
  );
}

/// App mínimo exibido quando a configuração de compilação está errada.
class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'OpenRouter Free Chat',
    debugShowCheckedModeBanner: false,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    builder: _clampTextScale,
    home: ConfigErrorPage(message: message),
  );
}
