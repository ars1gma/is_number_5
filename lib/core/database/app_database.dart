import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Локальная база данных приложения.
///
/// В MVP серверной части нет: все данные лежат в SQLite на устройстве.
/// Схема описана списком [createStatements], версия — [schemaVersion].
class AppDatabase {
  AppDatabase({this.factoryOverride, this.databasePathOverride});

  /// Подменяет фабрику sqflite. В тестах используется ffi-фабрика, чтобы
  /// работать на хосте без эмулятора.
  final DatabaseFactory? factoryOverride;

  /// Подменяет путь к файлу базы. В тестах — база в памяти.
  final String? databasePathOverride;

  /// Текущая версия схемы.
  ///
  /// При любом изменении таблиц версия увеличивается, а в [migrate]
  /// добавляется шаг обновления.
  static const int schemaVersion = 1;

  static const String databaseFileName = 'finance_assistant.db';

  Database? _database;

  /// Открытое соединение с базой.
  ///
  /// Доступно только после [open]; используется для атомарных операций.
  Database get db {
    final database = _database;
    if (database == null || !database.isOpen) {
      throw StateError('База данных не открыта');
    }
    return database;
  }

  /// Таблицы и индексы в порядке создания.
  static const List<String> createStatements = [
    _createProfiles,
    _createTransactions,
    _createSavingsGoals,
    _createCourses,
    _createModules,
    _createLessons,
    _createQuestions,
    _createAnswerOptions,
    _createLessonProgress,
    _createAchievements,
    _createUserAchievements,
    _createInsightTemplates,
    _createInsightHistory,
    _indexTransactionsSource,
    _indexTransactionsDate,
    _indexGoalsStatus,
    _indexLessonProgressUser,
  ];

  /// Открывает базу, создавая её при первом запуске.
  Future<Database> open() async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;

