import SwiftUI
import WSBleSDK

struct HomeView: View {
    @EnvironmentObject private var controller: DemoController

    var body: some View {
        let _ = controller.ui.isEnglish
        let palette = controller.ui.darkTheme ? WSPalette.dark : WSPalette.light
        let online = controller.ui.sessions.filter { $0.snapshot.state.phase == .ready }.count
        ZStack(alignment: .bottom) {
            palette.canvas.ignoresSafeArea()
            VStack(spacing: 0) {
                header(palette: palette, online: online)
                Group {
                    switch controller.selectedTab {
                    case .device: DeviceTab()
                    case .health: HealthTab()
                    case .measure: MeasureTab()
                    case .settings: SettingsTab()
                    }
                }
                .padding(.bottom, 88)
            }
            bottomNav(palette: palette)
            dialogs
        }
        .environment(\.wsPalette, palette)
        .preferredColorScheme(controller.ui.darkTheme ? .dark : .light)
        .sheet(isPresented: Binding(
            get: { controller.scanVisible },
            set: { visible in
                if !visible {
                    Task { await controller.closeScanSheet() }
                }
            }
        )) {
            ScanSheet()
                .environmentObject(controller)
                .environment(\.wsPalette, palette)
        }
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
                    .shadow(color: Color.black.opacity(0.12), radius: 10, y: 4)
                    .padding(.bottom, 96)
                    .accessibilityIdentifier("snackbar")
            }
        }
    }

    private func header(palette: WSPalette, online: Int) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text(controller.selectedTab.title)
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundColor(palette.text1)
                Button {
                    controller.toast("\(DisplayLabels.adapter(controller.ui.adapterState)) · \(DisplayLabels.t("在线 \(online) 台", "\(online) Online"))")
                } label: {
                    Text("\(DisplayLabels.adapter(controller.ui.adapterState)) · \(online) \(DisplayLabels.t("在线", "Online"))")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(controller.ui.adapterState == .poweredOn ? palette.emerald : palette.amber)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(controller.ui.adapterState == .poweredOn ? palette.emeraldSoft : palette.amberSoft)
                        .clipShape(Capsule())
                }
                .accessibilityIdentifier("bluetooth_status_capsule")
            }
            Spacer()
            HStack(spacing: 8) {
                Button {
                    controller.toggleLocale()
                } label: {
                    Text(controller.ui.isEnglish ? "中" : "EN")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(palette.primary)
                        .padding(.horizontal, 10)
                        .frame(height: 36)
                        .background(palette.card)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(palette.border, lineWidth: 1))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .accessibilityIdentifier("locale_toggle_button")
                Button {
                    controller.toggleDarkTheme()
                } label: {
                    Image(systemName: controller.ui.darkTheme ? "sun.max" : "moon")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(palette.text1)
                        .frame(width: 36, height: 36)
                }
                .accessibilityLabel(DisplayLabels.t("切换深浅色", "Toggle Theme"))
                .accessibilityIdentifier("theme_toggle_button")
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 8)
    }

    private func bottomNav(palette: WSPalette) -> some View {
        HStack {
            ForEach(DemoTab.allCases) { tab in
                Button {
                    Task { await controller.selectTab(tab) }
                } label: {
                    Text(tab.tabLabel)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(controller.selectedTab == tab ? palette.primary : palette.text2)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(controller.selectedTab == tab ? palette.primarySoft : Color.clear)
                        .clipShape(Capsule())
                }
                .accessibilityIdentifier(tab.accessibilityId)
            }
        }
        .padding(8)
        .background(palette.card.opacity(0.96))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(palette.border, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: Color.black.opacity(controller.ui.darkTheme ? 0.35 : 0.08), radius: 16, y: 8)
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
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
                title: DisplayLabels.t("重置同步游标", "Reset Sync Cursor"),
                message: DisplayLabels.t(
                    "重置后下次同步将重新全量拉取健康数据，是否继续？",
                    "Resetting the cursor will trigger a full health data sync next time. Continue?"
                ),
                cancel: DisplayLabels.t("取消", "Cancel"),
                confirm: DisplayLabels.t("确认", "Confirm"),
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
                    WSButton(DisplayLabels.t("取消", "Cancel"), tone: .ghost) {
                        Task { await controller.submitPassword(nil) }
                    }
                    WSButton(DisplayLabels.t("重试鉴权", "Retry Auth")) {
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
                    WSButton(cancel, tone: .ghost, action: onCancel)
                    WSButton(confirm, action: onConfirm)
                }
            }
            .padding(20)
            .background(palette.card)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .padding(28)
        }
    }
}
