import SwiftUI
import UIKit

// MARK: - Vector Icon

struct GanjieIcon: View {
    let name: String
    let tint: Color
    var size: CGFloat = 18

    var body: some View {
        Image(name)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .foregroundColor(tint)
    }
}

// MARK: - Divider & Card

struct GanjieDivider: View {
    @Environment(\.ganjieColors) private var c

    var body: some View {
        Rectangle()
            .fill(c.border)
            .frame(height: 1)
    }
}

struct GanjieCard<Content: View>: View {
    @Environment(\.ganjieColors) private var c

    var cornerRadius: CGFloat = 20
    var horizontalPadding: CGFloat = 0
    var verticalPadding: CGFloat = 0
    var backgroundColor: Color? = nil
    var borderColor: Color? = nil
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.vertical, verticalPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(backgroundColor ?? c.surface)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(borderColor ?? c.border, lineWidth: 1)
        )
    }
}

// MARK: - SplitAmountText & TabularText

struct SplitAmountText: View {
    @Environment(\.ganjieColors) private var c

    let cents: Int64
    let hidden: Bool
    let mainSize: CGFloat
    let symbolSize: CGFloat
    let decSize: CGFloat
    var color: Color? = nil
    var showPlus: Bool = false

    var body: some View {
        let fg = color ?? c.ink
        if hidden {
            Text("••••••")
                .font(.system(size: mainSize, weight: .semibold))
                .tracking(2)
                .foregroundColor(fg.opacity(0.7))
                .lineLimit(1)
        } else {
            let (intPart, decPart) = MoneyUtils.centsToParts(cents)
            let prefix: String = {
                if showPlus { return "+¥" }
                if cents < 0 { return "-¥" }
                return "¥"
            }()
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text(prefix)
                    .font(.system(size: symbolSize, weight: .medium))
                    .foregroundColor(fg.opacity(0.65))
                    .padding(.trailing, 3)
                Text(intPart)
                    .font(.system(size: mainSize, weight: .semibold))
                    .monospacedDigit()
                    .tracking(-0.4)
                    .foregroundColor(fg)
                Text(".\(decPart)")
                    .font(.system(size: decSize, weight: .regular))
                    .monospacedDigit()
                    .foregroundColor(fg.opacity(0.48))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
        }
    }
}

struct TabularText: View {
    @Environment(\.ganjieColors) private var c

    let text: String
    var color: Color? = nil
    var fontSize: CGFloat = 14
    var fontWeight: Font.Weight = .regular
    var maxLines: Int = 1

    var body: some View {
        Text(text)
            .font(.system(size: fontSize, weight: fontWeight))
            .monospacedDigit()
            .foregroundColor(color ?? c.ink)
            .lineLimit(maxLines)
            .truncationMode(.tail)
    }
}

// MARK: - GanjieSwitch

struct GanjieSwitch: View {
    @Environment(\.ganjieColors) private var c

    let checked: Bool
    let onCheckedChange: (Bool) -> Void

