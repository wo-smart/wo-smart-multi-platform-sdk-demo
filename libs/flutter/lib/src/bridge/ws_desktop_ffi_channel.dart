import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import '../../sdk/generated/ws_enums.dart';
import '../../sdk/generated/ws_errors.dart';
import 'generated_codec.dart';

typedef _EventCbNative = Void Function(Pointer<Uint8>);
typedef _SetEventCbNative = Void Function(Pointer<NativeFunction<_EventCbNative>>);
typedef _SetEventCbDart = void Function(Pointer<NativeFunction<_EventCbNative>>);

typedef _InvokeNative = Pointer<Uint8> Function(Pointer<Uint8>, Pointer<Uint8>);
typedef _InvokeDart = Pointer<Uint8> Function(Pointer<Uint8>, Pointer<Uint8>);

typedef _FreeStrNative = Void Function(Pointer<Uint8>);
typedef _FreeStrDart = void Function(Pointer<Uint8>);

typedef _ResolveCommitNative = Void Function(Pointer<Uint8>, Bool);
typedef _ResolveCommitDart = void Function(Pointer<Uint8>, bool);

/// Minimal zero-dependency UTF-8 helpers on top of dart:ffi + libc malloc/free.
Pointer<Uint8> _toNativeUtf8(String s, DynamicLibrary procLib) {
  final bytes = utf8.encode(s);
  final mallocFn = procLib
      .lookup<NativeFunction<Pointer<Uint8> Function(IntPtr)>>('malloc')
      .asFunction<Pointer<Uint8> Function(int)>();
  final ptr = mallocFn(bytes.length + 1);
  if (ptr == nullptr) {
    throw StateError('malloc failed for UTF-8 string');
  }
  final view = ptr.asTypedList(bytes.length + 1);
  view.setAll(0, bytes);
  view[bytes.length] = 0;
  return ptr;
}

void _freeNativePtr(Pointer<Uint8> ptr, DynamicLibrary procLib) {
  if (ptr == nullptr) return;
  final freeFn = procLib
      .lookup<NativeFunction<Void Function(Pointer<Uint8>)>>('free')
      .asFunction<void Function(Pointer<Uint8>)>();
  freeFn(ptr);
}

String _fromNativeUtf8(Pointer<Uint8> ptr) {
  if (ptr == nullptr) return '';
  var len = 0;
  while (ptr[len] != 0) {
    len++;
  }
  final bytes = Uint8List.fromList(ptr.asTypedList(len));
  return utf8.decode(bytes, allowMalformed: true);
}

DynamicLibrary _openProcLib() {
  if (Platform.isWindows) return DynamicLibrary.open('msvcrt.dll');
  return DynamicLibrary.process();
}

String _resolveLibraryPath() {
  final env = Platform.environment['WS_BLE_SDK_LIB_PATH'];
  if (env != null && env.isNotEmpty && File(env).existsSync()) {
    return env;
  }
  final exeDir = File(Platform.resolvedExecutable).parent.path;
  if (Platform.isMacOS) {
    final candidates = [
      '$exeDir/../Frameworks/libws_ble_sdk.dylib',
      '$exeDir/libws_ble_sdk.dylib',
      'libws_ble_sdk.dylib',
    ];
    for (final c in candidates) {
      if (File(c).existsSync()) return File(c).absolute.path;
    }
    return 'libws_ble_sdk.dylib';
  }
  if (Platform.isWindows) {
    final candidates = [
      '$exeDir\\ws_ble_sdk.dll',
      'ws_ble_sdk.dll',
    ];
    for (final c in candidates) {
      if (File(c).existsSync()) return File(c).absolute.path;
    }
    return 'ws_ble_sdk.dll';
  }
  final candidates = [
    '$exeDir/lib/libws_ble_sdk.so',
    '$exeDir/libws_ble_sdk.so',
    'libws_ble_sdk.so',
  ];
  for (final c in candidates) {
    if (File(c).existsSync()) return File(c).absolute.path;
  }
  return 'libws_ble_sdk.so';
}

