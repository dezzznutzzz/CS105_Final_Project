enum AssessmentSyncStatus { localOnly, pendingUpload, synced, pendingDelete }

extension AssessmentSyncStatusLabel on AssessmentSyncStatus {
  String get label => switch (this) {
    AssessmentSyncStatus.localOnly => 'Saved on this device',
    AssessmentSyncStatus.pendingUpload => 'Cloud sync pending',
    AssessmentSyncStatus.synced => 'Synced to your account',
    AssessmentSyncStatus.pendingDelete => 'Cloud deletion pending',
  };
}
