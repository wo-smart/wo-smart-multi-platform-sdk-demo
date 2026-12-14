import 'package:sqlite3/sqlite3.dart';
import '../core/ws_sleep_calculator_impl.dart';
import '../generated/ws_database_schema.dart';
import '../generated/ws_enums.dart';
import '../generated/ws_interfaces.dart';
import '../generated/ws_models.dart';

/// Built-in SQLite `ws_watch.db` repository (17 tables) for Flutter.
/// Supports both real file-backed SQLite on Android/iOS and in-memory SQLite for unit tests.
class WSHistoryRepositoryImpl implements WSHistoryRepository {
  WSHistoryRepositoryImpl({String? databasePath, bool inMemory = false}) {
    _db = inMemory || databasePath == null ? sqlite3.openInMemory() : sqlite3.open(databasePath);
    for (final sql in WSDatabaseSchema.createTableStatements) {
      _db.execute(sql);
    }
    for (final sql in WSDatabaseSchema.createIndexStatements) {
      _db.execute(sql);
    }
  }

  late final Database _db;
  final _sleepCalc = const WSSleepCalculatorImpl();

  void saveBundle(WSHistoryBundle bundle) {
    _db.execute('BEGIN TRANSACTION');
    try {
      for (final s in bundle.steps) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_step_records (user_id, device_mac, bucket_start_sec, bucket_duration_sec, steps, calories_kcal, distance_m, source_vendor) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
          [s.userId, s.deviceMac, s.bucketStartSec, s.bucketDurationSec, s.steps, s.caloriesKcal, s.distanceMeters, s.sourceVendor.wireValue],
        );
      }
      for (final hr in bundle.heartRates) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_heart_rate_records (user_id, device_mac, timestamp_sec, bpm, measure_mode) VALUES (?, ?, ?, ?, ?)',
          [hr.userId, hr.deviceMac, hr.timestampSec, hr.bpm, hr.measureMode.wireValue],
        );
      }
      for (final sp in bundle.spo2s) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_spo2_records (user_id, device_mac, timestamp_sec, spo2_percent, apnea_events, measure_mode) VALUES (?, ?, ?, ?, ?, ?)',
          [sp.userId, sp.deviceMac, sp.timestampSec, sp.spo2Percent, sp.apneaEvents, sp.measureMode.wireValue],
        );
      }
      for (final tp in bundle.temperatures) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_temperature_records (user_id, device_mac, timestamp_sec, body_celsius, skin_celsius, measure_mode) VALUES (?, ?, ?, ?, ?, ?)',
          [tp.userId, tp.deviceMac, tp.timestampSec, tp.bodyCelsius, tp.skinCelsius, tp.measureMode.wireValue],
        );
      }
      for (final pt in bundle.sleepPoints) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_jw_sleep_points (user_id, device_mac, timestamp_sec, mode) VALUES (?, ?, ?, ?)',
          [pt.userId, pt.deviceMac, pt.timestampSec, pt.mode.code ?? 1],
        );
      }
      final sleeps = bundle.sleepPoints.isNotEmpty
          ? [...bundle.sleeps, ..._sleepCalc.aggregatePoints(bundle.sleepPoints)]
          : bundle.sleeps;
      for (final sl in sleeps) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_sleep_sessions (user_id, device_mac, date_str, sleep_start_sec, sleep_end_sec, total_sleep_min, deep_min, light_min, rem_min, awake_min, awake_count, is_precision, stages_json, source_vendor) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            sl.userId, sl.deviceMac, sl.date, sl.sleepStartSec, sl.sleepEndSec,
            sl.totalSleepMinutes, sl.deepMinutes, sl.lightMinutes, sl.remMinutes,
            sl.awakeMinutes, sl.awakeCount, sl.isPrecision ? 1 : 0, '[]', sl.sourceVendor.wireValue,
          ],
        );
      }
      _db.execute('COMMIT');
    } catch (_) {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  @override
  Future<List<WSStepRecord>> querySteps(WSHistoryQuery query) async {
    final rows = _db.select(
      'SELECT user_id, device_mac, bucket_start_sec, bucket_duration_sec, steps, calories_kcal, distance_m, source_vendor FROM ws_step_records ORDER BY bucket_start_sec DESC LIMIT ?',
      [query.limit ?? 200],
    );
    return rows
        .map(
          (r) => WSStepRecord(
            userId: r['user_id'] as String,
            deviceMac: r['device_mac'] as String,
            bucketStartSec: r['bucket_start_sec'] as int,
            bucketDurationSec: r['bucket_duration_sec'] as int,
            steps: r['steps'] as int,
            caloriesKcal: (r['calories_kcal'] as num).toDouble(),
            distanceMeters: r['distance_m'] as int,
            sourceVendor: WSVendor.fromWireValue(r['source_vendor'] as String) ?? WSVendor.jw,
          ),
        )
        .toList();
  }

  @override
  Future<List<WSSleepSession>> querySleeps(WSHistoryQuery query) async {
    final rows = _db.select(
      'SELECT user_id, device_mac, date_str, sleep_start_sec, sleep_end_sec, total_sleep_min, deep_min, light_min, rem_min, awake_min, awake_count, is_precision, source_vendor FROM ws_sleep_sessions ORDER BY sleep_start_sec DESC LIMIT ?',
      [query.limit ?? 100],
    );
    return rows
        .map(
          (r) => WSSleepSession(
            userId: r['user_id'] as String,
            deviceMac: r['device_mac'] as String,
            date: r['date_str'] as String,
            sleepStartSec: r['sleep_start_sec'] as int,
            sleepEndSec: r['sleep_end_sec'] as int,
            totalSleepMinutes: r['total_sleep_min'] as int,
            deepMinutes: r['deep_min'] as int,
            lightMinutes: r['light_min'] as int,
            remMinutes: r['rem_min'] as int,
            awakeMinutes: r['awake_min'] as int,
            awakeCount: r['awake_count'] as int,
            isPrecision: (r['is_precision'] as int) == 1,
            stages: const [],
            sourceVendor: WSVendor.fromWireValue(r['source_vendor'] as String) ?? WSVendor.jw,
          ),
        )
        .toList();
  }

  @override
  Future<List<WSHeartRateRecord>> queryHeartRates(WSHistoryQuery query) async {
    final rows = _db.select(
      'SELECT user_id, device_mac, timestamp_sec, bpm, measure_mode FROM ws_heart_rate_records ORDER BY timestamp_sec DESC LIMIT ?',
      [query.limit ?? 200],
    );
    return rows
        .map(
          (r) => WSHeartRateRecord(
            userId: r['user_id'] as String,
            deviceMac: r['device_mac'] as String,
            timestampSec: r['timestamp_sec'] as int,
            bpm: r['bpm'] as int,
            measureMode: WSMeasureMode.fromWireValue(r['measure_mode'] as String) ?? WSMeasureMode.auto,
          ),
        )
        .toList();
  }

  @override
  Future<List<WSBloodPressureRecord>> queryBloodPressures(WSHistoryQuery query) async => const [];
  @override
  Future<List<WSSpO2Record>> querySpO2s(WSHistoryQuery query) async => const [];
  @override
  Future<List<WSBloodGlucoseRecord>> queryBloodGlucoses(WSHistoryQuery query) async => const [];
  @override
  Future<List<WSTemperatureRecord>> queryTemperatures(WSHistoryQuery query) async => const [];
  @override
  Future<List<WSPressureRecord>> queryPressures(WSHistoryQuery query) async => const [];
  @override
  Future<List<WSHrvRecord>> queryHrvs(WSHistoryQuery query) async => const [];
  @override
  Future<List<WSMetabolicRecord>> queryMetabolics(WSHistoryQuery query, [WSMetricType? metricKind]) async => const [];
  @override
  Future<List<WSSportRecord>> querySports(WSHistoryQuery query) async => const [];
  @override
  Future<List<WSEcgWaveform>> queryEcgs(WSHistoryQuery query) async => const [];
  @override
  Future<List<WSBodyEnergyRecord>> queryBodyEnergies(WSHistoryQuery query) async => const [];
  @override
  Future<List<WSRespiratoryRateRecord>> queryRespiratoryRates(WSHistoryQuery query) async => const [];
  @override
  Future<List<WSSleepApneaRecord>> querySleepApneas(WSHistoryQuery query) async => const [];

  @override
  Future<void> deleteScopeData(WSDeleteScopeParams scope) async {
    for (final t in WSDatabaseSchema.tableNames) {
      _db.execute('DELETE FROM $t');
    }
  }

  String? loadDriverState(String deviceMac, String key) {
    final rows = _db.select(
      'SELECT cursor_json FROM ws_sync_cursors WHERE user_id = ? AND device_mac = ? AND vendor = ? AND data_type = ?',
      ['_driver', deviceMac, 'cm', key],
    );
    return rows.isEmpty ? null : rows.first['cursor_json'] as String?;
  }

  void saveDriverState(String deviceMac, String key, String? value) {
    if (value == null) {
      _db.execute(
        'DELETE FROM ws_sync_cursors WHERE user_id = ? AND device_mac = ? AND vendor = ? AND data_type = ?',
        ['_driver', deviceMac, 'cm', key],
      );
    } else {
      _db.execute(
        'INSERT OR REPLACE INTO ws_sync_cursors (user_id, device_mac, vendor, data_type, cursor_json, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?)',
        ['_driver', deviceMac, 'cm', key, value, DateTime.now().millisecondsSinceEpoch],
      );
    }
  }

  void clearSyncCursors(String userId, String deviceMac) {
    _db.execute('DELETE FROM ws_sync_cursors WHERE user_id = ? AND device_mac = ?', [userId, deviceMac]);
  }

  void close() => _db.close();
}
