import 'dart:convert';
import 'dart:math';

import 'assessment_sync_status.dart';
import 'prediction_result.dart';

class AssessmentRecord {
  const AssessmentRecord({
    required this.assessmentId,
    required this.userId,
    required this.prediction,
    required this.modifiedAtUtc,
    required this.syncStatus,
    this.isDeleted = false,
    this.schemaVersion = 1,
  });

  static const currentSchemaVersion = 1;

  final String assessmentId;
  final String userId;
  final PredictionResult prediction;
  final DateTime modifiedAtUtc;
  final AssessmentSyncStatus syncStatus;
  final bool isDeleted;
  final int schemaVersion;

  DateTime get completedAtUtc => prediction.completedAt.toUtc();

  factory AssessmentRecord.create({
    required String userId,
    required PredictionResult prediction,
    required AssessmentSyncStatus syncStatus,
  }) {
    if (userId.isEmpty) throw ArgumentError.value(userId, 'userId');
    final random = Random.secure();
    final id = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return AssessmentRecord(
      assessmentId: id,
      userId: userId,
      prediction: prediction,
      modifiedAtUtc: DateTime.now().toUtc(),
      syncStatus: syncStatus,
    );
  }

  AssessmentRecord copyWith({
    PredictionResult? prediction,
    DateTime? modifiedAtUtc,
    AssessmentSyncStatus? syncStatus,
    bool? isDeleted,
  }) => AssessmentRecord(
    assessmentId: assessmentId,
    userId: userId,
    prediction: prediction ?? this.prediction,
    modifiedAtUtc: modifiedAtUtc?.toUtc() ?? this.modifiedAtUtc.toUtc(),
    syncStatus: syncStatus ?? this.syncStatus,
    isDeleted: isDeleted ?? this.isDeleted,
    schemaVersion: schemaVersion,
  );

  String get predictionJson => jsonEncode(prediction.toRecordMap());

  Map<String, Object?> toLocalRow() => {
    'assessment_id': assessmentId,
    'user_id': userId,
    'record_json': predictionJson,
    'completed_at_utc': completedAtUtc.toIso8601String(),
    'modified_at_utc': modifiedAtUtc.toUtc().toIso8601String(),
    'sync_status': syncStatus.name,
    'is_deleted': isDeleted ? 1 : 0,
    'schema_version': schemaVersion,
  };

  factory AssessmentRecord.fromLocalRow(Map<String, Object?> row) {
    final decoded = jsonDecode(row['record_json']! as String);
    return AssessmentRecord(
      assessmentId: row['assessment_id']! as String,
      userId: row['user_id']! as String,
      prediction: PredictionResult.fromRecordMap(
        Map<String, dynamic>.from(decoded as Map),
      ),
      modifiedAtUtc: DateTime.parse(row['modified_at_utc']! as String).toUtc(),
      syncStatus: AssessmentSyncStatus.values.byName(
        row['sync_status']! as String,
      ),
      isDeleted: (row['is_deleted']! as num).toInt() == 1,
      schemaVersion: (row['schema_version']! as num).toInt(),
    );
  }

  Map<String, Object?> toFirestoreDocument() => {
    'uid': userId,
    'assessmentId': assessmentId,
    'schemaVersion': schemaVersion,
    'record': prediction.toRecordMap(),
    'createdAt': completedAtUtc,
    'updatedAt': modifiedAtUtc.toUtc(),
  };

  factory AssessmentRecord.fromFirestoreDocument({
    required String userId,
    required String documentId,
    required Map<String, dynamic> data,
  }) {
    if (data['uid'] != userId || data['assessmentId'] != documentId) {
      throw const FormatException('Assessment ownership metadata mismatch.');
    }
    final record = Map<String, dynamic>.from(data['record'] as Map);
    final updatedAt = data['updatedAt'];
    final modifiedAt = updatedAt is DateTime
        ? updatedAt
        : updatedAt.toDate() as DateTime;
    return AssessmentRecord(
      assessmentId: documentId,
      userId: userId,
      prediction: PredictionResult.fromRecordMap(record),
      modifiedAtUtc: modifiedAt.toUtc(),
      syncStatus: AssessmentSyncStatus.synced,
      schemaVersion: (data['schemaVersion'] as num).toInt(),
    );
  }

  bool hasSamePrediction(AssessmentRecord other) =>
      userId == other.userId &&
      assessmentId == other.assessmentId &&
      predictionJson == other.predictionJson;
}
