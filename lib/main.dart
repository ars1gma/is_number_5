import 'dart:async';

import 'package:flutter/material.dart';

import 'app/app.dart';

/// Точка входа приложения.
///
/// Ошибки запуска перехватываются, чтобы вместо «красного экрана» показать
/// понятное сообщение: приложение работает локально и не должно терять данные
/// из-за неожиданного сбоя.
void main() {
  runZonedGuarded(
    () {
      WidgetsFlutterBinding.ensureInitialized();

      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        debugPrint('Ошибка интерфейса: ${details.exception}');
      };

      runApp(const FinanceAssistantApp());
    },
    (error, stack) {
      debugPrint('Непойманная ошибка: $error');
    },
  );
}
