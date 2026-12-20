import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - 0. Ledger Year / Month Picker Sheet

struct LedgerDatePickerSheetContent: View {
    @Environment(\.ganjieColors) private var c

    let state: GanjieUiState
    let onClose: () -> Void
    let onJumpCurrentMonth: () -> Void
    let onShiftYear: (Int) -> Void
    let onSelectYearTab: (Int) -> Void
    let onPickWholeYear: (String) -> Void
    let onPickMonth: (String) -> Void

    var body: some View {
        let y = state.ledgerPickerYear
        let yStr = String(y)
        let yearTxs = state.monthTransactions(yStr, ledgerId: state.activeLedgerId)
        let yearStats = state.summarize(yearTxs)
        let isYearSelected = state.ledgerPeriodMode == .year && state.ledgerYear == yStr
        let quickYears = [y - 2, y - 1, y, y + 1]
        let currentYm = DateUtils.currentYearMonth()

        VStack(alignment: .leading, spacing: 14) {
            SheetHandle()

            HStack {
                Text("选择年份或月份")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(c.ink)
                    Spacer()
                    HStack(spacing: 8) {
                        Button(action: onJumpCurrentMonth) {
                            Text("回到本月")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(c.accent)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(c.accentSoft)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)

                        closeCircleButton(action: onClose)
                    }
                }

                // Year Selector Bar
                HStack {
                    Button {
                        onShiftYear(-1)
                    } label: {
                        ZStack {
                            Circle().fill(c.surface2)
                            GanjieIcon(name: UIIcon.chevL, tint: c.muted, size: 16)
                        }
                        .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    HStack(spacing: 6) {
                        ForEach(quickYears, id: \.self) { yr in
                            let active = yr == y
                            Button {
                                onSelectYearTab(yr)
                            } label: {
                                TabularText(
                                    text: String(yr),
                                    color: active ? c.accentInk : c.muted,
                                    fontSize: 12,
                                    fontWeight: active ? .semibold : .regular
                                )
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(active ? c.accent : c.surface2)
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Spacer()

                    Button {
                        onShiftYear(1)
                    } label: {
                        ZStack {
                            Circle().fill(c.surface2)
                            GanjieIcon(name: UIIcon.chevR, tint: c.muted, size: 16)
                        }
                        .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)
                }

                // Direct Whole-Year Option
                Button {
                    onPickWholeYear(yStr)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("查看 \(yStr) 全年明细")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(isYearSelected ? c.accent : c.ink)
                            TabularText(
                                text: yearStats.count > 0
                                    ? "共 \(yearStats.count) 笔 · 支出 \(MoneyUtils.format(yearStats.expenseCents, hidden: state.prefs.hideAmounts))"
                                    : "该年暂无记录",
                                color: c.muted,
                                fontSize: 12
                            )
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        if isYearSelected {
                            GanjieIcon(name: UIIcon.check, tint: c.accent, size: 16)
                        } else {
                            Text("选全年 →")
                                .font(.system(size: 12))
                                .foregroundColor(c.muted)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .background(isYearSelected ? c.accentSoft : c.surface2)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(isYearSelected ? c.accent : Color.clear, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)

                // 4x3 Direct Month Grid
                VStack(alignment: .leading, spacing: 8) {
                    Text("或直接选择 \(yStr) 年某个月")
                        .font(.system(size: 12))
                        .foregroundColor(c.muted)
                        .padding(.horizontal, 2)

                    ForEach(0..<3, id: \.self) { rowIdx in
                        HStack(spacing: 8) {
                            ForEach(1...4, id: \.self) { colIdx in
                                let mNum = rowIdx * 4 + colIdx
                                let ym = String(format: "%@-%02d", yStr, mNum)
                                let isSel = state.ledgerPeriodMode == .month && state.ledgerMonth == ym
                                let isCur = ym == currentYm
                                let hasData = !state.monthTransactions(ym, ledgerId: state.activeLedgerId).isEmpty

                                Button {
                                    onPickMonth(ym)
                                } label: {
                                    VStack(spacing: 5) {
                                        TabularText(
                                            text: "\(mNum)月",
                                            color: isSel ? c.accentInk : (hasData ? c.ink : c.faint),
                                            fontSize: 12,
                                            fontWeight: isSel ? .semibold : .regular
                                        )
                                        Circle()
                                            .fill(
                                                isSel
                                                    ? c.accentInk.opacity(0.85)
                                                    : (hasData ? c.accent.opacity(0.65) : Color.clear)
                                            )
                                            .frame(width: 5, height: 5)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(isSel ? c.accent : c.surface2)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .stroke(!isSel && isCur ? c.accent : Color.clear, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
    }
}

// MARK: - 1. Ledger Picker Sheet

struct LedgerPickerSheetContent: View {
    @Environment(\.ganjieColors) private var c

    let state: GanjieUiState
    let onSelectLedger: (String) -> Void
    let onOpenAddLedger: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            SheetHandle()

            HStack {
                Text("切换账本")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(c.ink)
                    Spacer()
                    Button(action: onOpenAddLedger) {
                        Text("＋ 新建账本")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(c.accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(c.accentSoft)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }

                let allSel = state.activeLedgerId == "all"
                Button {
                    onSelectLedger("all")
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("全部账本汇总")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(c.ink)
                            Text("合并查看所有 \(state.ledgers.count) 个账本的收支")
                                .font(.system(size: 12))
                                .foregroundColor(c.muted)
                        }
                        Spacer()
                        if allSel {
                            GanjieIcon(name: UIIcon.check, tint: c.accent, size: 16)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .background(allSel ? c.accentSoft : c.surface2)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(allSel ? c.accent : Color.clear, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)

                ForEach(state.ledgers) { l in
                    let sel = state.activeLedgerId == l.id
                    let accCount = state.accounts.filter { $0.sharedLedgerIds.contains(l.id) }.count
                    Button {
                        onSelectLedger(l.id)
                    } label: {
                        HStack(spacing: 12) {
                            GanjieIcon(
                                name: IconRegistry.categoryIcon(l.icon),
                                tint: c.chartColor(l.colorKey),
                                size: 20
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(l.name)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(c.ink)
                                Text("\(l.desc) · \(accCount) 共享账户")
                                    .font(.system(size: 12))
                                    .foregroundColor(c.muted)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            if sel {
                                GanjieIcon(name: UIIcon.check, tint: c.accent, size: 16)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                        .background(sel ? c.accentSoft : c.surface2)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(sel ? c.accent : Color.clear, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
    }
}

// MARK: - 2. Transaction Detail Sheet

struct TxDetailSheetContent: View {
    @Environment(\.ganjieColors) private var c

    let state: GanjieUiState
    let tx: TransactionItem
    let onClose: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        let cat = state.resolveCategory(type: tx.type, id: tx.categoryId)
        let acc = state.resolveAccount(tx.accountId)
        let led = state.resolveLedger(tx.ledgerId)
        let sharedCount = acc?.sharedLedgerIds.count ?? 0
        let accSuffix = sharedCount > 1 ? "（\(sharedCount)账本共享）" : ""
        let trimmedNote = tx.note.trimmingCharacters(in: .whitespacesAndNewlines)

        VStack(spacing: 18) {
            SheetHandle()

            HStack {
                Text("账单详情")
                    .font(.system(size: 12))
                    .foregroundColor(c.muted)
                Spacer()
                closeCircleButton(action: onClose)
            }

            VStack(spacing: 8) {
                IconCircleBadge(
                    iconKey: cat.icon,
                    tint: c.chartColor(cat.colorKey),
                    size: 56,
                    iconSize: 26
                )
                Text(cat.name)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(c.muted)
                TabularText(
                    text: "\(tx.type == .income ? "+" : "-")\(MoneyUtils.format(tx.amountCents))",
                    color: tx.type == .income ? c.income : c.ink,
                    fontSize: 30,
                    fontWeight: .semibold
                )
            }
            .frame(maxWidth: .infinity)

            VStack(spacing: 12) {
                detailMetaRow("所属账本", led?.name ?? tx.ledgerId)
                detailMetaRow("支付账户", (acc?.name ?? tx.accountId) + accSuffix)
                detailMetaRow("备注", trimmedNote.isEmpty ? "无备注" : tx.note)
                detailMetaRow("记录时间", "\(tx.date) \(tx.time)")
            }
            .padding(16)
            .background(c.surface2)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            HStack(spacing: 12) {
                Button(action: onDelete) {
                    HStack(spacing: 6) {
                        GanjieIcon(name: UIIcon.trash, tint: c.danger, size: 16)
                        Text("删除")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(c.danger)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(c.surface2)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)

                PrimarySheetButton(label: "编辑账单", iconName: UIIcon.edit, onClick: onEdit)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
    }

    @ViewBuilder
    private func detailMetaRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 12))
                .foregroundColor(c.muted)
            Spacer(minLength: 12)
            Text(value)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(c.ink)
                .multilineTextAlignment(.trailing)
        }
    }
}

// MARK: - 3. Custom Range Picker Sheet

struct RangePickerSheetContent: View {
    @Environment(\.ganjieColors) private var c

    let state: GanjieUiState
    let onClose: () -> Void
    let onPreset: (RangePresetId) -> Void
    let onStartChange: (String) -> Void
    let onEndChange: (String) -> Void
    let onLedgerScope: (String) -> Void
    let onAccountScope: (String) -> Void
    let onApply: () -> Void

    @State private var pickingStart = false
    @State private var pickingEnd = false

    var body: some View {
        let d = state.rangeDraft
        let previewTxs = state.filteredTransactions(start: d.start, end: d.end, ledgerId: d.ledgerId, accountId: d.accountId)
        let preview = state.summarize(previewTxs)
        let days = DateUtils.countDaysInclusive(d.start, d.end)

        VStack(alignment: .leading, spacing: 14) {
            SheetHandle()

            HStack {
                Text("自定义范围账单汇总")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(c.ink)
                    Spacer()
                    closeCircleButton(action: onClose)
                }

                // Quick Presets
                HStack(spacing: 6) {
                    ForEach(state.presets) { p in
                        let active = d.start == p.start && d.end == p.end
                        FilterPill(label: p.label, selected: active, onClick: { onPreset(p.id) })
                    }
                }

                // Start & End Dates
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("开始日期")
                            .font(.system(size: 12))
                            .foregroundColor(c.muted)
                        Button {
                            pickingStart = true
                        } label: {
                            HStack {
                                TabularText(text: d.start, color: c.ink, fontSize: 12)
                                Spacer()
                                GanjieIcon(name: UIIcon.calendar, tint: c.muted, size: 14)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(c.surface2)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(c.border, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(maxWidth: .infinity)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("结束日期")
                            .font(.system(size: 12))
                            .foregroundColor(c.muted)
                        Button {
                            pickingEnd = true
                        } label: {
                            HStack {
                                TabularText(text: d.end, color: c.ink, fontSize: 12)
                                Spacer()
                                GanjieIcon(name: UIIcon.calendar, tint: c.muted, size: 14)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(c.surface2)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(c.border, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(maxWidth: .infinity)
                }

                // Ledger scope
                VStack(alignment: .leading, spacing: 6) {
                    Text("汇总账本范围")
                        .font(.system(size: 12))
                        .foregroundColor(c.muted)
                    FlowLayout(horizontalSpacing: 6, verticalSpacing: 6) {
                        FilterPill(label: "全部账本", selected: d.ledgerId == "all", onClick: { onLedgerScope("all") })
                        ForEach(state.ledgers) { l in
                            FilterPill(label: l.name, selected: d.ledgerId == l.id, onClick: { onLedgerScope(l.id) })
                        }
                    }
                }

                // Account scope
                VStack(alignment: .leading, spacing: 6) {
                    Text("汇总账户范围")
                        .font(.system(size: 12))
                        .foregroundColor(c.muted)
                    FlowLayout(horizontalSpacing: 6, verticalSpacing: 6) {
                        FilterPill(label: "全部账户", selected: d.accountId == "all", onClick: { onAccountScope("all") })
                        ForEach(state.accounts) { a in
                            FilterPill(label: a.name, selected: d.accountId == a.id, onClick: { onAccountScope(a.id) })
                        }
                    }
                }

                // Live preview card
                VStack(spacing: 8) {
                    HStack {
                        Text("实时汇总预览（共 \(days) 天 · \(preview.count) 笔）")
                            .font(.system(size: 11))
                            .foregroundColor(c.muted)
                        Spacer()
                        TabularText(
                            text: "日均 \(MoneyUtils.format(preview.expenseCents / Int64(max(1, days))))",
                            color: c.muted,
                            fontSize: 11
                        )
                    }

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("支出")
                                .font(.system(size: 11))
                                .foregroundColor(c.faint)
                            TabularText(
                                text: MoneyUtils.format(preview.expenseCents, showSymbol: false),
                                color: c.ink,
                                fontSize: 14,
                                fontWeight: .semibold
                            )
                        }
                        Spacer()
                        VStack(alignment: .center, spacing: 2) {
                            Text("收入")
                                .font(.system(size: 11))
                                .foregroundColor(c.faint)
                            TabularText(
                                text: "+\(MoneyUtils.format(preview.incomeCents, showSymbol: false))",
                                color: c.income,
                                fontSize: 14,
                                fontWeight: .semibold
                            )
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("净结余")
                                .font(.system(size: 11))
                                .foregroundColor(c.faint)
                            TabularText(
                                text: MoneyUtils.format(preview.balanceCents, showSign: true, showSymbol: false),
                                color: c.ink,
                                fontSize: 14,
                                fontWeight: .semibold
                            )
                        }
                    }
                }
                .padding(14)
                .background(c.surface2)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                PrimarySheetButton(label: "应用汇总范围", onClick: onApply)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 22)
        .sheet(isPresented: $pickingStart) {
            GanjieDatePickerSheet(
                title: "选择开始日期",
                initialDateStr: d.start,
                onDismiss: { pickingStart = false },
                onConfirm: {
                    pickingStart = false
                    onStartChange($0)
                }
            )
            .environment(\.ganjieColors, c)
            .presentationDetents([.height(430), .large])
        }
        .sheet(isPresented: $pickingEnd) {
            GanjieDatePickerSheet(
                title: "选择结束日期",
                initialDateStr: d.end,
                onDismiss: { pickingEnd = false },
                onConfirm: {
                    pickingEnd = false
                    onEndChange($0)
                }
            )
            .environment(\.ganjieColors, c)
            .presentationDetents([.height(430), .large])
        }
    }
}

// MARK: - 4. Account Detail & Multi-Ledger Sharing Sheet

struct AccountDetailSheetContent: View {
    @Environment(\.ganjieColors) private var c

    let state: GanjieUiState
    let accountId: String
    let onClose: () -> Void
    let onToggleShare: (String) -> Void
    let onSummarizeAccount: () -> Void

    var body: some View {
        if let acc = state.resolveAccount(accountId) {
            let bal = state.accountBalanceCents(acc.id)
            let recentTxs = Array(state.transactions.filter { $0.accountId == accountId }.prefix(5))

            VStack(alignment: .leading, spacing: 16) {
                SheetHandle()

                HStack {
                    Text("账户详情与多账本共享")
                            .font(.system(size: 12))
                            .foregroundColor(c.muted)
                        Spacer()
                        closeCircleButton(action: onClose)
                    }

                    // Account Header Card
                    HStack(spacing: 12) {
                        IconCircleBadge(
                            iconKey: acc.type.icon,
                            tint: c.chartColor(acc.type.colorKey),
                            size: 42,
                            iconSize: 20,
                            bg: c.surface
                        )
                        VStack(alignment: .leading, spacing: 2) {
                            Text(acc.name)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(c.ink)
                            Text(acc.sub.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? acc.type.label : acc.sub)
                                .font(.system(size: 12))
                                .foregroundColor(c.muted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        VStack(alignment: .trailing, spacing: 2) {
                            Text("当前真实余额")
                                .font(.system(size: 11))
                                .foregroundColor(c.faint)
                            TabularText(
                                text: MoneyUtils.format(bal),
                                color: bal < 0 ? c.danger : c.ink,
                                fontSize: 17,
                                fontWeight: .semibold
                            )
                        }
                    }
                    .padding(16)
                    .background(c.surface2)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                    // Multi-Ledger Sharing Switches
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("多账本共享设置")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(c.ink)
                            Spacer()
                            Text("开启后该账本可共用此账户余额")
                                .font(.system(size: 11))
                                .foregroundColor(c.faint)
                        }

                        VStack(spacing: 0) {
                            ForEach(Array(state.ledgers.enumerated()), id: \.element.id) { idx, l in
                                let isShared = acc.sharedLedgerIds.contains(l.id)
                                HStack(spacing: 10) {
                                    GanjieIcon(
                                        name: IconRegistry.categoryIcon(l.icon),
                                        tint: c.chartColor(l.colorKey),
                                        size: 18
                                    )
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(l.name)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(c.ink)
                                        Text(l.desc)
                                            .font(.system(size: 11))
                                            .foregroundColor(c.faint)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                    GanjieSwitch(checked: isShared) { _ in
                                        onToggleShare(l.id)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)

                                if idx != state.ledgers.count - 1 {
                                    GanjieDivider()
                                }
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(c.border, lineWidth: 1)
                        )
                    }

                    // Cross-ledger recent transactions
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("跨账本最近流水")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(c.ink)
                            Spacer()
                            Button(action: onSummarizeAccount) {
                                Text("按此账户汇总 →")
                                    .font(.system(size: 12))
                                    .underline()
                                    .foregroundColor(c.muted)
                            }
                            .buttonStyle(.plain)
                        }

                        if recentTxs.isEmpty {
                            Text("该账户暂无流水记录")
                                .font(.system(size: 12))
                                .foregroundColor(c.faint)
                                .padding(.vertical, 12)
                        } else {
                            VStack(spacing: 6) {
                                ForEach(recentTxs) { tx in
                                    let ledName = state.resolveLedger(tx.ledgerId)?.name ?? ""
                                    HStack(spacing: 8) {
                                        HStack(spacing: 6) {
                                            Text(tx.note)
                                                .font(.system(size: 12, weight: .medium))
                                                .foregroundColor(c.ink)
                                                .lineLimit(1)
                                                .truncationMode(.tail)
                                            Text(ledName)
                                                .font(.system(size: 10))
                                                .foregroundColor(c.muted)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1)
                                                .background(c.surface)
                                                .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                                        }
                                        Spacer(minLength: 8)
                                        TabularText(
                                            text: "\(tx.type == .income ? "+" : "-")\(MoneyUtils.format(tx.amountCents, showSymbol: false))",
                                            color: tx.type == .income ? c.income : c.ink,
                                            fontSize: 12,
                                            fontWeight: .semibold
                                        )
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .background(c.surface2)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                            }
                        }
                    }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
    }
}

// MARK: - 5. Add Account Sheet

struct AddAccountSheetContent: View {
    @Environment(\.ganjieColors) private var c

    let state: GanjieUiState
    let onClose: () -> Void
    let onUpdate: ((inout AddAccountFormState) -> Void) -> Void
    let onSave: () -> Void

    var body: some View {
        let f = state.addAccountForm

        VStack(alignment: .leading, spacing: 14) {
            SheetHandle()

            HStack {
                Text("绑定新账户")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(c.ink)
                    Spacer()
                    closeCircleButton(action: onClose)
                }

                // 4-type selector
                HStack(spacing: 8) {
                    ForEach(AccountType.allCases) { t in
                        let sel = f.type == t
                        Button {
                            onUpdate { $0.type = t }
                        } label: {
                            VStack(spacing: 5) {
                                GanjieIcon(
                                    name: IconRegistry.categoryIcon(t.icon),
                                    tint: sel ? c.accent : c.ink,
                                    size: 18
                                )
                                Text(t.label)
                                    .font(.system(size: 12, weight: sel ? .semibold : .regular))
                                    .foregroundColor(sel ? c.accent : c.muted)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(sel ? c.accentSoft : c.surface2)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(sel ? c.accent : Color.clear, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text("账户名称")
                        .font(.system(size: 12))
                        .foregroundColor(c.muted)
                    StyledInputField(
                        text: Binding(get: { f.name }, set: { v in onUpdate { $0.name = v } }),
                        placeholder: "例如：工行储蓄卡 / 京东白条"
                    )
                }

                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("初始余额（元）")
                            .font(.system(size: 12))
                            .foregroundColor(c.muted)
                        StyledInputField(
                            text: Binding(get: { f.balanceText }, set: { v in onUpdate { $0.balanceText = v } }),
                            placeholder: f.type == .credit ? "如 -500 表待还" : "如 5000",
                            keyboardType: .numbersAndPunctuation
                        )
                    }
                    .frame(maxWidth: .infinity)

                    VStack(alignment: .leading, spacing: 5) {
                        Text("备注 / 尾号")
                            .font(.system(size: 12))
                            .foregroundColor(c.muted)
                        StyledInputField(
                            text: Binding(get: { f.sub }, set: { v in onUpdate { $0.sub = v } }),
                            placeholder: "如 尾号 6618"
                        )
                    }
                    .frame(maxWidth: .infinity)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("共享给以下账本（可多选）")
                        .font(.system(size: 12))
                        .foregroundColor(c.muted)
                    FlowLayout(horizontalSpacing: 6, verticalSpacing: 6) {
                        ForEach(state.ledgers) { l in
                            let checked = f.sharedLedgerIds.contains(l.id)
                            SelectableChip(label: l.name, selected: checked) {
                                onUpdate { cur in
                                    if checked {
                                        cur.sharedLedgerIds.remove(l.id)
                                    } else {
                                        cur.sharedLedgerIds.insert(l.id)
                                    }
                                }
                            }
                        }
                    }
                }

                PrimarySheetButton(label: "确认绑定账户", onClick: onSave)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
    }
}

// MARK: - 6. Add Ledger Sheet

struct AddLedgerSheetContent: View {
    @Environment(\.ganjieColors) private var c

    let state: GanjieUiState
    let onClose: () -> Void
    let onUpdate: ((inout AddLedgerFormState) -> Void) -> Void
    let onSave: () -> Void

    var body: some View {
        let f = state.addLedgerForm

        VStack(alignment: .leading, spacing: 14) {
            SheetHandle()

            HStack {
                Text("新建账本并绑定共享账户")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(c.ink)
                    Spacer()
                    closeCircleButton(action: onClose)
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text("账本名称")
                        .font(.system(size: 12))
                        .foregroundColor(c.muted)
                    StyledInputField(
                        text: Binding(get: { f.name }, set: { v in onUpdate { $0.name = v } }),
                        placeholder: "例如：装修专账 / 副业项目 / 双人生活"
                    )
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text("一句话用途")
                        .font(.system(size: 12))
                        .foregroundColor(c.muted)
                    StyledInputField(
                        text: Binding(get: { f.desc }, set: { v in onUpdate { $0.desc = v } }),
                        placeholder: "例如：专项记录收支，与日常共用账户"
                    )
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("账本图标")
                        .font(.system(size: 12))
                        .foregroundColor(c.muted)
                    HStack(spacing: 8) {
                        ForEach(CategoryCatalog.ledgerIconPool, id: \.self) { key in
                            let sel = f.icon == key
                            Button {
                                onUpdate { $0.icon = key }
                            } label: {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(sel ? c.accentSoft : c.surface2)
                                    GanjieIcon(
                                        name: IconRegistry.categoryIcon(key),
                                        tint: sel ? c.accent : c.ink,
                                        size: 18
                                    )
                                }
                                .frame(width: 38, height: 38)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(sel ? c.accent : Color.clear, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("选择要共享绑定的已有账户")
                        .font(.system(size: 12))
                        .foregroundColor(c.muted)
                    FlowLayout(horizontalSpacing: 6, verticalSpacing: 6) {
                        ForEach(state.accounts) { a in
                            let checked = f.boundAccountIds.contains(a.id)
                            SelectableChip(label: a.name, selected: checked) {
                                onUpdate { cur in
                                    if checked {
                                        cur.boundAccountIds.remove(a.id)
                                    } else {
                                        cur.boundAccountIds.insert(a.id)
                                    }
                                }
                            }
                        }
                    }
                }

                PrimarySheetButton(label: "创建账本", onClick: onSave)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
    }
}

// MARK: - 7. Export & Backup Sheet

struct ExportSheetContent: View {
    @Environment(\.ganjieColors) private var c

    let state: GanjieUiState
    let payload: ExportPayload
    let onClose: () -> Void
    let onUpdate: ((inout ExportDraftState) -> Void) -> Void
    let onCopy: (ExportPayload) -> Void
    let onShare: (ExportPayload) -> Void
    let onPrimaryExport: (ExportPayload) -> Void

    @State private var pickingStart = false
    @State private var pickingEnd = false

    var body: some View {
        let d = state.exportDraft

        VStack(alignment: .leading, spacing: 14) {
            SheetHandle()

            HStack {
                Text("导出账单与备份")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(c.ink)
                    Spacer()
                    closeCircleButton(action: onClose)
                }

                // Format Picker
                HStack(spacing: 8) {
                    ForEach(ExportFormat.allCases) { fmt in
                        let sel = d.format == fmt
                        Button {
                            onUpdate { $0.format = fmt }
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(fmt.title)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(sel ? c.accent : c.ink)
                                Text(fmt.subtitle)
                                    .font(.system(size: 10))
                                    .foregroundColor(c.faint)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                            .background(sel ? c.accentSoft : c.surface2)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(sel ? c.accent : Color.clear, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Time Scope
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text("时间范围")
                            .font(.system(size: 12))
                            .foregroundColor(c.muted)
                        Spacer(minLength: 4)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 5) {
                                ForEach(state.presets) { p in
                                    let active = d.scopeMode == "range" && d.start == p.start && d.end == p.end
                                    FilterPill(label: p.label, selected: active) {
                                        onUpdate {
                                            $0.scopeMode = "range"
                                            $0.start = p.start
                                            $0.end = p.end
                                        }
                                    }
                                }
                                FilterPill(label: "全部", selected: d.scopeMode == "all") {
                                    onUpdate { $0.scopeMode = "all" }
                                }
                            }
                        }
                    }

                    if d.scopeMode == "range" {
                        HStack(spacing: 8) {
                            Button {
                                pickingStart = true
                            } label: {
                                HStack {
                                    TabularText(text: d.start, color: c.ink, fontSize: 12)
                                    Spacer()
                                    GanjieIcon(name: UIIcon.calendar, tint: c.muted, size: 13)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 9)
                                .background(c.surface2)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(c.border, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                            .frame(maxWidth: .infinity)

                            Button {
                                pickingEnd = true
                            } label: {
                                HStack {
                                    TabularText(text: d.end, color: c.ink, fontSize: 12)
                                    Spacer()
                                    GanjieIcon(name: UIIcon.calendar, tint: c.muted, size: 13)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 9)
                                .background(c.surface2)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(c.border, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                            .frame(maxWidth: .infinity)
                        }
                    }
                }

                // Ledger & Account Filters
                VStack(alignment: .leading, spacing: 7) {
                    Text("账本与账户")
                        .font(.system(size: 12))
                        .foregroundColor(c.muted)
                    FlowLayout(horizontalSpacing: 5, verticalSpacing: 5) {
                        FilterPill(label: "全部账本", selected: d.ledgerId == "all") {
                            onUpdate { $0.ledgerId = "all" }
                        }
                        ForEach(state.ledgers) { l in
                            FilterPill(label: l.name, selected: d.ledgerId == l.id) {
                                onUpdate { $0.ledgerId = l.id }
                            }
                        }
                    }
                    FlowLayout(horizontalSpacing: 5, verticalSpacing: 5) {
                        FilterPill(label: "全部账户", selected: d.accountId == "all") {
                            onUpdate { $0.accountId = "all" }
                        }
                        ForEach(state.accounts) { a in
                            FilterPill(label: a.name, selected: d.accountId == a.id) {
                                onUpdate { $0.accountId = a.id }
                            }
                        }
                    }
                }

                // Live Preview Card
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(payload.filename)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(c.ink)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        Spacer(minLength: 8)
                        TabularText(text: "\(payload.summary.count) 笔", color: c.muted, fontSize: 12)
                    }
                    HStack {
                        TabularText(
                            text: "支出 ¥\(MoneyUtils.centsToDecimalString(payload.summary.expenseCents))",
                            color: c.muted,
                            fontSize: 11
                        )
                        Spacer()
                        TabularText(
                            text: "收入 +¥\(MoneyUtils.centsToDecimalString(payload.summary.incomeCents))",
                            color: c.income,
                            fontSize: 11
                        )
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        Text(payload.previewLines)
                            .font(.system(size: 11, design: .monospaced))
                            .lineSpacing(4)
                            .foregroundColor(c.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(10)
                    .background(c.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(c.border, lineWidth: 1)
                    )
                }
                .padding(14)
                .background(c.surface2)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                // Actions
                HStack(spacing: 8) {
                    Button {
                        onCopy(payload)
                    } label: {
                        GanjieIcon(name: UIIcon.copy, tint: c.ink, size: 16)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 13)
                            .background(c.surface2)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        onShare(payload)
                    } label: {
                        GanjieIcon(name: UIIcon.shareSys, tint: c.ink, size: 16)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 13)
                            .background(c.surface2)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    PrimarySheetButton(
                        label: d.format == .text ? "复制文本摘要" : "导出 .\(d.format.ext.uppercased()) 文件",
                        iconName: UIIcon.export,
                        onClick: { onPrimaryExport(payload) }
                    )
                }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 22)
        .sheet(isPresented: $pickingStart) {
            GanjieDatePickerSheet(
                title: "选择开始日期",
                initialDateStr: d.start,
                onDismiss: { pickingStart = false },
                onConfirm: { newS in
                    pickingStart = false
                    onUpdate {
                        $0.scopeMode = "range"
                        $0.start = newS
                        if newS > $0.end { $0.end = newS }
                    }
                }
            )
            .environment(\.ganjieColors, c)
            .presentationDetents([.height(430), .large])
        }
        .sheet(isPresented: $pickingEnd) {
            GanjieDatePickerSheet(
                title: "选择结束日期",
                initialDateStr: d.end,
                onDismiss: { pickingEnd = false },
                onConfirm: { newE in
                    pickingEnd = false
                    onUpdate {
                        $0.scopeMode = "range"
                        $0.end = newE
                        if newE < $0.start { $0.start = newE }
                    }
                }
            )
            .environment(\.ganjieColors, c)
            .presentationDetents([.height(430), .large])
        }
    }
}

// MARK: - 8. Category Manager Sheet

struct CategoryManagerSheetContent: View {
    @Environment(\.ganjieColors) private var c

    let state: GanjieUiState
    let onClose: () -> Void
    let onUpdate: ((inout CatManagerState) -> Void) -> Void
    let onRemoveActive: (Category) -> Void
    let onSaveCustom: () -> Void
    let onToggleLibrary: (Category) -> Void

    var body: some View {
        let cm = state.catManager
        let activeCats = state.activeCategories(cm.type)
        let activeIds = Set(activeCats.map(\.id))
        let libGroups = CategoryCatalog.libraryFor(cm.type)

        VStack(alignment: .leading, spacing: 16) {
            SheetHandle()

            HStack {
                HStack(spacing: 2) {
                    ForEach(TxType.allCases) { type in
                        let sel = cm.type == type
                        let label = type == .expense ? "支出类别" : "收入类别"
                        Button {
                            onUpdate { $0.type = type }
                        } label: {
                            Text(label)
                                .font(.system(size: 12, weight: sel ? .medium : .regular))
                                .foregroundColor(sel ? c.accentInk : c.muted)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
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
                    closeCircleButton(action: onClose)
                }

                // Section 1: Active Categories
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("当前已启用（\(activeCats.count)）")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(c.ink)
                        Spacer()
                        Text("点击 × 可精简移除")
                            .font(.system(size: 11))
                            .foregroundColor(c.faint)
                    }

                    FlowLayout(horizontalSpacing: 6, verticalSpacing: 6) {
                        ForEach(activeCats, id: \.compositeKey) { cat in
                            HStack(spacing: 5) {
                                GanjieIcon(
                                    name: IconRegistry.categoryIcon(cat.icon),
                                    tint: c.chartColor(cat.colorKey),
                                    size: 14
                                )
                                Text(cat.name)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(c.ink)
                                if activeCats.count > 1 {
                                    Button {
                                        onRemoveActive(cat)
                                    } label: {
                                        Text("×")
                                            .font(.system(size: 14))
                                            .foregroundColor(c.faint)
                                            .padding(.horizontal, 3)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.leading, 10)
                            .padding(.trailing, 6)
                            .padding(.vertical, 6)
                            .background(c.surface2)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(c.border, lineWidth: 1))
                        }
                    }
                }

                // Section 2: Create Custom Category
                VStack(alignment: .leading, spacing: 10) {
                    Text("新建自定义类别")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(c.ink)

                    HStack(spacing: 8) {
                        StyledInputField(
                            text: Binding(
                                get: { cm.customName },
                                set: { v in
                                    if v.count <= 8 {
                                        onUpdate { $0.customName = v }
                                    }
                                }
                            ),
                            placeholder: "输入名称，如：猫粮、订阅、手办",
                            backgroundColor: c.surface
                        )

                        Button(action: onSaveCustom) {
                            Text("添加")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(c.accentInk)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 11)
                                .background(c.accent)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }

                    // Icon Pool (6 columns)
                    let icons = CategoryCatalog.customIconPool
                    let iconRows = (icons.count + 5) / 6
                    VStack(spacing: 6) {
                        ForEach(0..<iconRows, id: \.self) { r in
                            HStack(spacing: 6) {
                                ForEach(0..<6, id: \.self) { col in
                                    let idx = r * 6 + col
                                    if idx < icons.count {
                                        let key = icons[idx]
                                        let sel = cm.selectedIcon == key
                                        Button {
                                            onUpdate { $0.selectedIcon = key }
                                        } label: {
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                    .fill(sel ? c.accentSoft : c.surface)
                                                GanjieIcon(
                                                    name: IconRegistry.categoryIcon(key),
                                                    tint: sel ? c.accent : c.ink,
                                                    size: 16
                                                )
                                            }
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 34)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                    .stroke(sel ? c.accent : Color.clear, lineWidth: 1)
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    } else {
                                        Color.clear.frame(maxWidth: .infinity, height: 34)
                                    }
                                }
                            }
                        }
                    }

                    // Color Pool
                    HStack {
                        Text("图标色调")
                            .font(.system(size: 11))
                            .foregroundColor(c.faint)
                        Spacer()
                        HStack(spacing: 10) {
                            ForEach(CategoryCatalog.customColorPool, id: \.self) { ck in
                                let sel = cm.selectedColorKey == ck
                                Button {
                                    onUpdate { $0.selectedColorKey = ck }
                                } label: {
                                    ZStack {
                                        if sel {
                                            Circle()
                                                .stroke(c.ink, lineWidth: 2)
                                                .frame(width: 22, height: 22)
                                        }
                                        Circle()
                                            .fill(c.chartColor(ck))
                                            .frame(width: sel ? 15 : 22, height: sel ? 15 : 22)
                                    }
                                    .frame(width: 22, height: 22)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(14)
                .background(c.surface2)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                // Section 3: Curated Category Reference Library
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("精选参考类别库")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(c.ink)
                        Spacer()
                        Text("轻点即可加入或取消")
                            .font(.system(size: 11))
                            .foregroundColor(c.faint)
                    }

                    ForEach(libGroups) { grp in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(grp.groupName)
                                .font(.system(size: 11))
                                .foregroundColor(c.faint)

                            let rowCount = (grp.items.count + 2) / 3
                            ForEach(0..<rowCount, id: \.self) { r in
                                HStack(spacing: 6) {
                                    ForEach(0..<3, id: \.self) { col in
                                        let idx = r * 3 + col
                                        if idx < grp.items.count {
                                            let item = grp.items[idx]
                                            let added = activeIds.contains(item.id)
                                            Button {
                                                onToggleLibrary(item)
                                            } label: {
                                                HStack(spacing: 4) {
                                                    GanjieIcon(
                                                        name: IconRegistry.categoryIcon(item.icon),
                                                        tint: added ? c.accent : c.chartColor(item.colorKey),
                                                        size: 14
                                                    )
                                                    Text(item.name)
                                                        .font(.system(size: 12, weight: .medium))
                                                        .foregroundColor(added ? c.accent : c.ink)
                                                        .lineLimit(1)
                                                        .truncationMode(.tail)
                                                    Spacer(minLength: 2)
                                                    if added {
                                                        GanjieIcon(name: UIIcon.check, tint: c.accent, size: 12)
                                                    } else {
                                                        Text("+")
                                                            .font(.system(size: 13))
                                                            .foregroundColor(c.faint)
                                                    }
                                                }
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 9)
                                                .frame(maxWidth: .infinity)
                                                .background(added ? c.accentSoft : c.surface2)
                                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                        .stroke(added ? c.accent : Color.clear, lineWidth: 1)
                                                )
                                            }
                                            .buttonStyle(.plain)
                                        } else {
                                            Color.clear.frame(maxWidth: .infinity, height: 1)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                if cm.returnToAddTx {
                    PrimarySheetButton(label: "完成并返回记账", onClick: onClose)
                }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 22)
    }
}

// MARK: - 9. Import Backup Dialog Overlay

struct ImportBackupDialogOverlay: View {
    @Environment(\.ganjieColors) private var c

    let backup: ParsedBackup
    let onDismiss: () -> Void
    let onMerge: () -> Void
    let onReplace: () -> Void

    var body: some View {
        ZStack {
            c.sheetBackdrop
                .ignoresSafeArea()
                .onTapGesture(perform: onDismiss)

            VStack(alignment: .leading, spacing: 14) {
                Text("确认导入 JSON 备份")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(c.ink)

                VStack(alignment: .leading, spacing: 8) {
                    Text("已解析备份内容：\n• 账本：\(backup.ledgers.count) 个\n• 账户：\(backup.accounts.count) 个\n• 类别：\(backup.categories.count) 个\n• 账单：\(backup.transactions.count) 笔")
                        .font(.system(size: 13))
                        .lineSpacing(4)
                        .foregroundColor(c.muted)

                    Text("选择「覆盖恢复」将用备份完全替换当前本地数据；选择「合并导入」将按 ID 写入或更新现有数据。")
                        .font(.system(size: 12))
                        .lineSpacing(3)
                        .foregroundColor(c.faint)
                }

                HStack(spacing: 12) {
                    Button(action: onDismiss) {
                        Text("取消")
                            .font(.system(size: 14))
                            .foregroundColor(c.muted)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 8)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button(action: onMerge) {
                        Text("合并导入")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(c.ink)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 8)
                    }
                    .buttonStyle(.plain)

                    Button(action: onReplace) {
                        Text("覆盖恢复")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(c.accent)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 8)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 4)
            }
            .padding(22)
            .background(c.surface)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(c.border, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.24), radius: 20, x: 0, y: 10)
            .padding(.horizontal, 28)
        }
    }
}

// MARK: - 10. Reset / Clear Data Dialog Overlay

struct ResetDataDialogOverlay: View {
    @Environment(\.ganjieColors) private var c

    let onDismiss: () -> Void
    let onRestoreDemo: () -> Void
    let onClearBlank: () -> Void

    var body: some View {
        ZStack {
            c.sheetBackdrop
                .ignoresSafeArea()
                .onTapGesture(perform: onDismiss)

            VStack(alignment: .leading, spacing: 14) {
                Text("重置或清空数据")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(c.ink)

                Text("你可以重新载入原型图中的完整示例数据，或清空全部账单并仅保留「日常账本」、两个基础账户及默认 7 支出 / 3 收入类别。\n\n操作前建议先导出 JSON 备份。")
                    .font(.system(size: 13))
                    .lineSpacing(4)
                    .foregroundColor(c.muted)

                HStack(spacing: 10) {
                    Button(action: onDismiss) {
                        Text("取消")
                            .font(.system(size: 14))
                            .foregroundColor(c.muted)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 6)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button(action: onRestoreDemo) {
                        Text("恢复示例数据")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(c.accent)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 6)
                    }
                    .buttonStyle(.plain)

                    Button(action: onClearBlank) {
                        Text("清空空白起步")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(c.danger)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 6)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 4)
            }
            .padding(22)
            .background(c.surface)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(c.border, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.24), radius: 20, x: 0, y: 10)
            .padding(.horizontal, 28)
        }
    }
}

// MARK: - Export Document & System Share Sheet

struct GanjieExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText, .json, .plainText] }
    static var writableContentTypes: [UTType] { [.commaSeparatedText, .json, .plainText] }

    var content: String

    init(content: String = "") {
        self.content = content
    }

    init(configuration: ReadConfiguration) throws {
        if let data = configuration.file.regularFileContents,
           let str = String(data: data, encoding: .utf8) {
            content = str
        } else {
            content = ""
        }
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(content.utf8))
    }
}

struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    var subject: String? = nil

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        if let subject = subject {
            controller.setValue(subject, forKey: "subject")
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Private Shared Helper

private func closeCircleButton(action: @escaping () -> Void) -> some View {
    CloseCircleButtonView(action: action)
}

private struct CloseCircleButtonView: View {
    @Environment(\.ganjieColors) private var c
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(Color.clear)
                GanjieIcon(name: UIIcon.close, tint: c.muted, size: 17)
            }
            .frame(width: 30, height: 30)
        }
        .buttonStyle(.plain)
    }
}
