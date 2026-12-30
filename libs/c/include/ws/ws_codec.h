#ifndef WS_CODEC_H
#define WS_CODEC_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/**
 * Pure stateless C99 BLE protocol codec (`ws_codec`).
 *
 * Design guarantees:
 *  - Zero threads, zero BLE transport, zero global mutable state, zero dynamic allocation.
 *  - Shared single source of truth for C desktop SDK, Android (JNI), and iOS (SwiftPM C target).
 *  - Byte-for-byte validated against `spec/vectors/` golden test vectors (with ASan/UBSan).
 */

/* ==================== Common Utilities ==================== */

/** Truncate UTF-8 string cleanly at codepoint boundary so output <= max_bytes. */
size_t ws_codec_utf8_truncate(const char *src, uint8_t *dst, size_t max_bytes);

/** JW Modbus CRC-16 (poly 0xA001, init 0x0000). */
uint16_t ws_codec_jw_crc16(const uint8_t *bytes, size_t len);

/* ==================== Shared Codec DTOs ==================== */

typedef struct ws_codec_dnd {
    bool enabled;
    uint8_t start_hour;
    uint8_t start_minute;
    uint8_t end_hour;
    uint8_t end_minute;
} ws_codec_dnd_t;

typedef struct ws_codec_alarm {
    uint8_t id;
    bool enabled;
    uint8_t hour;
    uint8_t minute;
    uint8_t repeat_mask; /* bit0=Sun..bit6=Sat or vendor-mapped mask */
    uint16_t year;       /* 0 if repeating; e.g. 2026 for one-shot CM watch */
    uint8_t month;       /* 1..12 */
    uint8_t day;         /* 1..31 */
} ws_codec_alarm_t;

typedef struct ws_codec_jw_frame {
    bool is_ack;
    uint16_t seq;
    uint8_t command_id;
    uint8_t key;
    const uint8_t *value;
    size_t value_len;
    const uint8_t *l2_raw;
    size_t l2_len;
} ws_codec_jw_frame_t;

typedef struct ws_codec_cm_frame {
    bool is_ring;
    bool has_ring_envelope;
    uint8_t ring_msg_type; /* 0x01 normal, 0x07 GoMore, etc. */
    uint8_t opcode;
    const uint8_t *payload;
    size_t payload_len;
    size_t total_len;
} ws_codec_cm_frame_t;

/* ==================== JW (UK) Codec ==================== */

/** Encode JW L2 command: [cmdId, 0x00, key, (len>>8)&1, len&0xFF, value...]. */
size_t ws_codec_jw_encode_l2(
    uint8_t command_id,
    uint8_t key,
    const uint8_t *value,
    size_t value_len,
    uint8_t *out,
    size_t max_out
);

/** Encode full JW L1 frame (8B header with CRC16 + L2 payload, or 8B ACK). */
size_t ws_codec_jw_encode_l1(
    uint8_t command_id,
    uint8_t key,
    const uint8_t *value,
    size_t value_len,
    uint16_t seq,
    bool is_ack,
    uint8_t *out,
    size_t max_out
);

/**
 * Decode a complete JW L1 frame, verifying 0xAB magic and CRC16.
 * Returns 0 on success, <0 on invalid/truncated/CRC-mismatch frame.
 */
int ws_codec_jw_decode_l1(const uint8_t *buf, size_t len, ws_codec_jw_frame_t *out);

/** Find a specific key's value slice inside a JW L2 payload (supporting multi-item L2). */
bool ws_codec_jw_find_l2_item(
    const uint8_t *l2,
    size_t l2_len,
    uint8_t target_key,
    const uint8_t **out_val,
    size_t *out_len
);

/** JW DND (02-47 set, 02-48 read req, 02-49 read resp) — L2 bytes. */
size_t ws_codec_jw_encode_set_dnd(const ws_codec_dnd_t *cfg, uint8_t *out, size_t max_out);
size_t ws_codec_jw_encode_read_dnd(uint8_t *out, size_t max_out);
int ws_codec_jw_decode_dnd(const uint8_t *l2, size_t l2_len, ws_codec_dnd_t *out);

