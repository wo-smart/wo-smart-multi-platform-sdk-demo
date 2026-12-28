package com.wosmart.ble.flutter

import android.content.Context
import android.os.Handler
import android.os.Looper
import com.wosmart.ble.sdk.core.WSBleSdk
import com.wosmart.ble.sdk.generated.*
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import java.util.concurrent.ConcurrentHashMap

/**
 * Closed-source Flutter Android Plugin bridge.
 * Contains zero BLE protocol logic; delegates 100% to binary `ws-ble-sdk-android.aar`.
 */
class WsBleSdkPlugin : FlutterPlugin, MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
    private lateinit var appContext: Context
    private lateinit var methodChannel: MethodChannel
    private lateinit var eventChannel: EventChannel

    private val mainHandler = Handler(Looper.getMainLooper())
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    @Volatile
    private var eventSink: EventChannel.EventSink? = null
    private var client: WSBleClient? = null
    private val clientJobs = mutableListOf<Job>()
    private val sessionJobs = ConcurrentHashMap<String, List<Job>>()

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext
        methodChannel = MethodChannel(binding.binaryMessenger, "com.wosmart.ble/methods")
        methodChannel.setMethodCallHandler(this)
        eventChannel = EventChannel(binding.binaryMessenger, "com.wosmart.ble/events")
        eventChannel.setStreamHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
        eventSink = null
        scope.cancel()
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    private fun emit(payload: Map<String, Any?>) {
        mainHandler.post { eventSink?.success(payload) }
    }

    private fun requireClient(): WSBleClient =
        client ?: throw WSError(WSErrorCode.NOT_INITIALIZED, "WSBleClient is not initialized")

    private fun requireSession(key: String): WSSession =
        requireClient().getSession(key)
            ?: throw WSError(WSErrorCode.NOT_CONNECTED, "Session not found: $key")

    private fun attachSessionCollectors(s: WSSession) {
        if (sessionJobs.containsKey(s.sessionKey)) return
        val jobs = listOf(
            scope.launch {
                s.onStateChanged.collect { st ->
                    emit(mapOf("event" to "session.stateChanged", "sessionKey" to s.sessionKey, "state" to toMapWSSessionState(st)))
                }
            },
            scope.launch {
                s.sport.onSportEvent.collect { ev ->
                    emit(mapOf("event" to "sport.onSportEvent", "sessionKey" to s.sessionKey, "payload" to toMapWSSportEvent(ev)))
                }
            },
            scope.launch {
                s.interact.onInteractEvent.collect { ev ->
                    emit(mapOf("event" to "interact.onInteractEvent", "sessionKey" to s.sessionKey, "payload" to toMapWSInteractEvent(ev)))
                }
            },
            scope.launch {
                s.audio.onAudioEvent.collect { ev ->
                    emit(mapOf("event" to "audio.onAudioEvent", "sessionKey" to s.sessionKey, "payload" to toMapWSAudioEvent(ev)))
                }
            },
        )
        sessionJobs[s.sessionKey] = jobs
    }

    private fun detachSessionCollectors(key: String) {
        sessionJobs.remove(key)?.forEach { it.cancel() }
    }

    private fun <T> makeMeasureCallback(cbId: String, toMap: (T) -> Map<String, Any?>): WSMeasureCallback<T> =
        object : WSMeasureCallback<T> {
            override fun onRealtimeValue(data: T) {
                emit(mapOf("event" to "measure.callback", "callbackId" to cbId, "kind" to "realtime", "data" to toMap(data)))
            }

            override fun onCompleted(data: T) {
                emit(mapOf("event" to "measure.callback", "callbackId" to cbId, "kind" to "completed", "data" to toMap(data)))
            }

            override fun onFailed(error: WSError) {
                emit(mapOf("event" to "measure.callback", "callbackId" to cbId, "kind" to "failed", "error" to wsErrorToMap(error)))
            }
        }

    private fun makeProgressCallback(progId: String?): WSProgressCallback? {
        if (progId == null) return null
        return object : WSProgressCallback {
            override fun onProgress(progress: WSTransferProgress) {
                emit(mapOf("event" to "transfer.progress", "progressId" to progId, "progress" to toMapWSTransferProgress(progress)))
            }
        }
    }

    private fun mapThrowableToWSError(t: Throwable): WSError {
        if (t is WSError) return t
        if (t is kotlinx.coroutines.TimeoutCancellationException) {
            return WSError(WSErrorCode.REPLY_TIMEOUT, t.message ?: "Operation timed out")
        }
        if (t is kotlinx.coroutines.CancellationException) {
            return WSError(WSErrorCode.CONNECT_CANCELLED, t.message ?: "Operation cancelled")
        }
        if (t is com.wosmart.ble.transport.TransportException) {
            val mappedCodeName = when (t.transportCode) {
                "TRANSPORT_DISCONNECTED" -> WSErrorCode.NOT_CONNECTED.codeName
                else -> t.transportCode
            }
            val code = WSErrorCode.entries.firstOrNull { it.codeName == mappedCodeName }
                ?: WSErrorCode.WRITE_FAILED
            return WSError(code, t.message, nativeCode = t.nativeCode)
        }
        val msg = t.message ?: t.toString()
        val fallbackCode = when {
            msg.contains("powered off", ignoreCase = true) -> WSErrorCode.BLE_POWERED_OFF
            msg.contains("unauthorized", ignoreCase = true) -> WSErrorCode.BLE_UNAUTHORIZED
            msg.contains("timed out", ignoreCase = true) || msg.contains("timeout", ignoreCase = true) -> WSErrorCode.REPLY_TIMEOUT
            msg.contains("not connected", ignoreCase = true) || msg.contains("disconnected", ignoreCase = true) -> WSErrorCode.NOT_CONNECTED
            msg.contains("writeCharacteristic", ignoreCase = true) -> WSErrorCode.WRITE_FAILED
            else -> WSErrorCode.PROTOCOL_DECODE_ERROR
        }
        return WSError(fallbackCode, msg)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val args = asStrMap(call.arguments)
        scope.launch {
            try {
                val res = handleMethod(call.method, args)
                mainHandler.post { result.success(res) }
            } catch (t: Throwable) {
                val err = mapThrowableToWSError(t)
                mainHandler.post { result.error(err.code.codeName, err.message, wsErrorToMap(err)) }
            }
        }
    }

    private suspend fun handleMethod(method: String, args: Map<String, Any?>): Any? {
        when (method) {
            "client.init" -> {
                clientJobs.forEach { it.cancel() }
                clientJobs.clear()
                sessionJobs.values.flatten().forEach { it.cancel() }
                sessionJobs.clear()
                client?.let { runCatching { it.dispose() } }

                val c = WSBleSdk.createClient(context = appContext)
                client = c
                val cfg = args["config"]?.let { fromMapWSClientConfig(asStrMap(it)) }
                val enableLog = args["enableLogSink"] as? Boolean ?: false
                val logSink = if (enableLog) {
                    object : WSLogSink {
                        override fun onLog(entry: WSLogEntry) {
                            emit(mapOf("event" to "client.log", "entry" to toMapWSLogEntry(entry)))
                        }
                    }
                } else null
                c.init(cfg, logSink, null)

                clientJobs += scope.launch {
                    c.onAdapterStateChanged.collect { st ->
                        emit(mapOf("event" to "client.adapterState", "state" to st.wireValue))
                    }
                }
                clientJobs += scope.launch {
                    c.onScanResults.collect { list ->
                        emit(mapOf("event" to "client.scanResults", "devices" to list.map { toMapWSScanDevice(it) }))
                    }
                }
                clientJobs += scope.launch {
                    c.onScanError.collect { err ->
                        emit(mapOf("event" to "client.scanError", "error" to wsErrorToMap(err)))
                    }
                }
                clientJobs += scope.launch {
                    c.onSessionsChanged.collect { snaps ->
                        emit(mapOf("event" to "client.sessionsChanged", "sessions" to snaps.map { toMapWSSessionSnapshot(it) }))
                    }
                }
                clientJobs += scope.launch {
                    c.onAnyDeviceInteractEvent.collect { ev ->
                        emit(mapOf("event" to "client.anyInteract", "payload" to toMapWSDeviceInteractEnvelope(ev)))
                    }
                }
                return mapOf("adapterState" to c.adapterState.wireValue)
            }
            "client.startScan" -> {
                val opts = args["options"]?.let { fromMapWSScanOptions(asStrMap(it)) }
                requireClient().startScan(opts)
                return null
            }
            "client.stopScan" -> {
                requireClient().stopScan()
                return null
            }
            "client.openSession" -> {
                val target = fromMapWSSessionTarget(asStrMap(args["target"]))
                val s = requireClient().openSession(target)
                attachSessionCollectors(s)
                return mapOf(
                    "sessionKey" to s.sessionKey,
                    "deviceId" to s.deviceId,
                    "mac" to s.mac,
                    "vendor" to s.vendor?.wireValue,
                    "deviceType" to s.deviceType.wireValue,
                    "state" to toMapWSSessionState(s.state),
                )
            }
            "client.closeSession" -> {
                val key = args["macOrDeviceId"] as? String ?: ""
                requireClient().getSession(key)?.let { detachSessionCollectors(it.sessionKey) }
                requireClient().closeSession(key)
                return null
            }
            "client.closeAllSessions" -> {
                sessionJobs.keys.toList().forEach { detachSessionCollectors(it) }
                requireClient().closeAllSessions()
                return null
            }
            "client.dispose" -> {
                clientJobs.forEach { it.cancel() }
                clientJobs.clear()
                sessionJobs.keys.toList().forEach { detachSessionCollectors(it) }
                client?.dispose()
                client = null
                return null
            }
            "session.connect" -> {
                val s = requireSession(args["sessionKey"] as? String ?: "")
                val opts = fromMapWSConnectOptions(asStrMap(args["options"]))
                s.connect(opts)
                return mapOf(
                    "mac" to s.mac,
                    "vendor" to s.vendor?.wireValue,
                    "deviceType" to s.deviceType.wireValue,
                    "state" to toMapWSSessionState(s.state),
                )
            }
            "session.cancelConnect" -> { requireSession(args["sessionKey"] as? String ?: "").cancelConnect(); return null }
            "session.authenticate" -> {
                val s = requireSession(args["sessionKey"] as? String ?: "")
                return toMapWSAuthResult(s.authenticate(args["userId"] as? String ?: "", args["password"] as? String))
            }
            "session.forceBind" -> {
                val s = requireSession(args["sessionKey"] as? String ?: "")
                return toMapWSAuthResult(s.forceBind(args["userId"] as? String ?: "", fromMapWSConfirmOptions(asStrMap(args["options"]))))
            }
            "session.unbind" -> {
                requireSession(args["sessionKey"] as? String ?: "").unbind(fromMapWSConfirmOptions(asStrMap(args["options"])))
                return null
            }
            "session.factoryReset" -> {
                val s = requireSession(args["sessionKey"] as? String ?: "")
                return toMapWSOperationReceipt(s.factoryReset(fromMapWSConfirmOptions(asStrMap(args["options"]))))
            }
            "session.disconnect" -> { requireSession(args["sessionKey"] as? String ?: "").disconnect(); return null }
            "session.readDeviceInfo" -> return toMapWSDeviceInfo(requireSession(args["sessionKey"] as? String ?: "").readDeviceInfo())
            "session.readCapabilities" -> return toMapWSDeviceCapabilities(requireSession(args["sessionKey"] as? String ?: "").readCapabilities())
            "session.overrideCapabilities" -> {
                requireSession(args["sessionKey"] as? String ?: "").overrideCapabilities(fromMapWSDeviceCapabilities(asStrMap(args["capabilities"])))
                return null
            }
            "session.readBattery" -> return toMapWSBatteryInfo(requireSession(args["sessionKey"] as? String ?: "").readBattery())
            "session.shutdown" -> return toMapWSOperationReceipt(requireSession(args["sessionKey"] as? String ?: "").shutdown(fromMapWSConfirmOptions(asStrMap(args["options"]))))
            "session.reboot" -> return toMapWSOperationReceipt(requireSession(args["sessionKey"] as? String ?: "").reboot(fromMapWSConfirmOptions(asStrMap(args["options"]))))
            "session.clearData" -> return toMapWSOperationReceipt(requireSession(args["sessionKey"] as? String ?: "").clearData(fromMapWSConfirmOptions(asStrMap(args["options"]))))
            "session.readRssi" -> return requireSession(args["sessionKey"] as? String ?: "").readRssi()

            /* Callback-bearing measure methods */
            "measure.startHeartRateMeasure" -> {
                val s = requireSession(args["sessionKey"] as? String ?: "")
                return toMapWSOperationReceipt(s.measure.startHeartRateMeasure(makeMeasureCallback(args["callbackId"] as String, ::toMapWSHeartRateRecord)))
            }
            "measure.startSpO2Measure" -> {
                val s = requireSession(args["sessionKey"] as? String ?: "")
                return toMapWSOperationReceipt(s.measure.startSpO2Measure(makeMeasureCallback(args["callbackId"] as String, ::toMapWSSpO2Record)))
            }
            "measure.startBloodPressureMeasure" -> {
                val s = requireSession(args["sessionKey"] as? String ?: "")
                return toMapWSOperationReceipt(s.measure.startBloodPressureMeasure(makeMeasureCallback(args["callbackId"] as String, ::toMapWSBloodPressureRecord), args["calibrationMode"] as? Boolean))
            }
            "measure.startTemperatureMeasure" -> {
                val s = requireSession(args["sessionKey"] as? String ?: "")
                return toMapWSOperationReceipt(s.measure.startTemperatureMeasure(makeMeasureCallback(args["callbackId"] as String, ::toMapWSTemperatureRecord)))
            }
            "measure.startPressureMeasure" -> {
                val s = requireSession(args["sessionKey"] as? String ?: "")
                return toMapWSOperationReceipt(s.measure.startPressureMeasure(makeMeasureCallback(args["callbackId"] as String, ::toMapWSPressureRecord)))
            }
            "measure.startHrvMeasure" -> {
                val s = requireSession(args["sessionKey"] as? String ?: "")
                return toMapWSOperationReceipt(s.measure.startHrvMeasure(makeMeasureCallback(args["callbackId"] as String, ::toMapWSHrvRecord)))
            }
            "measure.startBloodGlucoseMeasure" -> {
                val s = requireSession(args["sessionKey"] as? String ?: "")
                return toMapWSOperationReceipt(s.measure.startBloodGlucoseMeasure(makeMeasureCallback(args["callbackId"] as String, ::toMapWSBloodGlucoseRecord)))
            }

            /* Data sync with listener + reverse commitHook */
            "data.syncHealthData" -> {
                val s = requireSession(args["sessionKey"] as? String ?: "")
                val syncId = args["syncId"] as String
                val hasCommitHook = args["hasCommitHook"] as? Boolean ?: false
                val listener = object : WSSyncDataListener {
                    private fun <T> send(kind: String, list: List<T>, enc: (T) -> Map<String, Any?>) {
                        if (list.isNotEmpty()) emit(mapOf("event" to "sync.data", "syncId" to syncId, "kind" to kind, "records" to list.map(enc)))
                    }
                    override fun onStepsReceived(records: List<WSStepRecord>) = send("steps", records, ::toMapWSStepRecord)
                    override fun onSleepsReceived(records: List<WSSleepSession>) = send("sleeps", records, ::toMapWSSleepSession)
                    override fun onSleepPointsReceived(records: List<WSSleepPoint>) = send("sleepPoints", records, ::toMapWSSleepPoint)
                    override fun onHeartRatesReceived(records: List<WSHeartRateRecord>) = send("heartRates", records, ::toMapWSHeartRateRecord)
                    override fun onBloodPressuresReceived(records: List<WSBloodPressureRecord>) = send("bloodPressures", records, ::toMapWSBloodPressureRecord)
                    override fun onSpO2sReceived(records: List<WSSpO2Record>) = send("spO2s", records, ::toMapWSSpO2Record)
                    override fun onBloodGlucosesReceived(records: List<WSBloodGlucoseRecord>) = send("bloodGlucoses", records, ::toMapWSBloodGlucoseRecord)
                    override fun onTemperaturesReceived(records: List<WSTemperatureRecord>) = send("temperatures", records, ::toMapWSTemperatureRecord)
                    override fun onPressuresReceived(records: List<WSPressureRecord>) = send("pressures", records, ::toMapWSPressureRecord)
                    override fun onHrvsReceived(records: List<WSHrvRecord>) = send("hrvs", records, ::toMapWSHrvRecord)
                    override fun onMetabolicsReceived(records: List<WSMetabolicRecord>) = send("metabolics", records, ::toMapWSMetabolicRecord)
                    override fun onSportsReceived(records: List<WSSportRecord>) = send("sports", records, ::toMapWSSportRecord)
                    override fun onBodyEnergiesReceived(records: List<WSBodyEnergyRecord>) = send("bodyEnergies", records, ::toMapWSBodyEnergyRecord)
                    override fun onRespiratoryRatesReceived(records: List<WSRespiratoryRateRecord>) = send("respiratoryRates", records, ::toMapWSRespiratoryRateRecord)
                    override fun onSleepApneasReceived(records: List<WSSleepApneaRecord>) = send("sleepApneas", records, ::toMapWSSleepApneaRecord)
                }
                val hook = if (hasCommitHook) {
                    object : WSSyncCommitHook {
                        override suspend fun commit() {
                            val deferred = CompletableDeferred<Unit>()
                            mainHandler.post {
                                methodChannel.invokeMethod("commitHook", mapOf("syncId" to syncId), object : MethodChannel.Result {
                                    override fun success(r: Any?) { deferred.complete(Unit) }
                                    override fun error(c: String, m: String?, d: Any?) {
                                        deferred.completeExceptionally(WSError(WSErrorCode.COMMIT_HOOK_FAILED, m ?: c))
                                    }
                                    override fun notImplemented() { deferred.complete(Unit) }
                                })
                            }
                            deferred.await()
                        }
                    }
                } else null
                s.data.syncHealthData(listener, hook)
                return null
            }

            /* Progress-bearing transfer methods */
            "audio.downloadAudioFile" -> {
                val s = requireSession(args["sessionKey"] as? String ?: "")
                return toMapWSAudioFileData(s.audio.downloadAudioFile(args["fileName"] as? String ?: "", makeProgressCallback(args["progressId"] as? String)))
            }
            "watchFace.pushCustomWatchFace" -> {
                val s = requireSession(args["sessionKey"] as? String ?: "")
                s.watchFace.pushCustomWatchFace(fromMapWSCustomWatchFacePayload(asStrMap(args["payload"])), makeProgressCallback(args["progressId"] as? String))
                return null
            }
            "ota.startOta" -> {
                val s = requireSession(args["sessionKey"] as? String ?: "")
                val fw = asByteArray(args["firmwareBytes"] ?: args["firmware"])
                val opts = args["options"]?.let { fromMapWSOtaOptions(asStrMap(it)) }
                s.ota.startOta(fw, opts, makeProgressCallback(args["progressId"] as? String))
                return null
            }
        }

        val (handled, value) = GeneratedDispatcher.dispatch(method, args, requireClient(), ::requireSession)
        if (handled) return value
        throw WSError(WSErrorCode.SDK_NOT_IMPLEMENTED, "Unhandled bridge method: $method")
    }
}
