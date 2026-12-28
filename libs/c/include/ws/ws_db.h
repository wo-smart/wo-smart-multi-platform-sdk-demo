#ifndef WS_DB_H
#define WS_DB_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/**
 * Unified C99 SQLite3 database engine for `ws_watch.db` (17 tables from `spec/api/database.json`).
 *
 * Shared single source of truth across C desktop, Android (JNI), and iOS (SwiftPM C target).
 * Configures WAL mode, synchronous=NORMAL, busy_timeout=5000ms, and atomic batch transactions.
 */

typedef struct ws_db ws_db_t;

typedef struct ws_db_step_row {
    int64_t bucket_start_sec;
    int32_t bucket_duration_sec;
    int32_t steps;
    double calories_kcal;
    int32_t distance_m;
    char source_vendor[16];
} ws_db_step_row_t;

typedef struct ws_db_hr_row {
    int64_t timestamp_sec;
    int32_t bpm;
    char measure_mode[24];
} ws_db_hr_row_t;

typedef struct ws_db_spo2_row {
    int64_t timestamp_sec;
    int32_t spo2;
    char measure_mode[24];
} ws_db_spo2_row_t;

typedef struct ws_db_jw_sleep_point_row {
    int64_t timestamp_sec;
    int32_t mode;
} ws_db_jw_sleep_point_row_t;

typedef struct ws_db_sleep_session_row {
    char date_str[16];
    int64_t sleep_start_sec;
    int64_t sleep_end_sec;
    int32_t total_sleep_min;
    int32_t deep_min;
    int32_t light_min;
    int32_t rem_min;
    int32_t awake_min;
    int32_t awake_count;
    int32_t sleep_quality;    /* <0 means NULL */
    int32_t sleep_score;      /* <0 means NULL */
    int32_t sleep_efficiency; /* <0 means NULL */
    bool is_precision;
    const char *stages_json;  /* owned by caller on insert; ignored on static struct query */
    char source_vendor[16];
} ws_db_sleep_session_row_t;

/** Open (or create) ws_watch.db at `path` (supports ":memory:") and apply all 17-table DDLs. */
int ws_db_open(const char *path, ws_db_t **out_db);

/** Close database handle and release all resources. */
void ws_db_close(ws_db_t *db);

/** Execute raw SQL statement(s). Returns 0 on success. */
int ws_db_exec(ws_db_t *db, const char *sql);

/** Explicit transaction control. */
int ws_db_begin(ws_db_t *db);
int ws_db_commit(ws_db_t *db);
int ws_db_rollback(ws_db_t *db);

/** Sync cursor CRUD (normalized uppercase MAC). */
int ws_db_put_cursor(
    ws_db_t *db,
    const char *user_id,
    const char *device_mac,
    const char *vendor,
    const char *data_type,
    const char *cursor_json,
    int64_t updated_at_ms
);
int ws_db_get_cursor(
    ws_db_t *db,
    const char *user_id,
    const char *device_mac,
    const char *vendor,
    const char *data_type,
    char *out_json,
    size_t max_out
);

/** Batch upserts (executed inside a single atomic transaction). */
int ws_db_upsert_steps(
    ws_db_t *db,
    const char *user_id,
    const char *device_mac,
    const ws_db_step_row_t *rows,
    size_t count
);
int ws_db_upsert_heart_rates(
    ws_db_t *db,
    const char *user_id,
    const char *device_mac,
    const ws_db_hr_row_t *rows,
    size_t count
);
int ws_db_upsert_spo2(
    ws_db_t *db,
    const char *user_id,
    const char *device_mac,
    const ws_db_spo2_row_t *rows,
    size_t count
);
int ws_db_upsert_jw_sleep_points(
    ws_db_t *db,
    const char *user_id,
    const char *device_mac,
    const ws_db_jw_sleep_point_row_t *rows,
    size_t count
);
int ws_db_upsert_sleep_sessions(
    ws_db_t *db,
    const char *user_id,
    const char *device_mac,
    const ws_db_sleep_session_row_t *rows,
    size_t count
);

/**
 * Isolated queries (strict `user_id` + optional case-insensitive `device_mac` + time range).
 * Pass `device_mac = NULL` or `""` to query across all devices of `user_id`.
 * Pass `start_sec <= 0` / `end_sec <= 0` to omit that bound.
 * Returns number of rows written to `out_rows`, or <0 on error.
 */
int ws_db_query_steps(
    ws_db_t *db,
    const char *user_id,
    const char *device_mac,
    int64_t start_sec,
    int64_t end_sec,
    bool desc,
    int32_t limit,
    ws_db_step_row_t *out_rows,
    size_t max_rows
);
int ws_db_query_heart_rates(
    ws_db_t *db,
    const char *user_id,
    const char *device_mac,
    int64_t start_sec,
    int64_t end_sec,
    bool desc,
    int32_t limit,
    ws_db_hr_row_t *out_rows,
    size_t max_rows
);
int ws_db_query_jw_sleep_points(
    ws_db_t *db,
    const char *user_id,
    const char *device_mac,
    int64_t start_sec,
    int64_t end_sec,
    ws_db_jw_sleep_point_row_t *out_rows,
    size_t max_rows
);

/**
 * Delete all records across all 17 tables for `user_id` (and optional case-insensitive `device_mac`).
 * Executed inside a single atomic transaction.
 */
int ws_db_delete_scope(ws_db_t *db, const char *user_id, const char *device_mac);

/** Count rows in a given table for `user_id` (and optional `device_mac`). Returns >=0 or <0 on error. */
int64_t ws_db_count_table(ws_db_t *db, const char *table_name, const char *user_id, const char *device_mac);

/**
 * Execute a parameterized write statement safely across any of the 17 tables.
 * `types` is a string of length `argc` where each char is:
 *   't' = TEXT, 'i' = INT64 (parsed base-10), 'd' = DOUBLE, 'n' = NULL.
 * Returns 0 on success, <0 on error.
 */
int ws_db_exec_bound(
    ws_db_t *db,
    const char *sql,
    int argc,
    const char *types,
    const char *const *values
);

/**
 * Query any of the 17 tables with strict `user_id` + case-insensitive `device_mac` + time-range isolation,
 * returning a heap-allocated JSON array string (`[{...}, ...]`).
 * Pass `start_sec <= 0` / `end_sec <= 0` (e.g. `0` or `-1`) to ignore the respective time bound.
 * Caller MUST free the returned string with `ws_db_free_str()`.
 * Returns NULL on error.
 */
char *ws_db_query_json(
    ws_db_t *db,
    const char *table_name,
    const char *time_col,
    const char *user_id,
    const char *device_mac,
    int64_t start_sec,
    int64_t end_sec,
    const char *extra_col,
    const char *extra_val,
    bool desc,
    int32_t limit
);

/** Free a string returned by `ws_db_query_json`. */
void ws_db_free_str(char *s);

#ifdef __cplusplus
}
#endif

#endif /* WS_DB_H */
