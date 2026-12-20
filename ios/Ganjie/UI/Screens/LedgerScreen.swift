import SwiftUI

private struct DayTxGroup: Identifiable {
    var id: String { date }
    let date: String
    let items: [TransactionItem]
    let dayExpenseCents: Int64
    let dayIncomeCents: Int64
}

struct LedgerScreen: View {
    @Environment(\.ganjieColors) private var c

    let state: GanjieUiState
    let onOpenLedgerPicker: () -> Void
    let onOpenDatePicker: () -> Void
    let onTogglePrivacy: () -> Void
    let onToggleSearch: () -> Void
    let onSearchQueryChange: (String) -> Void
    let onFilterTypeChange: (LedgerFilterType) -> Void
    let onPrevPeriod: () -> Void
    let onNextPeriod: () -> Void
    let onTxClick: (String) -> Void

    var body: some View {
        let activeLedger = state.activeLedgerId == "all" ? nil : state.resolveLedger(state.activeLedgerId)
        let baseTxs = state.ledgerPeriodTransactions(ledgerId: state.activeLedgerId)
        let stats = state.summarize(baseTxs)
        let periodLabel = state.ledgerPeriodLabel()
        let periodButtonLabel = state.ledgerPeriodMode == .year ? "\(periodLabel) 全年" : periodLabel
        let groups = buildDayGroups(baseTxs: baseTxs)

        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(spacing: 15) {
                topHeaderSection(activeLedger: activeLedger)
                periodSummaryCard(periodButtonLabel: periodButtonLabel, stats: stats)

                if groups.isEmpty {
                    emptyStateView(periodLabel: periodLabel)
                } else {
                    ForEach(groups) { group in
                        dayGroupSection(group: group)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 28)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(c.bg)
    }

    // MARK: - Top Row & Collapsible Search

    @ViewBuilder
    private func topHeaderSection(activeLedger: Ledger?) -> some View {
        VStack(spacing: 0) {
            HStack {
                Button(action: onOpenLedgerPicker) {
                    HStack(spacing: 6) {
                        GanjieIcon(
                            name: IconRegistry.categoryIcon(activeLedger?.icon ?? "book"),
                            tint: activeLedger.map { c.chartColor($0.colorKey) } ?? c.accent,
                            size: 16
                        )
                        Text(activeLedger?.name ?? "全部账本")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(c.ink)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        GanjieIcon(name: UIIcon.chevDown, tint: c.muted, size: 14)
                    }
                    .padding(.horizontal, 13)
                    .padding(.vertical, 7)
                    .background(c.surface2)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                Spacer()

                HStack(spacing: 4) {
                    Button(action: onTogglePrivacy) {
                        ZStack {
                            Circle().fill(Color.clear)
                            GanjieIcon(
                                name: state.prefs.hideAmounts ? UIIcon.eyeOff : UIIcon.eye,
                                tint: c.muted,
                                size: 18
                            )
                        }
                        .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)

                    Button(action: onToggleSearch) {
                        ZStack {
                            Circle().fill(state.searchOpen ? c.accentSoft : c.bg)
                            GanjieIcon(
                                name: UIIcon.search,
                                tint: state.searchOpen ? c.accent : c.muted,
                                size: 18
                            )
                        }
                        .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)
                }
            }

            if state.searchOpen {
                GanjieCard(horizontalPadding: 12, verticalPadding: 12) {
                    HStack(spacing: 8) {
                        GanjieIcon(name: UIIcon.search, tint: c.faint, size: 15)
                        ZStack(alignment: .leading) {
                            if state.searchQuery.isEmpty {
                                Text("搜索备注、分类、账本或账户...")
                                    .font(.system(size: 12))
                                    .foregroundColor(c.faint)
                            }
                            TextField(
                                "",
                                text: Binding(
                                    get: { state.searchQuery },
                                    set: { onSearchQueryChange($0) }
                                )
                            )
                            .font(.system(size: 12))
                            .foregroundColor(c.ink)
                            .tint(c.accent)
                            .autocorrectionDisabled(true)
                        }
                        .frame(maxWidth: .infinity)

                        if !state.searchQuery.isEmpty {
                            Button {
                                onSearchQueryChange("")
                            } label: {
                                GanjieIcon(name: UIIcon.close, tint: c.faint, size: 14)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(c.surface2)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    Spacer().frame(height: 8)

                    HStack(spacing: 6) {
                        ForEach(LedgerFilterType.allCases) { ft in
                            FilterPill(
                                label: ft.label,
                                selected: state.ledgerFilterType == ft,
                                onClick: { onFilterTypeChange(ft) }
                            )
                        }
                    }
                }
                .padding(.top, 12)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.easeInOut(duration: 0.18), value: state.searchOpen)
    }

    // MARK: - Period Summary Card

    @ViewBuilder
    private func periodSummaryCard(periodButtonLabel: String, stats: TxSummary) -> some View {
        GanjieCard(horizontalPadding: 16, verticalPadding: 14) {
            HStack {
                HStack(spacing: 4) {
                    Button(action: onPrevPeriod) {
                        ZStack {
                            Circle().fill(Color.clear)
                            GanjieIcon(name: UIIcon.chevL, tint: c.muted, size: 16)
                        }
                        .frame(width: 30, height: 30)
                    }
                    .buttonStyle(.plain)

                    Button(action: onOpenDatePicker) {
                        HStack(spacing: 4) {
                            TabularText(
                                text: periodButtonLabel,
                                color: c.ink,
                                fontSize: 13,
                                fontWeight: .semibold
                            )
                            GanjieIcon(name: UIIcon.chevDown, tint: c.muted, size: 13)
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(c.surface2)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button(action: onNextPeriod) {
                        ZStack {
                            Circle().fill(Color.clear)
                            GanjieIcon(name: UIIcon.chevR, tint: c.muted, size: 16)
                        }
                        .frame(width: 30, height: 30)
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                TabularText(
                    text: "共 \(stats.count) 笔",
                    color: c.muted,
                    fontSize: 12
                )
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(c.surface2)
                .clipShape(Capsule())
            }

            Spacer().frame(height: 11)
            GanjieDivider()
            Spacer().frame(height: 12)

            WeightedSplitRow(leftWeight: 1.25, rightWeight: 1.0, dividerHorizontalPadding: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("支出")
                        .font(.system(size: 12))
                        .foregroundColor(c.muted)
                    SplitAmountText(
                        cents: stats.expenseCents,
                        hidden: state.prefs.hideAmounts,
                        mainSize: 24,
                        symbolSize: 14,
                        decSize: 14,
                        color: c.ink
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Rectangle()
                    .fill(c.border)
                    .frame(width: 1)
                    .padding(.vertical, 2)

                VStack(alignment: .leading, spacing: 8) {
                    Text("收入")
                        .font(.system(size: 12))
                        .foregroundColor(c.muted)
                    SplitAmountText(
                        cents: stats.incomeCents,
                        hidden: state.prefs.hideAmounts,
                        mainSize: 18,
                        symbolSize: 12,
                        decSize: 12,
                        color: c.income
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: - Empty State

    @ViewBuilder
    private func emptyStateView(periodLabel: String) -> some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(c.accentSoft)
                    .frame(width: 50, height: 50)
                GanjieIcon(name: UIIcon.ledger, tint: c.accent, size: 22)
            }
            Text("\(periodLabel)暂无账单")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(c.ink)
            Text("点击上方日期可直接选年或月份，或点「记一笔」添加")
                .font(.system(size: 12))
                .foregroundColor(c.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }

    // MARK: - Day Group Section

    @ViewBuilder
    private func dayGroupSection(group: DayTxGroup) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(DateUtils.formatDateHeading(group.date))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(c.muted)
                Spacer()
                TabularText(
                    text: daySummaryText(group),
                    color: c.muted,
                    fontSize: 12
                )
            }
            .padding(.horizontal, 4)

            GanjieCard {
                ForEach(Array(group.items.enumerated()), id: \.element.id) { idx, tx in
                    txRow(tx)
                    if idx != group.items.count - 1 {
                        GanjieDivider()
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func txRow(_ tx: TransactionItem) -> some View {
        let cat = state.resolveCategory(type: tx.type, id: tx.categoryId)
        let acc = state.resolveAccount(tx.accountId)
        let led = state.resolveLedger(tx.ledgerId)
        let noteText = (!tx.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && tx.note != cat.name) ? tx.note : ""
        let subMeta = [noteText, acc?.name ?? "", tx.time]
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .joined(separator: " · ")
        let compact = state.prefs.compactList

        Button {
            onTxClick(tx.id)
        } label: {
            HStack(spacing: 12) {
                IconCircleBadge(
                    iconKey: cat.icon,
                    tint: c.chartColor(cat.colorKey),
                    size: 36,
                    iconSize: 17
                )

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(cat.name)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(c.ink)
                            .lineLimit(1)

                        if state.activeLedgerId == "all", let led = led {
                            Text(led.name)
                                .font(.system(size: 11))
                                .foregroundColor(c.muted)
                                .lineLimit(1)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(c.surface2)
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        }

                        if compact && !noteText.isEmpty {
                            Text(noteText)
                                .font(.system(size: 12))
                                .foregroundColor(c.faint)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }
                    }

                    if !compact && !subMeta.isEmpty {
                        Text(subMeta)
                            .font(.system(size: 12))
                            .foregroundColor(c.faint)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                TabularText(
                    text: state.prefs.hideAmounts
                        ? "••••"
                        : "\(tx.type == .income ? "+" : "-")\(MoneyUtils.format(tx.amountCents, showSymbol: false))",
                    color: tx.type == .income ? c.income : c.ink,
                    fontSize: 14,
                    fontWeight: .semibold
                )
            }
            .padding(.horizontal, 16)
            .padding(.vertical, compact ? 10 : 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Helpers

    private func buildDayGroups(baseTxs: [TransactionItem]) -> [DayTxGroup] {
        let q = state.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let filtered = baseTxs.filter { tx in
            switch state.ledgerFilterType {
            case .all: break
            case .expense: if tx.type != .expense { return false }
            case .income: if tx.type != .income { return false }
            }
            if q.isEmpty { return true }
            let catName = state.resolveCategory(type: tx.type, id: tx.categoryId).name.lowercased()
            let accName = (state.resolveAccount(tx.accountId)?.name ?? "").lowercased()
            let ledName = (state.resolveLedger(tx.ledgerId)?.name ?? "").lowercased()
            return tx.note.lowercased().contains(q)
                || catName.contains(q)
                || accName.contains(q)
                || ledName.contains(q)
        }

        var orderedDates: [String] = []
        var grouped: [String: [TransactionItem]] = [:]
        for tx in filtered {
            if grouped[tx.date] == nil {
                orderedDates.append(tx.date)
                grouped[tx.date] = []
            }
            grouped[tx.date]?.append(tx)
        }

        return orderedDates.map { date in
            let list = grouped[date] ?? []
            var exp: Int64 = 0
            var inc: Int64 = 0
            for item in list {
                if item.type == .expense { exp += item.amountCents } else { inc += item.amountCents }
            }
            return DayTxGroup(date: date, items: list, dayExpenseCents: exp, dayIncomeCents: inc)
        }
    }

    private func daySummaryText(_ group: DayTxGroup) -> String {
        var parts: [String] = []
        if group.dayExpenseCents > 0 {
            parts.append("支 \(MoneyUtils.format(group.dayExpenseCents, hidden: state.prefs.hideAmounts, showSymbol: false))")
        }
        if group.dayIncomeCents > 0 {
            parts.append("收 \(MoneyUtils.format(group.dayIncomeCents, hidden: state.prefs.hideAmounts, showSymbol: false))")
        }
        return parts.joined(separator: " · ")
    }
}

/// Proportional 2-column + centered vertical divider layout matching Compose's weight(1.25f) / weight(1f).
private struct WeightedSplitRow: Layout {
    let leftWeight: CGFloat
    let rightWeight: CGFloat
    let dividerHorizontalPadding: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 3 else { return .zero }
        let totalWidth = proposal.width ?? 320
        let dividerReserve: CGFloat = 1 + dividerHorizontalPadding * 2
        let usable = max(0, totalWidth - dividerReserve)
        let weightSum = max(0.01, leftWeight + rightWeight)
        let leftW = usable * (leftWeight / weightSum)
        let rightW = usable * (rightWeight / weightSum)

        let leftSize = subviews[0].sizeThatFits(ProposedViewSize(width: leftW, height: nil))
        let rightSize = subviews[2].sizeThatFits(ProposedViewSize(width: rightW, height: nil))
        return CGSize(width: totalWidth, height: max(leftSize.height, rightSize.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 3 else { return }
        let dividerReserve: CGFloat = 1 + dividerHorizontalPadding * 2
        let usable = max(0, bounds.width - dividerReserve)
        let weightSum = max(0.01, leftWeight + rightWeight)
        let leftW = usable * (leftWeight / weightSum)
        let rightW = usable * (rightWeight / weightSum)

        let leftSize = subviews[0].sizeThatFits(ProposedViewSize(width: leftW, height: nil))
        let rightSize = subviews[2].sizeThatFits(ProposedViewSize(width: rightW, height: nil))

        subviews[0].place(
            at: CGPoint(x: bounds.minX, y: bounds.maxY - leftSize.height),
            proposal: ProposedViewSize(width: leftW, height: leftSize.height)
        )
        subviews[1].place(
            at: CGPoint(x: bounds.minX + leftW + dividerHorizontalPadding, y: bounds.minY),
            proposal: ProposedViewSize(width: 1, height: bounds.height)
        )
        subviews[2].place(
            at: CGPoint(x: bounds.minX + leftW + dividerReserve, y: bounds.maxY - rightSize.height),
            proposal: ProposedViewSize(width: rightW, height: rightSize.height)
        )
    }
}
