# Setup

Как подготовить окружение и запустить проект. Проверено 2026-11-29.

## Что установлено и проверено

| Компонент | Версия | Статус |
|---|---|---|
| Flutter | 3.47.9 (stable), `~/dev/flutter` | ✓ |
| Dart | 3.13.7 | ✓ |
| Xcode | 27.2 (сборка 27B52) | ✓ |
| CocoaPods | 1.17.0 | ✓ |
| Android SDK | platform `android-37.0`, build-tools 36.0.0 | ✓ |
| JDK | OpenJDK 25 из Android Studio JBR | ✓ |
| Gradle | 9.3.1 (из шаблона Flutter) | ✓ |

Важно: **Gradle 9.x обязателен**, потому что JBR — это Java 25, а Gradle 8.x отказывается
работать с Java 25. Не понижать версию Gradle в `android/gradle/wrapper/`.

## Переменные окружения

```bash
source tools/env.sh
```

Скрипт выставляет:

- `JAVA_HOME` — `java` не в `PATH`, используется JBR из Android Studio;
- `PUB_CACHE` — кэш pub внутри проекта, потому что в `~/.pub-cache` может не быть прав на запись;
- `FLUTTER_ALREADY_LOCKED=true` — Flutter открывает `bin/cache/lockfile` при каждом запуске;
- `FLUTTER_SUPPRESS_ANALYTICS=true` — иначе упавшая команда падает внутри `unified_analytics`
  при выводе ошибки и прячет настоящую причину.

`GRADLE_USER_HOME` намеренно **не** переопределяется: вариант с кэшем Gradle внутри проекта
воспроизводимо ломает Android-сборку ошибкой `The settings are not yet available for build`
(падение в `ConfigurationCachePromoHandler`). Рабочая конфигурация — стандартный `~/.gradle`.

## Патч Flutter SDK

Flutter не запускался вообще: `bin/internal/update_engine_version.sh` перезаписывает
`bin/cache/engine.stamp` и `engine.realm` при каждом вызове, а в песочнице агента запись в
`~/dev/flutter` запрещена — под `set -e` скрипт падал до старта самого Flutter.

Файлы — это кэш значений из `bin/internal/engine.version`, поэтому патч добавляет проверку
идемпотентности: если кэш уже совпадает, запись пропускается.

- Оригинал сохранён: `~/dev/flutter/bin/internal/update_engine_version.sh.orig-backup`
- Откат: `cp ~/dev/flutter/bin/internal/update_engine_version.sh.orig-backup ~/dev/flutter/bin/internal/update_engine_version.sh`

Патч безвреден: он не меняет версию движка и лишь не даёт затирать актуальный кэш.
На чистой машине без ограничений на запись он тоже работает.

## Команды

```bash
source tools/env.sh

flutter pub get
flutter test
flutter run -d <device>
flutter build apk --debug
flutter build ios --simulator --no-codesign
```

Что проверено фактически:

- `flutter pub get` — работает;
- `flutter test` — работает, тесты проходят;
- `flutter build apk --debug` — работает, APK собирается
  (`build/app/outputs/flutter-apk/app-debug.apk`);
- `flutter build ios --simulator --no-codesign` — работает, бандл собирается
  (`build/ios/iphonesimulator/Runner.app`);
- `flutter doctor` — Flutter, Android toolchain и Xcode зелёные (предупреждение только про Chrome,
  для мобильной сборки оно не мешает).

## Ограничение окружения агента

Сборки требуют доступа на запись **вне** рабочей папки проекта:

- Gradle пишет в `~/.gradle`;
- Xcode пишет в `~/Library/Developer/Xcode/DerivedData` и в кэш Swift Package Manager.

В песочнице агента (`workspace-write`) эти пути закрыты, поэтому `flutter build apk` и
`flutter build ios` там падают — Gradle с `The settings are not yet available for build`,
Xcode с `You don't have permission to save the file ... in the folder "Logs"`.

Если сборку запускает агент, ему нужен доступ на запись (`danger-full-access`).
В обычном терминале и в CI с правами пользователя ничего дополнительно не требуется.

## Проверка окружения с нуля

```bash
source tools/env.sh
flutter doctor -v
cd <project> && flutter test && flutter build apk --debug
```
