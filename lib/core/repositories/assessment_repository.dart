import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/assessment_record.dart';
import '../../models/assessment_sync_status.dart';
import '../../models/prediction_result.dart';
import '../../models/prediction_explanation.dart';
import '../services/database/local_database_service.dart';
import '../services/firestore_service.dart';

class SyncReport {
  const SyncReport({
    this.restored = 0,
    this.uploaded = 0,
    this.deleted = 0,
    this.failures = 0,
    this.blockedByAccount = false,
  });

  final int restored;
  final int uploaded;
  final int deleted;
  final int failures;
  final bool blockedByAccount;

  bool get succeeded => failures == 0 && !blockedByAccount;
}

class AssessmentDeletionResult {
  const AssessmentDeletionResult({
    required this.cloudLinked,
    required this.cloudDeletionPending,
  });

  final bool cloudLinked;
  final bool cloudDeletionPending;
}

/// Coordinates the local source of truth and optional, explicitly consented
/// Firestore synchronization. All records and preferences are scoped by UID.
class AssessmentRepository {
  AssessmentRepository({
    LocalDatabaseService? localDatabase,
    FirestoreService? firestoreService,
  }) : _database = localDatabase ?? LocalDatabaseService.instance,
       _firestore = firestoreService ?? FirestoreService.instance;

  static final instance = AssessmentRepository();

  final LocalDatabaseService _database;
  final FirestoreService _firestore;
  final StreamController<String> _changes = StreamController.broadcast();
  final Map<String, Future<SyncReport>> _activeSyncs = {};
  final Map<String, int> _syncGeneration = {};

  Stream<String> watchChanges(String userId) =>
      _changes.stream.where((changedUser) => changedUser == userId);

  Future<AssessmentRecord> createCompletedRecord(
    String userId,
    PredictionResult result,
  ) async {
    final enabled = await _database.getCloudSyncEnabled(userId);
    return AssessmentRecord.create(
      userId: userId,
      prediction: result,
      syncStatus: enabled
          ? AssessmentSyncStatus.pendingUpload
          : AssessmentSyncStatus.localOnly,
    );
  }

  Future<AssessmentRecord> saveCompletedRecord(AssessmentRecord record) async {
    _verifySignedInOwner(record.userId);
    final enabled = await _database.getCloudSyncEnabled(record.userId);
    final toSave = record.copyWith(
      syncStatus: enabled
          ? AssessmentSyncStatus.pendingUpload
          : AssessmentSyncStatus.localOnly,
      isDeleted: false,
    );
    await _database.insertCompletedRecord(toSave);
    _notify(record.userId);
    return await _database.getRecord(record.userId, record.assessmentId) ??
        toSave;
  }

  Future<AssessmentRecord> saveModelExplanation(
    AssessmentRecord record,
    PredictionExplanation explanation,
  ) async {
    _verifySignedInOwner(record.userId);
    final existing = await _database.getRecord(
      record.userId,
      record.assessmentId,
    );
    if (existing == null ||
        !existing.prediction.hasSamePredictionExceptExplanation(
          record.prediction,
        )) {
      throw StateError('Assessment record changed before explanation save.');
    }
    final data = record.prediction.toRecordMap()
      ..['model_explanation'] = explanation.toMap();
    final prediction = PredictionResult.fromRecordMap(data);
    final cloudEnabled = await _database.getCloudSyncEnabled(record.userId);
    final updated = existing.copyWith(
      prediction: prediction,
      modifiedAtUtc: DateTime.now().toUtc(),
      syncStatus: cloudEnabled
          ? AssessmentSyncStatus.pendingUpload
          : AssessmentSyncStatus.localOnly,
    );
    await _database.replacePrediction(updated);
    _notify(record.userId);
    if (cloudEnabled) {
      await syncPending(record.userId);
    }
    return await _database.getRecord(record.userId, record.assessmentId) ??
        updated;
  }

  Future<List<AssessmentRecord>> getHistory(String userId) {
    _verifySignedInOwner(userId);
    return _database.getRecords(userId);
  }

  Future<AssessmentRecord?> getRecord(String userId, String assessmentId) {
    _verifySignedInOwner(userId);
    return _database.getRecord(userId, assessmentId);
  }

  Future<bool> getCloudSyncEnabled(String userId) {
    _verifySignedInOwner(userId);
    return _database.getCloudSyncEnabled(userId);
  }

