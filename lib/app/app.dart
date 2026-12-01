import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/database/app_database.dart';
import '../core/widgets/app_feedback.dart';
import 'app_state.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// Корневой виджет приложения.
///
/// Отвечает за тему, состояние и выбор стартового экрана: пока база данных
/// открывается, показывается загрузка; при ошибке — экран с повтором;
/// после запуска — онбординг или главный экран.
class FinanceAssistantApp extends StatefulWidget {
  const FinanceAssistantApp({super.key, this.database});

  /// Позволяет подменить базу данных в тестах.
  final AppDatabase? database;

  @override
  State<FinanceAssistantApp> createState() => _FinanceAssistantAppState();
}

class _FinanceAssistantAppState extends State<FinanceAssistantApp> {
  late final AppState _appState;

  /// Router создаётся один раз: при каждом изменении AppState он обновляет
  /// redirect через refreshListenable, а не пересоздаёт стек навигации.
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _appState = AppState(database: widget.database);
    _router = createRouter(refreshListenable: _appState);
    _appState.initialize();
  }

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>.value(
      value: _appState,
      child: Consumer<AppState>(
        builder: (context, state, _) {
          return MaterialApp.router(
            title: 'Финансовый помощник',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
             themeMode: ThemeMode.light,
            
            routerConfig: _router,
            builder: (context, child) {
              // Пока база открывается или если запуск не удался, показываем
              // соответствующее состояние вместо пустого каркаса без данных.
              if (state.status == AppStatus.failed) {
                return AppErrorScreen(
                  message:
                      'Локальное хранилище не открылось. Данные не потеряны: '
                      'попробуйте запустить приложение ещё раз.',
                  details: state.startupError?.toString(),
                  onRetry: state.retry,
                );
              }
              if (state.status == AppStatus.loading) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              return child ?? const SizedBox.shrink();
            },
          );
        },
      ),
    );
  }
}
