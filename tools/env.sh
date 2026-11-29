#!/usr/bin/env bash
# Environment for building/running this project on this machine.
#
# Source it, do not execute it:
#   source tools/env.sh
#
# Verified 2026-11-29 with Flutter 3.47.9 / Dart 3.13.7 / Gradle 9.3.1,
# Xcode 27.2, Android SDK 36.0.0.
#
# Variables and why they are needed:
#
#   JAVA_HOME    `java` is not on PATH (`/usr/libexec/java_home` fails). Android
#                Studio ships a working JBR (OpenJDK 25); Gradle needs it.
#                Note: Gradle 9.x is required for Java 25 — Gradle 8.x refuses it.
#   PUB_CACHE    pub cannot write to ~/.pub-cache here ("Creation of temporary
#                directory failed ... Operation not permitted"), so the cache is
#                kept inside the workspace.
#   FLUTTER_ALREADY_LOCKED
#                The Flutter tool opens $FLUTTER_ROOT/bin/cache/lockfile even
#                when the SDK already has a valid tool snapshot.
#   FLUTTER_SUPPRESS_ANALYTICS
#                Otherwise a failed command crashes inside unified_analytics
#                while reporting the error and hides the real message.
#   GRADLE_USER_HOME
#                Deliberately left at the default (~/.gradle). Pointing it into
#                the workspace makes Android builds fail with
#                "The settings are not yet available for build" (a crash in
#                Gradle's ConfigurationCachePromoHandler). The default location
#                is the configuration verified to build a debug APK.

FLUTTER_SDK="${FLUTTER_SDK:-$HOME/dev/flutter}"
ANDROID_STUDIO_JBR="${ANDROID_STUDIO_JBR:-/Applications/Android Studio.app/Contents/jbr/Contents/Home}"

# Workspace root = parent of this script's directory.
_ENV_SH_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$_ENV_SH_DIR/.." && pwd)"
unset _ENV_SH_DIR

if [[ ! -x "$FLUTTER_SDK/bin/flutter" ]]; then
  echo "tools/env.sh: Flutter SDK not found at $FLUTTER_SDK" >&2
  echo "             set FLUTTER_SDK=/path/to/flutter and source again" >&2
  return 1 2>/dev/null || exit 1
fi

if [[ ! -d "$ANDROID_STUDIO_JBR" ]]; then
  echo "tools/env.sh: no JDK at $ANDROID_STUDIO_JBR" >&2
  echo "             set ANDROID_STUDIO_JBR=/path/to/jdk and source again" >&2
  return 1 2>/dev/null || exit 1
fi

export FLUTTER_SDK PROJECT_ROOT
export JAVA_HOME="$ANDROID_STUDIO_JBR"
export PUB_CACHE="$PROJECT_ROOT/.pub-cache"
export FLUTTER_ALREADY_LOCKED=true
export FLUTTER_SUPPRESS_ANALYTICS=true

mkdir -p "$PUB_CACHE"

case ":$PATH:" in
  *":$FLUTTER_SDK/bin:"*) ;;
  *) export PATH="$FLUTTER_SDK/bin:$JAVA_HOME/bin:$PATH" ;;
esac

echo "flutter        : $(command -v flutter)"
echo "java           : $("$JAVA_HOME/bin/java" -version 2>&1 | head -1)"
echo "pub cache      : $PUB_CACHE"
echo "gradle home    : ${GRADLE_USER_HOME:-$HOME/.gradle} (default)"
