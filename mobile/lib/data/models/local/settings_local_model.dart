import '../../../core/base/model/base_model.dart';
import '../../../core/helpers/configs.dart';

class SettingsLocalModel extends BaseModel {
  const SettingsLocalModel({
    this.language = Configs.defaultLanguage,
    this.onboardCompleted = false,
    this.installationId,
    this.profileSyncPending = false,
    this.notificationsSyncPending = false,
  });

  factory SettingsLocalModel.fromJson(dynamic json) => SettingsLocalModel(
    language: json['language'] as String? ?? Configs.defaultLanguage,
    onboardCompleted: json['onboard_completed'] as bool? ?? false,
    installationId: json['installation_id'] as String?,
    profileSyncPending: json['profile_sync_pending'] as bool? ?? false,
    notificationsSyncPending:
        json['notifications_sync_pending'] as bool? ?? false,
  );

  final String language;
  final bool onboardCompleted;

  /// Random per-install id sent when creating the anonymous account.
  final String? installationId;

  /// The local profile has changes the server hasn't received yet.
  final bool profileSyncPending;

  /// Notification settings the server hasn't received yet.
  final bool notificationsSyncPending;

  SettingsLocalModel copyWith({
    String? language,
    bool? onboardCompleted,
    String? installationId,
    bool? profileSyncPending,
    bool? notificationsSyncPending,
  }) => SettingsLocalModel(
    language: language ?? this.language,
    onboardCompleted: onboardCompleted ?? this.onboardCompleted,
    installationId: installationId ?? this.installationId,
    profileSyncPending: profileSyncPending ?? this.profileSyncPending,
    notificationsSyncPending:
        notificationsSyncPending ?? this.notificationsSyncPending,
  );

  @override
  Map<String, dynamic> toJson() => {
    'language': language,
    'onboard_completed': onboardCompleted,
    'installation_id': installationId,
    'profile_sync_pending': profileSyncPending,
    'notifications_sync_pending': notificationsSyncPending,
  };

  @override
  List<Object?> get props => [
    language,
    onboardCompleted,
    installationId,
    profileSyncPending,
    notificationsSyncPending,
  ];
}
