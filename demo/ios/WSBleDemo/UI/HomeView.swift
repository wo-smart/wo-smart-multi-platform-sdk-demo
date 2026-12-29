import SwiftUI
import WSBleSDK

struct HomeView: View {
    @EnvironmentObject private var controller: DemoController
    @State private var detailWorkout: WSSportRecord?

    var body: some View {
        let _ = controller.ui.isEnglish
        let palette = controller.ui.darkTheme ? WSPalette.dark : WSPalette.light
        let online = controller.ui.sessions.filter { $0.snapshot.state.phase == .ready }.count

        ZStack(alignment: .bottom) {
            palette.canvas.ignoresSafeArea()

            if controller.scanVisible {
                ScanDeviceView(
                    onBack: { Task { await controller.closeScanPage() } },
                    onConnect: { device in
                        Task { await controller.connect(device) }
                    }
                )
            } else if let record = detailWorkout {
                let activeDev = controller.ui.sessions.first { $0.snapshot.sessionKey == controller.ui.currentSessionKey }
                let devName = activeDev.map { DisplayLabels.displayText($0.name, fallback: $0.snapshot.deviceId) }
                    ?? controller.ui.activeCategory.title
                SportDetailView(
                    record: record,
                    deviceName: devName,
                    onBack: { detailWorkout = nil }
                )
            } else {
                VStack(spacing: 0) {
                    topBar(palette: palette, online: online)
                    Group {
                        switch controller.selectedTab {
                        case .hub:
                            DeviceHubView { category in
                                controller.selectCategory(category)
                                Task { await controller.selectTab(.workspace) }
                            }
                        case .workspace:
                            CategoryWorkspaceView(
                                onOpenScan: {
                                    if !controller.ui.permissionsGranted {
                                        Task { await controller.requestPermissions() }
                                    } else {
                                        controller.openScanPage()
                                    }
                                },
                                onOpenSportDetail: { record in
                                    detailWorkout = record
                                }
                            )
                        }
                    }
                    .padding(.bottom, 92)
                }

                floatingTwoTabNav(palette: palette, onlineCount: online)
            }

            dialogs
        }
        .environment(\.wsPalette, palette)
        .preferredColorScheme(controller.ui.darkTheme ? .dark : .light)
        .task {
            await controller.bootstrap()
        }
        .onChange(of: controller.ui.snackbar) { message in
            guard message != nil else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                controller.consumeSnackbar()
            }
        }
        .overlay(alignment: .bottom) {
            if let snackbar = controller.ui.snackbar {
                Text(snackbar)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(palette.text1)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(palette.card)
                    .clipShape(Capsule())
                    .shadow(color: Color.black.opacity(0.14), radius: 10, y: 4)
                    .padding(.bottom, 100)
                    .accessibilityIdentifier("snackbar")
            }
        }
    }

    private func topBar(palette: WSPalette, online: Int) -> some View {
        let btOn = controller.ui.adapterState == .poweredOn
        let title = controller.selectedTab == .hub
            ? DisplayLabels.t("设备", "Devices")
            : controller.ui.activeCategory.title
        let btLabel = bluetoothLabel(state: controller.ui.adapterState, online: online)

        return HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 23, weight: .heavy))
                    .foregroundColor(palette.text1)
                    .lineLimit(1)

                Button {
                    controller.toast(btLabel)
                } label: {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(btOn ? palette.emerald : palette.coral)
                            .frame(width: 6, height: 6)
                        Text(btLabel)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(btOn ? palette.emerald : palette.coral)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(btOn ? palette.emeraldSoft : palette.coralSoft)
                    .clipShape(Capsule())
                }
                .accessibilityIdentifier("bluetooth_status_capsule")
            }

            Spacer(minLength: 4)

            HStack(spacing: 7) {
                WSButton(
                    controller.ui.isEnglish ? "+ Scan" : "＋ 扫描",
                    tone: .primary,
                    compact: true,
                    identifier: "top_scan_button"
                ) {
                    if !controller.ui.permissionsGranted {
                        Task { await controller.requestPermissions() }
                    } else {
                        controller.openScanPage()
                    }
                }

                Button {
                    controller.toggleLocale()
                } label: {
                    Text(controller.ui.isEnglish ? "中" : "EN")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(palette.primary)
                        .padding(.horizontal, 9)
                        .frame(height: 34)
                        .background(palette.card)
                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(palette.border, lineWidth: 1))
                        .clipShape(RoundedRectangle(cornerRadius: 11))
                }
                .accessibilityIdentifier("locale_toggle_button")

                Button {
                    controller.toggleDarkTheme()
                } label: {
                    Image(systemName: controller.ui.darkTheme ? "sun.max.fill" : "moon.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(palette.text1)
                        .frame(width: 34, height: 34)
                        .background(palette.card)
                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(palette.border, lineWidth: 1))
                        .clipShape(RoundedRectangle(cornerRadius: 11))
                }
                .accessibilityLabel(DisplayLabels.t("切换深浅色", "Toggle Theme"))
                .accessibilityIdentifier("theme_toggle_button")
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 8)
    }

    private func floatingTwoTabNav(palette: WSPalette, onlineCount: Int) -> some View {
        let cat = controller.ui.activeCategory
        let catSessions = controller.ui.sessions.filter { DeviceCategory.fromDeviceType($0.snapshot.deviceType) == cat }
        let active = catSessions.first { $0.snapshot.sessionKey == controller.ui.currentSessionKey } ?? catSessions.first
        let tab2Title = active.map {
            "\(cat.shortTitle) · \(DisplayLabels.displayText($0.name, fallback: $0.snapshot.deviceId))"
        } ?? cat.title
        let isActiveReady = active?.snapshot.state.phase == .ready
        let tab2Sub: String = {
            if let active, isActiveReady {
                let bat = active.snapshot.state.battery.map { " · \($0.percent)%" } ?? ""
                return DisplayLabels.t("已连接", "Online") + bat
            }
            return DisplayLabels.t("未连接 · 点击查看", "Offline · Preview")
        }()

        let hubActive = controller.selectedTab == .hub
        let wsActive = controller.selectedTab == .workspace

        return GeometryReader { geo in
            let innerWidth = max(0, geo.size.width - 18) // padding 6*2 + spacing 6
            let tab1Width = innerWidth * (0.88 / 2.30)
            let tab2Width = innerWidth * (1.42 / 2.30)

            HStack(spacing: 6) {
                // Tab 1: Device Hub
                Button {
                    Task { await controller.selectTab(.hub) }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "square.grid.2x2.fill")
                            .font(.system(size: 16))
                            .foregroundColor(hubActive ? .white : palette.text2)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(DisplayLabels.t("设备", "Devices"))
                                .font(.system(size: 13, weight: .heavy))
                                .foregroundColor(hubActive ? .white : palette.text1)
                            Text(DisplayLabels.t("3 类 · \(onlineCount) 在线", "3 Types · \(onlineCount)"))
                                .font(.system(size: 10))
                                .foregroundColor(hubActive ? Color.white.opacity(0.85) : palette.text3)
                                .lineLimit(1)
                        }
                    }
                    .frame(width: tab1Width, height: 56)
                    .background(hubActive ? palette.primary : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("tab_hub")

                // Tab 2: Active Category Workspace (Wider & Prominent)
                Button {
                    Task { await controller.selectTab(.workspace) }
                } label: {
                    HStack(spacing: 8) {
                        Text(cat.emoji).font(.system(size: 18))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tab2Title)
                                .font(.system(size: 13, weight: .heavy))
                                .foregroundColor(wsActive ? .white : palette.text1)
                                .lineLimit(1)
                            HStack(spacing: 5) {
                                if isActiveReady {
                                    Circle()
                                        .fill(wsActive ? Color(hex: 0x34D399) : palette.emerald)
                                        .frame(width: 6, height: 6)
                                }
                                Text(tab2Sub)
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundColor(wsActive ? Color.white.opacity(0.92) : palette.text1.opacity(0.78))
                                    .lineLimit(1)
                            }
                        }
                    }
                    .padding(.horizontal, 10)
                    .frame(width: tab2Width, height: 56)
                    .background(wsActive ? palette.primary : palette.primarySoft.opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("tab_workspace")
            }
            .padding(6)
            .background(palette.elevated)
            .overlay(RoundedRectangle(cornerRadius: 26).stroke(palette.borderStrong, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 26))
            .shadow(color: Color.black.opacity(controller.ui.darkTheme ? 0.35 : 0.10), radius: 16, y: 8)
        }
        .frame(height: 68)
        .padding(.horizontal, 14)
        .padding(.bottom, 14)
    }

    private func bluetoothLabel(state: WSBleAdapterState, online: Int) -> String {
        switch state {
        case .poweredOn:
            return DisplayLabels.t("蓝牙已开启 · \(online) 台在线", "Bluetooth On · \(online) Online")
        case .poweredOff:
            return DisplayLabels.t("系统蓝牙已关闭", "Bluetooth Off")
        case .unauthorized:
            return DisplayLabels.t("缺少蓝牙权限", "Permission Required")
        case .unknown:
            return DisplayLabels.t("蓝牙状态未知", "Bluetooth Unknown")
        @unknown default:
            return DisplayLabels.t("蓝牙状态未知", "Bluetooth Unknown")
        }
    }

    @ViewBuilder
    private var dialogs: some View {
        if let prompt = controller.ui.forceBindPrompt {
            dialogCard(
                title: DisplayLabels.t("确认强制绑定", "Confirm Force Bind"),
                message: DisplayLabels.t(
                    "\(prompt.deviceLabel) 已被其他账号绑定。确认后将清除设备旧数据并绑定当前用户。",
                    "\(prompt.deviceLabel) is bound to another account. Confirming will erase existing device data and bind to the current user."
                ),
                cancel: DisplayLabels.t("取消", "Cancel"),
                confirm: DisplayLabels.t("强制绑定", "Force Bind"),
                onCancel: { Task { await controller.confirmForceBind(false) } },
                onConfirm: { Task { await controller.confirmForceBind(true) } }
            )
        } else if let prompt = controller.ui.passwordPrompt {
            passwordDialog(prompt)
        } else if let request = controller.ui.confirmRequest {
            dialogCard(
                title: request.title,
                message: request.message,
                cancel: DisplayLabels.t("取消", "Cancel"),
                confirm: DisplayLabels.t("确认", "Confirm"),
                onCancel: { Task { await controller.resolveHighRisk(false) } },
                onConfirm: { Task { await controller.resolveHighRisk(true) } }
            )
        } else if controller.ui.resetCursorConfirm {
            dialogCard(
                title: DisplayLabels.t("全量同步", "Full Sync"),
                message: DisplayLabels.t(
                    "将清除本地同步进度并立即重新拉取全部历史数据，是否继续？",
                    "This will clear local sync progress and immediately re-pull all historical data. Continue?"
                ),
                cancel: DisplayLabels.t("取消", "Cancel"),
                confirm: DisplayLabels.t("开始全量同步", "Start Full Sync"),
                onCancel: { Task { await controller.resolveResetCursor(false) } },
                onConfirm: { Task { await controller.resolveResetCursor(true) } }
            )
        }
    }

    private func passwordDialog(_ prompt: PasswordPrompt) -> some View {
        let palette = controller.ui.darkTheme ? WSPalette.dark : WSPalette.light
        return ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 12) {
                Text(DisplayLabels.t("输入设备密码", "Enter Device Password"))
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(palette.text1)
                Text(DisplayLabels.t(
                    "\(prompt.deviceLabel) 需要输入连接密码后重新鉴权。",
                    "\(prompt.deviceLabel) requires a connection password to re-authenticate."
                ))
                .font(.system(size: 13))
                .foregroundColor(palette.text2)
                SecureField(DisplayLabels.t("连接密码", "Connection Password"), text: $controller.passwordDraft)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("password_field")
                HStack {
                    Spacer()
                    WSButton(DisplayLabels.t("取消", "Cancel"), tone: .ghost, compact: true) {
                        Task { await controller.submitPassword(nil) }
                    }
                    WSButton(DisplayLabels.t("重试鉴权", "Retry Auth"), compact: true) {
                        Task { await controller.submitPassword(controller.passwordDraft) }
                    }
                }
            }
            .padding(20)
            .background(palette.card)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .padding(28)
        }
    }

    private func dialogCard(
        title: String,
        message: String,
        cancel: String,
        confirm: String,
        onCancel: @escaping () -> Void,
        onConfirm: @escaping () -> Void
    ) -> some View {
        let palette = controller.ui.darkTheme ? WSPalette.dark : WSPalette.light
        return ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 12) {
                Text(title)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(palette.text1)
                Text(message)
                    .font(.system(size: 13))
                    .foregroundColor(palette.text2)
                HStack {
                    Spacer()
                    WSButton(cancel, tone: .ghost, compact: true, action: onCancel)
                    WSButton(confirm, compact: true, action: onConfirm)
                }
            }
            .padding(20)
            .background(palette.card)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .padding(28)
        }
    }
}
