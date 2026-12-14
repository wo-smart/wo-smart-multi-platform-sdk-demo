// AUTO-GENERATED FROM spec/api/ BY tools/codegen/generate_flutter.py — DO NOT EDIT MANUALLY.
// ignore_for_file: constant_identifier_names, non_constant_identifier_names


/// Auto-generated SQLite schema for ws_watch.db (17 tables) from spec/api/database.json.
class WSDatabaseSchema {
  const WSDatabaseSchema._();
  static const String databaseName = 'ws_watch.db';
  static const int schemaVersion = 1;

  static const List<String> tableNames = [
    'ws_sync_cursors',
    'ws_step_records',
    'ws_jw_sleep_points',
    'ws_sleep_sessions',
    'ws_heart_rate_records',
    'ws_blood_pressure_records',
    'ws_spo2_records',
    'ws_blood_glucose_records',
    'ws_temperature_records',
    'ws_pressure_records',
    'ws_hrv_records',
    'ws_metabolic_records',
    'ws_sport_records',
    'ws_ecg_records',
    'ws_body_energy_records',
    'ws_respiratory_rate_records',
    'ws_sleep_apnea_records',
  ];

  static const List<String> createTableStatements = [
    'CREATE TABLE IF NOT EXISTS ws_sync_cursors (user_id TEXT NOT NULL, device_mac TEXT NOT NULL, vendor TEXT NOT NULL, data_type TEXT NOT NULL, cursor_json TEXT NOT NULL, updated_at_ms INTEGER NOT NULL, PRIMARY KEY (user_id, device_mac, vendor, data_type))',
    'CREATE TABLE IF NOT EXISTS ws_step_records (user_id TEXT NOT NULL, device_mac TEXT NOT NULL, bucket_start_sec INTEGER NOT NULL, bucket_duration_sec INTEGER NOT NULL, steps INTEGER NOT NULL, calories_kcal REAL NOT NULL, distance_m INTEGER NOT NULL, source_vendor TEXT NOT NULL, PRIMARY KEY (user_id, device_mac, bucket_start_sec))',
    'CREATE TABLE IF NOT EXISTS ws_jw_sleep_points (user_id TEXT NOT NULL, device_mac TEXT NOT NULL, timestamp_sec INTEGER NOT NULL, mode INTEGER NOT NULL, PRIMARY KEY (user_id, device_mac, timestamp_sec))',
    'CREATE TABLE IF NOT EXISTS ws_sleep_sessions (user_id TEXT NOT NULL, device_mac TEXT NOT NULL, date_str TEXT NOT NULL, sleep_start_sec INTEGER NOT NULL, sleep_end_sec INTEGER NOT NULL, total_sleep_min INTEGER NOT NULL, deep_min INTEGER NOT NULL, light_min INTEGER NOT NULL, rem_min INTEGER NOT NULL, awake_min INTEGER NOT NULL, awake_count INTEGER NOT NULL, sleep_quality INTEGER, sleep_score INTEGER, sleep_efficiency INTEGER, is_precision INTEGER NOT NULL, stages_json TEXT NOT NULL, source_vendor TEXT NOT NULL, PRIMARY KEY (user_id, device_mac, sleep_start_sec))',
    'CREATE TABLE IF NOT EXISTS ws_heart_rate_records (user_id TEXT NOT NULL, device_mac TEXT NOT NULL, timestamp_sec INTEGER NOT NULL, bpm INTEGER NOT NULL, measure_mode TEXT NOT NULL, PRIMARY KEY (user_id, device_mac, timestamp_sec))',
    'CREATE TABLE IF NOT EXISTS ws_blood_pressure_records (user_id TEXT NOT NULL, device_mac TEXT NOT NULL, timestamp_sec INTEGER NOT NULL, systolic_mmhg INTEGER NOT NULL, diastolic_mmhg INTEGER NOT NULL, pulse_bpm INTEGER, is_private_calibrated INTEGER NOT NULL, measure_mode TEXT NOT NULL, PRIMARY KEY (user_id, device_mac, timestamp_sec))',
    'CREATE TABLE IF NOT EXISTS ws_spo2_records (user_id TEXT NOT NULL, device_mac TEXT NOT NULL, timestamp_sec INTEGER NOT NULL, spo2_percent INTEGER NOT NULL, apnea_events INTEGER, measure_mode TEXT NOT NULL, PRIMARY KEY (user_id, device_mac, timestamp_sec))',
    'CREATE TABLE IF NOT EXISTS ws_blood_glucose_records (user_id TEXT NOT NULL, device_mac TEXT NOT NULL, timestamp_sec INTEGER NOT NULL, glucose_mmol_l REAL NOT NULL, meal_state TEXT NOT NULL, is_calibrated INTEGER NOT NULL, measure_mode TEXT NOT NULL, PRIMARY KEY (user_id, device_mac, timestamp_sec))',
    'CREATE TABLE IF NOT EXISTS ws_temperature_records (user_id TEXT NOT NULL, device_mac TEXT NOT NULL, timestamp_sec INTEGER NOT NULL, body_celsius REAL NOT NULL, skin_celsius REAL, measure_mode TEXT NOT NULL, PRIMARY KEY (user_id, device_mac, timestamp_sec))',
    'CREATE TABLE IF NOT EXISTS ws_pressure_records (user_id TEXT NOT NULL, device_mac TEXT NOT NULL, timestamp_sec INTEGER NOT NULL, stress_score INTEGER NOT NULL, measure_mode TEXT NOT NULL, PRIMARY KEY (user_id, device_mac, timestamp_sec))',
    'CREATE TABLE IF NOT EXISTS ws_hrv_records (user_id TEXT NOT NULL, device_mac TEXT NOT NULL, timestamp_sec INTEGER NOT NULL, rmssd_ms INTEGER NOT NULL, hrv_score INTEGER, measure_mode TEXT NOT NULL, PRIMARY KEY (user_id, device_mac, timestamp_sec))',
    'CREATE TABLE IF NOT EXISTS ws_metabolic_records (user_id TEXT NOT NULL, device_mac TEXT NOT NULL, timestamp_sec INTEGER NOT NULL, metric_kind TEXT NOT NULL, uric_acid_umol_l INTEGER, total_cholesterol_mmol_l REAL, triglycerides_mmol_l REAL, hdl_mmol_l REAL, ldl_mmol_l REAL, is_calibrated INTEGER NOT NULL, measure_mode TEXT NOT NULL, PRIMARY KEY (user_id, device_mac, timestamp_sec, metric_kind))',
    'CREATE TABLE IF NOT EXISTS ws_sport_records (user_id TEXT NOT NULL, device_mac TEXT NOT NULL, sport_id TEXT NOT NULL, sport_type_code INTEGER NOT NULL, is_auto_detected INTEGER NOT NULL, start_time_sec INTEGER NOT NULL, end_time_sec INTEGER NOT NULL, active_time_sec INTEGER NOT NULL, total_time_sec INTEGER NOT NULL, sports_time_sec INTEGER NOT NULL, steps INTEGER NOT NULL, distance_m INTEGER NOT NULL, calories_kcal REAL NOT NULL, avg_speed_mps REAL NOT NULL, avg_cadence_spm INTEGER NOT NULL, avg_stride_m REAL NOT NULL, avg_heart_rate_bpm INTEGER NOT NULL, max_heart_rate_bpm INTEGER, record_list_json TEXT NOT NULL, pace_list_json TEXT NOT NULL, gps_track_json TEXT, source_vendor TEXT NOT NULL, PRIMARY KEY (user_id, device_mac, start_time_sec, sport_type_code))',
    'CREATE TABLE IF NOT EXISTS ws_ecg_records (user_id TEXT NOT NULL, device_mac TEXT NOT NULL, ecg_id TEXT NOT NULL, timestamp_sec INTEGER NOT NULL, avg_bpm INTEGER NOT NULL, sample_rate_hz INTEGER NOT NULL, duration_sec INTEGER NOT NULL, diagnosis_code INTEGER, samples_uv_blob BLOB NOT NULL, PRIMARY KEY (user_id, device_mac, timestamp_sec))',
    'CREATE TABLE IF NOT EXISTS ws_body_energy_records (user_id TEXT NOT NULL, device_mac TEXT NOT NULL, timestamp_sec INTEGER NOT NULL, energy_score REAL NOT NULL, measure_mode TEXT NOT NULL, PRIMARY KEY (user_id, device_mac, timestamp_sec))',
    'CREATE TABLE IF NOT EXISTS ws_respiratory_rate_records (user_id TEXT NOT NULL, device_mac TEXT NOT NULL, timestamp_sec INTEGER NOT NULL, breaths_per_min INTEGER NOT NULL, high_confidence INTEGER, measure_mode TEXT NOT NULL, PRIMARY KEY (user_id, device_mac, timestamp_sec))',
    'CREATE TABLE IF NOT EXISTS ws_sleep_apnea_records (user_id TEXT NOT NULL, device_mac TEXT NOT NULL, timestamp_sec INTEGER NOT NULL, osa_level INTEGER NOT NULL, ahi REAL, odi REAL, oxygen_drop_count INTEGER, signal_quality INTEGER, PRIMARY KEY (user_id, device_mac, timestamp_sec))',
  ];

