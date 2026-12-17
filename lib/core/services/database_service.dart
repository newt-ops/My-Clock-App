import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../features/alarms/alarm_model.dart';
import '../../features/analytics/alarm_log_model.dart';
import '../../features/timer/focus_session_model.dart';
import '../../features/timer/timer_preset_model.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'my_clock.db');
    _db = await openDatabase(
      fullPath,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _db!;
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      final countResult =
          await db.rawQuery('SELECT COUNT(*) AS cnt FROM alarms');
      final count = (countResult.first['cnt'] as int?) ?? 0;
      if (count == 0) {
        await _seedDefaultAlarm(db);
      }
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE alarms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        hour INTEGER NOT NULL,
        minute INTEGER NOT NULL,
        label TEXT NOT NULL,
        phrase TEXT NOT NULL,
        is_enabled INTEGER NOT NULL,
        repeat_days TEXT NOT NULL,
        tone_id TEXT NOT NULL,
        vibrate INTEGER NOT NULL,
        fade_in INTEGER NOT NULL,
        created_at_ms INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE timer_presets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        label TEXT NOT NULL,
        duration_seconds INTEGER NOT NULL,
        category TEXT NOT NULL,
        color_value INTEGER NOT NULL,
        sort_order INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE focus_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        preset_id INTEGER,
        label TEXT NOT NULL,
        category TEXT NOT NULL,
        color_value INTEGER NOT NULL,
        started_at_ms INTEGER NOT NULL,
        ended_at_ms INTEGER NOT NULL,
        planned_seconds INTEGER NOT NULL,
        actual_seconds INTEGER NOT NULL,
        completed INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE alarm_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        alarm_id INTEGER NOT NULL,
        label TEXT NOT NULL,
        scheduled_at_ms INTEGER NOT NULL,
        dismissed_at_ms INTEGER NOT NULL,
        attempts INTEGER NOT NULL,
        phrase_length INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await _seedDefaults(db);
  }

  Future<void> _seedDefaultAlarm(Database db) async {
    await db.insert(
      'alarms',
      AlarmModel(
        hour: 3,
        minute: 0,
        label: 'Early Rise',
        phrase: 'I am awake and ready',
        isEnabled: true,
        repeatDays: const [],
        toneId: 'radar',
        vibrate: true,
        fadeIn: true,
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
      ).toDbMap(),
    );
  }

  Future<void> _seedDefaults(Database db) async {
    await _seedDefaultAlarm(db);
    final seedPresets = [
      const TimerPresetModel(
        label: 'Deep Study',
        durationSeconds: 50 * 60,
        category: 'Study',
        colorValue: 0xFF007AFF,
        sortOrder: 0,
      ),
      const TimerPresetModel(
        label: 'Pomodoro',
        durationSeconds: 25 * 60,
        category: 'Study',
        colorValue: 0xFF5E5CE6,
        sortOrder: 1,
      ),
      const TimerPresetModel(
        label: 'Work Sprint',
        durationSeconds: 45 * 60,
        category: 'Work',
        colorValue: 0xFFFF9F0A,
        sortOrder: 2,
      ),
      const TimerPresetModel(
        label: 'Quick Focus',
        durationSeconds: 15 * 60,
        category: 'Focus',
        colorValue: 0xFF30B0C7,
        sortOrder: 3,
      ),
      const TimerPresetModel(
        label: 'Short Break',
        durationSeconds: 5 * 60,
        category: 'Break',
        colorValue: 0xFF34C759,
        sortOrder: 4,
      ),
    ];

    for (final preset in seedPresets) {
      await db.insert('timer_presets', preset.toDbMap());
    }

    await db.insert('app_settings', {'key': 'theme_mode', 'value': 'system'});
    await db.insert('app_settings', {
      'key': 'daily_goal_minutes',
      'value': '120',
    });
    await db.insert('app_settings', {
      'key': 'default_phrase',
      'value': 'I am awake and ready',
    });
  }

  // --- Alarms ---
  Future<List<AlarmModel>> getAlarms() async {
    final db = await database;
    final rows = await db.query(
      'alarms',
      orderBy: 'hour ASC, minute ASC, id ASC',
    );
    return rows.map(AlarmModel.fromDbMap).toList();
  }

  Future<AlarmModel> insertAlarm(AlarmModel alarm) async {
    final db = await database;
    final id = await db.insert('alarms', alarm.toDbMap());
    return alarm.copyWith(id: id);
  }

  Future<void> updateAlarm(AlarmModel alarm) async {
    final db = await database;
    await db.update(
      'alarms',
      alarm.toDbMap(),
      where: 'id = ?',
      whereArgs: [alarm.id],
    );
  }

  Future<void> deleteAlarm(int id) async {
    final db = await database;
    await db.delete('alarms', where: 'id = ?', whereArgs: [id]);
  }

  // --- Timer Presets ---
  Future<List<TimerPresetModel>> getTimerPresets() async {
    final db = await database;
    final rows = await db.query(
      'timer_presets',
      orderBy: 'sort_order ASC, id ASC',
    );
    return rows.map(TimerPresetModel.fromDbMap).toList();
  }

  Future<TimerPresetModel> insertTimerPreset(TimerPresetModel preset) async {
    final db = await database;
    final id = await db.insert('timer_presets', preset.toDbMap());
    return preset.copyWith(id: id);
  }

  Future<void> updateTimerPreset(TimerPresetModel preset) async {
    final db = await database;
    await db.update(
      'timer_presets',
      preset.toDbMap(),
      where: 'id = ?',
      whereArgs: [preset.id],
    );
  }

  Future<void> updatePresetOrders(List<TimerPresetModel> presets) async {
    final db = await database;
    final batch = db.batch();
    for (var i = 0; i < presets.length; i++) {
      batch.update(
        'timer_presets',
        {'sort_order': i},
        where: 'id = ?',
        whereArgs: [presets[i].id],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> deleteTimerPreset(int id) async {
    final db = await database;
    await db.delete('timer_presets', where: 'id = ?', whereArgs: [id]);
  }

  // --- Focus Sessions ---
  Future<int> insertFocusSession(FocusSessionModel session) async {
    final db = await database;
    return db.insert('focus_sessions', session.toDbMap());
  }

  Future<List<FocusSessionModel>> getFocusSessions({int? sinceMs}) async {
    final db = await database;
    final rows = await db.query(
      'focus_sessions',
      where: sinceMs != null ? 'started_at_ms >= ?' : null,
      whereArgs: sinceMs != null ? [sinceMs] : null,
      orderBy: 'started_at_ms DESC',
    );
    return rows.map(FocusSessionModel.fromDbMap).toList();
  }

  // --- Alarm Logs ---
  Future<int> insertAlarmLog(AlarmLogModel log) async {
    final db = await database;
    return db.insert('alarm_logs', log.toDbMap());
  }

  Future<List<AlarmLogModel>> getAlarmLogs({int? sinceMs}) async {
    final db = await database;
    final rows = await db.query(
      'alarm_logs',
      where: sinceMs != null ? 'dismissed_at_ms >= ?' : null,
      whereArgs: sinceMs != null ? [sinceMs] : null,
      orderBy: 'dismissed_at_ms DESC',
    );
    return rows.map(AlarmLogModel.fromDbMap).toList();
  }

  // --- Settings ---
  Future<Map<String, String>> getAllSettings() async {
    final db = await database;
    final rows = await db.query('app_settings');
    return {
      for (final row in rows) row['key'] as String: row['value'] as String,
    };
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert('app_settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
