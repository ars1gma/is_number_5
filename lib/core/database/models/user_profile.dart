import '../../constants/profile_type.dart';

/// Профиль пользователя.
///
/// В MVP авторизации нет: используется один локальный профиль.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.profileType,
    required this.onboardingCompleted,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Идентификатор локального профиля. В MVP он один.
  static const String localId = 'local-user';

  final String id;
  final ProfileType profileType;

  /// Пройден ли онбординг: по этому признаку решается, показывать ли его снова.
  final bool onboardingCompleted;

  final DateTime createdAt;
  final DateTime updatedAt;

  /// Профиль по умолчанию до выбора пользователя.
  factory UserProfile.initial({ProfileType? type, DateTime? now}) {
    final moment = now ?? DateTime.now();
    return UserProfile(
      id: localId,
      profileType: type ?? ProfileType.student,
      onboardingCompleted: false,
      createdAt: moment,
      updatedAt: moment,
    );
  }

  UserProfile copyWith({
    ProfileType? profileType,
    bool? onboardingCompleted,
    DateTime? updatedAt,
  }) => UserProfile(
    id: id,
    profileType: profileType ?? this.profileType,
    onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    createdAt: createdAt,
    updatedAt: updatedAt ?? DateTime.now(),
  );

  /// Строка таблицы `profiles` → модель.
  factory UserProfile.fromMap(Map<String, Object?> map) => UserProfile(
    id: map['id']! as String,
    profileType:
        ProfileType.fromCode(map['profile_type'] as String?) ??
        ProfileType.student,
    onboardingCompleted: (map['onboarding_completed'] as int? ?? 0) == 1,
    createdAt: DateTime.parse(map['created_at']! as String),
    updatedAt: DateTime.parse(map['updated_at']! as String),
  );

  /// Модель → строка таблицы `profiles`.
  Map<String, Object?> toMap() => {
    'id': id,
    'profile_type': profileType.code,
    'onboarding_completed': onboardingCompleted ? 1 : 0,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };
}
