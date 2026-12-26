#ifndef WS_DOMAINS_H
#define WS_DOMAINS_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include "ws/generated/ws_enums.h"
#include "ws/generated/ws_api_manifest.h"

#ifdef __cplusplus
extern "C" {
#endif

#ifndef WS_SDK_H
typedef struct ws_client ws_client_t;
typedef struct ws_session ws_session_t;
typedef struct ws_dnd_config ws_dnd_config_t;
typedef struct ws_capabilities ws_capabilities_t;
typedef struct ws_health_bundle ws_health_bundle_t;
typedef struct ws_sleep_point ws_sleep_point_t;
typedef struct ws_sleep_session ws_sleep_session_t;
typedef bool (*ws_health_commit_fn)(void *user_ctx, const ws_health_bundle_t *bundle);
#endif

/* ==================== Unified Domain Models ==================== */

typedef struct ws_display_format {
    bool is_24_hour;
} ws_display_format_t;

typedef struct ws_units_config {
    bool is_imperial;
    bool is_fahrenheit;
} ws_units_config_t;

typedef struct ws_user_profile {
    uint8_t gender;      /* 0=male, 1=female */
    uint8_t age;
    uint16_t height_cm;
    float weight_kg;
    uint8_t step_length_cm;
} ws_user_profile_t;

typedef struct ws_goals_config {
    uint32_t step_goal;
    uint32_t calorie_goal_kcal;
    uint32_t distance_goal_m;
    uint32_t sleep_goal_min;
} ws_goals_config_t;

typedef struct ws_female_health_config {
    bool enabled;
    uint8_t cycle_days;
    uint8_t menstrual_days;
    uint16_t last_year;
    uint8_t last_month;
    uint8_t last_day;
} ws_female_health_config_t;

typedef struct ws_raise_to_wake_config {
    bool enabled;
    uint8_t start_hour;
    uint8_t start_minute;
    uint8_t end_hour;
    uint8_t end_minute;
} ws_raise_to_wake_config_t;

typedef struct ws_interval_reminder_config {
    uint8_t type; /* 0=sedentary, 1=drinkWater */
    bool enabled;
    uint16_t interval_minutes;
    uint8_t start_hour;
    uint8_t start_minute;
    uint8_t end_hour;
    uint8_t end_minute;
} ws_interval_reminder_config_t;

typedef struct ws_alarm {
    uint8_t id;
    bool enabled;
    uint8_t hour;
    uint8_t minute;
    uint8_t repeat_mask;
    char label[32];
} ws_alarm_t;

typedef struct ws_contact {
    char name[48];
    char phone[32];
} ws_contact_t;

typedef struct ws_activation_info {
    bool activated;
    char serial[64];
} ws_activation_info_t;

typedef struct ws_algorithm_license {
    bool valid;
    char license_id[64];
} ws_algorithm_license_t;

typedef struct ws_auto_measure_config {
    bool enabled;
    uint16_t interval_minutes;
    uint8_t start_hour;
    uint8_t start_minute;
    uint8_t end_hour;
    uint8_t end_minute;
} ws_auto_measure_config_t;

typedef struct ws_all_auto_measures {
    ws_auto_measure_config_t heart_rate;
    ws_auto_measure_config_t spo2;
    ws_auto_measure_config_t blood_pressure;
    ws_auto_measure_config_t temperature;
    ws_auto_measure_config_t pressure;
    ws_auto_measure_config_t hrv;
    ws_auto_measure_config_t blood_glucose;
    ws_auto_measure_config_t uric_acid;
    ws_auto_measure_config_t blood_fat;
} ws_all_auto_measures_t;

typedef struct ws_metric_alert_config {
    bool enabled;
    float upper_limit;
    float lower_limit;
} ws_metric_alert_config_t;

typedef struct ws_calibration_config {
    uint8_t metric_type;
    bool enabled;
    float ref_value_1;
    float ref_value_2;
} ws_calibration_config_t;

typedef struct ws_measure_status {
    bool active;
    uint8_t metric_type;
    int32_t latest_value;
} ws_measure_status_t;

typedef struct ws_sport_state {
    ws_sport_run_state_t run_state;
    int32_t sport_code;
    uint32_t duration_sec;
    uint32_t steps;
    float calories_kcal;
    uint32_t distance_m;
    uint8_t heart_rate;
} ws_sport_state_t;

typedef struct ws_phone_gps_point {
    double latitude;
    double longitude;
    float speed_mps;
    uint32_t distance_m;
} ws_phone_gps_point_t;

typedef struct ws_notification_config {
    uint32_t channel_mask;
    bool call_enabled;
    bool sms_enabled;
} ws_notification_config_t;

typedef struct ws_message_push {
    uint8_t channel;
    char title[64];
    char body[256];
} ws_message_push_t;

typedef struct ws_music_state {
    bool playing;
    char title[64];
    char artist[64];
    uint8_t volume;
} ws_music_state_t;

typedef struct ws_weather_info {
    int8_t temp_c;
    int8_t min_temp_c;
    int8_t max_temp_c;
    uint8_t condition_code;
    char city[48];
} ws_weather_info_t;

typedef struct ws_touch_remote_config {
    bool enabled;
    uint8_t mode; /* 0=off, 1=camera, 2=music, 3=video/short */
} ws_touch_remote_config_t;

typedef struct ws_today_summary {
    uint32_t steps;
    uint32_t calories_cal;
    uint32_t distance_m;
    uint8_t latest_hr;
} ws_today_summary_t;

typedef struct ws_audio_recording_status {
    ws_recording_state_t state;
    uint32_t duration_sec;
    char current_file[64];
} ws_audio_recording_status_t;

typedef struct ws_audio_recording_config {
    ws_audio_format_t format;
    uint32_t sample_rate_hz;
    bool auto_gain;
} ws_audio_recording_config_t;

typedef struct ws_audio_storage_info {
    uint32_t total_kb;
    uint32_t free_kb;
    uint32_t file_count;
} ws_audio_storage_info_t;

typedef struct ws_audio_file_entry {
    char file_id[64];
    uint32_t size_bytes;
    int64_t created_at_sec;
} ws_audio_file_entry_t;

typedef struct ws_watch_face_state {
    uint16_t current_id;
    uint16_t max_built_in;
    bool supports_custom;
} ws_watch_face_state_t;

typedef struct ws_broadcast_result {
    size_t targeted;
    size_t succeeded;
    size_t skipped;
    size_t failed;
} ws_broadcast_result_t;

typedef struct ws_history_query {
    int64_t start_sec;
    int64_t end_sec;
    size_t limit;
} ws_history_query_t;

/* ==================== WSBleClient (missing 5 of 9) ==================== */
ws_session_t *ws_client_get_session(ws_client_t *client, const char *endpoint_id);
size_t ws_client_get_sessions_by_device_type(ws_client_t *client, ws_device_type_t device_type, ws_session_t **out_sessions, size_t max_out);
int ws_client_close_all_sessions(ws_client_t *client);
int ws_client_dispose(ws_client_t *client);

/* ==================== WSBroadcastCoordinator (8 methods) ==================== */
int ws_broadcast_sync_time(ws_client_t *client, int64_t epoch_sec, ws_broadcast_result_t *out);
int ws_broadcast_set_user_profile(ws_client_t *client, const ws_user_profile_t *profile, ws_broadcast_result_t *out);
int ws_broadcast_set_display_format(ws_client_t *client, const ws_display_format_t *fmt, ws_broadcast_result_t *out);
int ws_broadcast_set_units(ws_client_t *client, const ws_units_config_t *units, ws_broadcast_result_t *out);
int ws_broadcast_push_incoming_call(ws_client_t *client, const char *caller_name, const char *phone_number, ws_broadcast_result_t *out);
int ws_broadcast_update_call_state(ws_client_t *client, uint8_t call_state, ws_broadcast_result_t *out);
int ws_broadcast_push_message(ws_client_t *client, const ws_message_push_t *msg, ws_broadcast_result_t *out);
int ws_broadcast_push_weather(ws_client_t *client, const ws_weather_info_t *weather, ws_broadcast_result_t *out);

/* ==================== WSHistoryRepository (16 methods; explicit FEATURE_NOT_SUPPORTED on C) ==================== */
int ws_history_query_steps(ws_client_t *client, const char *mac, const ws_history_query_t *q, void *out_buf, size_t max_items, size_t *out_count);
int ws_history_query_sleeps(ws_client_t *client, const char *mac, const ws_history_query_t *q, void *out_buf, size_t max_items, size_t *out_count);
int ws_history_query_heart_rates(ws_client_t *client, const char *mac, const ws_history_query_t *q, void *out_buf, size_t max_items, size_t *out_count);
int ws_history_query_blood_pressures(ws_client_t *client, const char *mac, const ws_history_query_t *q, void *out_buf, size_t max_items, size_t *out_count);
int ws_history_query_sp_o2s(ws_client_t *client, const char *mac, const ws_history_query_t *q, void *out_buf, size_t max_items, size_t *out_count);
int ws_history_query_blood_glucoses(ws_client_t *client, const char *mac, const ws_history_query_t *q, void *out_buf, size_t max_items, size_t *out_count);
int ws_history_query_temperatures(ws_client_t *client, const char *mac, const ws_history_query_t *q, void *out_buf, size_t max_items, size_t *out_count);
int ws_history_query_pressures(ws_client_t *client, const char *mac, const ws_history_query_t *q, void *out_buf, size_t max_items, size_t *out_count);
int ws_history_query_hrvs(ws_client_t *client, const char *mac, const ws_history_query_t *q, void *out_buf, size_t max_items, size_t *out_count);
int ws_history_query_metabolics(ws_client_t *client, const char *mac, const ws_history_query_t *q, void *out_buf, size_t max_items, size_t *out_count);
int ws_history_query_sports(ws_client_t *client, const char *mac, const ws_history_query_t *q, void *out_buf, size_t max_items, size_t *out_count);
int ws_history_query_ecgs(ws_client_t *client, const char *mac, const ws_history_query_t *q, void *out_buf, size_t max_items, size_t *out_count);
int ws_history_query_body_energies(ws_client_t *client, const char *mac, const ws_history_query_t *q, void *out_buf, size_t max_items, size_t *out_count);
int ws_history_query_respiratory_rates(ws_client_t *client, const char *mac, const ws_history_query_t *q, void *out_buf, size_t max_items, size_t *out_count);
int ws_history_query_sleep_apneas(ws_client_t *client, const char *mac, const ws_history_query_t *q, void *out_buf, size_t max_items, size_t *out_count);
int ws_history_delete_scope_data(ws_client_t *client, const char *mac);

/* ==================== WSSession (missing 10 of 15) ==================== */
int ws_session_cancel_connect(ws_session_t *session);
int ws_session_authenticate(ws_session_t *session, const char *user_id, const char *password);
int ws_session_force_bind(ws_session_t *session, const char *user_id);
int ws_session_unbind(ws_session_t *session, bool confirmed);
int ws_session_factory_reset(ws_session_t *session, bool confirmed);
int ws_session_override_capabilities(ws_session_t *session, const ws_capabilities_t *caps);
int ws_session_shutdown(ws_session_t *session, bool confirmed);
int ws_session_reboot(ws_session_t *session, bool confirmed);
int ws_session_clear_data(ws_session_t *session, bool confirmed);
int ws_session_read_rssi(ws_session_t *session, int32_t *out_rssi);

/* ==================== WSSettingsModule (46 methods) ==================== */
int ws_settings_sync_time(ws_session_t *s, int64_t epoch_sec);
int ws_settings_read_language(ws_session_t *s, ws_language_t *out_lang);
int ws_settings_set_language(ws_session_t *s, ws_language_t lang);
int ws_settings_read_supported_languages(ws_session_t *s, ws_language_t *out_langs, size_t max_n, size_t *out_count);
int ws_settings_read_display_format(ws_session_t *s, ws_display_format_t *out_fmt);
int ws_settings_set_display_format(ws_session_t *s, const ws_display_format_t *fmt);
int ws_settings_read_units(ws_session_t *s, ws_units_config_t *out_units);
int ws_settings_set_units(ws_session_t *s, const ws_units_config_t *units);
int ws_settings_set_user_profile(ws_session_t *s, const ws_user_profile_t *profile);
int ws_settings_read_goals(ws_session_t *s, ws_goals_config_t *out_goals);
int ws_settings_set_goals(ws_session_t *s, const ws_goals_config_t *goals);
int ws_settings_read_female_health(ws_session_t *s, ws_female_health_config_t *out_cfg);
int ws_settings_set_female_health(ws_session_t *s, const ws_female_health_config_t *cfg);
int ws_settings_read_brightness(ws_session_t *s, uint8_t *out_level);
int ws_settings_set_brightness(ws_session_t *s, uint8_t level);
int ws_settings_read_screen_duration(ws_session_t *s, uint8_t *out_seconds);
int ws_settings_set_screen_duration(ws_session_t *s, uint8_t seconds);
int ws_settings_read_raise_to_wake(ws_session_t *s, ws_raise_to_wake_config_t *out_cfg);
int ws_settings_set_raise_to_wake(ws_session_t *s, const ws_raise_to_wake_config_t *cfg);
int ws_settings_read_do_not_disturb(ws_session_t *s, ws_dnd_config_t *out_cfg);
int ws_settings_set_do_not_disturb(ws_session_t *s, const ws_dnd_config_t *cfg);
int ws_settings_read_wearing_wrist(ws_session_t *s, uint8_t *out_wrist);
int ws_settings_set_wearing_wrist(ws_session_t *s, uint8_t wrist);
int ws_settings_read_power_saving(ws_session_t *s, bool *out_enabled);
int ws_settings_set_power_saving(ws_session_t *s, bool enabled);
int ws_settings_read_interval_reminder(ws_session_t *s, uint8_t reminder_type, ws_interval_reminder_config_t *out_cfg);
int ws_settings_set_interval_reminder(ws_session_t *s, const ws_interval_reminder_config_t *cfg);
int ws_settings_read_alarms(ws_session_t *s, ws_alarm_t *out_alarms, size_t max_n, size_t *out_count);
int ws_settings_add_alarm(ws_session_t *s, const ws_alarm_t *alarm);
int ws_settings_modify_alarm(ws_session_t *s, const ws_alarm_t *alarm);
int ws_settings_delete_alarm(ws_session_t *s, uint8_t alarm_id);
int ws_settings_clear_alarms(ws_session_t *s);
int ws_settings_read_contacts(ws_session_t *s, ws_contact_t *out_contacts, size_t max_n, size_t *out_count);
int ws_settings_sync_contacts(ws_session_t *s, const ws_contact_t *contacts, size_t count);
int ws_settings_read_sos_contacts(ws_session_t *s, ws_contact_t *out_contacts, size_t max_n, size_t *out_count);
int ws_settings_set_sos_contacts(ws_session_t *s, const ws_contact_t *contacts, size_t count);
int ws_settings_clear_contacts(ws_session_t *s);
int ws_settings_set_device_name(ws_session_t *s, const char *name);
int ws_settings_read_vibration_level(ws_session_t *s, uint8_t *out_level);
int ws_settings_set_vibration_level(ws_session_t *s, uint8_t level);
int ws_settings_read_indicator_light(ws_session_t *s, bool *out_enabled);
int ws_settings_set_indicator_light(ws_session_t *s, bool enabled);
int ws_settings_read_activation_info(ws_session_t *s, ws_activation_info_t *out_info);
int ws_settings_activate_device(ws_session_t *s, const char *code);
int ws_settings_read_algorithm_license(ws_session_t *s, ws_algorithm_license_t *out_lic);
int ws_settings_write_algorithm_license_key(ws_session_t *s, const uint8_t *key, size_t key_len);

/* ==================== WSMeasureModule (45 methods) ==================== */
int ws_measure_start_heart_rate_measure(ws_session_t *s);
int ws_measure_stop_heart_rate_measure(ws_session_t *s);
int ws_measure_start_sp_o2_measure(ws_session_t *s);
int ws_measure_stop_sp_o2_measure(ws_session_t *s);
int ws_measure_start_blood_pressure_measure(ws_session_t *s);
int ws_measure_stop_blood_pressure_measure(ws_session_t *s);
int ws_measure_start_temperature_measure(ws_session_t *s);
int ws_measure_stop_temperature_measure(ws_session_t *s);
int ws_measure_start_pressure_measure(ws_session_t *s);
int ws_measure_stop_pressure_measure(ws_session_t *s);
int ws_measure_start_hrv_measure(ws_session_t *s);
int ws_measure_stop_hrv_measure(ws_session_t *s);
int ws_measure_start_blood_glucose_measure(ws_session_t *s);
int ws_measure_stop_blood_glucose_measure(ws_session_t *s);
int ws_measure_set_continuous_heart_rate(ws_session_t *s, bool enabled, uint16_t interval_minutes);
int ws_measure_query_measure_status(ws_session_t *s, ws_measure_status_t *out_status);
int ws_measure_read_all_auto_measures(ws_session_t *s, ws_all_auto_measures_t *out_all);
int ws_measure_read_heart_rate_auto_measure(ws_session_t *s, ws_auto_measure_config_t *out_cfg);
int ws_measure_set_heart_rate_auto_measure(ws_session_t *s, const ws_auto_measure_config_t *cfg);
int ws_measure_read_sp_o2_auto_measure(ws_session_t *s, ws_auto_measure_config_t *out_cfg);
int ws_measure_set_sp_o2_auto_measure(ws_session_t *s, const ws_auto_measure_config_t *cfg);
int ws_measure_read_blood_pressure_auto_measure(ws_session_t *s, ws_auto_measure_config_t *out_cfg);
int ws_measure_set_blood_pressure_auto_measure(ws_session_t *s, const ws_auto_measure_config_t *cfg);
int ws_measure_read_temperature_auto_measure(ws_session_t *s, ws_auto_measure_config_t *out_cfg);
int ws_measure_set_temperature_auto_measure(ws_session_t *s, const ws_auto_measure_config_t *cfg);
int ws_measure_read_pressure_auto_measure(ws_session_t *s, ws_auto_measure_config_t *out_cfg);
int ws_measure_set_pressure_auto_measure(ws_session_t *s, const ws_auto_measure_config_t *cfg);
int ws_measure_read_hrv_auto_measure(ws_session_t *s, ws_auto_measure_config_t *out_cfg);
int ws_measure_set_hrv_auto_measure(ws_session_t *s, const ws_auto_measure_config_t *cfg);
int ws_measure_read_blood_glucose_auto_measure(ws_session_t *s, ws_auto_measure_config_t *out_cfg);
int ws_measure_set_blood_glucose_auto_measure(ws_session_t *s, const ws_auto_measure_config_t *cfg);
int ws_measure_read_uric_acid_auto_measure(ws_session_t *s, ws_auto_measure_config_t *out_cfg);
int ws_measure_set_uric_acid_auto_measure(ws_session_t *s, const ws_auto_measure_config_t *cfg);
int ws_measure_read_blood_fat_auto_measure(ws_session_t *s, ws_auto_measure_config_t *out_cfg);
int ws_measure_set_blood_fat_auto_measure(ws_session_t *s, const ws_auto_measure_config_t *cfg);
int ws_measure_read_heart_rate_alert(ws_session_t *s, ws_metric_alert_config_t *out_cfg);
int ws_measure_set_heart_rate_alert(ws_session_t *s, const ws_metric_alert_config_t *cfg);
int ws_measure_read_sp_o2_alert(ws_session_t *s, ws_metric_alert_config_t *out_cfg);
int ws_measure_set_sp_o2_alert(ws_session_t *s, const ws_metric_alert_config_t *cfg);
int ws_measure_read_temperature_alert(ws_session_t *s, ws_metric_alert_config_t *out_cfg);
int ws_measure_set_temperature_alert(ws_session_t *s, const ws_metric_alert_config_t *cfg);
int ws_measure_read_blood_pressure_alert(ws_session_t *s, ws_metric_alert_config_t *out_cfg);
int ws_measure_set_blood_pressure_alert(ws_session_t *s, const ws_metric_alert_config_t *cfg);
int ws_measure_read_calibration(ws_session_t *s, uint8_t metric_type, ws_calibration_config_t *out_cfg);
int ws_measure_set_calibration(ws_session_t *s, const ws_calibration_config_t *cfg);

/* ==================== WSSportModule (8 methods) ==================== */
int ws_sport_read_supported_sports(ws_session_t *s, int32_t *out_codes, size_t max_n, size_t *out_count);
int ws_sport_query_sport_state(ws_session_t *s, ws_sport_state_t *out_state);
int ws_sport_start_sport(ws_session_t *s, int32_t sport_code);
int ws_sport_pause_sport(ws_session_t *s);
int ws_sport_resume_sport(ws_session_t *s);
int ws_sport_stop_sport(ws_session_t *s);
int ws_sport_set_realtime_subscribed(ws_session_t *s, bool subscribed);
int ws_sport_push_phone_gps(ws_session_t *s, const ws_phone_gps_point_t *point);

/* ==================== WSInteractModule (16 methods) ==================== */
int ws_interact_read_supported_message_channels(ws_session_t *s, uint32_t *out_mask);
int ws_interact_read_notification_config(ws_session_t *s, ws_notification_config_t *out_cfg);
int ws_interact_set_notification_config(ws_session_t *s, const ws_notification_config_t *cfg);
int ws_interact_push_incoming_call(ws_session_t *s, const char *caller_name, const char *phone_number);
int ws_interact_update_call_state(ws_session_t *s, uint8_t call_state);
int ws_interact_push_message(ws_session_t *s, const ws_message_push_t *msg);
int ws_interact_delete_message(ws_session_t *s, uint32_t message_id);
int ws_interact_clear_messages(ws_session_t *s);
int ws_interact_find_device(ws_session_t *s, bool start);
int ws_interact_ack_find_phone_stopped(ws_session_t *s);
int ws_interact_set_camera_mode(ws_session_t *s, bool enter);
int ws_interact_update_music_state(ws_session_t *s, const ws_music_state_t *state);
int ws_interact_push_weather(ws_session_t *s, const ws_weather_info_t *weather);
int ws_interact_clear_weather(ws_session_t *s);
int ws_interact_read_touch_remote_control(ws_session_t *s, ws_touch_remote_config_t *out_cfg);
int ws_interact_set_touch_remote_control(ws_session_t *s, const ws_touch_remote_config_t *cfg);

/* ==================== WSDataModule (8 methods) ==================== */
int ws_data_query_today_summary(ws_session_t *s, ws_today_summary_t *out_summary);
int ws_data_sync_health_data(ws_session_t *s, ws_health_commit_fn commit_cb, void *commit_ctx, ws_health_bundle_t *out_summary);
int ws_data_reset_sync_cursor(ws_session_t *s);
int ws_data_fetch_sport_detail(ws_session_t *s, uint32_t sport_id, ws_sport_state_t *out_detail);
int ws_data_fetch_ecg_records(ws_session_t *s, uint8_t *out_buf, size_t max_len, size_t *out_len);
int ws_data_fetch_ecg_waveform(ws_session_t *s, uint32_t record_id, uint8_t *out_buf, size_t max_len, size_t *out_len);
int ws_data_query_local_history(ws_session_t *s, const ws_history_query_t *q, void *out_buf, size_t max_n, size_t *out_count);
int ws_data_push_sleep_summary(ws_session_t *s, const ws_sleep_session_t *summary);

/* ==================== WSAudioModule (17 methods; CM Ring only) ==================== */
int ws_audio_read_recording_status(ws_session_t *s, ws_audio_recording_status_t *out_status);
int ws_audio_read_recording_config(ws_session_t *s, ws_audio_recording_config_t *out_cfg);
int ws_audio_set_recording_config(ws_session_t *s, const ws_audio_recording_config_t *cfg);
int ws_audio_start_recording(ws_session_t *s);
int ws_audio_pause_recording(ws_session_t *s);
int ws_audio_stop_recording(ws_session_t *s);
int ws_audio_read_realtime_stream_enabled(ws_session_t *s, bool *out_enabled);
int ws_audio_set_realtime_stream_enabled(ws_session_t *s, bool enabled);
int ws_audio_read_storage_info(ws_session_t *s, ws_audio_storage_info_t *out_info);
int ws_audio_list_audio_files(ws_session_t *s, ws_audio_file_entry_t *out_files, size_t max_n, size_t *out_count);
int ws_audio_download_audio_file(ws_session_t *s, const char *file_id, uint8_t *out_buf, size_t max_len, size_t *out_len);
int ws_audio_cancel_download(ws_session_t *s);
int ws_audio_delete_audio_file(ws_session_t *s, const char *file_id);
int ws_audio_clear_audio_files(ws_session_t *s);
int ws_audio_read_realtime_translation_config(ws_session_t *s, uint8_t *out_src_lang, uint8_t *out_dst_lang);
int ws_audio_set_realtime_translation_enabled(ws_session_t *s, bool enabled, uint8_t src_lang, uint8_t dst_lang);
int ws_audio_push_translation_payload(ws_session_t *s, const uint8_t *utf8_bytes, size_t len);

/* ==================== WSWatchFaceModule (3 methods) & WSOtaModule (2 methods) ==================== */
int ws_watch_face_read_watch_face_state(ws_session_t *s, ws_watch_face_state_t *out_state);
int ws_watch_face_set_built_in_watch_face(ws_session_t *s, uint16_t watch_face_id);
int ws_watch_face_push_custom_watch_face(ws_session_t *s, const uint8_t *data, size_t len);
int ws_ota_start_ota(ws_session_t *s, const uint8_t *firmware, size_t len);
int ws_ota_abort_ota(ws_session_t *s);

/* ==================== WSSleepCalculator (1 method) ==================== */
size_t ws_sleep_calculator_aggregate_points(
    const ws_sleep_point_t *points,
    size_t point_count,
    ws_sleep_session_t *out_sessions,
    size_t max_sessions
);

#ifdef __cplusplus
}
#endif

#endif /* WS_DOMAINS_H */