String _invokeInWorker(List<String> payload) {
  final libPath = payload[0];
  final method = payload[1];
  final argsJson = payload[2];
  final lib = DynamicLibrary.open(libPath);
  final procLib = _openProcLib();
  final invokeFn = lib.lookupFunction<_InvokeNative, _InvokeDart>('ws_bridge_invoke_json');
  final freeFn = lib.lookupFunction<_FreeStrNative, _FreeStrDart>('ws_bridge_free_string');

  final mPtr = _toNativeUtf8(method, procLib);
  final aPtr = _toNativeUtf8(argsJson, procLib);
  try {
    final outPtr = invokeFn(mPtr, aPtr);
    if (outPtr == nullptr) {
      return '{"ok":false,"error":{"code":"PROTOCOL_DECODE_ERROR","message":"Null response from C bridge"}}';
    }
    try {
      return _fromNativeUtf8(outPtr);
    } finally {
      freeFn(outPtr);
    }
  } finally {
    _freeNativePtr(mPtr, procLib);
    _freeNativePtr(aPtr, procLib);
  }
}

/// Desktop FFI transport for macOS / Windows / Linux bridging the closed-source C SDK shared library.
class WsDesktopFfiChannel {
  WsDesktopFfiChannel._();

  static final WsDesktopFfiChannel instance = WsDesktopFfiChannel._();

  final StreamController<Map<String, dynamic>> _eventsCtrl =
      StreamController<Map<String, dynamic>>.broadcast();

  String? _libPath;
  DynamicLibrary? _lib;
  _FreeStrDart? _freeStrFn;
  NativeCallable<_EventCbNative>? _eventCallable;

  Stream<Map<String, dynamic>> get events => _eventsCtrl.stream;

  void _ensureLoaded() {
    if (_lib != null) return;
    final path = _resolveLibraryPath();
    final lib = DynamicLibrary.open(path);
    final setCb = lib.lookupFunction<_SetEventCbNative, _SetEventCbDart>(
      'ws_bridge_set_event_callback',
    );
    _freeStrFn = lib.lookupFunction<_FreeStrNative, _FreeStrDart>(
      'ws_bridge_free_string',
    );
    final callable = NativeCallable<_EventCbNative>.listener(_onNativeEvent);
    setCb(callable.nativeFunction);
    _libPath = path;
    _lib = lib;
    _eventCallable = callable;
  }

  void _onNativeEvent(Pointer<Uint8> jsonPtr) {
    if (jsonPtr == nullptr) return;
    try {
      final raw = _fromNativeUtf8(jsonPtr);
      if (raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map && !_eventsCtrl.isClosed) {
        _eventsCtrl.add(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      // Ignore malformed event payloads.
    } finally {
      _freeStrFn?.call(jsonPtr);
    }
  }

  Future<dynamic> invoke(String method, [Map<String, dynamic>? args]) async {
    _ensureLoaded();
    final path = _libPath!;
    final argsJson = jsonEncode(args ?? const <String, dynamic>{});
    // Run blocking C SDK calls on a worker isolate so the Flutter UI stays 60fps.
    final raw = await Isolate.run(() => _invokeInWorker([path, method, argsJson]));
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw WSError(WSErrorCode.PROTOCOL_DECODE_ERROR, 'Invalid JSON envelope from desktop bridge');
    }
    if (decoded['ok'] == true) {
      return decoded['data'];
    }
    final errMap = decoded['error'];
    if (errMap is Map) {
      throw wsErrorFromMap(Map<String, dynamic>.from(errMap));
    }
    throw WSError(WSErrorCode.PROTOCOL_DECODE_ERROR, 'Desktop bridge error: $raw');
  }

  void resolveCommit(String syncId, bool ok) {
    final lib = _lib;
    if (lib == null) return;
    final procLib = _openProcLib();
    final fn = lib.lookupFunction<_ResolveCommitNative, _ResolveCommitDart>(
      'ws_bridge_resolve_commit',
    );
    final ptr = _toNativeUtf8(syncId, procLib);
    try {
      fn(ptr, ok);
    } finally {
      _freeNativePtr(ptr, procLib);
    }
  }

  void dispose() {
    if (_lib != null) {
      try {
        final setCb = _lib!.lookupFunction<_SetEventCbNative, _SetEventCbDart>(
          'ws_bridge_set_event_callback',
        );
        setCb(nullptr);
      } catch (_) {}
    }
    _eventCallable?.close();
    _eventCallable = null;
  }
}