  Future<SyncReport> setCloudSyncEnabled(String userId, bool enabled) async {
    _verifySignedInOwner(userId);
    await _database.setCloudSyncEnabled(userId, enabled);
    _databaseSyncEnabledCache[userId] = enabled;
    if (!enabled) {
      _syncGeneration.update(userId, (value) => value + 1, ifAbsent: () => 1);
      _notify(userId);
      final active = _activeSyncs[userId];
      if (active != null) {
        try {
          await active;
        } catch (_) {
          // Disabling remains successful even if the previous sync failed.
        }
      }
      return const SyncReport();
    }
    await _database.markLocalRecordsPendingUpload(userId);
    _notify(userId);
    // A sync that started while consent was off may still be unwinding. Wait
    // for it before starting the consented upload pass.
    final active = _activeSyncs[userId];
    if (active != null) {
      try {
        await active;
      } catch (_) {
        // The following pass reports its own result.
      }
    }
    return syncPending(userId);
  }

  Future<int> pendingCount(String userId) async {
    _verifySignedInOwner(userId);
    final uploads = await _database.getRecordsByStatus(
      userId,
      AssessmentSyncStatus.pendingUpload,
    );
    final deletions = await _database.getRecordsByStatus(
      userId,
      AssessmentSyncStatus.pendingDelete,
    );
    return uploads.length + deletions.length;
  }

  Future<SyncReport> syncPending(String userId) async {
    _verifySignedInOwner(userId);
    final active = _activeSyncs[userId];
    if (active != null) return active;
    final operation = _syncUser(userId);
    _activeSyncs[userId] = operation;
    try {
      return await operation;
    } finally {
      if (identical(_activeSyncs[userId], operation)) {
        _activeSyncs.remove(userId);
      }
    }
  }

  Future<SyncReport> _syncUser(String userId) async {
    var restored = 0;
    var uploaded = 0;
    var deleted = 0;
    var failures = 0;
    final generation = _syncGeneration[userId] ?? 0;
    _databaseSyncEnabledCache[userId] = await _database.getCloudSyncEnabled(
      userId,
    );

    // Explicit user deletion continues to retry even when new cloud sync is off.
    final tombstones = await _database.getRecordsByStatus(
      userId,
      AssessmentSyncStatus.pendingDelete,
    );
    for (final record in tombstones) {
      if (!_isCurrentAccount(userId)) {
        return SyncReport(
          restored: restored,
          uploaded: uploaded,
          deleted: deleted,
          failures: failures,
          blockedByAccount: true,
        );
      }
      try {
        await _retry(
          () => _firestore.deleteRemoteAssessment(userId, record.assessmentId),
        );
        await _database.purgeTombstone(userId, record.assessmentId);
        deleted++;
        _notify(userId);
      } catch (_) {
        failures++;
      }
    }

    if (!await _database.getCloudSyncEnabled(userId)) {
      return SyncReport(deleted: deleted, failures: failures);
    }
    if (!_isCurrentAccount(userId)) {
      return SyncReport(
        deleted: deleted,
        failures: failures,
        blockedByAccount: true,
      );
    }

    late final List<AssessmentRecord> remoteRecords;
    try {
      remoteRecords = await _retry(
        () => _firestore.getRemoteAssessments(userId),
      );
    } catch (_) {
      return SyncReport(deleted: deleted, failures: failures + 1);
    }

    final remoteById = {
      for (final record in remoteRecords) record.assessmentId: record,
    };
    final localIncludingTombstones = await _database.getRecords(
      userId,
      includeDeleted: true,
    );
    final localById = {
      for (final record in localIncludingTombstones)
        record.assessmentId: record,
    };

    for (final remote in remoteRecords) {
      if (!_syncStillAllowed(userId, generation)) break;
      final local = localById[remote.assessmentId];
      if (local?.syncStatus == AssessmentSyncStatus.pendingDelete) {
        try {
          await _retry(
            () =>
                _firestore.deleteRemoteAssessment(userId, remote.assessmentId),
          );
          await _database.purgeTombstone(userId, remote.assessmentId);
          deleted++;
          _notify(userId);
        } catch (_) {
          failures++;
        }
      } else if (local == null) {
        try {
          await _database.insertRestoredRecord(remote);
          restored++;
          _notify(userId);
        } catch (_) {
          failures++;
        }
      } else if (local.hasSamePrediction(remote)) {
        await _database.updateSyncStatus(
          userId,
          remote.assessmentId,
          AssessmentSyncStatus.synced,
        );
        _notify(userId);
      } else if (local.syncStatus == AssessmentSyncStatus.pendingUpload &&
          local.prediction.hasSamePredictionExceptExplanation(
            remote.prediction,
          ) &&
          local.prediction.modelExplanation != null) {
        // The pending explanation-only change is applied in the upload pass.
      } else {
        // Completed records are immutable; a same-ID content conflict is not
        // silently resolved by overwriting either copy.
        failures++;
      }
    }

    if (!_syncStillAllowed(userId, generation)) {
      return SyncReport(
        restored: restored,
        uploaded: uploaded,
        deleted: deleted,
        failures: failures,
      );
    }

    final pending = await _database.getRecordsByStatus(
      userId,
      AssessmentSyncStatus.pendingUpload,
    );
    for (final record in pending) {
      if (!_syncStillAllowed(userId, generation)) break;
      try {
        final remote = remoteById[record.assessmentId];
        if (remote != null) {
          if (!remote.hasSamePrediction(record)) {
            if (record.prediction.hasSamePredictionExceptExplanation(
                  remote.prediction,
                ) &&
                record.prediction.modelExplanation != null) {
              await _retry(
                () => _firestore.updateRemotePredictionExplanation(record),
              );
            } else {
              failures++;
              continue;
            }
          }
        } else {
          await _retry(() => _firestore.createRemoteAssessment(record));
        }
        if (_syncStillAllowed(userId, generation)) {
          await _database.updateSyncStatus(
            userId,
            record.assessmentId,
            AssessmentSyncStatus.synced,
          );
          uploaded++;
          _notify(userId);
        }
      } catch (_) {
        failures++;
      }
    }
    return SyncReport(
      restored: restored,
      uploaded: uploaded,
      deleted: deleted,
      failures: failures,
    );
  }