    final factory = factoryOverride ?? databaseFactory;
    final path =
        databasePathOverride ??
        p.join(await factory.getDatabasesPath(), databaseFileName);

    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          for (final statement in createStatements) {
            await db.execute(statement);
          }
        },
        onUpgrade: migrate,
      ),
    );
    _database = db;
    return db;
  }

  /// Обновление схемы при росте [schemaVersion].
  ///
  /// Для версии 1 обновлять нечего. Когда схема изменится, здесь появится
  /// шаг вида `if (oldVersion < 2) { await db.execute(...); }`.
  static Future<void> migrate(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // Миграций пока нет.
  }

  /// Закрывает соединение.
  Future<void> close() async {
    final db = _database;
    _database = null;
    if (db != null && db.isOpen) await db.close();
  }

  static const String _createProfiles = '''
CREATE TABLE profiles (
  id TEXT PRIMARY KEY,
  profile_type TEXT NOT NULL,
  onboarding_completed INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
)''';

  static const String _createTransactions = '''
CREATE TABLE transactions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  amount INTEGER NOT NULL CHECK (amount > 0),
  currency TEXT NOT NULL,
  type TEXT NOT NULL CHECK (type IN ('INCOME', 'EXPENSE')),
  category TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  transaction_date TEXT NOT NULL,
  source TEXT NOT NULL CHECK (source IN ('TEST', 'USER')),
  scenario_id TEXT,
  created_at TEXT NOT NULL
)''';

  static const String _createSavingsGoals = '''
CREATE TABLE savings_goals (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  target_amount INTEGER NOT NULL CHECK (target_amount > 0),
  current_amount INTEGER NOT NULL DEFAULT 0 CHECK (current_amount >= 0),
  currency TEXT NOT NULL,
  target_date TEXT,
  status TEXT NOT NULL DEFAULT 'ACTIVE'
    CHECK (status IN ('ACTIVE', 'COMPLETED', 'ARCHIVED')),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
)''';

  /// Учебный контент: курсы, модули, уроки, вопросы и варианты ответов.
  ///
  /// Эти таблицы заполняются подготовленными материалами и не должны
  /// удаляться вместе с пользовательскими данными.
  static const String _createCourses = '''
CREATE TABLE courses (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  slug TEXT NOT NULL UNIQUE,
  title TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  order_index INTEGER NOT NULL DEFAULT 0,
  is_published INTEGER NOT NULL DEFAULT 1
)''';

  static const String _createModules = '''
CREATE TABLE modules (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  course_id INTEGER NOT NULL REFERENCES courses (id) ON DELETE CASCADE,
  slug TEXT NOT NULL UNIQUE,
  title TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  order_index INTEGER NOT NULL DEFAULT 0
)''';

  static const String _createLessons = '''
CREATE TABLE lessons (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  module_id INTEGER NOT NULL REFERENCES modules (id) ON DELETE CASCADE,
  slug TEXT NOT NULL UNIQUE,
  title TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  theory TEXT NOT NULL DEFAULT '',
  order_index INTEGER NOT NULL DEFAULT 0,
  completion_threshold INTEGER NOT NULL DEFAULT 60
)''';

  static const String _createQuestions = '''
CREATE TABLE questions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  lesson_id INTEGER NOT NULL REFERENCES lessons (id) ON DELETE CASCADE,
  question_text TEXT NOT NULL,
  question_type TEXT NOT NULL DEFAULT 'SINGLE'
    CHECK (question_type IN ('SINGLE', 'MULTIPLE')),
  explanation TEXT NOT NULL DEFAULT '',
  order_index INTEGER NOT NULL DEFAULT 0
)''';

  static const String _createAnswerOptions = '''
CREATE TABLE answer_options (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  question_id INTEGER NOT NULL REFERENCES questions (id) ON DELETE CASCADE,
  option_text TEXT NOT NULL,
  is_correct INTEGER NOT NULL DEFAULT 0,
  order_index INTEGER NOT NULL DEFAULT 0
)''';

  static const String _createLessonProgress = '''
CREATE TABLE lesson_progress (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id TEXT NOT NULL,
  lesson_id INTEGER NOT NULL REFERENCES lessons (id) ON DELETE CASCADE,
  best_score INTEGER NOT NULL DEFAULT 0,
  completed INTEGER NOT NULL DEFAULT 0,
  attempt_count INTEGER NOT NULL DEFAULT 0,
  last_completed_at TEXT,
  UNIQUE (user_id, lesson_id)
)''';

  static const String _createAchievements = '''
CREATE TABLE achievements (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  code TEXT NOT NULL UNIQUE,
  title TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  icon_key TEXT NOT NULL DEFAULT '',
  unlock_condition TEXT NOT NULL DEFAULT ''
)''';

  static const String _createUserAchievements = '''
CREATE TABLE user_achievements (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id TEXT NOT NULL,
  achievement_id INTEGER NOT NULL
    REFERENCES achievements (id) ON DELETE CASCADE,
  unlocked_at TEXT NOT NULL,
  UNIQUE (user_id, achievement_id)
)''';

  /// Шаблоны подсказок. Тексты подготовлены заранее, генерации нет.
  static const String _createInsightTemplates = '''
CREATE TABLE insight_templates (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  code TEXT NOT NULL UNIQUE,
  profile_type TEXT,
  situation_code TEXT NOT NULL DEFAULT '',
  title TEXT NOT NULL,
  what_noticed TEXT NOT NULL,
  why_it_matters TEXT NOT NULL,
  suggestion TEXT NOT NULL,
  priority INTEGER NOT NULL DEFAULT 0,
  is_active INTEGER NOT NULL DEFAULT 1
)''';

  /// История показов подсказок: нужна для объяснимости и контроля частоты.
  static const String _createInsightHistory = '''
CREATE TABLE insight_history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id TEXT NOT NULL,
  insight_template_id INTEGER
    REFERENCES insight_templates (id) ON DELETE SET NULL,
  rule_code TEXT NOT NULL,
  scenario_id TEXT,
  shown_at TEXT NOT NULL
)''';

  static const String _indexTransactionsSource =
      'CREATE INDEX idx_transactions_source ON transactions (source)';
  static const String _indexTransactionsDate =
      'CREATE INDEX idx_transactions_date ON transactions (transaction_date)';
  static const String _indexGoalsStatus =
      'CREATE INDEX idx_goals_status ON savings_goals (status)';
  static const String _indexLessonProgressUser =
      'CREATE INDEX idx_lesson_progress_user ON lesson_progress (user_id)';
}
