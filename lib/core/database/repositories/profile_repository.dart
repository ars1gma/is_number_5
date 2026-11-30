import 'package:sqflite/sqflite.dart';

import '../../constants/profile_type.dart';
import '../models/user_profile.dart';

/// Доступ к профилю пользователя.
///
/// В MVP профиль один, но методы написаны так, чтобы поддержать несколько.
class ProfileRepository {
  ProfileRepository(this._db);

  final Database _db;

  /// Возвращает профиль или `null`, если он ещё не создан.
  Future<UserProfile?> getById(String id) async {
    final rows = await _db.query(
      'profiles',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserProfile.fromMap(rows.first);
  }

  /// Профиль локального пользователя.
  Future<UserProfile?> getLocalProfile() => getById(UserProfile.localId);

  /// Создаёт профиль, если его нет, и возвращает актуальный.
  Future<UserProfile> ensureLocalProfile({ProfileType? type}) async {
    final existing = await getLocalProfile();
    if (existing != null) return existing;

    final created = UserProfile.initial(type: type);
    await save(created);
    return created;
  }

  /// Полностью перезаписывает профиль.
  Future<void> save(UserProfile profile) async {
    await _db.insert(
      'profiles',
      profile.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Обновляет выбранный профиль и признак пройденного онбординга.
  Future<void> updateProfileType(
    ProfileType type, {
    String id = UserProfile.localId,
  }) async {
    final now = DateTime.now();
    final updated = await _db.update(
      'profiles',
      {'profile_type': type.code, 'updated_at': now.toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (updated == 0) {
      await save(
        UserProfile.initial(type: type, now: now).copyWith(
          onboardingCompleted: true,
        ),
      );
    }
  }

  /// Сохраняет выбор профиля и завершение онбординга одной записью.
  Future<void> saveOnboardingChoice(
    ProfileType type, {
    String id = UserProfile.localId,
  }) async {
    final now = DateTime.now();
    final updated = await _db.update(
      'profiles',
      {
        'profile_type': type.code,
        'onboarding_completed': 1,
        'updated_at': now.toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    if (updated == 0) {
      await save(
        UserProfile.initial(type: type, now: now).copyWith(
          onboardingCompleted: true,
        ),
      );
    }
  }

  /// Отмечает онбординг пройденным.
  Future<void> completeOnboarding({String id = UserProfile.localId}) async {
    await _db.update(
      'profiles',
      {
        'onboarding_completed': 1,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Удаляет профиль. Используется при очистке пользовательских данных.
  Future<int> deleteAll() => _db.delete('profiles');
}
