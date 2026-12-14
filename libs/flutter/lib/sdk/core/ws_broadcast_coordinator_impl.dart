import '../generated/ws_enums.dart';
import '../generated/ws_errors.dart';
import '../generated/ws_interfaces.dart';
import '../generated/ws_models.dart';

class WSBroadcastCoordinatorImpl implements WSBroadcastCoordinator {
  WSBroadcastCoordinatorImpl(this._getSessions);
  final List<WSSession> Function() _getSessions;

  Future<WSBroadcastReport> _fanOut(Future<WSOperationReceipt> Function(WSSession) op) async {
    final succeeded = <String, WSOperationReceipt>{};
    final skipped = <String, WSBroadcastSkipReason>{};
    final failed = <String, WSError>{};

    await Future.wait(_getSessions().map((s) async {
      if (s.state.phase != WSSessionPhase.ready) {
        skipped[s.sessionKey] = WSBroadcastSkipReason.notReady;
        return;
      }
      try {
        succeeded[s.sessionKey] = await op(s);
      } on WSError catch (e) {
        if (e.code == WSErrorCode.FEATURE_NOT_SUPPORTED) {
          skipped[s.sessionKey] = WSBroadcastSkipReason.unsupported;
        } else {
          failed[s.sessionKey] = e;
        }
      } catch (e) {
        failed[s.sessionKey] = WSError(WSErrorCode.WRITE_FAILED, e.toString(), deviceId: s.sessionKey, cause: e);
      }
    }));

    return WSBroadcastReport(succeeded: succeeded, skipped: skipped, failed: failed);
  }

  @override
  Future<WSBroadcastReport> syncTime([WSTimeSyncParams? time]) => _fanOut((s) => s.settings.syncTime(time));
  @override
  Future<WSBroadcastReport> setUserProfile(WSUserProfile profile) => _fanOut((s) => s.settings.setUserProfile(profile));
  @override
  Future<WSBroadcastReport> setDisplayFormat(WSDisplayFormat format) => _fanOut((s) => s.settings.setDisplayFormat(format));
  @override
  Future<WSBroadcastReport> setUnits(WSMeasurementUnits units) => _fanOut((s) => s.settings.setUnits(units));
  @override
  Future<WSBroadcastReport> pushIncomingCall(WSIncomingCall call) => _fanOut((s) => s.interact.pushIncomingCall(call));
  @override
  Future<WSBroadcastReport> updateCallState(WSCallState state) => _fanOut((s) => s.interact.updateCallState(state));
  @override
  Future<WSBroadcastReport> pushMessage(WSAppMessage message) => _fanOut((s) => s.interact.pushMessage(message));
  @override
  Future<WSBroadcastReport> pushWeather(WSWeatherPayload weather) => _fanOut((s) => s.interact.pushWeather(weather));
}
