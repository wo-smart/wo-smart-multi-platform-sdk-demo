import Flutter
import Foundation
import WSBleSDK

/// Closed-source Flutter iOS Plugin bridge.
/// Contains zero BLE protocol logic; delegates 100% to binary `WSBleSDK.xcframework`.
public class WsBleSdkPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
    private var methodChannel: FlutterMethodChannel?
    private var eventSink: FlutterEventSink?
    private var client: WSBleClient?
    private var clientTasks: [Task<Void, Never>] = []
    private var sessionTasks: [String: [Task<Void, Never>]] = [:]

    public static func register(with registrar: FlutterPluginRegistrar) {
        let instance = WsBleSdkPlugin()
        let mChan = FlutterMethodChannel(name: "com.wosmart.ble/methods", binaryMessenger: registrar.messenger())
        let eChan = FlutterEventChannel(name: "com.wosmart.ble/events", binaryMessenger: registrar.messenger())
        instance.methodChannel = mChan
        registrar.addMethodCallDelegate(instance, channel: mChan)
        eChan.setStreamHandler(instance)
    }

    public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events
        return nil
    }

    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        self.eventSink = nil
        return nil
    }

    private func emit(_ payload: [String: Any]) {
        DispatchQueue.main.async { [weak self] in
            self?.eventSink?(payload)
        }
    }

    private func requireClient() throws -> WSBleClient {
        guard let c = client else {
            throw WSError(.NOT_INITIALIZED, "WSBleClient is not initialized")
        }
        return c
    }

    private func requireSession(_ key: String) throws -> WSSession {
        guard let s = try requireClient().getSession(macOrDeviceId: key) else {
            throw WSError(.NOT_CONNECTED, "Session not found: \(key)")
        }
        return s
    }

    private func attachSessionCollectors(_ s: WSSession) {
        if sessionTasks[s.sessionKey] != nil { return }
        let key = s.sessionKey
        sessionTasks[key] = [
            Task { [weak self] in
                for await st in s.onStateChanged {
                    self?.emit(["event": "session.stateChanged", "sessionKey": key, "state": GeneratedCodec.toMapWSSessionState(st)])
                }
            },
            Task { [weak self] in
                for await ev in s.sport.onSportEvent {
                    self?.emit(["event": "sport.onSportEvent", "sessionKey": key, "payload": GeneratedCodec.toMapWSSportEvent(ev)])
                }
            },
            Task { [weak self] in
                for await ev in s.interact.onInteractEvent {
                    self?.emit(["event": "interact.onInteractEvent", "sessionKey": key, "payload": GeneratedCodec.toMapWSInteractEvent(ev)])
                }
            },
            Task { [weak self] in
                for await ev in s.audio.onAudioEvent {
                    self?.emit(["event": "audio.onAudioEvent", "sessionKey": key, "payload": GeneratedCodec.toMapWSAudioEvent(ev)])
                }
            },
        ]
    }

    private func detachSessionCollectors(_ key: String) {
        sessionTasks.removeValue(forKey: key)?.forEach { $0.cancel() }
    }

    private func makeMeasureCallback<T>(_ cbId: String, _ encodeFn: @escaping (T) -> [String: Any]) -> WSMeasureCallback<T> {
        WSMeasureCallback<T>(
            onRealtimeValue: { [weak self] data in
                self?.emit(["event": "measure.callback", "callbackId": cbId, "kind": "realtime", "data": encodeFn(data)])
            },
            onCompleted: { [weak self] data in
                self?.emit(["event": "measure.callback", "callbackId": cbId, "kind": "completed", "data": encodeFn(data)])
            },
            onFailed: { [weak self] error in
                self?.emit(["event": "measure.callback", "callbackId": cbId, "kind": "failed", "error": GeneratedCodec.wsErrorToMap(error)])
            }
        )
    }

    private final class BridgeProgressCallback: WSProgressCallback {
        private let progId: String
        private let emitFn: ([String: Any]) -> Void

        init(_ progId: String, emitFn: @escaping ([String: Any]) -> Void) {
            self.progId = progId
            self.emitFn = emitFn
        }

        func onProgress(_ progress: WSTransferProgress) {
            emitFn(["event": "transfer.progress", "progressId": progId, "progress": GeneratedCodec.toMapWSTransferProgress(progress)])
        }
    }

    private final class BridgeLogSink: WSLogSink {
        private let emitFn: ([String: Any]) -> Void
        init(_ emitFn: @escaping ([String: Any]) -> Void) { self.emitFn = emitFn }
        func onLog(_ entry: WSLogEntry) {
            emitFn(["event": "client.log", "entry": GeneratedCodec.toMapWSLogEntry(entry)])
        }
    }

    private final class BridgeSyncListener: WSSyncDataListener {
        private let syncId: String
        private let emitFn: ([String: Any]) -> Void
        init(_ syncId: String, emitFn: @escaping ([String: Any]) -> Void) {
            self.syncId = syncId
            self.emitFn = emitFn
        }
        private func send<T>(_ kind: String, _ list: [T], _ enc: (T) -> [String: Any]) {
            if !list.isEmpty {
                emitFn(["event": "sync.data", "syncId": syncId, "kind": kind, "records": list.map(enc)])
            }
        }
        func onStepsReceived(_ records: [WSStepRecord]) { send("steps", records, GeneratedCodec.toMapWSStepRecord) }
        func onSleepsReceived(_ records: [WSSleepSession]) { send("sleeps", records, GeneratedCodec.toMapWSSleepSession) }
        func onSleepPointsReceived(_ records: [WSSleepPoint]) { send("sleepPoints", records, GeneratedCodec.toMapWSSleepPoint) }
        func onHeartRatesReceived(_ records: [WSHeartRateRecord]) { send("heartRates", records, GeneratedCodec.toMapWSHeartRateRecord) }
        func onBloodPressuresReceived(_ records: [WSBloodPressureRecord]) { send("bloodPressures", records, GeneratedCodec.toMapWSBloodPressureRecord) }
        func onSpO2sReceived(_ records: [WSSpO2Record]) { send("spO2s", records, GeneratedCodec.toMapWSSpO2Record) }
        func onBloodGlucosesReceived(_ records: [WSBloodGlucoseRecord]) { send("bloodGlucoses", records, GeneratedCodec.toMapWSBloodGlucoseRecord) }
        func onTemperaturesReceived(_ records: [WSTemperatureRecord]) { send("temperatures", records, GeneratedCodec.toMapWSTemperatureRecord) }
        func onPressuresReceived(_ records: [WSPressureRecord]) { send("pressures", records, GeneratedCodec.toMapWSPressureRecord) }
        func onHrvsReceived(_ records: [WSHrvRecord]) { send("hrvs", records, GeneratedCodec.toMapWSHrvRecord) }
        func onMetabolicsReceived(_ records: [WSMetabolicRecord]) { send("metabolics", records, GeneratedCodec.toMapWSMetabolicRecord) }
        func onSportsReceived(_ records: [WSSportRecord]) { send("sports", records, GeneratedCodec.toMapWSSportRecord) }
        func onBodyEnergiesReceived(_ records: [WSBodyEnergyRecord]) { send("bodyEnergies", records, GeneratedCodec.toMapWSBodyEnergyRecord) }
        func onRespiratoryRatesReceived(_ records: [WSRespiratoryRateRecord]) { send("respiratoryRates", records, GeneratedCodec.toMapWSRespiratoryRateRecord) }
        func onSleepApneasReceived(_ records: [WSSleepApneaRecord]) { send("sleepApneas", records, GeneratedCodec.toMapWSSleepApneaRecord) }
    }

    private final class BridgeCommitHook: WSSyncCommitHook {
        private let syncId: String
        private weak var channel: FlutterMethodChannel?
        init(_ syncId: String, channel: FlutterMethodChannel?) {
            self.syncId = syncId
            self.channel = channel
        }
        func commit() async throws {
            guard let ch = channel else { return }
            try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
                DispatchQueue.main.async {
                    ch.invokeMethod("commitHook", arguments: ["syncId": self.syncId]) { res in
                        if let ferr = res as? FlutterError {
                            cont.resume(throwing: WSError(.COMMIT_HOOK_FAILED, ferr.message ?? ferr.code))
                        } else {
                            cont.resume(returning: ())
                        }
                    }
                }
            }
        }
    }

    private func mapErrorToWSError(_ error: Error) -> WSError {
        if let e = error as? WSError { return e }
        if error is CancellationError {
            return WSError(.CONNECT_CANCELLED, error.localizedDescription)
        }
        if let te = error as? TransportException {
            let mappedCodeName = te.transportCode == "TRANSPORT_DISCONNECTED" ? WSErrorCode.NOT_CONNECTED.codeName : te.transportCode
            let code = WSErrorCode.allCases.first { $0.codeName == mappedCodeName } ?? .WRITE_FAILED
            return WSError(code, te.message)
        }
        let msg = error.localizedDescription
        let lower = msg.lowercased()
        let fallbackCode: WSErrorCode
        if lower.contains("powered off") {
            fallbackCode = .BLE_POWERED_OFF
        } else if lower.contains("unauthorized") {
            fallbackCode = .BLE_UNAUTHORIZED
        } else if lower.contains("timed out") || lower.contains("timeout") {
            fallbackCode = .REPLY_TIMEOUT
        } else if lower.contains("not connected") || lower.contains("disconnected") {
            fallbackCode = .NOT_CONNECTED
        } else {
            fallbackCode = .PROTOCOL_DECODE_ERROR
        }
        return WSError(fallbackCode, msg)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        let args = GeneratedCodec.asStrMap(call.arguments)
        Task { [weak self] in
            guard let self = self else { return }
            do {
                let res = try await self.handleMethod(call.method, args: args)
                DispatchQueue.main.async { result(res) }
            } catch {
                let e = self.mapErrorToWSError(error)
                DispatchQueue.main.async {
                    result(FlutterError(code: e.code.codeName, message: e.message, details: GeneratedCodec.wsErrorToMap(e)))
                }
            }
        }
    }

    private func handleMethod(_ method: String, args: [String: Any]) async throws -> Any? {
        switch method {
        case "client.init":
            clientTasks.forEach { $0.cancel() }
            clientTasks.removeAll()
            sessionTasks.values.flatMap { $0 }.forEach { $0.cancel() }
            sessionTasks.removeAll()
            if let old = client { try? await old.dispose() }

            let c = WSBleSdk.createClient()
            client = c
            let cfg = GeneratedCodec.isNull(args["config"]) ? nil : GeneratedCodec.fromMapWSClientConfig(GeneratedCodec.asStrMap(args["config"]))
            let enableLog = (args["enableLogSink"] as? Bool) ?? false
            let sink: WSLogSink? = enableLog ? BridgeLogSink { [weak self] p in self?.emit(p) } : nil
            try await c.`init`(config: cfg, logSink: sink, transport: nil)

            clientTasks = [
                Task { [weak self] in
                    for await st in c.onAdapterStateChanged {
                        self?.emit(["event": "client.adapterState", "state": st.wireValue])
                    }
                },
                Task { [weak self] in
                    for await list in c.onScanResults {
                        self?.emit(["event": "client.scanResults", "devices": list.map(GeneratedCodec.toMapWSScanDevice)])
                    }
                },
                Task { [weak self] in
                    for await err in c.onScanError {
                        self?.emit(["event": "client.scanError", "error": GeneratedCodec.wsErrorToMap(err)])
                    }
                },
                Task { [weak self] in
                    for await snaps in c.onSessionsChanged {
                        self?.emit(["event": "client.sessionsChanged", "sessions": snaps.map(GeneratedCodec.toMapWSSessionSnapshot)])
                    }
                },
                Task { [weak self] in
                    for await ev in c.onAnyDeviceInteractEvent {
                        self?.emit(["event": "client.anyInteract", "payload": GeneratedCodec.toMapWSDeviceInteractEnvelope(ev)])
                    }
                },
            ]
            return ["adapterState": c.adapterState.wireValue]

        case "client.startScan":
            let opts = GeneratedCodec.isNull(args["options"]) ? nil : GeneratedCodec.fromMapWSScanOptions(GeneratedCodec.asStrMap(args["options"]))
            try await requireClient().startScan(options: opts)
            return nil

        case "client.stopScan":
            try await requireClient().stopScan()
            return nil

        case "client.openSession":
            let target = GeneratedCodec.fromMapWSSessionTarget(GeneratedCodec.asStrMap(args["target"]))
            let s = try await requireClient().openSession(target: target)
            attachSessionCollectors(s)
            return [
                "sessionKey": s.sessionKey,
                "deviceId": s.deviceId,
                "mac": s.mac ?? NSNull(),
                "vendor": s.vendor?.wireValue ?? NSNull(),
                "deviceType": s.deviceType.wireValue,
                "state": GeneratedCodec.toMapWSSessionState(s.state),
            ]

        case "client.closeSession":
            let key = (args["macOrDeviceId"] as? String) ?? ""
            if let s = try requireClient().getSession(macOrDeviceId: key) { detachSessionCollectors(s.sessionKey) }
            try await requireClient().closeSession(macOrDeviceId: key)
            return nil

        case "client.closeAllSessions":
            Array(sessionTasks.keys).forEach { detachSessionCollectors($0) }
            try await requireClient().closeAllSessions()
            return nil

        case "client.dispose":
            clientTasks.forEach { $0.cancel() }
            clientTasks.removeAll()
            Array(sessionTasks.keys).forEach { detachSessionCollectors($0) }
            if let c = client { try await c.dispose() }
            client = nil
            return nil

        case "session.connect":
            let s = try requireSession((args["sessionKey"] as? String) ?? "")
            let opts = GeneratedCodec.fromMapWSConnectOptions(GeneratedCodec.asStrMap(args["options"]))
            try await s.connect(options: opts)
            return [
                "mac": s.mac ?? NSNull(),
                "vendor": s.vendor?.wireValue ?? NSNull(),
                "deviceType": s.deviceType.wireValue,
                "state": GeneratedCodec.toMapWSSessionState(s.state),
            ]

        case "session.cancelConnect":
            try await requireSession((args["sessionKey"] as? String) ?? "").cancelConnect()
            return nil

        case "session.authenticate":
            let s = try requireSession((args["sessionKey"] as? String) ?? "")
            let res = try await s.authenticate(userId: (args["userId"] as? String) ?? "", password: args["password"] as? String)
            return GeneratedCodec.toMapWSAuthResult(res)

        case "session.forceBind":
            let s = try requireSession((args["sessionKey"] as? String) ?? "")
            let res = try await s.forceBind(userId: (args["userId"] as? String) ?? "", options: GeneratedCodec.fromMapWSConfirmOptions(GeneratedCodec.asStrMap(args["options"])))
            return GeneratedCodec.toMapWSAuthResult(res)

        case "session.unbind":
            try await requireSession((args["sessionKey"] as? String) ?? "").unbind(options: GeneratedCodec.fromMapWSConfirmOptions(GeneratedCodec.asStrMap(args["options"])))
            return nil

        case "session.factoryReset":
            let s = try requireSession((args["sessionKey"] as? String) ?? "")
            return GeneratedCodec.toMapWSOperationReceipt(try await s.factoryReset(options: GeneratedCodec.fromMapWSConfirmOptions(GeneratedCodec.asStrMap(args["options"]))))

        case "session.disconnect":
            try await requireSession((args["sessionKey"] as? String) ?? "").disconnect()
            return nil

        case "session.readDeviceInfo":
            return GeneratedCodec.toMapWSDeviceInfo(try await requireSession((args["sessionKey"] as? String) ?? "").readDeviceInfo())

        case "session.readCapabilities":
            return GeneratedCodec.toMapWSDeviceCapabilities(try await requireSession((args["sessionKey"] as? String) ?? "").readCapabilities())

        case "session.overrideCapabilities":
            try requireSession((args["sessionKey"] as? String) ?? "").overrideCapabilities(capabilities: GeneratedCodec.fromMapWSDeviceCapabilities(GeneratedCodec.asStrMap(args["capabilities"])))
            return nil

        case "session.readBattery":
            return GeneratedCodec.toMapWSBatteryInfo(try await requireSession((args["sessionKey"] as? String) ?? "").readBattery())

        case "session.shutdown":
            return GeneratedCodec.toMapWSOperationReceipt(try await requireSession((args["sessionKey"] as? String) ?? "").shutdown(options: GeneratedCodec.fromMapWSConfirmOptions(GeneratedCodec.asStrMap(args["options"]))))

        case "session.reboot":
            return GeneratedCodec.toMapWSOperationReceipt(try await requireSession((args["sessionKey"] as? String) ?? "").reboot(options: GeneratedCodec.fromMapWSConfirmOptions(GeneratedCodec.asStrMap(args["options"]))))

        case "session.clearData":
            return GeneratedCodec.toMapWSOperationReceipt(try await requireSession((args["sessionKey"] as? String) ?? "").clearData(options: GeneratedCodec.fromMapWSConfirmOptions(GeneratedCodec.asStrMap(args["options"]))))

        case "session.readRssi":
            return try await requireSession((args["sessionKey"] as? String) ?? "").readRssi()

        case "measure.startHeartRateMeasure":
            let s = try requireSession((args["sessionKey"] as? String) ?? "")
            let cb = makeMeasureCallback((args["callbackId"] as? String) ?? "", GeneratedCodec.toMapWSHeartRateRecord)
            return GeneratedCodec.toMapWSOperationReceipt(try await s.measure.startHeartRateMeasure(callback: cb))

        case "measure.startSpO2Measure":
            let s = try requireSession((args["sessionKey"] as? String) ?? "")
            let cb = makeMeasureCallback((args["callbackId"] as? String) ?? "", GeneratedCodec.toMapWSSpO2Record)
            return GeneratedCodec.toMapWSOperationReceipt(try await s.measure.startSpO2Measure(callback: cb))

        case "measure.startBloodPressureMeasure":
            let s = try requireSession((args["sessionKey"] as? String) ?? "")
            let cb = makeMeasureCallback((args["callbackId"] as? String) ?? "", GeneratedCodec.toMapWSBloodPressureRecord)
            return GeneratedCodec.toMapWSOperationReceipt(try await s.measure.startBloodPressureMeasure(callback: cb, calibrationMode: args["calibrationMode"] as? Bool))

        case "measure.startTemperatureMeasure":
            let s = try requireSession((args["sessionKey"] as? String) ?? "")
            let cb = makeMeasureCallback((args["callbackId"] as? String) ?? "", GeneratedCodec.toMapWSTemperatureRecord)
            return GeneratedCodec.toMapWSOperationReceipt(try await s.measure.startTemperatureMeasure(callback: cb))

        case "measure.startPressureMeasure":
            let s = try requireSession((args["sessionKey"] as? String) ?? "")
            let cb = makeMeasureCallback((args["callbackId"] as? String) ?? "", GeneratedCodec.toMapWSPressureRecord)
            return GeneratedCodec.toMapWSOperationReceipt(try await s.measure.startPressureMeasure(callback: cb))

        case "measure.startHrvMeasure":
            let s = try requireSession((args["sessionKey"] as? String) ?? "")
            let cb = makeMeasureCallback((args["callbackId"] as? String) ?? "", GeneratedCodec.toMapWSHrvRecord)
            return GeneratedCodec.toMapWSOperationReceipt(try await s.measure.startHrvMeasure(callback: cb))

        case "measure.startBloodGlucoseMeasure":
            let s = try requireSession((args["sessionKey"] as? String) ?? "")
            let cb = makeMeasureCallback((args["callbackId"] as? String) ?? "", GeneratedCodec.toMapWSBloodGlucoseRecord)
            return GeneratedCodec.toMapWSOperationReceipt(try await s.measure.startBloodGlucoseMeasure(callback: cb))

        case "data.syncHealthData":
            let s = try requireSession((args["sessionKey"] as? String) ?? "")
            let syncId = (args["syncId"] as? String) ?? ""
            let hasHook = (args["hasCommitHook"] as? Bool) ?? false
            let listener = BridgeSyncListener(syncId) { [weak self] p in self?.emit(p) }
            let hook: WSSyncCommitHook? = hasHook ? BridgeCommitHook(syncId, channel: methodChannel) : nil
            try await s.data.syncHealthData(listener: listener, commitHook: hook)
            return nil

        case "audio.downloadAudioFile":
            let s = try requireSession((args["sessionKey"] as? String) ?? "")
            let prog: WSProgressCallback? = (args["progressId"] as? String).map { BridgeProgressCallback($0) { [weak self] p in self?.emit(p) } }
            return GeneratedCodec.toMapWSAudioFileData(try await s.audio.downloadAudioFile(fileName: (args["fileName"] as? String) ?? "", onProgress: prog))

        case "watchFace.pushCustomWatchFace":
            let s = try requireSession((args["sessionKey"] as? String) ?? "")
            let prog: WSProgressCallback? = (args["progressId"] as? String).map { BridgeProgressCallback($0) { [weak self] p in self?.emit(p) } }
            try await s.watchFace.pushCustomWatchFace(payload: GeneratedCodec.fromMapWSCustomWatchFacePayload(GeneratedCodec.asStrMap(args["payload"])), onProgress: prog)
            return nil

        case "ota.startOta":
            let s = try requireSession((args["sessionKey"] as? String) ?? "")
            let prog: WSProgressCallback? = (args["progressId"] as? String).map { BridgeProgressCallback($0) { [weak self] p in self?.emit(p) } }
            let fw = GeneratedCodec.asData(args["firmwareBytes"] ?? args["firmware"])
            let opts = GeneratedCodec.isNull(args["options"]) ? nil : GeneratedCodec.fromMapWSOtaOptions(GeneratedCodec.asStrMap(args["options"]))
            try await s.ota.startOta(firmwareBytes: fw, options: opts, onProgress: prog)
            return nil

        default:
            let (handled, value) = try await GeneratedCodec.dispatch(method: method, args: args, client: try requireClient(), getSession: requireSession)
            if handled { return value }
            throw WSError(.SDK_NOT_IMPLEMENTED, "Unhandled bridge method: \(method)")
        }
    }
}
