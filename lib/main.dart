import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/dependencies.dart';
import 'core/config/env_config.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final EnvConfig config;
  try {
    config = EnvConfig.fromEnvironment();
  } on EnvConfigException catch (error) {
    runApp(ConfigErrorApp(message: error.message));
    return;
  }

  runApp(OpenRouterChatApp(dependencies: AppDependencies.create(config)));
}
