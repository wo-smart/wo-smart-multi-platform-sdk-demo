import SwiftUI
import WSBleSDK

enum WSButtonTone {
    case primary
    case soft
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
    let subtitle: String?
    let trailing: Trailing

    init(_ title: String, _ subtitle: String? = nil, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(palette.text1)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(palette.text2)
                }
            }
            Spacer(minLength: 8)
            trailing
        }
        .padding(.bottom, 8)
    }
}

extension SectionHead where Trailing == EmptyView {
    init(_ title: String, _ subtitle: String? = nil) {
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

struct EmptyChartHint: View {
    @Environment(\.wsPalette) private var palette
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(palette.text2)
            Text(subtitle)
                .font(.system(size: 11.5))
                .foregroundColor(palette.text3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.subtle)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct KeyValueRow: View {
    @Environment(\.wsPalette) private var palette
    let key: String
    let value: String

    var body: some View {
        HStack {
            Text(key)
                .font(.system(size: 13))
                .foregroundColor(palette.text2)
            Spacer()
            Text(value)
                .font(.system(size: 13.5, weight: .bold))
                .foregroundColor(palette.text1)
        }
        .padding(.vertical, 3)
    }
}

struct WSButton: View {
    @Environment(\.wsPalette) private var palette
    let title: String
    var tone: WSButtonTone = .primary
    var enabled: Bool = true
    var compact: Bool = false
    var fullWidth: Bool = false
    var identifier: String? = nil
    let action: () -> Void

    init(
        _ title: String,
        tone: WSButtonTone = .primary,
        enabled: Bool = true,
        compact: Bool = false,
        fullWidth: Bool = false,
        identifier: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.tone = tone
        self.enabled = enabled
        self.compact = compact
        self.fullWidth = fullWidth
        self.identifier = identifier
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: compact ? 12.5 : 13.5, weight: .bold))
                .foregroundColor(foreground)
                .frame(maxWidth: fullWidth ? .infinity : nil)
                .padding(.horizontal, compact ? 11 : 14)
                .padding(.vertical, compact ? 7 : 10)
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
        case .soft: return palette.primarySoft
        case .success: return palette.emerald
        case .danger: return palette.coral
        case .ghost: return palette.subtle
        }
    }

    private var foreground: Color {
        switch tone {
        case .soft: return palette.primary
        case .ghost: return palette.text1
        case .primary, .success, .danger: return .white
        }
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
            .lineLimit(1)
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
        HStack(spacing: 4) {
            ForEach(labels.indices, id: \.self) { i in
                Button {
                    onSelect(i)
                } label: {
                    Text(labels[i])
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundColor(i == index ? palette.primary : palette.text2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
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
                if !subtitle.isEmpty {
                    Text(subtitle).font(.system(size: 12)).foregroundColor(palette.text2)
                }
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

struct NonMedicalDisclaimerBanner: View {
    @Environment(\.wsPalette) private var palette

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 13))
                .foregroundColor(palette.text3)
                .padding(.top, 1)
            Text(DisplayLabels.t(
                "以上健康与运动数据仅供日常健康参考，不可作为医疗诊断或治疗依据。",
                "Health and fitness data is for general wellness reference only and is not intended for medical diagnosis or treatment."
            ))
            .font(.system(size: 11))
            .foregroundColor(palette.text3)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.subtle)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(palette.border, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct SettingsMenuRow: View {
    @Environment(\.wsPalette) private var palette
    let icon: String
    let iconColor: Color
    let iconBackground: Color
    let title: String
    let subtitle: String
    var trailingText: String? = nil
    var identifier: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(iconColor)
                    .frame(width: 34, height: 34)
                    .background(iconBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(palette.text1)
                        .lineLimit(1)
                    if !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.system(size: 11.5))
                            .foregroundColor(palette.text2)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 6)

                if let trailingText, !trailingText.isEmpty {
                    Text(trailingText)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(palette.text3)
                        .lineLimit(1)
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(palette.text3)
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier ?? title)
    }
}

struct SecondaryPageHeader<Trailing: View>: View {
    @Environment(\.wsPalette) private var palette
    let backTitle: String
    let title: String
    let onBack: () -> Void
    let trailing: Trailing

    init(
        backTitle: String,
        title: String,
        onBack: @escaping () -> Void,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.backTitle = backTitle
        self.title = title
        self.onBack = onBack
        self.trailing = trailing()
    }

    var body: some View {
        HStack {
            Button(action: onBack) {
                Text(backTitle)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(palette.primary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(palette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            Spacer(minLength: 6)
            Text(title)
                .font(.system(size: 15, weight: .heavy))
                .foregroundColor(palette.text1)
                .lineLimit(1)
            Spacer(minLength: 6)
            trailing
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

extension SecondaryPageHeader where Trailing == EmptyView {
    init(backTitle: String, title: String, onBack: @escaping () -> Void) {
        self.init(backTitle: backTitle, title: title, onBack: onBack) { EmptyView() }
    }
}
