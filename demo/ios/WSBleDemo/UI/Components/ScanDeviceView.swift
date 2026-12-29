import SwiftUI
import WSBleSDK

/// 全屏二级扫描页（非弹窗 Sheet），支持去重节流展示与一键停扫/重扫。
struct ScanDeviceView: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let onBack: () -> Void
    let onConnect: (WSScanDevice) -> Void

    var body: some View {
        let _ = controller.ui.isEnglish
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button(action: onBack) {
                    Text(DisplayLabels.t("← 返回", "← Back"))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(palette.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(palette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .accessibilityIdentifier("scan_back_button")

                Spacer()

                Text(DisplayLabels.t("扫描附近设备", "Scan Nearby Devices"))
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundColor(palette.text1)

                Spacer()

                WSButton(
                    controller.ui.scanning ? DisplayLabels.t("停止", "Stop") : DisplayLabels.t("重扫", "Rescan"),
                    tone: controller.ui.scanning ? .ghost : .soft,
                    compact: true,
                    identifier: "scan_toggle_button"
                ) {
                    Task {
                        if controller.ui.scanning {
                            await controller.stopScan()
                        } else {
                            await controller.startScan()
                        }
                    }
                }
            }
            .padding(.top, 8)

            Text(
                controller.ui.scanning
                    ? DisplayLabels.t("正在扫描附近穿戴设备…", "Scanning for nearby wearables...")
                    : DisplayLabels.t("扫描已停止，点击右上角可重新扫描", "Scan stopped. Tap Rescan above to search again.")
            )
            .font(.system(size: 12))
            .foregroundColor(palette.text2)

            if controller.ui.scanDevices.isEmpty {
                EmptyChartHint(
                    title: DisplayLabels.t("尚未发现设备", "No Devices Found Yet"),
                    subtitle: DisplayLabels.t(
                        "请确认蓝牙已开启，并让穿戴设备靠近手机。",
                        "Ensure Bluetooth is on and keep the wearable close."
                    )
                )
                .padding(.top, 8)
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(controller.ui.scanDevices, id: \.deviceId) { device in
                            Button {
                                onConnect(device)
                            } label: {
                                HStack(alignment: .center, spacing: 10) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(palette.subtle)
                                        Image(DeviceCategory.fromDeviceType(device.deviceType).singleImageName)
                                            .resizable()
                                            .scaledToFit()
                                            .padding(5)
                                    }
                                    .frame(width: 44, height: 44)

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(DisplayLabels.displayText(device.name, fallback: DisplayLabels.t("未命名设备", "Unnamed Device")))
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundColor(palette.text1)
                                            .lineLimit(1)
                                        Text(device.mac ?? device.deviceId)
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
                                .padding(13)
                                .background(palette.card)
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(palette.border, lineWidth: 1))
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                            .accessibilityIdentifier("scan_device_\(device.deviceId)")
                        }
                    }
                    .padding(.bottom, 24)
                }
            }
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.canvas.ignoresSafeArea())
        .task {
            await controller.startScan()
        }
        .onDisappear {
            Task { await controller.stopScan() }
        }
    }
}
