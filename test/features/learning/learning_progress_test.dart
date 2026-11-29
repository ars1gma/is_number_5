import 'dart:io';

import 'package:finance_assistant/core/database/app_database.dart';
import 'package:finance_assistant/core/database/repositories/learning_progress_repository.dart';
import 'package:finance_assistant/core/database/seeders/learning_content_seeder.dart';
import 'package:finance_assistant/features/learning/data/content_models.dart';
import 'package:finance_assistant/features/learning/data/learning_content_source.dart';
import 'package:finance_assistant/features/learning/data/learning_repositories.dart';
import 'package:finance_assistant/features/learning/data/progress_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    // Нужен для чтения JSON-ассета через rootBundle: без инициализации
    // биндинга загрузка набора падает.
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
  });

  // Первый урок встроенного набора. Slug берём из фактического контента:
  // набор можно заменять, поэтому урок ищем, а не зашиваем жёстко.
  const slug = 'lesson-01-01';

  late AppDatabase database;
  late LearningProgressRepository progress;

  /// Набор берём из JSON-ассета: контент вынесен из Dart-кода, и сидер
  /// принимает готовый курс.
  Future<CourseContent> loadPack() => const AssetLearningContentSource().load();

  Future<void> openInMemory() async {
    database = AppDatabase(
      factoryOverride: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    final db = await database.open();
    await LearningContentSeeder(db).seed(await loadPack());
    progress = SqliteLearningProgressRepository(db);
  }

  setUp(openInMemory);

  tearDown(() async => database.close());

  test('первая удачная попытка сохраняет все четыре поля прогресса', () async {
    expect(await progress.getProgress(localUserId, slug), isNull);

    await progress.recordAttempt(localUserId, slug, 80);
    final saved = (await progress.getProgress(localUserId, slug))!;

    expect(saved.userId, localUserId);
    expect(saved.lessonSlug, slug);
    expect(saved.bestScore, 80);
    expect(saved.completed, isTrue);
    expect(saved.attemptCount, 1);
    expect(saved.lastCompletedAt, isNotNull);
    final db = await database.open();
    final raw = (await db.query('lesson_progress')).single;
    expect(raw['last_completed_at'], isA<String>());
    expect(
      raw['last_completed_at'] as String,
      endsWith('Z'),
      reason: 'дата хранится в формате ISO 8601 UTC',
    );
    expect(
      DateTime.parse(raw['last_completed_at'] as String).isUtc,
      isTrue,
    );
  });

  test('худший результат не снижает best_score и не сбрасывает completed',
      () async {
    await progress.recordAttempt(localUserId, slug, 100);
    final first = (await progress.getProgress(localUserId, slug))!;

    await progress.recordAttempt(localUserId, slug, 20);
    final second = (await progress.getProgress(localUserId, slug))!;

    expect(second.bestScore, 100);
    expect(second.completed, isTrue);
    expect(second.attemptCount, 2);
    expect(second.lastCompletedAt, first.lastCompletedAt);
  });

  test('attempt_count увеличивается на каждую попытку', () async {
    await progress.recordAttempt(localUserId, slug, 10);
    await progress.recordAttempt(localUserId, slug, 60);
    await progress.recordAttempt(localUserId, slug, 70);

    final saved = (await progress.getProgress(localUserId, slug))!;
    expect(saved.attemptCount, 3);
    expect(saved.bestScore, 70);
  });

  test('неудачная попытка не ставит completed и не записывает дату', () async {
    await progress.recordAttempt(localUserId, slug, completionThreshold - 1);

    final saved = (await progress.getProgress(localUserId, slug))!;
    expect(saved.bestScore, completionThreshold - 1);
    expect(saved.completed, isFalse);
    expect(saved.lastCompletedAt, isNull);
  });

  test('порог 60% означает пройденный урок', () async {
    await progress.recordAttempt(localUserId, slug, completionThreshold);

    final saved = (await progress.getProgress(localUserId, slug))!;
    expect(saved.completed, isTrue);
    expect(saved.lastCompletedAt, isNotNull);
  });

  test('после провала удачная попытка всё равно отмечает урок', () async {
    await progress.recordAttempt(localUserId, slug, 30);
    await progress.recordAttempt(localUserId, slug, 60);

    final saved = (await progress.getProgress(localUserId, slug))!;
    expect(saved.bestScore, 60);
    expect(saved.completed, isTrue);
    expect(saved.attemptCount, 2);
    expect(saved.lastCompletedAt, isNotNull);
  });

  test('база хранит только поля прогресса, без ответов попыток', () async {
    await progress.recordAttempt(localUserId, slug, 90);
    await progress.recordAttempt(localUserId, slug, 50);

    final db = await database.open();
    final columns = await db.rawQuery('PRAGMA table_info(lesson_progress)');
    expect(
      columns.map((row) => row['name']).toSet(),
      <String>{
        'id',
        'user_id',
        'lesson_id',
        'best_score',
        'completed',
        'attempt_count',
        'last_completed_at',
      },
    );
    final rows = await db.query('lesson_progress');
    expect(rows.length, 1, reason: 'повторные попытки обновляют одну запись');
    for (final row in rows) {
      expect(row.containsKey('answers'), isFalse);
      expect(row.containsKey('selections'), isFalse);
    }
  });

  test('прогресс переживает закрытие и повторное открытие базы', () async {
    final path = p.join(
      Directory.systemTemp.path,
      'fin015_progress_${DateTime.now().microsecondsSinceEpoch}.db',
    );
    try {
      // Первый запуск: обычная база на диске с загруженным контентом.
      await database.close();
      database = AppDatabase(
        factoryOverride: databaseFactoryFfi,
        databasePathOverride: path,
      );
      var db = await database.open();
      final course = await loadPack();
      await LearningContentSeeder(db).seed(course);
      progress = SqliteLearningProgressRepository(db);
      await progress.recordAttempt(localUserId, slug, 75);
      await database.close();

      // Повторный запуск: сид идемпотентен и не трогает сохранённый прогресс.
      database = AppDatabase(
        factoryOverride: databaseFactoryFfi,
        databasePathOverride: path,
      );
      db = await database.open();
      await LearningContentSeeder(db).seed(course);
      progress = SqliteLearningProgressRepository(db);

      final restored = (await progress.getProgress(localUserId, slug))!;
      expect(restored.bestScore, 75);
      expect(restored.completed, isTrue);
      expect(restored.attemptCount, 1);
      expect(restored.lastCompletedAt, isNotNull);
    } finally {
      await database.close();
      for (final suffix in <String>['', '-wal', '-shm']) {
        final file = File('$path$suffix');
        if (file.existsSync()) await file.delete();
      }
    }
  });
}
