/// Профиль пользователя. Выбирается самостоятельно при первом запуске.
///
/// Машинные коды хранятся в SQLite, подписи живут только в UI.
enum ProfileType {
  student('STUDENT', 'Студент'),
  beginnerSpecialist('BEGINNER_SPECIALIST', 'Начинающий специалист'),
  beginnerSaver('BEGINNER_SAVER', 'Начинающий накопитель');

  const ProfileType(this.code, this.title);

  /// Значение, которое хранится в базе данных.
  final String code;

  /// Подпись для интерфейса.
  final String title;

  /// Краткое описание профиля для экрана онбординга.
  String get description => switch (this) {
    ProfileType.student =>
      'Учёба, стипендия и подработки. Доход нерегулярный, расходы небольшие.',
    ProfileType.beginnerSpecialist =>
      'Первая постоянная работа. Доход стабильный, появляются обязательные расходы.',
    ProfileType.beginnerSaver =>
      'Хочу регулярно откладывать и следить, куда уходят деньги.',
  };

  /// Восстанавливает профиль из значения в базе данных.
  ///
  /// Возвращает `null`, если код неизвестен: повреждённые данные не должны
  /// ронять приложение.
  static ProfileType? fromCode(String? code) {
    if (code == null) return null;
    for (final value in ProfileType.values) {
      if (value.code == code) return value;
    }
    return null;
  }
}
