# 本地数据库 Schema（Android (Kotlin)）

> **SDK 版本**：`1.0.3-beta.10` ｜ **目标平台**：Android (Kotlin) ｜ **生成时间**：2026-12-16 16:41:40
> 本文档由 `spec/api/` 契约自动生成，与当前版本 SDK 产物严格对齐。


- **数据库文件名**：`ws_watch.db`
- **Schema 版本**：`1`
- **数据表总数**：`17`

## 表清单

- [`ws_sync_cursors`](#ws_sync_cursors)
- [`ws_step_records`](#ws_step_records)
- [`ws_jw_sleep_points`](#ws_jw_sleep_points)
- [`ws_sleep_sessions`](#ws_sleep_sessions)
- [`ws_heart_rate_records`](#ws_heart_rate_records)
- [`ws_blood_pressure_records`](#ws_blood_pressure_records)
- [`ws_spo2_records`](#ws_spo2_records)
- [`ws_blood_glucose_records`](#ws_blood_glucose_records)
- [`ws_temperature_records`](#ws_temperature_records)
- [`ws_pressure_records`](#ws_pressure_records)
- [`ws_hrv_records`](#ws_hrv_records)
- [`ws_metabolic_records`](#ws_metabolic_records)
- [`ws_sport_records`](#ws_sport_records)
- [`ws_ecg_records`](#ws_ecg_records)
- [`ws_body_energy_records`](#ws_body_energy_records)
- [`ws_respiratory_rate_records`](#ws_respiratory_rate_records)
- [`ws_sleep_apnea_records`](#ws_sleep_apnea_records)

---

### ws_sync_cursors

多协议增量同步游标与检查点持久化表

- **主键**：`(user_id, device_mac, vendor, data_type)`

| 列名 | SQL 类型 | NOT NULL | 说明 |
| :--- | :--- | :---: | :--- |
| `user_id` | `TEXT` | 是 |  |
| `device_mac` | `TEXT` | 是 |  |
| `vendor` | `TEXT` | 是 |  |
| `data_type` | `TEXT` | 是 |  |
| `cursor_json` | `TEXT` | 是 |  |
| `updated_at_ms` | `INTEGER` | 是 |  |

### ws_step_records

分时段步数、距离与热量表

- **主键**：`(user_id, device_mac, bucket_start_sec)`
- **索引**：`idx_ws_step_user_time` (user_id, bucket_start_sec)

| 列名 | SQL 类型 | NOT NULL | 说明 |
| :--- | :--- | :---: | :--- |
| `user_id` | `TEXT` | 是 |  |
| `device_mac` | `TEXT` | 是 |  |
| `bucket_start_sec` | `INTEGER` | 是 |  |
| `bucket_duration_sec` | `INTEGER` | 是 |  |
| `steps` | `INTEGER` | 是 |  |
| `calories_kcal` | `REAL` | 是 |  |
| `distance_m` | `INTEGER` | 是 |  |
| `source_vendor` | `TEXT` | 是 |  |

### ws_jw_sleep_points

SDK 内部表：JW 协议原始离散睡眠状态点持久化表（仅 Android/iOS/Flutter 内置，用于跨多次断续同步去重攒齐点流后重算 ws_sleep_sessions）

- **主键**：`(user_id, device_mac, timestamp_sec)`
- **索引**：`idx_ws_jw_sleep_points_user_ts` (user_id, device_mac, timestamp_sec)

| 列名 | SQL 类型 | NOT NULL | 说明 |
| :--- | :--- | :---: | :--- |
| `user_id` | `TEXT` | 是 |  |
| `device_mac` | `TEXT` | 是 |  |
| `timestamp_sec` | `INTEGER` | 是 |  |
| `mode` | `INTEGER` | 是 |  |

### ws_sleep_sessions

睡眠会话汇总与分期明细表（同一 date_str 下可存多段会话以支持夜间主睡 + 午间小睡）

- **主键**：`(user_id, device_mac, sleep_start_sec)`
- **索引**：`idx_ws_sleep_user_date` (user_id, date_str, sleep_start_sec), `idx_ws_sleep_user_end` (user_id, sleep_end_sec)

| 列名 | SQL 类型 | NOT NULL | 说明 |
| :--- | :--- | :---: | :--- |
| `user_id` | `TEXT` | 是 |  |
| `device_mac` | `TEXT` | 是 |  |
| `date_str` | `TEXT` | 是 |  |
| `sleep_start_sec` | `INTEGER` | 是 |  |
| `sleep_end_sec` | `INTEGER` | 是 |  |
| `total_sleep_min` | `INTEGER` | 是 |  |
| `deep_min` | `INTEGER` | 是 |  |
| `light_min` | `INTEGER` | 是 |  |
| `rem_min` | `INTEGER` | 是 |  |
| `awake_min` | `INTEGER` | 是 |  |
| `awake_count` | `INTEGER` | 是 |  |
| `sleep_quality` | `INTEGER` | 否 |  |
| `sleep_score` | `INTEGER` | 否 |  |
| `sleep_efficiency` | `INTEGER` | 否 |  |
| `is_precision` | `INTEGER` | 是 |  |
| `stages_json` | `TEXT` | 是 |  |
| `source_vendor` | `TEXT` | 是 |  |

### ws_heart_rate_records

心率采样表

- **主键**：`(user_id, device_mac, timestamp_sec)`
- **索引**：`idx_ws_hr_user_time` (user_id, timestamp_sec)

| 列名 | SQL 类型 | NOT NULL | 说明 |
| :--- | :--- | :---: | :--- |
| `user_id` | `TEXT` | 是 |  |
| `device_mac` | `TEXT` | 是 |  |
| `timestamp_sec` | `INTEGER` | 是 |  |
| `bpm` | `INTEGER` | 是 |  |
| `measure_mode` | `TEXT` | 是 |  |

### ws_blood_pressure_records

血压采样表

- **主键**：`(user_id, device_mac, timestamp_sec)`
- **索引**：`idx_ws_bp_user_time` (user_id, timestamp_sec)

| 列名 | SQL 类型 | NOT NULL | 说明 |
| :--- | :--- | :---: | :--- |
| `user_id` | `TEXT` | 是 |  |
| `device_mac` | `TEXT` | 是 |  |
| `timestamp_sec` | `INTEGER` | 是 |  |
| `systolic_mmhg` | `INTEGER` | 是 |  |
| `diastolic_mmhg` | `INTEGER` | 是 |  |
| `pulse_bpm` | `INTEGER` | 否 |  |
| `is_private_calibrated` | `INTEGER` | 是 |  |
| `measure_mode` | `TEXT` | 是 |  |

### ws_spo2_records

血氧采样表

- **主键**：`(user_id, device_mac, timestamp_sec)`
- **索引**：`idx_ws_spo2_user_time` (user_id, timestamp_sec)

| 列名 | SQL 类型 | NOT NULL | 说明 |
| :--- | :--- | :---: | :--- |
| `user_id` | `TEXT` | 是 |  |
| `device_mac` | `TEXT` | 是 |  |
| `timestamp_sec` | `INTEGER` | 是 |  |
| `spo2_percent` | `INTEGER` | 是 |  |
| `apnea_events` | `INTEGER` | 否 |  |
| `measure_mode` | `TEXT` | 是 |  |

### ws_blood_glucose_records

血糖采样表（固定 mmol/L 基准）

- **主键**：`(user_id, device_mac, timestamp_sec)`
- **索引**：`idx_ws_bg_user_time` (user_id, timestamp_sec)

| 列名 | SQL 类型 | NOT NULL | 说明 |
| :--- | :--- | :---: | :--- |
| `user_id` | `TEXT` | 是 |  |
| `device_mac` | `TEXT` | 是 |  |
| `timestamp_sec` | `INTEGER` | 是 |  |
| `glucose_mmol_l` | `REAL` | 是 |  |
| `meal_state` | `TEXT` | 是 |  |
| `is_calibrated` | `INTEGER` | 是 |  |
| `measure_mode` | `TEXT` | 是 |  |

### ws_temperature_records

体温采样表（固定 °C 基准）

- **主键**：`(user_id, device_mac, timestamp_sec)`
- **索引**：`idx_ws_temp_user_time` (user_id, timestamp_sec)

| 列名 | SQL 类型 | NOT NULL | 说明 |
| :--- | :--- | :---: | :--- |
| `user_id` | `TEXT` | 是 |  |
| `device_mac` | `TEXT` | 是 |  |
| `timestamp_sec` | `INTEGER` | 是 |  |
| `body_celsius` | `REAL` | 是 |  |
| `skin_celsius` | `REAL` | 否 |  |
| `measure_mode` | `TEXT` | 是 |  |

### ws_pressure_records

精神压力指数表

- **主键**：`(user_id, device_mac, timestamp_sec)`
- **索引**：`idx_ws_pressure_user_time` (user_id, timestamp_sec)

| 列名 | SQL 类型 | NOT NULL | 说明 |
| :--- | :--- | :---: | :--- |
| `user_id` | `TEXT` | 是 |  |
| `device_mac` | `TEXT` | 是 |  |
| `timestamp_sec` | `INTEGER` | 是 |  |
| `stress_score` | `INTEGER` | 是 |  |
| `measure_mode` | `TEXT` | 是 |  |

### ws_hrv_records

心率变异性 HRV 表

- **主键**：`(user_id, device_mac, timestamp_sec)`
- **索引**：`idx_ws_hrv_user_time` (user_id, timestamp_sec)

| 列名 | SQL 类型 | NOT NULL | 说明 |
| :--- | :--- | :---: | :--- |
| `user_id` | `TEXT` | 是 |  |
| `device_mac` | `TEXT` | 是 |  |
| `timestamp_sec` | `INTEGER` | 是 |  |
| `rmssd_ms` | `INTEGER` | 是 |  |
| `hrv_score` | `INTEGER` | 否 |  |
| `measure_mode` | `TEXT` | 是 |  |

### ws_metabolic_records

尿酸与血脂代谢指标表

- **主键**：`(user_id, device_mac, timestamp_sec, metric_kind)`
- **索引**：`idx_ws_metabolic_user_time` (user_id, metric_kind, timestamp_sec)

| 列名 | SQL 类型 | NOT NULL | 说明 |
| :--- | :--- | :---: | :--- |
| `user_id` | `TEXT` | 是 |  |
| `device_mac` | `TEXT` | 是 |  |
| `timestamp_sec` | `INTEGER` | 是 |  |
| `metric_kind` | `TEXT` | 是 |  |
| `uric_acid_umol_l` | `INTEGER` | 否 |  |
| `total_cholesterol_mmol_l` | `REAL` | 否 |  |
| `triglycerides_mmol_l` | `REAL` | 否 |  |
| `hdl_mmol_l` | `REAL` | 否 |  |
| `ldl_mmol_l` | `REAL` | 否 |  |
| `is_calibrated` | `INTEGER` | 是 |  |
| `measure_mode` | `TEXT` | 是 |  |

### ws_sport_records

设备运动锻炼汇总与轨迹明细表（严格对齐 CSSportInfo，sport_type 存 1..221 整型编码）

- **主键**：`(user_id, device_mac, start_time_sec, sport_type_code)`
- **索引**：`idx_ws_sport_user_start` (user_id, start_time_sec), `idx_ws_sport_id` (user_id, device_mac, sport_id)

| 列名 | SQL 类型 | NOT NULL | 说明 |
| :--- | :--- | :---: | :--- |
| `user_id` | `TEXT` | 是 |  |
| `device_mac` | `TEXT` | 是 |  |
| `sport_id` | `TEXT` | 是 |  |
| `sport_type_code` | `INTEGER` | 是 |  |
| `is_auto_detected` | `INTEGER` | 是 |  |
| `start_time_sec` | `INTEGER` | 是 |  |
| `end_time_sec` | `INTEGER` | 是 |  |
| `active_time_sec` | `INTEGER` | 是 |  |
| `total_time_sec` | `INTEGER` | 是 |  |
| `sports_time_sec` | `INTEGER` | 是 |  |
| `steps` | `INTEGER` | 是 |  |
| `distance_m` | `INTEGER` | 是 |  |
| `calories_kcal` | `REAL` | 是 |  |
| `avg_speed_mps` | `REAL` | 是 |  |
| `avg_cadence_spm` | `INTEGER` | 是 |  |
| `avg_stride_m` | `REAL` | 是 |  |
| `avg_heart_rate_bpm` | `INTEGER` | 是 |  |
| `max_heart_rate_bpm` | `INTEGER` | 否 |  |
| `record_list_json` | `TEXT` | 是 |  |
| `pace_list_json` | `TEXT` | 是 |  |
| `gps_track_json` | `TEXT` | 否 |  |
| `source_vendor` | `TEXT` | 是 |  |

### ws_ecg_records

离线 ECG 摘要与微伏波形表

- **主键**：`(user_id, device_mac, timestamp_sec)`
- **索引**：`idx_ws_ecg_user_time` (user_id, timestamp_sec)

| 列名 | SQL 类型 | NOT NULL | 说明 |
| :--- | :--- | :---: | :--- |
| `user_id` | `TEXT` | 是 |  |
| `device_mac` | `TEXT` | 是 |  |
| `ecg_id` | `TEXT` | 是 |  |
| `timestamp_sec` | `INTEGER` | 是 |  |
| `avg_bpm` | `INTEGER` | 是 |  |
| `sample_rate_hz` | `INTEGER` | 是 |  |
| `duration_sec` | `INTEGER` | 是 |  |
| `diagnosis_code` | `INTEGER` | 否 |  |
| `samples_uv_blob` | `BLOB` | 是 |  |

### ws_body_energy_records

身体电量 / 体力恢复度记录表 (0..100)

- **主键**：`(user_id, device_mac, timestamp_sec)`
- **索引**：`idx_ws_energy_user_time` (user_id, timestamp_sec)

| 列名 | SQL 类型 | NOT NULL | 说明 |
| :--- | :--- | :---: | :--- |
| `user_id` | `TEXT` | 是 |  |
| `device_mac` | `TEXT` | 是 |  |
| `timestamp_sec` | `INTEGER` | 是 |  |
| `energy_score` | `REAL` | 是 |  |
| `measure_mode` | `TEXT` | 是 |  |

### ws_respiratory_rate_records

静息呼吸频率采样表

- **主键**：`(user_id, device_mac, timestamp_sec)`
- **索引**：`idx_ws_resp_user_time` (user_id, timestamp_sec)

| 列名 | SQL 类型 | NOT NULL | 说明 |
| :--- | :--- | :---: | :--- |
| `user_id` | `TEXT` | 是 |  |
| `device_mac` | `TEXT` | 是 |  |
| `timestamp_sec` | `INTEGER` | 是 |  |
| `breaths_per_min` | `INTEGER` | 是 |  |
| `high_confidence` | `INTEGER` | 否 |  |
| `measure_mode` | `TEXT` | 是 |  |

### ws_sleep_apnea_records

OSA 睡眠呼吸暂停风险评估表

- **主键**：`(user_id, device_mac, timestamp_sec)`
- **索引**：`idx_ws_osa_user_time` (user_id, timestamp_sec)

| 列名 | SQL 类型 | NOT NULL | 说明 |
| :--- | :--- | :---: | :--- |
| `user_id` | `TEXT` | 是 |  |
| `device_mac` | `TEXT` | 是 |  |
| `timestamp_sec` | `INTEGER` | 是 |  |
| `osa_level` | `INTEGER` | 是 |  |
| `ahi` | `REAL` | 否 |  |
| `odi` | `REAL` | 否 |  |
| `oxygen_drop_count` | `INTEGER` | 否 |  |
| `signal_quality` | `INTEGER` | 否 |  |