  Future<AssessmentDeletionResult> deleteAssessment(
    String userId,
    String assessmentId,
  ) async {
    _verifySignedInOwner(userId);
    // Invalidate a concurrent upload pass before storing this deletion.
    _syncGeneration.update(userId, (value) => value + 1, ifAbsent: () => 1);
    final record = await _database.getRecord(userId, assessmentId);
    if (record == null || record.isDeleted) {
      return const AssessmentDeletionResult(
        cloudLinked: false,
        cloudDeletionPending: false,
      );
    }
    final needsCloudDelete = await _database.markDeleted(record);
    _notify(userId);
    if (!needsCloudDelete) {
      return const AssessmentDeletionResult(
        cloudLinked: false,
        cloudDeletionPending: false,
      );
    }
    final active = _activeSyncs[userId];
    if (active != null) {
      try {
        await active;
      } catch (_) {
        // Retry deletion below after the in-flight sync settles.
      }
    }
    final tombstones = await _database.getRecordsByStatus(
      userId,
      AssessmentSyncStatus.pendingDelete,
    );
    if (!tombstones.any((item) => item.assessmentId == assessmentId)) {
      return const AssessmentDeletionResult(
        cloudLinked: true,
        cloudDeletionPending: false,
      );
    }
    try {
      await _retry(
        () => _firestore.deleteRemoteAssessment(userId, assessmentId),
      );
      await _database.purgeTombstone(userId, assessmentId);
      _notify(userId);
      return const AssessmentDeletionResult(
        cloudLinked: true,
        cloudDeletionPending: false,
      );
    } catch (_) {
      // Keep the deletion tombstone so a later sync will retry and prevent
      // cloud restoration from reintroducing this record.
      return const AssessmentDeletionResult(
        cloudLinked: true,
        cloudDeletionPending: true,
      );
    }
  }

  Future<T> _retry<T>(Future<T> Function() operation) async {
    Object? lastError;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        return await operation().timeout(const Duration(seconds: 8));
      } catch (error) {
        lastError = error;
        if (attempt == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
      }
    }
    Error.throwWithStackTrace(
      StateError(
        lastError is FirebaseException
            ? 'Remote synchronization failed (${lastError.code}).'
            : 'Remote synchronization failed.',
      ),
      StackTrace.current,
    );
  }

  bool _isCurrentAccount(String uid) => _firestore.signedInUserId == uid;

  bool _syncStillAllowed(String uid, int generation) =>
      _isCurrentAccount(uid) &&
      (_syncGeneration[uid] ?? 0) == generation &&
      _databaseSyncEnabledCache[uid] == true;

  final Map<String, bool> _databaseSyncEnabledCache = {};

  void _verifySignedInOwner(String uid) {
    if (!_isCurrentAccount(uid)) {
      throw StateError('Assessment data is limited to the signed-in account.');
    }
  }

  void _notify(String userId) {
    if (!_changes.isClosed) _changes.add(userId);
  }
}
