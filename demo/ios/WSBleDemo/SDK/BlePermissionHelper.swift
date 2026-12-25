import CoreBluetooth
import Foundation
import UIKit

enum BlePermissionHelper {
    static func authorization() -> CBManagerAuthorization {
        CBManager.authorization
    }

    static func isGranted() -> Bool {
        switch authorization() {
        case .allowedAlways:
            return true
        case .notDetermined:
            return true
        default:
            return false
        }
    }

    static func isDenied() -> Bool {
        switch authorization() {
        case .denied, .restricted:
            return true
        default:
            return false
        }
    }

    static func deniedHint() -> String {
        "需要蓝牙权限才能发现和连接设备。请授权；若已拒绝，请前往系统设置开启。"
    }

    static func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