    var body: some View {
        Button {
            onCheckedChange(!checked)
        } label: {
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(checked ? c.accent : c.surface2)
                    .overlay(
                        Capsule()
                            .stroke(checked ? c.accent : c.borderStrong, lineWidth: 1)
                    )
                    .frame(width: 42, height: 24)

                Circle()
                    .fill(Color.white)
                    .frame(width: 18, height: 18)
                    .shadow(color: Color.black.opacity(0.16), radius: 1.5, x: 0, y: 1)
                    .offset(x: checked ? 21 : 3)
            }
            .animation(.spring(response: 0.24, dampingFraction: 0.8), value: checked)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - FilterPill & IconCircleBadge & SheetHandle

struct FilterPill: View {
    @Environment(\.ganjieColors) private var c

    let label: String
    let selected: Bool
    var leadingIcon: String? = nil
    let onClick: () -> Void

    var body: some View {
        let bg = selected ? c.accent : c.surface2
        let fg = selected ? c.accentInk : c.muted
        Button(action: onClick) {
            HStack(spacing: 4) {
                if let icon = leadingIcon {
                    GanjieIcon(name: icon, tint: fg, size: 13)
                }
                Text(label)
                    .font(.system(size: 12, weight: selected ? .medium : .regular))
                    .foregroundColor(fg)
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(bg)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct IconCircleBadge: View {
    @Environment(\.ganjieColors) private var c

    let iconKey: String
    let tint: Color
    var size: CGFloat = 36
    var iconSize: CGFloat = 17
    var bg: Color? = nil

    var body: some View {
        ZStack {
            Circle()
                .fill(bg ?? c.surface2)
                .frame(width: size, height: size)
            GanjieIcon(name: IconRegistry.categoryIcon(iconKey), tint: tint, size: iconSize)
        }
    }
}

struct SheetHandle: View {
    @Environment(\.ganjieColors) private var c

    var body: some View {
        HStack {
            Spacer()
            Capsule()
                .fill(c.ink.opacity(0.18))
                .frame(width: 40, height: 4)
            Spacer()
        }
        .padding(.top, 10)
        .padding(.bottom, 6)
    }
}

// MARK: - Bottom Bar

struct GanjieBottomBar: View {
    @Environment(\.ganjieColors) private var c

    let activeTab: MainTab
    let onSelectTab: (MainTab) -> Void
    let onAddClick: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            GanjieDivider()
            HStack(spacing: 8) {
                HStack(spacing: 0) {
                    ForEach(MainTab.allCases) { tab in
                        let selected = tab == activeTab
                        let tint = selected ? c.ink : c.faint
                        Button {
                            onSelectTab(tab)
                        } label: {
                            VStack(spacing: 2) {
                                GanjieIcon(name: iconName(for: tab), tint: tint, size: 21)
                                Text(tab.label)
                                    .font(.system(size: 11, weight: selected ? .semibold : .regular))
                                    .foregroundColor(tint)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity)

                Button(action: onAddClick) {
                    HStack(spacing: 5) {
                        GanjieIcon(name: UIIcon.plus, tint: c.accentInk, size: 18)
                        Text("记一笔")
                            .font(.system(size: 13, weight: .semibold))
                            .tracking(0.2)
                            .foregroundColor(c.accentInk)
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 44)
                    .background(c.accent)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .background(c.navBg.ignoresSafeArea(edges: .bottom))
    }

    private func iconName(for tab: MainTab) -> String {
        switch tab {
        case .ledger: return UIIcon.ledger
        case .summary: return UIIcon.summary
        case .accounts: return UIIcon.accounts
        }
    }
}

// MARK: - Toast Overlay

struct GanjieToastOverlay: View {
    @Environment(\.ganjieColors) private var c

    let message: String?
    var undoLabel: String? = nil
    var onUndo: (() -> Void)? = nil

    var body: some View {
        if let msg = message {
            HStack(spacing: 12) {
                Text(msg)
                    .font(.system(size: 13))
                    .foregroundColor(c.bg)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let undoLabel = undoLabel, let onUndo = onUndo {
                    Button(action: onUndo) {
                        Text(undoLabel)
                            .font(.system(size: 13, weight: .semibold))
                            .underline()
                            .foregroundColor(c.bg)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(c.ink)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(color: Color.black.opacity(0.22), radius: 10, x: 0, y: 4)
            .padding(.horizontal, 16)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
}

// MARK: - Sheet Helper Controls

struct StyledInputField: View {
    @Environment(\.ganjieColors) private var c

    @Binding var text: String
    let placeholder: String
    var keyboardType: UIKeyboardType = .default
    var backgroundColor: Color? = nil

    var body: some View {
        ZStack(alignment: .leading) {
            if text.isEmpty {
                Text(placeholder)
                    .font(.system(size: 13))
                    .foregroundColor(c.faint)
            }
            TextField("", text: $text)
                .font(.system(size: 13))
                .foregroundColor(c.ink)
                .tint(c.accent)
                .keyboardType(keyboardType)
                .autocorrectionDisabled(true)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(backgroundColor ?? c.surface2)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(c.border, lineWidth: 1)
        )
    }
}

struct PrimarySheetButton: View {
    @Environment(\.ganjieColors) private var c

    let label: String
    var iconName: String? = nil
    let onClick: () -> Void

    var body: some View {
        Button(action: onClick) {
            HStack(spacing: 6) {
                if let icon = iconName {
                    GanjieIcon(name: icon, tint: c.accentInk, size: 16)
                }
                Text(label)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(c.accentInk)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(c.accent)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct SelectableChip: View {
    @Environment(\.ganjieColors) private var c

    let label: String
    let selected: Bool
    let onClick: () -> Void

    var body: some View {
        Button(action: onClick) {
            HStack(spacing: 4) {
                if selected {
                    GanjieIcon(name: UIIcon.check, tint: c.accentInk, size: 13)
                }
                Text(label)
                    .font(.system(size: 12, weight: selected ? .medium : .regular))
                    .foregroundColor(selected ? c.accentInk : c.muted)
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(selected ? c.accent : c.surface2)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - FlowLayout (SwiftUI Layout mirroring Compose FlowRow)

struct FlowLayout: Layout {
    var horizontalSpacing: CGFloat = 6
    var verticalSpacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var rowHeight: CGFloat = 0
        var usedWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > 0 && currentX + size.width > maxWidth {
                currentX = 0
                currentY += rowHeight + verticalSpacing
                rowHeight = 0
            }
            usedWidth = max(usedWidth, currentX + size.width)
            rowHeight = max(rowHeight, size.height)
            currentX += size.width + horizontalSpacing
        }

        let finalWidth = maxWidth.isFinite ? maxWidth : usedWidth
        return CGSize(width: finalWidth, height: currentY + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var currentX = bounds.minX
        var currentY = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > bounds.minX && currentX + size.width > bounds.maxX {
                currentX = bounds.minX
                currentY += rowHeight + verticalSpacing
                rowHeight = 0
            }
            subview.place(
                at: CGPoint(x: currentX, y: currentY),
                proposal: ProposedViewSize(width: size.width, height: size.height)
            )
            rowHeight = max(rowHeight, size.height)
            currentX += size.width + horizontalSpacing
        }
    }
}

// MARK: - Top Rounded Corners Shape

struct TopRoundedShape: Shape {
    var radius: CGFloat = 26

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: [.topLeft, .topRight],
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

// MARK: - Adaptive Sheet Scroll Container (Hugs content up to maxHeight, scrolls smoothly beyond)

private struct SheetContentHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        let next = nextValue()
        if next > 0 { value = next }
    }
}

struct AdaptiveSheetScrollView<Content: View>: View {
    let maxHeight: CGFloat
    @ViewBuilder let content: () -> Content
    @State private var measuredHeight: CGFloat = 0

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            content()
                .frame(maxWidth: .infinity)
                .background(
                    GeometryReader { proxy in
                        Color.clear.preference(key: SheetContentHeightKey.self, value: proxy.size.height)
                    }
                )
        }
        .scrollDismissesKeyboard(.interactively)
        .onPreferenceChange(SheetContentHeightKey.self) { height in
            if abs(height - measuredHeight) > 0.5 {
                measuredHeight = height
            }
        }
        .frame(height: measuredHeight > 0 ? min(measuredHeight, maxHeight) : nil)
        .frame(maxHeight: maxHeight)
    }
}

// MARK: - Themed Date Picker Modal (Mirrors Android GanjieDatePickerDialog)

struct GanjieDatePickerSheet: View {
    @Environment(\.ganjieColors) private var c

    let title: String
    let initialDateStr: String
    let onDismiss: () -> Void
    let onConfirm: (String) -> Void

    @State private var selectedDate: Date

    init(
        title: String = "选择日期",
        initialDateStr: String,
        onDismiss: @escaping () -> Void,
        onConfirm: @escaping (String) -> Void
    ) {
        self.title = title
        self.initialDateStr = initialDateStr
        self.onDismiss = onDismiss
        self.onConfirm = onConfirm
        _selectedDate = State(initialValue: DateUtils.parseDate(initialDateStr))
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(c.ink)
                Spacer()
                Button("取消", action: onDismiss)
                    .font(.system(size: 14))
                    .foregroundColor(c.muted)
                    .padding(.trailing, 8)
                Button("确定") {
                    onConfirm(DateUtils.formatDate(selectedDate))
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(c.accent)
            }
            .padding(.horizontal, 18)
            .padding(.top, 18)

            DatePicker(
                "",
                selection: $selectedDate,
                displayedComponents: [.date]
            )
            .datePickerStyle(.graphical)
            .labelsHidden()
            .tint(c.accent)
            .environment(\.locale, Locale(identifier: "zh_CN"))
            .padding(.horizontal, 12)
            .padding(.bottom, 12)
        }
        .background(c.surface)
        .preferredColorScheme(c.isDark ? .dark : .light)
    }
}
