import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../../../models/assessment_record.dart';
import '../../../models/assessment_sync_status.dart';

class LocalDatabaseService {
  LocalDatabaseService({DatabaseFactory? factory})
    : _factory = factory ?? databaseFactory;

  static final instance = LocalDatabaseService();
  static const _databaseName = 'stresslens_history.db';
  static const _databaseVersion = 1;
  static const tableAssessments = 'assessments';
  static const tablePreferences = 'user_preferences';

  final DatabaseFactory _factory;
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final directory = await getDatabasesPath();
    _database = await _factory.openDatabase(
      path.join(directory, _databaseName),
      options: OpenDatabaseOptions(
        version: _databaseVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _createSchema,
        onUpgrade: _upgradeSchema,
      ),
    );
    return _database!;
  }

  Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableAssessments (
        assessment_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        record_json TEXT NOT NULL,
        completed_at_utc TEXT NOT NULL,
        modified_at_utc TEXT NOT NULL,
        sync_status TEXT NOT NULL CHECK (
          sync_status IN ('localOnly', 'pendingUpload', 'synced', 'pendingDelete')
        ),
        is_deleted INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),
        schema_version INTEGER NOT NULL,
        PRIMARY KEY (user_id, assessment_id)
      )
    ''');
    await db.execute('''
      CREATE INDEX assessments_user_date
      ON $tableAssessments (user_id, is_deleted, completed_at_utc DESC)
    ''');
    await db.execute('''
      CREATE INDEX assessments_user_sync
      ON $tableAssessments (user_id, sync_status, is_deleted)
    ''');
    await db.execute('''
      CREATE TABLE $tablePreferences (
        user_id TEXT PRIMARY KEY NOT NULL,
        cloud_sync_enabled INTEGER NOT NULL DEFAULT 0
          CHECK (cloud_sync_enabled IN (0, 1))
      )
    ''');
  }

  Future<void> _upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // Increment _databaseVersion and add sequential, non-destructive migrations
    // here when the local schema changes.
  }

  Future<void> insertCompletedRecord(AssessmentRecord record) async {
    final db = await database;
    final inserted = await db.insert(
      tableAssessments,
      record.toLocalRow(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    if (inserted != 0) return;

    final existing = await getRecord(record.userId, record.assessmentId);
    if (existing == null || !existing.hasSamePrediction(record)) {
      throw StateError(
        'Assessment identifier conflicts with an existing record.',
      );
    }
  }

  Future<void> insertRestoredRecord(AssessmentRecord record) async {
    final db = await database;
    await db.insert(
      tableAssessments,
      record.toLocalRow(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> replacePrediction(AssessmentRecord record) async {
    final db = await database;
    final changed = await db.update(
      tableAssessments,
      {
        'record_json': record.predictionJson,
        'modified_at_utc': record.modifiedAtUtc.toUtc().toIso8601String(),
        'sync_status': record.syncStatus.name,
      },
      where: 'user_id = ? AND assessment_id = ? AND is_deleted = 0',
      whereArgs: [record.userId, record.assessmentId],
    );
    if (changed != 1) throw StateError('Assessment record is unavailable.');
  }

  Future<AssessmentRecord?> getRecord(
    String userId,
    String assessmentId,
  ) async {
    final db = await database;
    final rows = await db.query(
      tableAssessments,
      where: 'user_id = ? AND assessment_id = ? AND is_deleted = 0',
      whereArgs: [userId, assessmentId],
      limit: 1,
    );
    return rows.isEmpty ? null : AssessmentRecord.fromLocalRow(rows.first);
  }

  Future<List<AssessmentRecord>> getRecords(
    String userId, {
    bool includeDeleted = false,
  }) async {
    final db = await database;
    final rows = await db.query(
      tableAssessments,
      where: includeDeleted ? 'user_id = ?' : 'user_id = ? AND is_deleted = 0',
      whereArgs: [userId],
      orderBy: 'completed_at_utc DESC, assessment_id DESC',
    );
    return rows.map(AssessmentRecord.fromLocalRow).toList(growable: false);
  }

  Future<List<AssessmentRecord>> getRecordsByStatus(
    String userId,
    AssessmentSyncStatus status,
  ) async {
    final db = await database;
    final rows = await db.query(
      tableAssessments,
      where: 'user_id = ? AND sync_status = ?',
      whereArgs: [userId, status.name],
      orderBy: 'completed_at_utc ASC',
    );
    return rows.map(AssessmentRecord.fromLocalRow).toList(growable: false);
  }

  Future<void> updateSyncStatus(
    String userId,
    String assessmentId,
    AssessmentSyncStatus status,
  ) async {
    final db = await database;
    await db.update(
      tableAssessments,
      {
        'sync_status': status.name,
        'modified_at_utc': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'user_id = ? AND assessment_id = ? AND is_deleted = 0',
      whereArgs: [userId, assessmentId],
    );
  }

  Future<void> markLocalRecordsPendingUpload(String userId) async {
    final db = await database;
    await db.update(
      tableAssessments,
      {
        'sync_status': AssessmentSyncStatus.pendingUpload.name,
        'modified_at_utc': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'user_id = ? AND is_deleted = 0 AND sync_status = ?',
      whereArgs: [userId, AssessmentSyncStatus.localOnly.name],
    );
  }

  Future<bool> markDeleted(AssessmentRecord record) async {
    final db = await database;
    return db.transaction((transaction) async {
      final rows = await transaction.query(
        tableAssessments,
        columns: ['sync_status', 'is_deleted'],
        where: 'user_id = ? AND assessment_id = ?',
        whereArgs: [record.userId, record.assessmentId],
        limit: 1,
      );
      if (rows.isEmpty) return false;
      final row = rows.first;
      if ((row['is_deleted'] as num).toInt() == 1) {
        return row['sync_status'] == AssessmentSyncStatus.pendingDelete.name;
      }
      final status = AssessmentSyncStatus.values.byName(
        row['sync_status']! as String,
      );
      final hadCloudWork = status != AssessmentSyncStatus.localOnly;
      if (!hadCloudWork) {
        await transaction.delete(
          tableAssessments,
          where: 'user_id = ? AND assessment_id = ?',
          whereArgs: [record.userId, record.assessmentId],
        );
        return false;
      }
      await transaction.update(
        tableAssessments,
        {
          'is_deleted': 1,
          'sync_status': AssessmentSyncStatus.pendingDelete.name,
          'modified_at_utc': DateTime.now().toUtc().toIso8601String(),
        },
        where: 'user_id = ? AND assessment_id = ?',
        whereArgs: [record.userId, record.assessmentId],
      );
      return true;
    });
  }

  Future<void> purgeTombstone(String userId, String assessmentId) async {
    final db = await database;
    await db.delete(
      tableAssessments,
      where:
          'user_id = ? AND assessment_id = ? AND is_deleted = 1 AND sync_status = ?',
      whereArgs: [
        userId,
        assessmentId,
        AssessmentSyncStatus.pendingDelete.name,
      ],
    );
  }

  Future<bool> getCloudSyncEnabled(String userId) async {
    final db = await database;
    final rows = await db.query(
      tablePreferences,
      columns: ['cloud_sync_enabled'],
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    return rows.isNotEmpty && (rows.first['cloud_sync_enabled'] as int) == 1;
  }

  Future<void> setCloudSyncEnabled(String userId, bool enabled) async {
    final db = await database;
    await db.insert(tablePreferences, {
      'user_id': userId,
      'cloud_sync_enabled': enabled ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
