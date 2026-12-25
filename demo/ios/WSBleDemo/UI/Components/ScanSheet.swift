import SwiftUI
import WSBleSDK

struct ScanSheet: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("扫描附近设备")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(palette.text1)
                    Text(controller.ui.scanning ? "正在扫描，结果已按设备去重" : "扫描已停止")
                        .font(.system(size: 12))
                        .foregroundColor(palette.text2)
                }
                Spacer()
                WSButton("关闭", tone: .ghost, identifier: "scan_close_button") {
                    Task { await controller.closeScanSheet() }
                }
            }
            if controller.ui.scanDevices.isEmpty {
                HintText("尚未发现设备。请确认蓝牙已开启，并让穿戴设备靠近手机。")
                    .padding(.top, 12)
            } else {
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(controller.ui.scanDevices, id: \.deviceId) { device in
                            Button {
                                Task { await controller.connect(device) }
                            } label: {
                                HStack(alignment: .center, spacing: 10) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(DisplayLabels.displayText(device.name, fallback: "未命名设备"))
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundColor(palette.text1)
                                            .lineLimit(1)
                                        Text("\(device.mac ?? device.deviceId)")
                                            .font(.system(size: 11))
                                            .foregroundColor(palette.text3)
                                            .lineLimit(1)
                                        Text("\(DisplayLabels.vendor(device.vendor)) · \(DisplayLabels.deviceType(device.deviceType))")
                                            .font(.system(size: 11))
                                            .foregroundColor(palette.text2)
                                    }
                                    Spacer()
                                    Text("\(device.rssi) dBm")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(palette.primary)
                                }
                                .padding(12)
                                .background(palette.subtle)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                            .accessibilityIdentifier("scan_device_\(device.deviceId)")
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .background(palette.card)
    }
}