/** JW Brightness read response (02-55 item lookup). Returns 0 on success. */
int ws_codec_jw_decode_brightness(const uint8_t *l2, size_t l2_len, uint8_t *out_level);

/** JW Sync Time (02-01, 4B packed timestamp since 2000-01-01). */
size_t ws_codec_jw_encode_sync_time(
    uint16_t year, uint8_t month, uint8_t day,
    uint8_t hour, uint8_t minute, uint8_t second,
    uint8_t *out, size_t max_out
);

/* ==================== CM (MY/CRP Watch & Ring) Codec ==================== */

/** Encode full CM Watch (FE EA) or Ring (FD DA) frame. */
size_t ws_codec_cm_encode_frame(
    bool is_ring,
    uint8_t opcode,
    const uint8_t *payload,
    size_t payload_len,
    bool use_ring_envelope,
    uint8_t ring_msg_type,
    uint32_t max_payload_size,
    uint8_t *out,
    size_t max_out
);

/**
 * Decode a complete CM frame (FE EA watch or FD DA ring), supporting extended length
 * `((ver & 0x0F) << 8) | len_lo` and ring envelopes `0x01` / `0x07` (GoMore).
 * Returns 0 on success, <0 on invalid/truncated frame.
 */
int ws_codec_cm_decode_frame(const uint8_t *buf, size_t len, ws_codec_cm_frame_t *out);

/** CM Watch DND (0x71 set, 0x81 read req/resp) — full FE EA frame. */
size_t ws_codec_cm_watch_encode_set_dnd(
    const ws_codec_dnd_t *cfg,
    uint32_t max_payload_size,
    uint8_t *out,
    size_t max_out
);
size_t ws_codec_cm_watch_encode_read_dnd(
    uint32_t max_payload_size,
    uint8_t *out,
    size_t max_out
);
int ws_codec_cm_watch_decode_dnd(const uint8_t *frame, size_t len, ws_codec_dnd_t *out);

/** CM Watch/Ring Sync Time (Watch: 0x31 BE u32 + tz_min; Ring: 0x01/0x31 LE u32 + tz). */
size_t ws_codec_cm_encode_sync_time(
    bool is_ring,
    uint32_t unix_sec,
    int8_t tz_offset_hours,
    uint32_t max_payload_size,
    uint8_t *out,
    size_t max_out
);

/** CM Watch 0xB9 Alarm datePacked helper: ((year - 2015) << 12) | (month << 8) | day. */
uint16_t ws_codec_cm_pack_alarm_date(uint16_t year, uint8_t month, uint8_t day);
void ws_codec_cm_unpack_alarm_date(uint16_t packed, uint16_t *year, uint8_t *month, uint8_t *day);

/** CM Watch 0xB9 Alarm encode/decode (subcmd [0x05, 0x02]). */
size_t ws_codec_cm_watch_encode_set_alarm(
    const ws_codec_alarm_t *alarm,
    uint32_t max_payload_size,
    uint8_t *out,
    size_t max_out
);
int ws_codec_cm_watch_decode_alarm_item(
    const uint8_t *item_bytes,
    size_t item_len,
    ws_codec_alarm_t *out
);

/* ==================== CV (Veepoo) Codec ==================== */

/** CV 0xA1 Auth frame (20B, BCD 4-digit password + 24h flag). */
size_t ws_codec_cv_encode_auth(const char *password_4digits, bool is_24h, uint8_t *out, size_t max_out);

/** CV 0xA5 Sync Time frame (20B). */
size_t ws_codec_cv_encode_sync_time(
    uint16_t year, uint8_t month, uint8_t day,
    uint8_t hour, uint8_t minute, uint8_t second,
    bool is_24h,
    uint8_t *out, size_t max_out
);

/** CV 0xF4 Set Brightness frame (20B: [0xF4, level, level, 0x00, 0x01, ...]). */
size_t ws_codec_cv_encode_set_brightness(uint8_t level, uint8_t *out, size_t max_out);

