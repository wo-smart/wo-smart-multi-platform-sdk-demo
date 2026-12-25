import Foundation
import WSBleSDK

/// 防止 `refreshPortrait` 在 `onStateChanged` 风暴中被反复触发。
final class PortraitRefreshGuard {
    private var lastPhase: [String: WSSessionPhase] = [:]
    private(set) var refreshingPortraitKeys: Set<String> = []
    private(set) var portraitLoadedKeys: Set<String> = []

    func seed(sessionKey: String, phase: WSSessionPhase) {
        if lastPhase[sessionKey] == nil {
            lastPhase[sessionKey] = phase
        }
    }

    /// 记录每个 sessionKey 的 lastPhase，仅在从非 ready 跃迁进入 ready 时返回 true。
    @discardableResult
    func onPhaseChanged(sessionKey: String, phase: WSSessionPhase) -> Bool {
        let previous = lastPhase[sessionKey]
        lastPhase[sessionKey] = phase
        if phase != .ready {
            portraitLoadedKeys.remove(sessionKey)
        }
        return previous != .ready && phase == .ready
    }

    func beginRefresh(sessionKey: String, force: Bool) -> Bool {
        if refreshingPortraitKeys.contains(sessionKey) { return false }
        if !force && portraitLoadedKeys.contains(sessionKey) { return false }
        refreshingPortraitKeys.insert(sessionKey)
        return true
    }

    func finishRefresh(sessionKey: String, success: Bool) {
        refreshingPortraitKeys.remove(sessionKey)
        if success {
            portraitLoadedKeys.insert(sessionKey)
        }
    }

    func reset() {
        lastPhase.removeAll()
        refreshingPortraitKeys.removeAll()
        portraitLoadedKeys.removeAll()
    }
}
