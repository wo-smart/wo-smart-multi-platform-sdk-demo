#ifndef WS_SDK_H
#define WS_SDK_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#include "ws/generated/ws_version.h"
#include "ws/generated/ws_enums.h"
#include "ws/ws_transport.h"

#ifdef __cplusplus
extern "C" {
#endif

/* ==================== Core Client & Session Config ==================== */

typedef struct ws_client_config {
    int32_t max_connected_devices;
    int32_t max_concurrent_bulk_tasks;
    bool enable_simulation;
    ws_log_level_t log_level;
} ws_client_config_t;

typedef struct ws_connect_options {
    char user_id[64];
    char password[32];
    ws_vendor_t vendor;
    bool has_vendor;
    ws_device_type_t device_type;
    bool has_device_type;
    char name_hint[WS_MAX_NAME_LEN];
    char mac_hint[24];
    uint32_t timeout_ms;
    bool auto_reconnect;
} ws_connect_options_t;

/* ==================== Standard Domain Models ==================== */

typedef struct ws_scan_device {
    char endpoint_id[WS_MAX_ID_LEN];
    char mac[24];
    char name[WS_MAX_NAME_LEN];
    int32_t rssi;
    ws_vendor_t vendor;
    ws_device_type_t device_type;
    char variant[16]; /* "jw" | "cv" | "cm-watch" | "cm-ring" */
    bool is_system_paired;
} ws_scan_device_t;

typedef struct ws_device_info {
    char name[WS_MAX_NAME_LEN];
    char mac[24];
    ws_vendor_t vendor;
    ws_device_type_t device_type;
    char firmware_version[64];
    char hardware_version[64];
    char model_id[64];
} ws_device_info_t;

typedef struct ws_battery_info {
    int32_t percentage;
    ws_charging_state_t charging_state;
} ws_battery_info_t;

typedef struct ws_capabilities {
    bool heart_rate;
    bool spo2;
    bool sleep;
    bool sport;
    bool do_not_disturb;
    bool audio;
    bool control_device_sport;
} ws_capabilities_t;

typedef struct ws_dnd_config {
    bool enabled;
    uint8_t start_hour;
    uint8_t start_minute;
    uint8_t end_hour;
    uint8_t end_minute;
} ws_dnd_config_t;

/* ==================== Health Sync Models (No Built-in DB) ==================== */

typedef struct ws_step_record {
    int64_t timestamp_sec;
    uint32_t steps;
    uint32_t calories_cal;
    uint32_t distance_m;
} ws_step_record_t;

typedef struct ws_hr_record {
    int64_t timestamp_sec;
    uint8_t bpm;
} ws_hr_record_t;

typedef struct ws_spo2_record {
    int64_t timestamp_sec;
    uint8_t spo2;
} ws_spo2_record_t;

typedef struct ws_sleep_point {
    int64_t timestamp_sec;
    ws_sleep_stage_type_t stage;
} ws_sleep_point_t;

typedef struct ws_sleep_session {
    int64_t start_time_sec;
    int64_t end_time_sec;
    uint32_t total_sleep_minutes;
    uint32_t deep_minutes;
    uint32_t light_minutes;
    uint32_t rem_minutes;
    uint32_t awake_minutes;
} ws_sleep_session_t;

typedef struct ws_health_bundle {
    ws_vendor_t vendor;
    uint32_t total_steps;
    uint8_t last_hr;
    const ws_step_record_t *steps;
    size_t step_count;
    const ws_hr_record_t *heart_rates;
    size_t heart_rate_count;
    const ws_spo2_record_t *spo2_records;
    size_t spo2_count;
    const ws_sleep_point_t *sleep_points;   /* JW raw points (no SQLite on C) */
    size_t sleep_point_count;
    const ws_sleep_session_t *sleeps;       /* CM / CV aggregated sessions */
    size_t sleep_count;
} ws_health_bundle_t;

/* Return true to confirm durable persistence; for JW, 05-0E syncEnd is ONLY sent when this returns true. */
typedef bool (*ws_health_commit_fn)(void *user_ctx, const ws_health_bundle_t *bundle);

/* ==================== Opaque Handles & Callbacks ==================== */

typedef struct ws_client ws_client_t;
typedef struct ws_session ws_session_t;

typedef void (*ws_scan_cb)(void *user_ctx, const ws_scan_device_t *device);
typedef void (*ws_adapter_state_cb)(void *user_ctx, ws_transport_state_t state);
typedef void (*ws_session_phase_cb)(void *user_ctx, ws_session_t *session, ws_session_phase_t phase, int error_code);
typedef void (*ws_log_cb)(void *user_ctx, ws_log_level_t level, const char *message);

/* ==================== Public Client API ==================== */

ws_client_config_t ws_client_config_default(void);
ws_connect_options_t ws_connect_options_default(void);

ws_client_t *ws_client_create(void);
void ws_client_destroy(ws_client_t *client);

/*
 * Initialize client.
 * - `custom_transport == NULL`: uses default platform BLE backend (macOS CoreBluetooth)
 *   or built-in simulation backend when `config->enable_simulation == true`.
 * - `custom_transport != NULL`: takes priority over `enable_simulation`.
 */
int ws_client_init(
    ws_client_t *client,
    const ws_client_config_t *config,
    ws_transport_t *custom_transport
);

void ws_client_set_callbacks(
    ws_client_t *client,
    ws_adapter_state_cb on_state,
    ws_scan_cb on_scan,
    ws_log_cb on_log,
    void *user_ctx
);

ws_transport_state_t ws_client_adapter_state(const ws_client_t *client);
int ws_client_start_scan(ws_client_t *client, bool allow_duplicates);
int ws_client_stop_scan(ws_client_t *client);

/* Optional manual tick hook for single-threaded embedded / RTOS hosts. */
int ws_client_tick(ws_client_t *client, int64_t now_ms);

/* ==================== Multi-Device Session API ==================== */

ws_session_t *ws_client_open_session(ws_client_t *client, const char *endpoint_id);
int ws_client_close_session(ws_client_t *client, ws_session_t *session);

void ws_session_set_phase_cb(ws_session_t *session, ws_session_phase_cb cb, void *user_ctx);
ws_session_phase_t ws_session_phase(const ws_session_t *session);
const char *ws_session_endpoint_id(const ws_session_t *session);
ws_vendor_t ws_session_vendor(const ws_session_t *session);
ws_device_type_t ws_session_device_type(const ws_session_t *session);
uint64_t ws_session_generation_id(const ws_session_t *session);

int ws_session_connect(ws_session_t *session, const ws_connect_options_t *options);
int ws_session_disconnect(ws_session_t *session);

/* Core business domain operations (blocking with internal timeout; thread-safe per session) */
int ws_session_read_device_info(ws_session_t *session, ws_device_info_t *out_info);
int ws_session_read_battery(ws_session_t *session, ws_battery_info_t *out_battery);
int ws_session_read_capabilities(ws_session_t *session, ws_capabilities_t *out_caps);
int ws_session_sync_time(ws_session_t *session, int64_t epoch_sec);
int ws_session_set_dnd(ws_session_t *session, const ws_dnd_config_t *config);
int ws_session_get_dnd(ws_session_t *session, ws_dnd_config_t *out_config);
int ws_session_sync_health(
    ws_session_t *session,
    ws_health_commit_fn commit_cb,
    void *commit_ctx,
    ws_health_bundle_t *out_summary
);

/* ==================== Built-in Transports & Conformance Suite ==================== */

/* Built-in in-memory simulation transport (JW / CM-watch / CM-ring / CV virtual devices) */
ws_transport_t *ws_transport_simulation_create(void);
void ws_transport_simulation_destroy(ws_transport_t *transport);
int ws_transport_simulation_add_device(
    ws_transport_t *transport,
    const char *endpoint_id,
    const char *name,
    const char *mac,
    ws_vendor_t vendor,
    ws_device_type_t device_type
);
int ws_transport_simulation_drop_connection(ws_transport_t *transport, const char *endpoint_id);

/* Built-in macOS CoreBluetooth transport (returns NULL on non-Apple platforms) */
ws_transport_t *ws_transport_macos_create(void);
void ws_transport_macos_destroy(ws_transport_t *transport);

/* Platform default transport factory (macOS CoreBluetooth on Apple; stub elsewhere) */
ws_transport_t *ws_transport_platform_default_create(void);
void ws_transport_platform_default_destroy(ws_transport_t *transport);

/* Conformance test suite for validating any WSTransport implementation */
typedef struct ws_conformance_report {
    bool passed;
    int passed_checks;
    int total_checks;
    char failure_detail[256];
} ws_conformance_report_t;

int ws_transport_conformance_run(
    ws_transport_t *transport,
    const char *test_endpoint_id,
    ws_conformance_report_t *out_report
);

/* ==================== Utilities & Generated Mappings ==================== */

const char *ws_sdk_version(void);
int ws_sport_code_map(ws_vendor_t vendor, int code, int to_vendor);
int ws_language_code_map(ws_vendor_t vendor, int code, int to_vendor);

/* Full business domain APIs (100% aligned with spec/api/interfaces.json) */
#include "ws/ws_domains.h"

#ifdef __cplusplus
}
#endif

#endif /* WS_SDK_H */
