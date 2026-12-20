import SwiftUI

struct QuickAddSheetContent: View {
    @Environment(\.ganjieColors) private var c

    let state: GanjieUiState
    let onClose: () -> Void
    let onTypeChange: (TxType) -> Void
    let onCategoryClick: (String) -> Void
    let onOpenCustomCategories: () -> Void
    let onNoteChange: (String) -> Void
    let onSetPicker: (AddTxPickerMode?) -> Void
    let onShiftCalMonth: (Int) -> Void
    let onPickDate: (String) -> Void
    let onPickAccount: (String) -> Void
    let onPickLedger: (String) -> Void
    let onOpenAddAccount: () -> Void
    let onKeypadPress: (String) -> Void

    var body: some View {
        let form = state.addTxForm
        let led = state.resolveLedger(form.ledgerId) ?? state.ledgers.first
        let boundAccs = state.accountsForLedger(form.ledgerId)
        let acc = boundAccs.first { $0.id == form.accountId } ?? boundAccs.first
        let isSharedAcc = (acc?.sharedLedgerIds.count ?? 0) > 1
        let activeCats = state.activeCategories(form.type)
        let activeCatName = state.resolveCategory(type: form.type, id: form.categoryId).name
        let hasOp = MoneyUtils.hasOperator(form.expr)
        let displayExpr = form.expr.isEmpty ? "0.00" : form.expr
        let amountColor = form.type == .income ? c.income : c.ink

        VStack(spacing: 10) {
            SheetHandle()

                // Top bar: Expense/Income toggle | Ledger picker pill | Close
                HStack {
                    HStack(spacing: 2) {
                        ForEach(TxType.allCases) { type in
                            let sel = form.type == type
                            Button {
                                onTypeChange(type)
                            } label: {
                                Text(type.label)
                                    .font(.system(size: 12, weight: sel ? .medium : .regular))
                                    .foregroundColor(sel ? c.accentInk : c.muted)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 6)
                                    .background(sel ? c.accent : Color.clear)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(3)
                    .background(c.surface2)
                    .clipShape(Capsule())

                    Spacer()

                    Button {
                        onSetPicker(.ledger)
                    } label: {
                        let isLedgerPicker = form.pickerMode == .ledger
                        HStack(spacing: 4) {
                            Text(led?.name ?? "账本")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(isLedgerPicker ? c.accentInk : c.accent)
                                .lineLimit(1)
                            GanjieIcon(
                                name: UIIcon.chevDown,
                                tint: isLedgerPicker ? c.accentInk : c.accent,
                                size: 13
                            )
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(isLedgerPicker ? c.accent : c.accentSoft)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button(action: onClose) {
                        ZStack {
                            Circle().fill(Color.clear)
                            GanjieIcon(name: UIIcon.close, tint: c.muted, size: 17)
                        }
                        .frame(width: 30, height: 30)
                    }
                    .buttonStyle(.plain)
                }

                // Amount readout
                HStack(alignment: .bottom) {
                    Text(activeCatName)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(c.ink)
                    Spacer()
                    HStack(alignment: .bottom, spacing: 0) {
                        Text("¥")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(amountColor.opacity(0.6))
                            .padding(.trailing, 4)
                            .padding(.bottom, 3)
                        TabularText(
                            text: displayExpr,
                            color: amountColor,
                            fontSize: 30,
                            fontWeight: .semibold
                        )
                    }
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 4)

                GanjieDivider()

                // 4-column category grid + dashed custom button
                categoryGrid(activeCats: activeCats, selectedCatId: form.categoryId)

                // Meta row: Date pill, Account pill, Note input
                HStack(spacing: 6) {
                    let dateActive = form.pickerMode == .date
                    Button {
                        onSetPicker(.date)
                    } label: {
                        HStack(spacing: 4) {
                            GanjieIcon(
                                name: UIIcon.calendar,
                                tint: dateActive ? c.accent : c.ink,
                                size: 13
                            )
                            TabularText(
                                text: DateUtils.formatDateChip(form.date),
                                color: dateActive ? c.accent : c.ink,
                                fontSize: 12,
                                fontWeight: .medium
                            )
                        }
                        .padding(.horizontal, 9)
                        .frame(minWidth: 90, minHeight: 34, maxHeight: 34)
                        .background(dateActive ? c.accentSoft : c.surface2)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(dateActive ? c.accent : Color.clear, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)

                    let accActive = form.pickerMode == .account
                    Button {
                        onSetPicker(.account)
                    } label: {
                        HStack(spacing: 4) {
                            Text(acc?.name ?? "账户")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(accActive ? c.accent : c.ink)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                            if isSharedAcc {
                                Circle()
                                    .fill(c.accent)
                                    .frame(width: 6, height: 6)
                            }
                            GanjieIcon(
                                name: UIIcon.chevDown,
                                tint: accActive ? c.accent : c.muted,
                                size: 13
                            )
                        }
                        .padding(.horizontal, 9)
                        .frame(height: 34)
                        .background(accActive ? c.accentSoft : c.surface2)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(accActive ? c.accent : Color.clear, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)

                    ZStack(alignment: .leading) {
                        if form.note.isEmpty {
                            Text("备注...")
                                .font(.system(size: 12))
                                .foregroundColor(c.faint)
                                .lineLimit(1)
                        }
                        TextField(
                            "",
                            text: Binding(
                                get: { form.note },
                                set: { onNoteChange($0) }
                            )
                        )
                        .font(.system(size: 12))
                        .foregroundColor(c.ink)
                        .tint(c.accent)
                        .autocorrectionDisabled(true)
                    }
                    .padding(.horizontal, 10)
                    .frame(maxWidth: .infinity)
                    .frame(height: 34)
                    .background(c.surface2)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                // Fixed-height lower panel (226pt): Calculator Keypad OR In-Place Picker Overlay
                ZStack {
                    CalculatorKeypad(
                        submitLabel: hasOp ? "=" : (form.editingId != nil ? "保存修改" : "完成"),
                        onKeyPress: onKeypadPress
                    )
                    .opacity(form.pickerMode == nil ? 1 : 0)
                    .allowsHitTesting(form.pickerMode == nil)

                    if let mode = form.pickerMode {
                        Group {
                            switch mode {
                            case .date:
                                DatePickerOverlayCard(
                                    calendarYm: form.calendarYm,
                                    selectedDate: form.date,
                                    onShiftMonth: onShiftCalMonth,
                                    onPickDate: onPickDate,
                                    onCollapse: { onSetPicker(nil) }
                                )
                            case .account:
                                AccountPickerOverlayCard(
                                    ledgerName: led?.name ?? "账本",
                                    accounts: boundAccs,
                                    selectedAccountId: form.accountId,
                                    balanceProvider: state.accountBalanceCents,
                                    onPickAccount: onPickAccount,
                                    onAddAccount: onOpenAddAccount,
                                    onCollapse: { onSetPicker(nil) }
                                )
                            case .ledger:
                                LedgerPickerOverlayCard(
                                    ledgers: state.ledgers,
                                    selectedLedgerId: form.ledgerId,
                                    accountCountForLedger: { lid in
                                        state.accounts.filter { $0.sharedLedgerIds.contains(lid) }.count
                                    },
                                    onPickLedger: onPickLedger,
                                    onCollapse: { onSetPicker(nil) }
                                )
                            }
                        }
                        .transition(.opacity.combined(with: .offset(y: 12)))
                    }
                }
                .frame(height: 226)
                .animation(.easeOut(duration: 0.16), value: form.pickerMode)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    @ViewBuilder
    private func categoryGrid(activeCats: [Category], selectedCatId: String) -> some View {
        let items: [Category?] = activeCats.map { Optional($0) } + [nil]
        let rowCount = (items.count + 3) / 4

        VStack(spacing: 6) {
            ForEach(0..<rowCount, id: \.self) { r in
                HStack(spacing: 6) {
                    ForEach(0..<4, id: \.self) { col in
                        let idx = r * 4 + col
                        if idx < items.count {
                            if let cat = items[idx] {
                                let selected = cat.id == selectedCatId
                                Button {
                                    onCategoryClick(cat.id)
                                } label: {
                                    VStack(spacing: 4) {
                                        GanjieIcon(
                                            name: IconRegistry.categoryIcon(cat.icon),
                                            tint: selected ? c.accent : c.chartColor(cat.colorKey),
                                            size: 20
                                        )
                                        Text(cat.name)
                                            .font(.system(size: 12, weight: selected ? .semibold : .regular))
                                            .foregroundColor(selected ? c.accent : c.muted)
                                            .lineLimit(1)
                                            .truncationMode(.tail)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .padding(.horizontal, 4)
                                    .background(selected ? c.accentSoft : Color.clear)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .stroke(selected ? c.accent : Color.clear, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            } else {
                                // Dashed "+ 自定义" cell
                                Button(action: onOpenCustomCategories) {
                                    VStack(spacing: 4) {
                                        GanjieIcon(name: UIIcon.plusSm, tint: c.muted, size: 18)
                                        Text("自定义")
                                            .font(.system(size: 12))
                                            .foregroundColor(c.muted)
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .padding(.horizontal, 4)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .stroke(
                                                c.borderStrong,
                                                style: StrokeStyle(lineWidth: 1, dash: [5, 4])
                                            )
                                    )
                                    .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        } else {
                            Color.clear
                                .frame(maxWidth: .infinity)
                                .frame(height: 1)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Calculator Keypad

private struct CalculatorKeypad: View {
    @Environment(\.ganjieColors) private var c

    let submitLabel: String
    let onKeyPress: (String) -> Void

    private let topRows: [[String]] = [
        ["7", "8", "9", "back"],
        ["4", "5", "6", "+"],
        ["1", "2", "3", "-"]
    ]

    var body: some View {
        GeometryReader { geo in
            let spacing: CGFloat = 8
            let colW = max(1, (geo.size.width - spacing * 3) / 4)
            let rowH = max(1, (geo.size.height - spacing * 3) / 4)

            VStack(spacing: spacing) {
                ForEach(topRows, id: \.self) { row in
                    HStack(spacing: spacing) {
                        ForEach(row, id: \.self) { key in
                            let isOp = key == "+" || key == "-"
                            Button {
                                onKeyPress(key)
                            } label: {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .fill(isOp ? c.accentSoft : c.surface2)
                                    if key == "back" {
                                        GanjieIcon(name: UIIcon.back, tint: c.ink, size: 19)
                                    } else {
                                        Text(key == "-" ? "−" : key)
                                            .font(.system(size: isOp ? 21 : 19, weight: .medium))
                                            .foregroundColor(isOp ? c.accent : c.ink)
                                    }
                                }
                                .frame(width: colW, height: rowH)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Bottom row: . | 0 | [submit spans 2 cols]
                HStack(spacing: spacing) {
                    ForEach([".", "0"], id: \.self) { key in
                        Button {
                            onKeyPress(key)
                        } label: {
                            ZStack {
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .fill(c.surface2)
                                Text(key)
                                    .font(.system(size: 19, weight: .medium))
                                    .foregroundColor(c.ink)
                            }
                            .frame(width: colW, height: rowH)
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        onKeyPress("submit")
                    } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .fill(c.accent)
                            Text(submitLabel)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(c.accentInk)
                        }
                        .frame(width: colW * 2 + spacing, height: rowH)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - In-Place Date Picker Overlay Card

private struct DatePickerOverlayCard: View {
    @Environment(\.ganjieColors) private var c

    let calendarYm: String
    let selectedDate: String
    let onShiftMonth: (Int) -> Void
    let onPickDate: (String) -> Void
    let onCollapse: () -> Void

    var body: some View {
        let ym = DateUtils.parseYm(calendarYm)
        let today = DateUtils.calendar.startOfDay(for: Date())
        let yesterday = DateUtils.calendar.date(byAdding: .day, value: -1, to: today) ?? today
        let todayStr = DateUtils.formatDate(today)
        let yesterdayStr = DateUtils.formatDate(yesterday)
        let firstDow = DateUtils.firstWeekdaySunZero(of: ym)
        let totalDays = ym.lengthOfMonth()

        let cells: [Int?] = Array(repeating: nil, count: firstDow) + (1...totalDays).map { Optional($0) }
        let weekCount = (cells.count + 6) / 7

        VStack(spacing: 4) {
            HStack {
                HStack(spacing: 0) {
                    Button {
                        onShiftMonth(-1)
                    } label: {
                        ZStack {
                            Circle().fill(Color.clear)
                            GanjieIcon(name: UIIcon.chevL, tint: c.muted, size: 16)
                        }
                        .frame(width: 26, height: 26)
                    }
                    .buttonStyle(.plain)

                    TabularText(
                        text: "\(ym.year)年\(ym.month)月",
                        color: c.ink,
                        fontSize: 12,
                        fontWeight: .semibold
                    )
                    .padding(.horizontal, 4)

                    Button {
                        onShiftMonth(1)
                    } label: {
                        ZStack {
                            Circle().fill(Color.clear)
                            GanjieIcon(name: UIIcon.chevR, tint: c.muted, size: 16)
                        }
                        .frame(width: 26, height: 26)
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                HStack(spacing: 5) {
                    quickDayPill(dateStr: todayStr, label: "今天")
                    quickDayPill(dateStr: yesterdayStr, label: "昨天")

                    Button(action: onCollapse) {
                        Text("收起")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(c.accent)
                            .padding(.leading, 4)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Weekday header
            HStack(spacing: 2) {
                ForEach(["日", "一", "二", "三", "四", "五", "六"], id: \.self) { wd in
                    Text(wd)
                        .font(.system(size: 11))
                        .foregroundColor(c.faint)
                        .frame(maxWidth: .infinity)
                }
            }

            // Calendar rows
            VStack(spacing: 2) {
                ForEach(0..<weekCount, id: \.self) { w in
                    HStack(spacing: 2) {
                        ForEach(0..<7, id: \.self) { col in
                            let idx = w * 7 + col
                            if idx < cells.count, let dayNum = cells[idx] {
                                let dateStr = String(format: "%04d-%02d-%02d", ym.year, ym.month, dayNum)
                                let isSel = dateStr == selectedDate
                                let isToday = dateStr == todayStr
                                Button {
                                    onPickDate(dateStr)
                                } label: {
                                    TabularText(
                                        text: "\(dayNum)",
                                        color: isSel ? c.accentInk : (isToday ? c.accent : c.ink),
                                        fontSize: 12,
                                        fontWeight: (isSel || isToday) ? .semibold : .regular
                                    )
                                    .frame(maxWidth: .infinity)
                                    .frame(height: weekCount > 5 ? 23 : 27)
                                    .background(isSel ? c.accent : Color.clear)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .stroke(!isSel && isToday ? c.accent : Color.clear, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            } else {
                                Color.clear
                                    .frame(maxWidth: .infinity)
                                    .frame(height: weekCount > 5 ? 23 : 24)
                            }
                        }
                    }
                }
            }
            .frame(maxHeight: .infinity)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(c.surface2)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(c.border, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func quickDayPill(dateStr: String, label: String) -> some View {
        let sel = selectedDate == dateStr
        Button {
            onPickDate(dateStr)
        } label: {
            Text(label)
                .font(.system(size: 11, weight: sel ? .medium : .regular))
                .foregroundColor(sel ? c.accentInk : c.muted)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(sel ? c.accent : c.surface)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - In-Place Account Picker Overlay Card

private struct AccountPickerOverlayCard: View {
    @Environment(\.ganjieColors) private var c

    let ledgerName: String
    let accounts: [Account]
    let selectedAccountId: String
    let balanceProvider: (String) -> Int64
    let onPickAccount: (String) -> Void
    let onAddAccount: () -> Void
    let onCollapse: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("选择账户（\(ledgerName)已绑 \(accounts.count) 个）")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(c.ink)
                Spacer()
                Button(action: onCollapse) {
                    Text("收起")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(c.accent)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 6) {
                    ForEach(accounts) { a in
                        let sel = a.id == selectedAccountId
                        let bal = balanceProvider(a.id)
                        Button {
                            onPickAccount(a.id)
                        } label: {
                            HStack(spacing: 8) {
                                GanjieIcon(
                                    name: IconRegistry.categoryIcon(a.type.icon),
                                    tint: c.chartColor(a.type.colorKey),
                                    size: 16
                                )
                                Text(a.name)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(c.ink)
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                                if a.sharedLedgerIds.count > 1 {
                                    Text("共享")
                                        .font(.system(size: 10))
                                        .foregroundColor(c.accent)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(c.accentSoft)
                                        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                                }
                                Spacer(minLength: 4)
                                HStack(spacing: 6) {
                                    TabularText(
                                        text: MoneyUtils.format(bal),
                                        color: bal < 0 ? c.danger : c.ink,
                                        fontSize: 12,
                                        fontWeight: .semibold
                                    )
                                    if sel {
                                        GanjieIcon(name: UIIcon.check, tint: c.accent, size: 14)
                                    }
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(c.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(sel ? c.accent : Color.clear, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(maxHeight: .infinity)

            Button(action: onAddAccount) {
                Text("＋ 绑定更多账户")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(c.accent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(c.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(c.surface2)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(c.border, lineWidth: 1)
        )
    }
}

// MARK: - In-Place Ledger Picker Overlay Card

private struct LedgerPickerOverlayCard: View {
    @Environment(\.ganjieColors) private var c

    let ledgers: [Ledger]
    let selectedLedgerId: String
    let accountCountForLedger: (String) -> Int
    let onPickLedger: (String) -> Void
    let onCollapse: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("选择记入账本")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(c.ink)
                Spacer()
                Button(action: onCollapse) {
                    Text("收起")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(c.accent)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 6) {
                    ForEach(ledgers) { l in
                        let sel = l.id == selectedLedgerId
                        let accCount = accountCountForLedger(l.id)
                        Button {
                            onPickLedger(l.id)
                        } label: {
                            HStack(spacing: 10) {
                                GanjieIcon(
                                    name: IconRegistry.categoryIcon(l.icon),
                                    tint: c.chartColor(l.colorKey),
                                    size: 16
                                )
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(l.name)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(c.ink)
                                        .lineLimit(1)
                                    Text("\(l.desc) · \(accCount) 账户")
                                        .font(.system(size: 11))
                                        .foregroundColor(c.faint)
                                        .lineLimit(1)
                                        .truncationMode(.tail)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                if sel {
                                    GanjieIcon(name: UIIcon.check, tint: c.accent, size: 14)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(c.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(sel ? c.accent : Color.clear, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(maxHeight: .infinity)
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(c.surface2)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(c.border, lineWidth: 1)
        )
    }
}
