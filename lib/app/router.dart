import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_sizes.dart';
import '../features/finance/screens/add_transaction_screen.dart';
import '../features/finance/screens/finance_screen.dart';
import '../features/goals/screens/goal_form_screen.dart';
import '../features/goals/screens/goals_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/learning/screens/lesson_play_screen.dart';
import '../features/learning/screens/lesson_result_screen.dart';
import '../features/learning/screens/learning_map_screen.dart';
import '../features/learning/screens/theory_screen.dart';
import '../features/learning/session/lesson_result.dart';
import '../features/onboarding/screens/onboarding_screen.dart';
import '../features/settings/screens/settings_screen.dart';
import 'app_state.dart';

/// Пути маршрутов приложения. Строки собраны в одном месте, чтобы экраны
/// не сравнивали адреса вручную.
abstract final class AppRoutes {
  static const String onboarding = '/onboarding';
  static const String home = '/home';
  static const String goals = '/goals';
  static const String goalsNew = '/goals/new';
  static const String learning = '/learning';
  static const String finance = '/finance';
  static const String settings = '/settings';

  static String goalEdit(int id) => '/goals/$id/edit';
  static String lesson(String slug) => '/learning/lesson/$slug';
  static String lessonTheory(String slug) => '/learning/lesson/$slug/theory';
  static String lessonResult(String slug) => '/learning/lesson/$slug/result';
  static String addTransaction(String type) => '/finance/add/$type';
  static String editTransaction(int id) => '/finance/edit/$id';
}

/// Собирает конфигурацию навигации.
///
/// Четыре основных раздела живут в [StatefulShellRoute]: у каждой вкладки
/// свой стек и своё состояние прокрутки, а нижняя навигация не пересоздаётся.
GoRouter createRouter({Listenable? refreshListenable}) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    // Профиль и признак онбординга меняются в AppState: router должен
    // перепроверить redirect, не пересоздаваясь вместе с экранами.
    refreshListenable: refreshListenable,
    // Пока онбординг не пройден, все остальные экраны недоступны. После его
    // завершения сам онбординг больше не показывается.
    redirect: (context, state) {
      final appState = context.read<AppState>();
      final atOnboarding = state.matchedLocation == AppRoutes.onboarding;

      if (appState.needsOnboarding) {
        return atOnboarding ? null : AppRoutes.onboarding;
      }
      if (atOnboarding) return AppRoutes.home;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/finance/edit/:id',
        builder: (context, state) => AddTransactionScreen(
          transactionId: int.tryParse(state.pathParameters['id'] ?? ''),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.goals,
                builder: (context, state) => const GoalsScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) => const GoalFormScreen(),
                  ),
                  GoRoute(
                    path: ':id/edit',
                    builder: (context, state) => GoalFormScreen(
                      goalId: int.tryParse(
                        state.pathParameters['id'] ?? '',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.learning,
                builder: (context, state) => const LearningMapScreen(),
                routes: [
                  GoRoute(
                    path: 'lesson/:slug',
                    builder: (context, state) => LessonPlayScreen(
                      lessonSlug: state.pathParameters['slug'] ?? '',
                    ),
                    routes: [
                      GoRoute(
                        path: 'theory',
                        builder: (context, state) => TheoryScreen(
                          lessonSlug: state.pathParameters['slug'] ?? '',
                        ),
                      ),
                      GoRoute(
                        path: 'result',
                        builder: (context, state) {
                          final result = state.extra;
                          if (result is LessonResult) {
                            return LessonResultScreen(result: result);
                          }
                          return const Scaffold(
                            body: Center(
                              child: Text('Результат урока недоступен'),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.finance,
                builder: (context, state) => const FinanceScreen(),
                routes: [
                  GoRoute(
                    path: 'add/:type',
                    builder: (context, state) => AddTransactionScreen(
                      initialTypeCode: state.pathParameters['type'] ?? 'expense',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Страница не найдена')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Такого экрана нет.'),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: () => context.go(AppRoutes.home),
                child: const Text('На главную'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Каркас с нижней навигацией по четырём разделам.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          // Повторное нажатие на активную вкладку возвращает её в начало.
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Главная',
          ),
          NavigationDestination(
            icon: Icon(Icons.flag_outlined),
            selectedIcon: Icon(Icons.flag),
            label: 'Цели',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: 'Обучение',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Финансы',
          ),
        ],
      ),
    );
  }
}
