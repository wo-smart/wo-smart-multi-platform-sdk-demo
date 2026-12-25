import 'dart:convert';
import 'dart:typed_data';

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
          'INSERT OR REPLACE INTO ws_step_records '
          '(user_id, device_mac, bucket_start_sec, bucket_duration_sec, steps, calories_kcal, distance_m, source_vendor) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
          [
            s.userId,
            s.deviceMac,
            s.bucketStartSec,
            s.bucketDurationSec,
            s.steps,
            s.caloriesKcal,
            s.distanceMeters,
            s.sourceVendor.wireValue,
          ],
        );
      }
      for (final hr in bundle.heartRates) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_heart_rate_records '
          '(user_id, device_mac, timestamp_sec, bpm, measure_mode) '
          'VALUES (?, ?, ?, ?, ?)',
          [hr.userId, hr.deviceMac, hr.timestampSec, hr.bpm, hr.measureMode.wireValue],
        );
      }
      for (final bp in bundle.bloodPressures) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_blood_pressure_records '
          '(user_id, device_mac, timestamp_sec, systolic_mmhg, diastolic_mmhg, pulse_bpm, is_private_calibrated, measure_mode) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
          [
            bp.userId,
            bp.deviceMac,
            bp.timestampSec,
            bp.systolicMmHg,
            bp.diastolicMmHg,
            bp.pulseBpm,
            bp.isPrivateCalibrated ? 1 : 0,
            bp.measureMode.wireValue,
          ],
        );
      }
      for (final sp in bundle.spo2s) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_spo2_records '
          '(user_id, device_mac, timestamp_sec, spo2_percent, apnea_events, measure_mode) '
          'VALUES (?, ?, ?, ?, ?, ?)',
          [sp.userId, sp.deviceMac, sp.timestampSec, sp.spo2Percent, sp.apneaEvents, sp.measureMode.wireValue],
        );
      }
      for (final bg in bundle.bloodGlucoses) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_blood_glucose_records '
          '(user_id, device_mac, timestamp_sec, glucose_mmol_l, meal_state, is_calibrated, measure_mode) '
          'VALUES (?, ?, ?, ?, ?, ?, ?)',
          [
            bg.userId,
            bg.deviceMac,
            bg.timestampSec,
            bg.glucoseMmolL,
            bg.mealState.wireValue,
            bg.isCalibrated ? 1 : 0,
            bg.measureMode.wireValue,
          ],
        );
      }
      for (final tp in bundle.temperatures) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_temperature_records '
          '(user_id, device_mac, timestamp_sec, body_celsius, skin_celsius, measure_mode) '
          'VALUES (?, ?, ?, ?, ?, ?)',
          [tp.userId, tp.deviceMac, tp.timestampSec, tp.bodyCelsius, tp.skinCelsius, tp.measureMode.wireValue],
        );
      }
      for (final pr in bundle.pressures) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_pressure_records '
          '(user_id, device_mac, timestamp_sec, stress_score, measure_mode) '
          'VALUES (?, ?, ?, ?, ?)',
          [pr.userId, pr.deviceMac, pr.timestampSec, pr.stressScore, pr.measureMode.wireValue],
        );
      }
      for (final hrv in bundle.hrvs) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_hrv_records '
          '(user_id, device_mac, timestamp_sec, rmssd_ms, hrv_score, measure_mode) '
          'VALUES (?, ?, ?, ?, ?, ?)',
          [hrv.userId, hrv.deviceMac, hrv.timestampSec, hrv.rmssdMs, hrv.hrvScore, hrv.measureMode.wireValue],
        );
      }
      for (final m in bundle.metabolics) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_metabolic_records '
          '(user_id, device_mac, timestamp_sec, metric_kind, uric_acid_umol_l, total_cholesterol_mmol_l, triglycerides_mmol_l, hdl_mmol_l, ldl_mmol_l, is_calibrated, measure_mode) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            m.userId,
            m.deviceMac,
            m.timestampSec,
            m.metricKind.wireValue,
            m.uricAcidUmolL,
            m.totalCholesterolMmolL,
            m.triglyceridesMmolL,
            m.hdlMmolL,
            m.ldlMmolL,
            m.isCalibrated ? 1 : 0,
            m.measureMode.wireValue,
          ],
        );
      }
      for (final sp in bundle.sports) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_sport_records '
          '(user_id, device_mac, sport_id, sport_type_code, is_auto_detected, start_time_sec, end_time_sec, active_time_sec, total_time_sec, sports_time_sec, steps, distance_m, calories_kcal, avg_speed_mps, avg_cadence_spm, avg_stride_m, avg_heart_rate_bpm, max_heart_rate_bpm, record_list_json, pace_list_json, gps_track_json, source_vendor) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            sp.userId,
            sp.deviceMac,
            sp.sportId,
            sp.sportType.code ?? 0,
            sp.isAutoDetected ? 1 : 0,
            sp.startTimeSec,
            sp.endTimeSec,
            sp.activeTimeSec,
            sp.totalTimeSec,
            sp.sportsTimeSec,
            sp.steps,
            sp.distanceMeters,
            sp.caloriesKcal,
            sp.avgSpeedMps,
            sp.avgCadenceSpm,
            sp.avgStrideMeters,
            sp.avgHeartRateBpm,
            sp.maxHeartRateBpm,
            _encodeSportSamples(sp.recordList),
            _encodeSportPaces(sp.paceList),
            sp.gpsTrack == null ? null : _encodeGpsTrack(sp.gpsTrack!),
            sp.sourceVendor.wireValue,
          ],
        );
      }
      for (final be in bundle.bodyEnergies) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_body_energy_records '
          '(user_id, device_mac, timestamp_sec, energy_score, measure_mode) '
          'VALUES (?, ?, ?, ?, ?)',
          [be.userId, be.deviceMac, be.timestampSec, be.energyScore, be.measureMode.wireValue],
        );
      }
      for (final rr in bundle.respiratoryRates) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_respiratory_rate_records '
          '(user_id, device_mac, timestamp_sec, breaths_per_min, high_confidence, measure_mode) '
          'VALUES (?, ?, ?, ?, ?, ?)',
          [
            rr.userId,
            rr.deviceMac,
            rr.timestampSec,
            rr.breathsPerMin,
            rr.highConfidence == null ? null : (rr.highConfidence! ? 1 : 0),
            rr.measureMode.wireValue,
          ],
        );
      }
      for (final sa in bundle.sleepApneas) {
        _db.execute(
          'INSERT OR REPLACE INTO ws_sleep_apnea_records '
          '(user_id, device_mac, timestamp_sec, osa_level, ahi, odi, oxygen_drop_count, signal_quality) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
          [
            sa.userId,
            sa.deviceMac,
            sa.timestampSec,
            sa.osaLevel,
            sa.ahi,
            sa.odi,
            sa.oxygenDropCount,
            sa.signalQuality,
          ],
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
          'INSERT OR REPLACE INTO ws_sleep_sessions '
          '(user_id, device_mac, date_str, sleep_start_sec, sleep_end_sec, total_sleep_min, deep_min, light_min, rem_min, awake_min, awake_count, sleep_quality, sleep_score, sleep_efficiency, is_precision, stages_json, source_vendor) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            sl.userId,
            sl.deviceMac,
            sl.date,
            sl.sleepStartSec,
            sl.sleepEndSec,
            sl.totalSleepMinutes,
            sl.deepMinutes,
            sl.lightMinutes,
            sl.remMinutes,
            sl.awakeMinutes,
            sl.awakeCount,
            sl.sleepQuality,
            sl.sleepScore,
            sl.sleepEfficiency,
            sl.isPrecision ? 1 : 0,
            _encodeSleepStages(sl.stages),
            sl.sourceVendor.wireValue,
          ],
        );
      }
      _db.execute('COMMIT');
    } catch (_) {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  _SqlFilter _buildFilter(
    WSHistoryQuery query,
    String timeColumn, {
    List<String> extraWhere = const [],
    List<Object?> extraArgs = const [],
  }) {
    final where = <String>['user_id = ?', '$timeColumn >= ?', '$timeColumn <= ?'];
    final args = <Object?>[query.userId, query.startSec, query.endSec];
    final mac = query.deviceMac?.trim();
    if (mac != null && mac.isNotEmpty) {
      where.add('UPPER(device_mac) = UPPER(?)');
      args.add(mac);
    }
    if (extraWhere.isNotEmpty) {
      where.addAll(extraWhere);
      args.addAll(extraArgs);
    }
    final dir = query.order == WSSortOrder.desc ? 'DESC' : 'ASC';
    final limitSql = (query.limit != null && query.limit! > 0) ? ' LIMIT ?' : '';
    if (limitSql.isNotEmpty) {
      args.add(query.limit);
    }
    return _SqlFilter(
      clause: 'WHERE ${where.join(' AND ')} ORDER BY $timeColumn $dir$limitSql',
      args: args,
    );
  }

  @override
  Future<List<WSStepRecord>> querySteps(WSHistoryQuery query) async {
    final filter = _buildFilter(query, 'bucket_start_sec');
    final rows = _db.select(
      'SELECT user_id, device_mac, bucket_start_sec, bucket_duration_sec, steps, calories_kcal, distance_m, source_vendor '
      'FROM ws_step_records ${filter.clause}',
      filter.args,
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
    final filter = _buildFilter(query, 'sleep_start_sec');
    final rows = _db.select(
      'SELECT user_id, device_mac, date_str, sleep_start_sec, sleep_end_sec, total_sleep_min, deep_min, light_min, rem_min, awake_min, awake_count, sleep_quality, sleep_score, sleep_efficiency, is_precision, stages_json, source_vendor '
      'FROM ws_sleep_sessions ${filter.clause}',
      filter.args,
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
            sleepQuality: r['sleep_quality'] as int?,
            sleepScore: r['sleep_score'] as int?,
            sleepEfficiency: r['sleep_efficiency'] as int?,
            isPrecision: (r['is_precision'] as int) == 1,
            stages: _decodeSleepStages(r['stages_json'] as String?),
            sourceVendor: WSVendor.fromWireValue(r['source_vendor'] as String) ?? WSVendor.jw,
          ),
        )
        .toList();
  }

  @override
  Future<List<WSHeartRateRecord>> queryHeartRates(WSHistoryQuery query) async {
    final filter = _buildFilter(query, 'timestamp_sec');
    final rows = _db.select(
      'SELECT user_id, device_mac, timestamp_sec, bpm, measure_mode '
      'FROM ws_heart_rate_records ${filter.clause}',
      filter.args,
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
  Future<List<WSBloodPressureRecord>> queryBloodPressures(WSHistoryQuery query) async {
    final filter = _buildFilter(query, 'timestamp_sec');
    final rows = _db.select(
      'SELECT user_id, device_mac, timestamp_sec, systolic_mmhg, diastolic_mmhg, pulse_bpm, is_private_calibrated, measure_mode '
      'FROM ws_blood_pressure_records ${filter.clause}',
      filter.args,
    );
    return rows
        .map(
          (r) => WSBloodPressureRecord(
            userId: r['user_id'] as String,
            deviceMac: r['device_mac'] as String,
            timestampSec: r['timestamp_sec'] as int,
            systolicMmHg: r['systolic_mmhg'] as int,
            diastolicMmHg: r['diastolic_mmhg'] as int,
            pulseBpm: r['pulse_bpm'] as int?,
            isPrivateCalibrated: (r['is_private_calibrated'] as int) == 1,
            measureMode: WSMeasureMode.fromWireValue(r['measure_mode'] as String) ?? WSMeasureMode.auto,
          ),
        )
        .toList();
  }

  @override
  Future<List<WSSpO2Record>> querySpO2s(WSHistoryQuery query) async {
    final filter = _buildFilter(query, 'timestamp_sec');
    final rows = _db.select(
      'SELECT user_id, device_mac, timestamp_sec, spo2_percent, apnea_events, measure_mode '
      'FROM ws_spo2_records ${filter.clause}',
      filter.args,
    );
    return rows
        .map(
          (r) => WSSpO2Record(
            userId: r['user_id'] as String,
            deviceMac: r['device_mac'] as String,
            timestampSec: r['timestamp_sec'] as int,
            spo2Percent: r['spo2_percent'] as int,
            apneaEvents: r['apnea_events'] as int?,
            measureMode: WSMeasureMode.fromWireValue(r['measure_mode'] as String) ?? WSMeasureMode.auto,
          ),
        )
        .toList();
  }

  @override
  Future<List<WSBloodGlucoseRecord>> queryBloodGlucoses(WSHistoryQuery query) async {
    final filter = _buildFilter(query, 'timestamp_sec');
    final rows = _db.select(
      'SELECT user_id, device_mac, timestamp_sec, glucose_mmol_l, meal_state, is_calibrated, measure_mode '
      'FROM ws_blood_glucose_records ${filter.clause}',
      filter.args,
    );
    return rows
        .map(
          (r) => WSBloodGlucoseRecord(
            userId: r['user_id'] as String,
            deviceMac: r['device_mac'] as String,
            timestampSec: r['timestamp_sec'] as int,
            glucoseMmolL: (r['glucose_mmol_l'] as num).toDouble(),
            mealState: WSMealState.fromWireValue(r['meal_state'] as String) ?? WSMealState.unspecified,
            isCalibrated: (r['is_calibrated'] as int) == 1,
            measureMode: WSMeasureMode.fromWireValue(r['measure_mode'] as String) ?? WSMeasureMode.auto,
          ),
        )
        .toList();
  }

  @override
  Future<List<WSTemperatureRecord>> queryTemperatures(WSHistoryQuery query) async {
    final filter = _buildFilter(query, 'timestamp_sec');
    final rows = _db.select(
      'SELECT user_id, device_mac, timestamp_sec, body_celsius, skin_celsius, measure_mode '
      'FROM ws_temperature_records ${filter.clause}',
      filter.args,
    );
    return rows
        .map(
          (r) => WSTemperatureRecord(
            userId: r['user_id'] as String,
            deviceMac: r['device_mac'] as String,
            timestampSec: r['timestamp_sec'] as int,
            bodyCelsius: (r['body_celsius'] as num).toDouble(),
            skinCelsius: (r['skin_celsius'] as num?)?.toDouble(),
            measureMode: WSMeasureMode.fromWireValue(r['measure_mode'] as String) ?? WSMeasureMode.auto,
          ),
        )
        .toList();
  }

  @override
  Future<List<WSPressureRecord>> queryPressures(WSHistoryQuery query) async {
    final filter = _buildFilter(query, 'timestamp_sec');
    final rows = _db.select(
      'SELECT user_id, device_mac, timestamp_sec, stress_score, measure_mode '
      'FROM ws_pressure_records ${filter.clause}',
      filter.args,
    );
    return rows
        .map(
          (r) => WSPressureRecord(
            userId: r['user_id'] as String,
            deviceMac: r['device_mac'] as String,
            timestampSec: r['timestamp_sec'] as int,
            stressScore: r['stress_score'] as int,
            measureMode: WSMeasureMode.fromWireValue(r['measure_mode'] as String) ?? WSMeasureMode.auto,
          ),
        )
        .toList();
  }

  @override
  Future<List<WSHrvRecord>> queryHrvs(WSHistoryQuery query) async {
    final filter = _buildFilter(query, 'timestamp_sec');
    final rows = _db.select(
      'SELECT user_id, device_mac, timestamp_sec, rmssd_ms, hrv_score, measure_mode '
      'FROM ws_hrv_records ${filter.clause}',
      filter.args,
    );
    return rows
        .map(
          (r) => WSHrvRecord(
            userId: r['user_id'] as String,
            deviceMac: r['device_mac'] as String,
            timestampSec: r['timestamp_sec'] as int,
            rmssdMs: r['rmssd_ms'] as int,
            hrvScore: r['hrv_score'] as int?,
            measureMode: WSMeasureMode.fromWireValue(r['measure_mode'] as String) ?? WSMeasureMode.auto,
          ),
        )
        .toList();
  }

  @override
  Future<List<WSMetabolicRecord>> queryMetabolics(WSHistoryQuery query, [WSMetricType? metricKind]) async {
    final filter = _buildFilter(
      query,
      'timestamp_sec',
      extraWhere: metricKind == null ? const [] : const ['metric_kind = ?'],
      extraArgs: metricKind == null ? const [] : [metricKind.wireValue],
    );
    final rows = _db.select(
      'SELECT user_id, device_mac, timestamp_sec, metric_kind, uric_acid_umol_l, total_cholesterol_mmol_l, triglycerides_mmol_l, hdl_mmol_l, ldl_mmol_l, is_calibrated, measure_mode '
      'FROM ws_metabolic_records ${filter.clause}',
      filter.args,
    );
    return rows
        .map(
          (r) => WSMetabolicRecord(
            userId: r['user_id'] as String,
            deviceMac: r['device_mac'] as String,
            timestampSec: r['timestamp_sec'] as int,
            metricKind: WSMetricType.fromWireValue(r['metric_kind'] as String) ?? WSMetricType.uricAcid,
            uricAcidUmolL: r['uric_acid_umol_l'] as int?,
            totalCholesterolMmolL: (r['total_cholesterol_mmol_l'] as num?)?.toDouble(),
            triglyceridesMmolL: (r['triglycerides_mmol_l'] as num?)?.toDouble(),
            hdlMmolL: (r['hdl_mmol_l'] as num?)?.toDouble(),
            ldlMmolL: (r['ldl_mmol_l'] as num?)?.toDouble(),
            isCalibrated: (r['is_calibrated'] as int) == 1,
            measureMode: WSMeasureMode.fromWireValue(r['measure_mode'] as String) ?? WSMeasureMode.auto,
          ),
        )
        .toList();
  }

  @override
  Future<List<WSSportRecord>> querySports(WSHistoryQuery query) async {
    final filter = _buildFilter(query, 'start_time_sec');
    final rows = _db.select(
      'SELECT user_id, device_mac, sport_id, sport_type_code, is_auto_detected, start_time_sec, end_time_sec, active_time_sec, total_time_sec, sports_time_sec, steps, distance_m, calories_kcal, avg_speed_mps, avg_cadence_spm, avg_stride_m, avg_heart_rate_bpm, max_heart_rate_bpm, record_list_json, pace_list_json, gps_track_json, source_vendor '
      'FROM ws_sport_records ${filter.clause}',
      filter.args,
    );
    return rows
        .map(
          (r) => WSSportRecord(
            userId: r['user_id'] as String,
            deviceMac: r['device_mac'] as String,
            sportId: r['sport_id'] as String,
            sportType: WSSportType.fromCode(r['sport_type_code'] as int) ?? WSSportType.unknown,
            isAutoDetected: (r['is_auto_detected'] as int) == 1,
            startTimeSec: r['start_time_sec'] as int,
            endTimeSec: r['end_time_sec'] as int,
            activeTimeSec: r['active_time_sec'] as int,
            totalTimeSec: r['total_time_sec'] as int,
            sportsTimeSec: r['sports_time_sec'] as int,
            steps: r['steps'] as int,
            distanceMeters: r['distance_m'] as int,
            caloriesKcal: (r['calories_kcal'] as num).toDouble(),
            avgSpeedMps: (r['avg_speed_mps'] as num).toDouble(),
            avgCadenceSpm: r['avg_cadence_spm'] as int,
            avgStrideMeters: (r['avg_stride_m'] as num).toDouble(),
            avgHeartRateBpm: r['avg_heart_rate_bpm'] as int,
            maxHeartRateBpm: r['max_heart_rate_bpm'] as int?,
            recordList: _decodeSportSamples(r['record_list_json'] as String?),
            paceList: _decodeSportPaces(r['pace_list_json'] as String?),
            gpsTrack: _decodeGpsTrack(r['gps_track_json'] as String?),
            sourceVendor: WSVendor.fromWireValue(r['source_vendor'] as String) ?? WSVendor.jw,
          ),
        )
        .toList();
  }

  @override
  Future<List<WSEcgWaveform>> queryEcgs(WSHistoryQuery query) async {
    final filter = _buildFilter(query, 'timestamp_sec');
    final rows = _db.select(
      'SELECT user_id, device_mac, ecg_id, timestamp_sec, avg_bpm, sample_rate_hz, duration_sec, diagnosis_code, samples_uv_blob '
      'FROM ws_ecg_records ${filter.clause}',
      filter.args,
    );
    return rows
        .map(
          (r) => WSEcgWaveform(
            userId: r['user_id'] as String,
            deviceMac: r['device_mac'] as String,
            summary: WSEcgSummary(
              ecgId: r['ecg_id'] as String,
              timestampSec: r['timestamp_sec'] as int,
              avgBpm: r['avg_bpm'] as int,
              sampleRateHz: r['sample_rate_hz'] as int,
              durationSec: r['duration_sec'] as int,
              diagnosisCode: r['diagnosis_code'] as int?,
            ),
            samplesUv: _decodeEcgBlob(r['samples_uv_blob']),
          ),
        )
        .toList();
  }

  @override
  Future<List<WSBodyEnergyRecord>> queryBodyEnergies(WSHistoryQuery query) async {
    final filter = _buildFilter(query, 'timestamp_sec');
    final rows = _db.select(
      'SELECT user_id, device_mac, timestamp_sec, energy_score, measure_mode '
      'FROM ws_body_energy_records ${filter.clause}',
      filter.args,
    );
    return rows
        .map(
          (r) => WSBodyEnergyRecord(
            userId: r['user_id'] as String,
            deviceMac: r['device_mac'] as String,
            timestampSec: r['timestamp_sec'] as int,
            energyScore: (r['energy_score'] as num).toDouble(),
            measureMode: WSMeasureMode.fromWireValue(r['measure_mode'] as String) ?? WSMeasureMode.auto,
          ),
        )
        .toList();
  }

  @override
  Future<List<WSRespiratoryRateRecord>> queryRespiratoryRates(WSHistoryQuery query) async {
    final filter = _buildFilter(query, 'timestamp_sec');
    final rows = _db.select(
      'SELECT user_id, device_mac, timestamp_sec, breaths_per_min, high_confidence, measure_mode '
      'FROM ws_respiratory_rate_records ${filter.clause}',
      filter.args,
    );
    return rows
        .map(
          (r) => WSRespiratoryRateRecord(
            userId: r['user_id'] as String,
            deviceMac: r['device_mac'] as String,
            timestampSec: r['timestamp_sec'] as int,
            breathsPerMin: r['breaths_per_min'] as int,
            highConfidence: r['high_confidence'] == null ? null : (r['high_confidence'] as int) == 1,
            measureMode: WSMeasureMode.fromWireValue(r['measure_mode'] as String) ?? WSMeasureMode.auto,
          ),
        )
        .toList();
  }

  @override
  Future<List<WSSleepApneaRecord>> querySleepApneas(WSHistoryQuery query) async {
    final filter = _buildFilter(query, 'timestamp_sec');
    final rows = _db.select(
      'SELECT user_id, device_mac, timestamp_sec, osa_level, ahi, odi, oxygen_drop_count, signal_quality '
      'FROM ws_sleep_apnea_records ${filter.clause}',
      filter.args,
    );
    return rows
        .map(
          (r) => WSSleepApneaRecord(
            userId: r['user_id'] as String,
            deviceMac: r['device_mac'] as String,
            timestampSec: r['timestamp_sec'] as int,
            osaLevel: r['osa_level'] as int,
            ahi: (r['ahi'] as num?)?.toDouble(),
            odi: (r['odi'] as num?)?.toDouble(),
            oxygenDropCount: r['oxygen_drop_count'] as int?,
            signalQuality: r['signal_quality'] as int?,
          ),
        )
        .toList();
  }

  @override
  Future<void> deleteScopeData(WSDeleteScopeParams scope) async {
    final mac = scope.deviceMac?.trim();
    final hasMac = mac != null && mac.isNotEmpty;
    _db.execute('BEGIN TRANSACTION');
    try {
      for (final t in WSDatabaseSchema.tableNames) {
        if (hasMac) {
          _db.execute(
            'DELETE FROM $t WHERE user_id = ? AND UPPER(device_mac) = UPPER(?)',
            [scope.userId, mac],
          );
        } else {
          _db.execute('DELETE FROM $t WHERE user_id = ?', [scope.userId]);
        }
      }
      _db.execute('COMMIT');
    } catch (_) {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  String? loadDriverState(String deviceMac, String key) {
    final rows = _db.select(
      'SELECT cursor_json FROM ws_sync_cursors WHERE user_id = ? AND UPPER(device_mac) = UPPER(?) AND vendor = ? AND data_type = ?',
      ['_driver', deviceMac, 'cm', key],
    );
    return rows.isEmpty ? null : rows.first['cursor_json'] as String?;
  }

  void saveDriverState(String deviceMac, String key, String? value) {
    if (value == null) {
      _db.execute(
        'DELETE FROM ws_sync_cursors WHERE user_id = ? AND UPPER(device_mac) = UPPER(?) AND vendor = ? AND data_type = ?',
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
    _db.execute(
      'DELETE FROM ws_sync_cursors WHERE user_id = ? AND UPPER(device_mac) = UPPER(?)',
      [userId, deviceMac],
    );
  }

  void close() => _db.close();

  static String _encodeSleepStages(List<WSSleepStageSegment> stages) {
    if (stages.isEmpty) return '[]';
    return jsonEncode(
      stages
          .map((s) => {'stage': s.stage.wireValue, 'startSec': s.startSec, 'endSec': s.endSec})
          .toList(),
    );
  }

  static List<WSSleepStageSegment> _decodeSleepStages(String? raw) {
    if (raw == null || raw.isEmpty || raw == '[]') return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map(
            (m) => WSSleepStageSegment(
              stage: WSSleepStageType.fromWireValue('${m['stage']}') ?? WSSleepStageType.light,
              startSec: (m['startSec'] as num?)?.toInt() ?? 0,
              endSec: (m['endSec'] as num?)?.toInt() ?? 0,
            ),
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static String _encodeSportSamples(List<WSSportSampleItem> items) {
    if (items.isEmpty) return '[]';
    return jsonEncode(
      items
          .map(
            (e) => {
              'startTimeSec': e.startTimeSec,
              'endTimeSec': e.endTimeSec,
              'durationSec': e.durationSec,
              'altitudeMeters': e.altitudeMeters,
              'stepFrequencySpm': e.stepFrequencySpm,
              'jumpSpeedRpm': e.jumpSpeedRpm,
              'heartRateBpm': e.heartRateBpm,
              'speedMps': e.speedMps,
              'swimEfficiency': e.swimEfficiency,
              'strokeFrequency': e.strokeFrequency,
            },
          )
          .toList(),
    );
  }

  static List<WSSportSampleItem> _decodeSportSamples(String? raw) {
    if (raw == null || raw.isEmpty || raw == '[]') return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map(
            (m) => WSSportSampleItem(
              startTimeSec: (m['startTimeSec'] as num?)?.toInt() ?? 0,
              endTimeSec: (m['endTimeSec'] as num?)?.toInt() ?? 0,
              durationSec: (m['durationSec'] as num?)?.toInt() ?? 0,
              altitudeMeters: (m['altitudeMeters'] as num?)?.toInt() ?? 0,
              stepFrequencySpm: (m['stepFrequencySpm'] as num?)?.toInt() ?? 0,
              jumpSpeedRpm: (m['jumpSpeedRpm'] as num?)?.toInt() ?? 0,
              heartRateBpm: (m['heartRateBpm'] as num?)?.toInt() ?? 0,
              speedMps: (m['speedMps'] as num?)?.toDouble() ?? 0.0,
              swimEfficiency: (m['swimEfficiency'] as num?)?.toInt() ?? 0,
              strokeFrequency: (m['strokeFrequency'] as num?)?.toInt() ?? 0,
            ),
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static String _encodeSportPaces(List<WSSportPaceItem> items) {
    if (items.isEmpty) return '[]';
    return jsonEncode(
      items
          .map(
            (e) => {
              'index': e.index,
              'paceSec': e.paceSec,
              'distanceTailMeters': e.distanceTailMeters,
              'unitType': e.unitType,
              'stepCount': e.stepCount,
            },
          )
          .toList(),
    );
  }

  static List<WSSportPaceItem> _decodeSportPaces(String? raw) {
    if (raw == null || raw.isEmpty || raw == '[]') return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map(
            (m) => WSSportPaceItem(
              index: (m['index'] as num?)?.toInt() ?? 0,
              paceSec: (m['paceSec'] as num?)?.toInt() ?? 0,
              distanceTailMeters: (m['distanceTailMeters'] as num?)?.toInt() ?? 0,
              unitType: (m['unitType'] as num?)?.toInt() ?? 1,
              stepCount: (m['stepCount'] as num?)?.toInt() ?? 0,
            ),
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static String _encodeGpsTrack(WSSportGpsTrack track) {
    return jsonEncode({
      'coordinateType': track.coordinateType,
      'points': track.points
          .map(
            (p) => {
              'timestampSec': p.timestampSec,
              'longitude': p.longitude,
              'latitude': p.latitude,
              'altitudeMeters': p.altitudeMeters,
              'horizontalAccuracyMeters': p.horizontalAccuracyMeters,
            },
          )
          .toList(),
    });
  }

  static WSSportGpsTrack? _decodeGpsTrack(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final pts = (decoded['points'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (m) => WSSportGpsTrackPoint(
              timestampSec: (m['timestampSec'] as num?)?.toInt() ?? 0,
              longitude: (m['longitude'] as num?)?.toDouble() ?? 0.0,
              latitude: (m['latitude'] as num?)?.toDouble() ?? 0.0,
              altitudeMeters: (m['altitudeMeters'] as num?)?.toDouble() ?? 0.0,
              horizontalAccuracyMeters: (m['horizontalAccuracyMeters'] as num?)?.toDouble() ?? 0.0,
            ),
          )
          .toList();
      return WSSportGpsTrack(
        coordinateType: '${decoded['coordinateType'] ?? 'WGS84'}',
        points: pts,
      );
    } catch (_) {
      return null;
    }
  }

  static List<int> _decodeEcgBlob(Object? raw) {
    if (raw is Uint8List && raw.lengthInBytes >= 4) {
      return raw.buffer.asInt32List(raw.offsetInBytes, raw.lengthInBytes ~/ 4).toList();
    }
    return const [];
  }
}

class _SqlFilter {
  const _SqlFilter({required this.clause, required this.args});
  final String clause;
  final List<Object?> args;
}
