// AUTO-GENERATED FROM spec/api/ BY tools/codegen/generate_flutter.py — DO NOT EDIT MANUALLY.
// ignore_for_file: constant_identifier_names, non_constant_identifier_names


import 'ws_enums.dart';

/// Unified cross-platform WS BLE SDK error codes.
enum WSErrorCode {
  NOT_INITIALIZED(1001, 'NOT_INITIALIZED', 'lifecycle', false),
  CLIENT_DISPOSED(1002, 'CLIENT_DISPOSED', 'lifecycle', false),
  SESSION_DISPOSED(1003, 'SESSION_DISPOSED', 'lifecycle', false),
  SESSION_LIMIT_REACHED(1004, 'SESSION_LIMIT_REACHED', 'lifecycle', false),
  NOT_CONNECTED(1005, 'NOT_CONNECTED', 'lifecycle', true),
  NOT_READY(1006, 'NOT_READY', 'lifecycle', true),
  BLE_UNSUPPORTED(2001, 'BLE_UNSUPPORTED', 'transport', false),
  BLE_POWERED_OFF(2002, 'BLE_POWERED_OFF', 'transport', true),
  BLE_UNAUTHORIZED(2003, 'BLE_UNAUTHORIZED', 'transport', false),
  DEVICE_IN_USE(2004, 'DEVICE_IN_USE', 'transport', true),
  CONNECT_TIMEOUT(2005, 'CONNECT_TIMEOUT', 'transport', true),
  CONNECT_CANCELLED(2006, 'CONNECT_CANCELLED', 'transport', false),
  GATT_SETUP_FAILED(2007, 'GATT_SETUP_FAILED', 'transport', true),
  TRANSPORT_DISCONNECTED(2008, 'TRANSPORT_DISCONNECTED', 'transport', true),
  AUTH_REJECTED(3001, 'AUTH_REJECTED', 'auth', false),
  BIND_CONFIRM_TIMEOUT(3002, 'BIND_CONFIRM_TIMEOUT', 'auth', true),
  CONFIRMATION_REQUIRED(3003, 'CONFIRMATION_REQUIRED', 'auth', false),
  INVALID_ARGUMENT(4001, 'INVALID_ARGUMENT', 'protocol', false),
  FEATURE_NOT_SUPPORTED(4002, 'FEATURE_NOT_SUPPORTED', 'protocol', false),
  SDK_NOT_IMPLEMENTED(4003, 'SDK_NOT_IMPLEMENTED', 'protocol', false),
  QUEUE_FULL(4004, 'QUEUE_FULL', 'protocol', true),
  WRITE_FAILED(4005, 'WRITE_FAILED', 'protocol', true),
  L1_ACK_TIMEOUT(4006, 'L1_ACK_TIMEOUT', 'protocol', true),
  DEVICE_NACK_OR_BUSY(4007, 'DEVICE_NACK_OR_BUSY', 'protocol', true),
  REPLY_TIMEOUT(4008, 'REPLY_TIMEOUT', 'protocol', true),
  PROTOCOL_DECODE_ERROR(4009, 'PROTOCOL_DECODE_ERROR', 'protocol', false),
  SYNC_BUSY(4010, 'SYNC_BUSY', 'protocol', true),
  MEASURE_NOT_WORN(4011, 'MEASURE_NOT_WORN', 'protocol', true),
  MEASURE_CANCELLED_BY_DEVICE(4012, 'MEASURE_CANCELLED_BY_DEVICE', 'protocol', true),
  MEASURE_FAILED(4013, 'MEASURE_FAILED', 'protocol', true),
  MEASURE_TIMEOUT(4014, 'MEASURE_TIMEOUT', 'protocol', true),
  STORAGE_IO_ERROR(5001, 'STORAGE_IO_ERROR', 'storage', true),
  COMMIT_HOOK_FAILED(5002, 'COMMIT_HOOK_FAILED', 'storage', true);

  const WSErrorCode(this.code, this.codeName, this.category, this.retryable);
  final int code;
  final String codeName;
  final String category;
  final bool retryable;
}

/// Unified WS BLE SDK exception carrying structured error code and diagnostics.
class WSError implements Exception {
  WSError(
    this.code,
    this.message, {
    bool? retryable,
    this.deviceId,
    this.vendor,
    this.nativeCode,
    this.cause,
  }) : retryable = retryable ?? code.retryable;

  final WSErrorCode code;
  final String message;
  final bool retryable;
  final String? deviceId;
  final WSVendor? vendor;
  final int? nativeCode;
  final Object? cause;

  String get category => code.category;

  @override
  String toString() => 'WSError(${code.codeName}): $message';
}
