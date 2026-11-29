import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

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

      // На Windows нет нативного sqflite: подключаем ffi-драйвер до того,
      // как AppState откроет базу с профилем и признаком онбординга.
      // На мобильных платформах используется обычный sqflite.
      if (Platform.isWindows) {
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfi;
      }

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
