import 'package:flutter/material.dart';

import '../core/constants/profile_type.dart';
import '../core/constants/transaction_type.dart';
import '../core/database/app_database.dart';
import '../core/database/models/user_profile.dart';
import '../core/database/repositories/learning_content_repository.dart';
import '../core/database/repositories/learning_progress_repository.dart';
import '../core/database/repositories/achievements_repository.dart';
import '../core/database/repositories/profile_repository.dart';
import '../core/database/repositories/savings_goal_repository.dart';
import '../core/database/repositories/transaction_repository.dart';
import '../core/database/seeders/learning_content_seeder.dart';
import '../core/insights/insight_service.dart';
import '../features/learning/data/learning_content_source.dart';
import '../features/learning/data/learning_repositories.dart';

/// Состояние готовности приложения.
enum AppStatus {
  /// База данных ещё открывается.
  loading,

  /// Приложение готово к работе.
  ready,

  /// Запуск не удался: показать экран ошибки, а не падать.
  failed,
}

/// Общее состояние приложения: доступ к базе, репозитории и текущий профиль.
///
/// Намеренно простой: [ChangeNotifier] достаточно для размера MVP, а
/// дополнительная библиотека реактивного состояния не нужна.
class AppState extends ChangeNotifier {
  AppState({AppDatabase? database, LearningContentSource? contentSource})
      : _database = database ?? AppDatabase(),
        _contentSource = contentSource ?? const AssetLearningContentSource();

  final AppDatabase _database;

  /// Откуда берётся учебный контент. По умолчанию — встроенный JSON-ассет;
  /// тесты и будущие источники подставляют своё.
  final LearningContentSource _contentSource;

  AppStatus _status = AppStatus.loading;
  Object? _startupError;
  UserProfile? _profile;
  bool _disposed = false;

  ProfileRepository? _profileRepository;
  TransactionRepository? _transactionRepository;
  SavingsGoalRepository? _goalRepository;
  InsightService? _insights;
  LearningContentRepository? _learningContentRepository;
  LearningProgressRepository? _learningProgressRepository;
  AchievementsRepository? _achievementsRepository;

  AppStatus get status => _status;
  Object? get startupError => _startupError;

  /// Текущий профиль. `null`, пока база не открыта.
  UserProfile? get profile => _profile;

  /// Выбранный профиль или студент по умолчанию.
  ProfileType get profileType => _profile?.profileType ?? ProfileType.student;

  bool get isReady => _status == AppStatus.ready;

  /// Нужно ли показать онбординг.
  bool get needsOnboarding =>
      _status == AppStatus.ready && !(_profile?.onboardingCompleted ?? false);

  ProfileRepository get profiles => _require(_profileRepository);
  TransactionRepository get transactions => _require(_transactionRepository);
  SavingsGoalRepository get goals => _require(_goalRepository);

  /// Выбор подсказок и запись истории показов.
  ///
  /// Создаётся вместе с базой, чтобы экраны не открывали соединение заново.
  InsightService get insights => _require(_insights);

  /// Учебный контент и прогресс. Наружу отдаются интерфейсы: экраны не знают
  /// про SQLite и не содержат SQL.
  LearningContentRepository get learningContent =>
      _require(_learningContentRepository);
  LearningProgressRepository get learningProgress =>
      _require(_learningProgressRepository);

  /// Достижения: каталог, разблокировка и статусы.
  AchievementsRepository get achievements =>
      _require(_achievementsRepository);

  /// Открывает базу и загружает профиль.
  ///
  /// Любая ошибка переводит приложение в [AppStatus.failed]: пользователь
  /// увидит понятное сообщение с возможностью повторить попытку.
  Future<void> initialize() async {
    _status = AppStatus.loading;
    _startupError = null;
    // Первое уведомление откладываем на конец кадра: initialize() вызывается
    // из initState, и синхронный notifyListeners во время построения дерева
    // привёл бы к ошибке.
    await Future<void>.delayed(Duration.zero);
    _safeNotify();

    try {
      final db = await _database.open();
      _profileRepository = ProfileRepository(db);
      _transactionRepository = TransactionRepository(db);
      _goalRepository = SavingsGoalRepository(db);
      _insights = InsightService(db);
      _learningContentRepository = SqliteLearningContentRepository(db);
      _learningProgressRepository = SqliteLearningProgressRepository(db);
      _achievementsRepository = AchievementsRepository(db);
      // Каталог достижений попадает в базу при запуске: условие хранится
      // кодом правила, названия и описания — в каталоге.
      await _achievementsRepository!.syncCatalog();
      // Контент лежит в JSON-ассете (`assets/content/`). Загрузка по slug
      // идемпотентна, приводит базу к текущему набору и не трогает
      // `lesson_progress` уроков, которые остались в наборе.
      final content = await _contentSource.load();
      await LearningContentSeeder(db).seed(content);
      _profile = await _profileRepository!.ensureLocalProfile();
      _status = AppStatus.ready;
    } catch (error) {
      _startupError = error;
      _status = AppStatus.failed;
    }
    _safeNotify();
  }

  /// Повторная попытка после ошибки запуска.
  Future<void> retry() => initialize();

  /// Сообщает слушателям, что прогресс обучения изменился.
  ///
  /// Обёртка нужна экранам: `notifyListeners` защищённый метод.
  void notifyLearningChanged() => _safeNotify();

  /// Сохраняет выбранный профиль и завершает онбординг.
  Future<void> completeOnboarding(ProfileType type) async {
    final repository = _profileRepository;
    if (repository == null) return;

    await repository.saveOnboardingChoice(type);
    _profile = await repository.getLocalProfile();
    _safeNotify();
  }

  /// Меняет профиль из настроек, не затрагивая онбординг.
  Future<void> changeProfileType(ProfileType type) async {
    final repository = _profileRepository;
    if (repository == null) return;

    await repository.updateProfileType(type);
    _profile = await repository.getLocalProfile();
    _safeNotify();
  }

  /// Удаляет пользовательские данные, оставляя учебный контент.
  ///
  /// Сбрасываются операции, цели, профиль вместе с признаком онбординга,
  /// прогресс обучения, разблокированные достижения и история показов
  /// подсказок. Курсы, модули, уроки, вопросы и каталог достижений остаются:
  /// системный контент удалять нельзя.
  Future<void> clearUserData() async {
    final profileRepository = _profileRepository;
    final transactionRepository = _transactionRepository;
    final goalRepository = _goalRepository;
    final progressRepository = _learningProgressRepository;
    final achievementsRepository = _achievementsRepository;
    final insights = _insights;
    if (profileRepository == null ||
        transactionRepository == null ||
        goalRepository == null ||
        progressRepository == null ||
        achievementsRepository == null ||
        insights == null) {
      return;
    }

    const userId = UserProfile.localId;
    final db = _database.db;
    await db.transaction((txn) async {
      await txn.delete(
        'transactions',
        where: 'source = ?',
        whereArgs: [TransactionSource.user.code],
      );
      await txn.delete('savings_goals');
      await txn.delete(
        'lesson_progress',
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      await txn.delete(
        'user_achievements',
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      await txn.delete(
        'insight_history',
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      await txn.delete('profiles');
      await txn.insert('profiles', UserProfile.initial().toMap());
    });

    _profile = await profileRepository.getLocalProfile();
    _safeNotify();
  }

  T _require<T>(T? value) {
    if (value == null) {
      throw StateError(
        'Приложение ещё не готово: база данных не открыта. '
        'Проверьте AppState.status перед обращением к данным.',
      );
    }
    return value;
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _database.close();
    super.dispose();
  }
}
