import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import 'content_json.dart';
import 'content_models.dart';
import 'content_validator.dart';

/// Откуда приложение берёт учебный контент.
///
/// Интерфейс отделяет «где лежат данные» от «как они попадают в базу»:
/// приложение читает встроенный JSON-ассет, тесты подставляют свои наборы,
/// а позже источником может стать файл или сервер без правок сидера.
abstract class LearningContentSource {
  /// Загружает один курс вместе с модулями, уроками и вопросами.
  Future<CourseContent> load();
}

/// Контент из встроенного JSON-ассета (`assets/content/`).
///
/// Именно этот источник используется при запуске приложения. Чтобы заменить
/// курс, достаточно отредактировать JSON — код трогать не нужно.
class AssetLearningContentSource implements LearningContentSource {
  const AssetLearningContentSource({
    this.assetPath = defaultContentAssetPath,
    this.bundle,
  });

  /// Путь к ассету внутри пакета.
  final String assetPath;

  /// Бандл для чтения. По умолчанию — корневой; в тестах можно подставить свой.
  final AssetBundle? bundle;

  @override
  Future<CourseContent> load() async {
    final raw = await (bundle ?? rootBundle).loadString(assetPath);
    final course = decodeCourseContent(raw);
    assert(() {
      final problems = validateCourseContent(course);
      if (problems.isNotEmpty) {
        throw StateError(
          'Контент $assetPath нарушает правила:\n${problems.join('\n')}',
        );
      }
      return true;
    }());
    return course;
  }
}

/// Контент, собранный прямо в коде: удобно в тестах.
class InMemoryLearningContentSource implements LearningContentSource {
  const InMemoryLearningContentSource(this.course);

  final CourseContent course;

  @override
  Future<CourseContent> load() async => course;
}