/** CV 0xB8 RMW helper: patch metric/temp/24h bits while preserving other cached bytes. */
size_t ws_codec_cv_encode_units_rmw(
    const uint8_t prev_pkt[20],
    bool set_metric,
    bool is_metric,
    bool set_celsius,
    bool is_celsius,
    bool set_24h,
    bool is_24h,
    uint8_t *out,
    size_t max_out
);

/** CV LE u32 reader that maps sentinel 0xFFFFFFFF to 0. */
uint32_t ws_codec_cv_read_u32_le(const uint8_t *p);

/** CV 0xB4 Set Screen Duration frame (20B: [0xB4, 0x01, seconds, ...]). */
size_t ws_codec_cv_encode_set_screen_duration(uint8_t seconds, uint8_t *out, size_t max_out);

/* ==================== Pure Stateless-Handle Streaming Framers ==================== */

#define WS_FRAMER_MAX_BUF 1024

typedef struct ws_jw_framer {
    uint8_t buf[WS_FRAMER_MAX_BUF];
    size_t len;
    int expected_len;
} ws_jw_framer_t;

typedef struct ws_jw_rx_packet {
    bool is_ack;
    bool is_err;
    uint16_t seq;
    uint8_t raw[WS_FRAMER_MAX_BUF];
    size_t raw_len;
    size_t l2_offset;
    size_t l2_len;
    uint8_t ack_bytes[8];
    bool has_ack_bytes;
} ws_jw_rx_packet_t;

void ws_jw_framer_init(ws_jw_framer_t *f);
void ws_jw_framer_reset(ws_jw_framer_t *f);

/**
 * Feed one BLE RX chunk into the JW streaming framer.
 * Returns: 1 = complete packet populated in `out_pkt`, 0 = need more chunks, <0 = error (CRC/format).
 */
int ws_jw_framer_feed(
    ws_jw_framer_t *f,
    const uint8_t *chunk,
    size_t chunk_len,
    ws_jw_rx_packet_t *out_pkt
);

typedef struct ws_cm_framer {
    bool is_ring;
    uint8_t buf[WS_FRAMER_MAX_BUF];
    size_t len;
    int expected_len;
} ws_cm_framer_t;

typedef struct ws_cm_rx_packet {
    bool is_ring;
    bool has_ring_envelope;
    uint8_t ring_msg_type;
    uint8_t opcode;
    uint8_t raw[WS_FRAMER_MAX_BUF];
    size_t raw_len;
    size_t payload_offset;
    size_t payload_len;
} ws_cm_rx_packet_t;

void ws_cm_framer_init(ws_cm_framer_t *f, bool is_ring);
void ws_cm_framer_reset(ws_cm_framer_t *f);

/**
 * Feed one BLE RX chunk into the CM Watch/Ring streaming framer.
 * Returns: 1 = complete frame populated in `out_pkt`, 0 = need more chunks, <0 = malformed/ignored.
 */
int ws_cm_framer_feed(
    ws_cm_framer_t *f,
    const uint8_t *chunk,
    size_t chunk_len,
    ws_cm_rx_packet_t *out_pkt
);

/** Encode raw JW L1 packet from an already-built L2 payload (supports multi-item L2). */
size_t ws_codec_jw_encode_l1_raw(
    const uint8_t *l2,
    size_t l2_len,
    uint16_t seq,
    bool is_ack,
    bool is_err,
    uint8_t *out,
    size_t max_out
);

/* ==================== CS (HoneyProtocol / RTL8773G) Codec ==================== */

typedef struct ws_codec_cs_frame {
    bool is_ack;
    bool is_err;
    bool ack_request;
    uint16_t seq;
    uint8_t command_id;
    uint8_t l2_version;
    uint8_t key;
    const uint8_t *value;
    size_t value_len;
    const uint8_t *l2_raw;
    size_t l2_len;
} ws_codec_cs_frame_t;