  static const List<String> createIndexStatements = [
    'CREATE INDEX IF NOT EXISTS idx_ws_step_user_time ON ws_step_records (user_id, bucket_start_sec)',
    'CREATE INDEX IF NOT EXISTS idx_ws_jw_sleep_points_user_ts ON ws_jw_sleep_points (user_id, device_mac, timestamp_sec)',
    'CREATE INDEX IF NOT EXISTS idx_ws_sleep_user_date ON ws_sleep_sessions (user_id, date_str, sleep_start_sec)',
    'CREATE INDEX IF NOT EXISTS idx_ws_sleep_user_end ON ws_sleep_sessions (user_id, sleep_end_sec)',
    'CREATE INDEX IF NOT EXISTS idx_ws_hr_user_time ON ws_heart_rate_records (user_id, timestamp_sec)',
    'CREATE INDEX IF NOT EXISTS idx_ws_bp_user_time ON ws_blood_pressure_records (user_id, timestamp_sec)',
    'CREATE INDEX IF NOT EXISTS idx_ws_spo2_user_time ON ws_spo2_records (user_id, timestamp_sec)',
    'CREATE INDEX IF NOT EXISTS idx_ws_bg_user_time ON ws_blood_glucose_records (user_id, timestamp_sec)',
    'CREATE INDEX IF NOT EXISTS idx_ws_temp_user_time ON ws_temperature_records (user_id, timestamp_sec)',
    'CREATE INDEX IF NOT EXISTS idx_ws_pressure_user_time ON ws_pressure_records (user_id, timestamp_sec)',
    'CREATE INDEX IF NOT EXISTS idx_ws_hrv_user_time ON ws_hrv_records (user_id, timestamp_sec)',
    'CREATE INDEX IF NOT EXISTS idx_ws_metabolic_user_time ON ws_metabolic_records (user_id, metric_kind, timestamp_sec)',
    'CREATE INDEX IF NOT EXISTS idx_ws_sport_user_start ON ws_sport_records (user_id, start_time_sec)',
    'CREATE INDEX IF NOT EXISTS idx_ws_sport_id ON ws_sport_records (user_id, device_mac, sport_id)',
    'CREATE INDEX IF NOT EXISTS idx_ws_ecg_user_time ON ws_ecg_records (user_id, timestamp_sec)',
    'CREATE INDEX IF NOT EXISTS idx_ws_energy_user_time ON ws_body_energy_records (user_id, timestamp_sec)',
    'CREATE INDEX IF NOT EXISTS idx_ws_resp_user_time ON ws_respiratory_rate_records (user_id, timestamp_sec)',
    'CREATE INDEX IF NOT EXISTS idx_ws_osa_user_time ON ws_sleep_apnea_records (user_id, timestamp_sec)',
  ];
}
