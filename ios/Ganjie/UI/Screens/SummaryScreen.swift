import SwiftUI

private struct BreakdownEntry: Identifiable {
    var id: String { key }
    let key: String
    let name: String
    let iconKey: String
    let colorKey: String
    let valueCents: Int64
    let count: Int
    let txs: [TransactionItem]
}

struct SummaryScreen: View {
    @Environment(\.ganjieColors) private var c

    let state: GanjieUiState
    let onOpenExport: () -> Void
    let onOpenRangePicker: () -> Void
    let onPresetClick: (RangePresetId) -> Void
    let onTypeChange: (TxType) -> Void
    let onDimChange: (SummaryDim) -> Void
    let onSelectBreakdownKey: (String?) -> Void
    let onSelectPoint: (Int) -> Void
    let onTxClick: (String) -> Void

    var body: some View {
        let txs = state.filteredTransactions()
        let stats = state.summarize(txs)
        let days = DateUtils.countDaysInclusive(state.summaryStart, state.summaryEnd)
        let typedTxs = txs.filter { $0.type == state.summaryType }
        let totalCents = state.summaryType == .expense ? stats.expenseCents : stats.incomeCents
        let dailyAvgCents = days > 0 ? totalCents / Int64(days) : 0

        let trendPoints = buildTrendPoints(typedTxs: typedTxs, days: days)
        let activePtIdx = resolveActivePointIndex(trendPoints: trendPoints)
        let activePt = trendPoints.indices.contains(activePtIdx) ? trendPoints[activePtIdx] : nil

        let breakdown = buildBreakdown(typedTxs: typedTxs)
        let sumAll = max(Int64(1), breakdown.reduce(0) { $0 + $1.valueCents })
        let selectedEntry = state.summarySelectedKey.flatMap { k in breakdown.first { $0.key == k } }

        let scopeLedgerLabel = state.summaryLedgerId == "all"
            ? "全部账本"
            : (state.resolveLedger(state.summaryLedgerId)?.name ?? "账本")
        let scopeAccountLabel = state.summaryAccountId == "all"
            ? "全部账户"
            : (state.resolveAccount(state.summaryAccountId)?.name ?? "账户")

        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(spacing: 16) {
                headerRow
                presetsRow
                trendSummaryCard(
                    days: days,
                    scopeLedgerLabel: scopeLedgerLabel,
                    scopeAccountLabel: scopeAccountLabel,
                    totalCents: totalCents,
                    dailyAvgCents: dailyAvgCents,
                    trendPoints: trendPoints,
                    activePtIdx: activePtIdx,
                    activePt: activePt,
                    stats: stats
                )
                breakdownCard(
                    breakdown: breakdown,
                    sumAll: sumAll,
                    selectedEntry: selectedEntry
                )
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(c.bg)
    }

    // MARK: - Header & Presets

    private var headerRow: some View {
        HStack {
            Text("自定义汇总")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(c.ink)

            Spacer()

            HStack(spacing: 6) {
                Button(action: onOpenExport) {
                    HStack(spacing: 4) {
                        GanjieIcon(name: UIIcon.export, tint: c.muted, size: 14)
                        Text("导出")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(c.muted)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(c.surface2)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                Button(action: onOpenRangePicker) {
                    HStack(spacing: 5) {
                        GanjieIcon(name: UIIcon.sliders, tint: c.accent, size: 14)
                        Text("自定义范围")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(c.accent)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(c.accentSoft)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var presetsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(state.presets) { preset in
                    let active = state.summaryPresetId == preset.id
                        && state.summaryStart == preset.start
                        && state.summaryEnd == preset.end
                    FilterPill(
                        label: preset.label,
                        selected: active,
                        onClick: { onPresetClick(preset.id) }
                    )
                }
                FilterPill(
                    label: "自选日期",
                    selected: state.summaryPresetId == .custom,
                    onClick: onOpenRangePicker
                )
            }
        }
    }

    // MARK: - Trend Summary Card

    @ViewBuilder
    private func trendSummaryCard(
        days: Int,
        scopeLedgerLabel: String,
        scopeAccountLabel: String,
        totalCents: Int64,
        dailyAvgCents: Int64,
        trendPoints: [TrendPoint],
        activePtIdx: Int,
        activePt: TrendPoint?,
        stats: TxSummary
    ) -> some View {
        GanjieCard(horizontalPadding: 18, verticalPadding: 18) {
            HStack(spacing: 8) {
                TabularText(
                    text: "\(state.summaryStart) ~ \(state.summaryEnd) · \(days)天",
                    color: c.muted,
                    fontSize: 11
                )
                Spacer(minLength: 4)
                Button(action: onOpenRangePicker) {
                    Text("\(scopeLedgerLabel) · \(scopeAccountLabel)")
                        .font(.system(size: 11))
                        .foregroundColor(c.muted)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(c.surface2)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            Spacer().frame(height: 14)

            HStack {
                HStack(spacing: 14) {
                    ForEach(TxType.allCases) { type in
                        let active = state.summaryType == type
                        let label = type == .expense ? "区间支出" : "区间收入"
                        Button {
                            onTypeChange(type)
                        } label: {
                            VStack(spacing: 4) {
                                Text(label)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(active ? c.ink : c.muted)
                                Rectangle()
                                    .fill(active ? c.accent : Color.clear)
                                    .frame(width: 44, height: 2)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer()

                TabularText(
                    text: "日均 \(MoneyUtils.format(dailyAvgCents, hidden: state.prefs.hideAmounts))",
                    color: c.muted,
                    fontSize: 12
                )
            }

            Spacer().frame(height: 12)

            HStack(alignment: .bottom) {
                SplitAmountText(
                    cents: totalCents,
                    hidden: state.prefs.hideAmounts,
                    mainSize: 24,
                    symbolSize: 15,
                    decSize: 15,
                    color: state.summaryType == .income ? c.income : c.ink
                )
                Spacer()
                if let pt = activePt {
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(pt.fullLabel)
                            .font(.system(size: 11))
                            .foregroundColor(c.faint)
                        TabularText(
                            text: MoneyUtils.format(pt.valueCents, hidden: state.prefs.hideAmounts),
                            color: c.accent,
                            fontSize: 12,
                            fontWeight: .semibold
                        )
                    }
                }
            }

            Spacer().frame(height: 10)

            TrendLineChart(
                points: trendPoints,
                activeIndex: activePtIdx,
                onSelectIndex: onSelectPoint
            )

            Spacer().frame(height: 12)
            GanjieDivider()
            Spacer().frame(height: 12)

            HStack {
                Text("范围内净结余")
                    .font(.system(size: 12))
                    .foregroundColor(c.muted)
                Spacer()
                TabularText(
                    text: "\(MoneyUtils.format(stats.balanceCents, hidden: state.prefs.hideAmounts, showSign: true))（共 \(stats.count) 笔）",
                    color: c.ink,
                    fontSize: 12,
                    fontWeight: .semibold
                )
            }
        }
    }

    // MARK: - Multi-Dimension Breakdown Card

    @ViewBuilder
    private func breakdownCard(
        breakdown: [BreakdownEntry],
        sumAll: Int64,
        selectedEntry: BreakdownEntry?
    ) -> some View {
        GanjieCard(horizontalPadding: 18, verticalPadding: 18) {
            HStack {
                HStack(spacing: 2) {
                    ForEach(SummaryDim.allCases) { d in
                        let active = state.summaryDim == d
                        Button {
                            onDimChange(d)
                        } label: {
                            Text(d.label)
                                .font(.system(size: 12, weight: active ? .medium : .regular))
                                .foregroundColor(active ? c.accentInk : c.muted)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 5)
                                .background(active ? c.accent : Color.clear)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(3)
                .background(c.surface2)
                .clipShape(Capsule())

                Spacer()

                if selectedEntry != nil {
                    Button {
                        onSelectBreakdownKey(nil)
                    } label: {
                        Text("全部")
                            .font(.system(size: 12))
                            .underline()
                            .foregroundColor(c.muted)
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer().frame(height: 16)

            if breakdown.isEmpty {
                Text("该范围内暂无数据")
                    .font(.system(size: 12))
                    .foregroundColor(c.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
            } else {
                let centerEntry = selectedEntry ?? breakdown[0]
                let centerPct = Int((Double(centerEntry.valueCents) / Double(sumAll) * 100.0).rounded())
                let segments = breakdown.map { item in
                    DonutSegment(
                        key: item.key,
                        name: item.name,
                        valueCents: item.valueCents,
                        color: c.chartColor(item.colorKey)
                    )
                }

                HStack(spacing: 18) {
                    DonutChart(
                        segments: segments,
                        selectedKey: state.summarySelectedKey,
                        centerName: centerEntry.name,
                        centerPercent: centerPct,
                        onSelectKey: { onSelectBreakdownKey($0) }
                    )
                    .frame(width: 112, height: 112)

                    VStack(spacing: 8) {
                        ForEach(Array(breakdown.prefix(4))) { item in
                            let pct = Int((Double(item.valueCents) / Double(sumAll) * 100.0).rounded())
                            let isActive = state.summarySelectedKey == item.key
                            let dimmed = state.summarySelectedKey != nil && !isActive

                            Button {
                                onSelectBreakdownKey(item.key)
                            } label: {
                                HStack(spacing: 8) {
                                    Circle()
                                        .fill(c.chartColor(item.colorKey))
                                        .frame(width: 9, height: 9)
                                    Text(item.name)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(c.ink)
                                        .lineLimit(1)
                                        .truncationMode(.tail)
                                    Spacer(minLength: 4)
                                    TabularText(text: "\(pct)%", color: c.muted, fontSize: 12)
                                }
                                .padding(.vertical, 1)
                                .opacity(dimmed ? 0.45 : 1.0)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }

                Spacer().frame(height: 16)
                GanjieDivider()
                Spacer().frame(height: 12)

                // Ranking List with Progress Bars
                VStack(spacing: 12) {
                    ForEach(breakdown) { item in
                        let frac = min(1.0, max(0.0, CGFloat(item.valueCents) / CGFloat(sumAll)))
                        let isActive = state.summarySelectedKey == item.key
                        let dimmed = state.summarySelectedKey != nil && !isActive

                        Button {
                            onSelectBreakdownKey(item.key)
                        } label: {
                            VStack(spacing: 6) {
                                HStack(spacing: 8) {
                                    GanjieIcon(
                                        name: IconRegistry.categoryIcon(item.iconKey),
                                        tint: c.chartColor(item.colorKey),
                                        size: 16
                                    )
                                    Text(item.name)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(c.ink)
                                        .lineLimit(1)
                                        .truncationMode(.tail)
                                    Text("\(item.count)笔")
                                        .font(.system(size: 11))
                                        .foregroundColor(c.faint)
                                    Spacer(minLength: 4)
                                    TabularText(
                                        text: MoneyUtils.format(item.valueCents, hidden: state.prefs.hideAmounts),
                                        color: c.ink,
                                        fontSize: 12,
                                        fontWeight: .semibold
                                    )
                                }

                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(c.surface2)
                                        Capsule()
                                            .fill(c.chartColor(item.colorKey))
                                            .frame(width: max(0, geo.size.width * frac))
                                    }
                                }
                                .frame(height: 6)
                            }
                            .opacity(dimmed ? 0.42 : 1.0)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Inline Drill-Down Transactions
                if let entry = selectedEntry {
                    Spacer().frame(height: 14)
                    GanjieDivider()
                    Spacer().frame(height: 12)

                    Text("\(entry.name) · 区间明细（\(entry.txs.count)笔）")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(c.muted)

                    Spacer().frame(height: 8)

                    VStack(spacing: 6) {
                        ForEach(entry.txs) { tx in
                            let ledName = state.resolveLedger(tx.ledgerId)?.name ?? ""
                            let shortDate = tx.date.count > 5 ? String(tx.date.dropFirst(5)) : tx.date
                            Button {
                                onTxClick(tx.id)
                            } label: {
                                HStack(spacing: 8) {
                                    Text("\(tx.note) · \(ledName) · \(shortDate)")
                                        .font(.system(size: 12))
                                        .foregroundColor(c.ink)
                                        .lineLimit(1)
                                        .truncationMode(.tail)
                                    Spacer(minLength: 4)
                                    TabularText(
                                        text: MoneyUtils.format(tx.amountCents, hidden: state.prefs.hideAmounts),
                                        color: c.ink,
                                        fontSize: 12,
                                        fontWeight: .semibold
                                    )
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .background(c.surface2)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Calculations

    private func buildTrendPoints(typedTxs: [TransactionItem], days: Int) -> [TrendPoint] {
        var dateTotals: [String: Int64] = [:]
        for tx in typedTxs {
            dateTotals[tx.date, default: 0] += tx.amountCents
        }

        if days >= 120 {
            var out: [TrendPoint] = []
            var ym = DateUtils.parseYm(String(state.summaryStart.prefix(7)))
            let endYm = DateUtils.parseYm(String(state.summaryEnd.prefix(7)))
            var guardCount = 0
            while !ym.isAfter(endYm) && guardCount < 24 {
                let ymPrefix = ym.stringValue
                let sum = dateTotals.reduce(Int64(0)) { acc, pair in
                    pair.key.hasPrefix(ymPrefix) ? acc + pair.value : acc
                }
                out.append(
                    TrendPoint(
                        label: "\(ym.month)月",
                        fullLabel: "\(ym.year)年\(ym.month)月",
                        valueCents: sum
                    )
                )
                ym = ym.addingMonths(1)
                guardCount += 1
            }
            return out
        } else {
            let bucketCount = min(12, max(1, days))
            let spanDays = Double(max(1, days))
            let step = spanDays / Double(bucketCount)
            return (0..<bucketCount).map { i in
                let startOffset = Int(Double(i) * step)
                let endOffset = max(startOffset, Int(Double(i + 1) * step) - 1)
                let bsStr = DateUtils.addDays(state.summaryStart, startOffset)
                let beStr = (i == bucketCount - 1) ? state.summaryEnd : DateUtils.addDays(state.summaryStart, endOffset)
                let sum = dateTotals.reduce(Int64(0)) { acc, pair in
                    (pair.key >= bsStr && pair.key <= beStr) ? acc + pair.value : acc
                }
                let bsShort = bsStr.count > 5 ? String(bsStr.dropFirst(5)) : bsStr
                let beShort = beStr.count > 5 ? String(beStr.dropFirst(5)) : beStr
                return TrendPoint(
                    label: DateUtils.formatShortDate(bsStr),
                    fullLabel: bsStr == beStr ? bsShort : "\(bsShort)~\(beShort)",
                    valueCents: sum
                )
            }
        }
    }

    private func resolveActivePointIndex(trendPoints: [TrendPoint]) -> Int {
        if let explicit = state.summarySelectedPtIdx, trendPoints.indices.contains(explicit) {
            return explicit
        }
        var bestIdx = 0
        var bestVal: Int64 = -1
        for (idx, pt) in trendPoints.enumerated() {
            if pt.valueCents > bestVal {
                bestVal = pt.valueCents
                bestIdx = idx
            }
        }
        return bestIdx
    }

    private func buildBreakdown(typedTxs: [TransactionItem]) -> [BreakdownEntry] {
        var orderedKeys: [String] = []
        var grouped: [String: [TransactionItem]] = [:]
        for tx in typedTxs {
            let key: String
            switch state.summaryDim {
            case .category: key = tx.categoryId
            case .account: key = tx.accountId
            case .ledger: key = tx.ledgerId
            }
            if grouped[key] == nil {
                orderedKeys.append(key)
                grouped[key] = []
            }
            grouped[key]?.append(tx)
        }

        let palette = ["c1", "c2", "c3", "c4", "c5", "c6"]
        return orderedKeys.enumerated().map { idx, key in
            let list = grouped[key] ?? []
            let value = list.reduce(Int64(0)) { $0 + $1.amountCents }
            switch state.summaryDim {
            case .category:
                let cat = state.resolveCategory(type: state.summaryType, id: key)
                return BreakdownEntry(key: key, name: cat.name, iconKey: cat.icon, colorKey: cat.colorKey, valueCents: value, count: list.count, txs: list)
            case .account:
                let acc = state.resolveAccount(key)
                return BreakdownEntry(key: key, name: acc?.name ?? key, iconKey: acc?.type.icon ?? "card", colorKey: palette[idx % palette.count], valueCents: value, count: list.count, txs: list)
            case .ledger:
                let led = state.resolveLedger(key)
                return BreakdownEntry(key: key, name: led?.name ?? key, iconKey: led?.icon ?? "book", colorKey: led?.colorKey ?? palette[idx % palette.count], valueCents: value, count: list.count, txs: list)
            }
        }
        .sorted { $0.valueCents > $1.valueCents }
    }
}