typedef struct ws_codec_cs_device_info {
    uint16_t model_id;
    uint8_t fw_major;
    uint8_t fw_minor;
    uint8_t fw_revision;
    uint16_t build_number;
    uint8_t protocol_version;
    uint8_t hardware_version;
    uint8_t platform_id;
    uint8_t mac[6];
    char serial[33];
} ws_codec_cs_device_info_t;

typedef struct ws_codec_cs_today {
    uint32_t timestamp_sec;
    uint32_t steps;
    uint32_t distance_meters;
    uint32_t calories_deci_kcal;
    uint16_t active_minutes;
    uint8_t last_hr;
    uint32_t last_hr_ts;
} ws_codec_cs_today_t;

/** Encode CS L2 command: [cmdId, (version<<4)&0xF0, key, lenHi, lenLo, value...]. */
size_t ws_codec_cs_encode_l2(
    uint8_t command_id,
    uint8_t l2_version,
    uint8_t key,
    const uint8_t *value,
    size_t value_len,
    uint8_t *out,
    size_t max_out
);

/** Encode CS L1 frame: [0xAB, ctrl, lenHi, lenLo, crcHi, crcLo, seqHi, seqLo, l2...]. */
size_t ws_codec_cs_encode_l1(
    const uint8_t *l2,
    size_t l2_len,
    uint16_t seq,
    uint8_t ctrl,
    uint8_t *out,
    size_t max_out
);

/** Decode complete CS L1 frame, verifying 0xAB magic and CRC-16/ARC. Returns 0 on success. */
int ws_codec_cs_decode_l1(const uint8_t *buf, size_t len, ws_codec_cs_frame_t *out);

/** Find a specific key's value slice inside CS L2 payload (full 16-bit BE length). */
bool ws_codec_cs_find_l2_item(
    const uint8_t *l2,
    size_t l2_len,
    uint8_t target_key,
    const uint8_t **out_val,
    size_t *out_len
);

/** Decode CS 0x02/0x30 device info L2 payload. Returns 0 on success. */
int ws_codec_cs_decode_device_info(const uint8_t *l2, size_t l2_len, ws_codec_cs_device_info_t *out);

/** Decode CS 0x04/0x51 battery L2 payload. Returns 0 on success. */
int ws_codec_cs_decode_battery(const uint8_t *l2, size_t l2_len, uint8_t *out_percent, uint8_t *out_charging);

/** Decode CS 0x05(v1)/0x61 23B today summary L2 payload. Returns 0 on success. */
int ws_codec_cs_decode_today(const uint8_t *l2, size_t l2_len, ws_codec_cs_today_t *out);

#define WS_CS_FRAMER_MAX_BUF 4096

typedef struct ws_cs_framer {
    uint8_t buf[WS_CS_FRAMER_MAX_BUF];
    size_t len;
    int expected_len;
} ws_cs_framer_t;

typedef struct ws_cs_rx_packet {
    bool is_ack;
    bool is_err;
    bool ack_request;
    uint16_t seq;
    uint8_t raw[WS_CS_FRAMER_MAX_BUF];
    size_t raw_len;
    size_t l2_offset;
    size_t l2_len;
    uint8_t ack_bytes[8];
    bool has_ack_bytes;
} ws_cs_rx_packet_t;

void ws_cs_framer_init(ws_cs_framer_t *f);
void ws_cs_framer_reset(ws_cs_framer_t *f);

/**
 * Feed one BLE RX chunk (or chunk_len=0 to drain sticky frames) into the CS streaming framer.
 * Only populates `ack_bytes` (`has_ack_bytes=true`) when `!is_ack && ack_request` (ctrl & 0x40).
 * Returns: 1 = complete packet populated in `out_pkt`, 0 = need more chunks, <0 = error (CRC/format).
 */
int ws_cs_framer_feed(
    ws_cs_framer_t *f,
    const uint8_t *chunk,
    size_t chunk_len,
    ws_cs_rx_packet_t *out_pkt
);

#ifdef __cplusplus
}
#endif

#endif /* WS_CODEC_H */
