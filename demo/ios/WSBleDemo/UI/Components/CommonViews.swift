import SwiftUI
import WSBleSDK

enum WSButtonTone {
    case primary
    case success
    case danger
    case ghost
}

struct WSCard<Content: View>: View {
    @Environment(\.wsPalette) private var palette
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.card)
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(palette.border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 22))
    }
}

struct SectionHead<Trailing: View>: View {
    @Environment(\.wsPalette) private var palette
    let title: String
    let subtitle: String
    let trailing: Trailing

    init(_ title: String, _ subtitle: String, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(palette.text1)
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundColor(palette.text2)
            }
            Spacer(minLength: 8)
            trailing
        }
        .padding(.bottom, 10)
    }
}

extension SectionHead where Trailing == EmptyView {
    init(_ title: String, _ subtitle: String) {
        self.init(title, subtitle) { EmptyView() }
    }
}

struct HintText: View {
    @Environment(\.wsPalette) private var palette
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(size: 13))
            .foregroundColor(palette.text2)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct WSButton: View {
    @Environment(\.wsPalette) private var palette
    let title: String
    var tone: WSButtonTone = .primary
    var enabled: Bool = true
    var identifier: String? = nil
    let action: () -> Void

    init(
        _ title: String,
        tone: WSButtonTone = .primary,
        enabled: Bool = true,
        identifier: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.tone = tone
        self.enabled = enabled
        self.identifier = identifier
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(foreground)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(background)
                .clipShape(Capsule())
        }
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
        .accessibilityIdentifier(identifier ?? title)
    }

    private var background: Color {
        switch tone {
        case .primary: return palette.primary
        case .success: return palette.emerald
        case .danger: return palette.coral
        case .ghost: return palette.subtle
        }
    }

    private var foreground: Color {
        tone == .ghost ? palette.text1 : .white
    }
}

struct WSPill: View {
    let text: String
    var color: Color
    var background: Color

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(background)
            .clipShape(Capsule())
    }
}

struct SegmentedPills: View {
    @Environment(\.wsPalette) private var palette
    let labels: [String]
    let index: Int
    let onSelect: (Int) -> Void

    var body: some View {
        HStack(spacing: 6) {
            ForEach(labels.indices, id: \.self) { i in
                Button {
                    onSelect(i)
                } label: {
                    Text(labels[i])
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(i == index ? palette.primary : palette.text2)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(i == index ? palette.primarySoft : Color.clear)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(4)
        .background(palette.card)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(palette.border, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct CapabilityChip: View {
    @EnvironmentObject private var controller: DemoController
    @Environment(\.wsPalette) private var palette
    let title: String
    let access: WSFeatureAccess?

    var body: some View {
        let _ = controller.ui.isEnglish
        let level = CapabilityGate.level(access)
        let unsupported = level == .unsupported
        HStack(spacing: 6) {
            Circle()
                .fill(dotColor(level))
                .frame(width: 7, height: 7)
            Text(title)
                .strikethrough(unsupported)
            Text(CapabilityGate.label(access))
                .font(.system(size: 10, weight: .semibold))
        }
        .font(.system(size: 12, weight: .medium))
        .foregroundColor(unsupported ? palette.text3 : palette.text1)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(palette.subtle)
        .clipShape(Capsule())
        .opacity(unsupported ? 0.55 : 1)
    }

    private func dotColor(_ level: FeatureAccessLevel) -> Color {
        switch level {
        case .readWrite: return palette.emerald
        case .writeOnly: return palette.primary
        case .readOnly: return palette.amber
        case .unsupported: return palette.text3
        }
    }
}

struct ToggleRow: View {
    @Environment(\.wsPalette) private var palette
    let title: String
    let subtitle: String
    let isOn: Bool
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14, weight: .semibold)).foregroundColor(palette.text1)
                Text(subtitle).font(.system(size: 12)).foregroundColor(palette.text2)
            }
            Spacer()
            Toggle("", isOn: Binding(get: { isOn }, set: { _ in action() }))
                .labelsHidden()
                .disabled(!enabled)
        }
        .padding(.vertical, 6)
        .opacity(enabled ? 1 : 0.45)
    }
}
