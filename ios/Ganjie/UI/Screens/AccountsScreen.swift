import SwiftUI

struct AccountsScreen: View {
    @Environment(\.ganjieColors) private var c

    let state: GanjieUiState
    let onTogglePrivacy: () -> Void
    let onToggleCompact: () -> Void
    let onSelectTheme: (AppThemeMode) -> Void
    let onAccountClick: (String) -> Void
    let onOpenAddAccount: () -> Void
    let onOpenAddLedger: () -> Void
    let onSwitchLedger: (String) -> Void
    let onOpenCategoryManager: () -> Void
    let onOpenExportAll: () -> Void
    let onTriggerImport: () -> Void
    let onOpenResetDialog: () -> Void

    var body: some View {
        let nw = state.netWorthStats()
        let orderedAccounts = state.accounts.filter { !$0.type.isCredit } + state.accounts.filter { $0.type.isCredit }
        let expenseCatCount = state.activeCategories(.expense).count
        let incomeCatCount = state.activeCategories(.income).count

        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(spacing: 16) {
                headerRow
                netWorthCard(nw: nw)
                boundAccountsSection(orderedAccounts: orderedAccounts)
                multiLedgersSection
                settingsCard(expenseCatCount: expenseCatCount, incomeCatCount: incomeCatCount)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(c.bg)
    }

    // MARK: - Header

    private var headerRow: some View {
        HStack {
            Text("账户与账本")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(c.ink)
            Spacer()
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
        }
    }

    // MARK: - Net Worth Card

    @ViewBuilder
    private func netWorthCard(nw: NetWorthStats) -> some View {
        GanjieCard(horizontalPadding: 18, verticalPadding: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("全部账户净资产")
                        .font(.system(size: 12))
                        .foregroundColor(c.muted)
                    SplitAmountText(
                        cents: nw.netCents,
                        hidden: state.prefs.hideAmounts,
                        mainSize: 24,
                        symbolSize: 15,
                        decSize: 15,
                        color: c.ink
                    )
                }
                Spacer(minLength: 8)
                Text("\(state.accounts.count) 账户 · \(state.ledgers.count) 账本")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(c.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(c.accentSoft)
                    .clipShape(Capsule())
            }

            Spacer().frame(height: 14)
            GanjieDivider()
            Spacer().frame(height: 12)

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("总资产")
                        .font(.system(size: 12))
                        .foregroundColor(c.muted)
                    TabularText(
                        text: MoneyUtils.format(nw.assetsCents, hidden: state.prefs.hideAmounts),
                        color: c.ink,
                        fontSize: 14,
                        fontWeight: .semibold
                    )
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("信用负债")
                        .font(.system(size: 12))
                        .foregroundColor(c.muted)
                    TabularText(
                        text: liabilityText(nw.liabilitiesCents),
                        color: nw.liabilitiesCents > 0 ? c.danger : c.ink,
                        fontSize: 14,
                        fontWeight: .semibold
                    )
                }
            }
        }
    }

    private func liabilityText(_ liabilities: Int64) -> String {
        if liabilities > 0 {
            return state.prefs.hideAmounts ? "••••" : "-\(MoneyUtils.format(liabilities))"
        }
        return MoneyUtils.format(0, hidden: state.prefs.hideAmounts)
    }

    // MARK: - Bound Accounts Section

    @ViewBuilder
    private func boundAccountsSection(orderedAccounts: [Account]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("已绑定账户（点击配置多账本共享）")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(c.muted)
                Spacer()
                Button(action: onOpenAddAccount) {
                    HStack(spacing: 3) {
                        GanjieIcon(name: UIIcon.plusSm, tint: c.accent, size: 13)
                        Text("绑定账户")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(c.accent)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(c.accentSoft)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)

            GanjieCard {
                ForEach(Array(orderedAccounts.enumerated()), id: \.element.id) { idx, acc in
                    let bal = state.accountBalanceCents(acc.id)
                    let sharedNames = acc.sharedLedgerIds.compactMap { state.resolveLedger($0)?.name }
                    AccountRowItem(
                        account: acc,
                        balanceCents: bal,
                        hidden: state.prefs.hideAmounts,
                        sharedNames: sharedNames,
                        onClick: { onAccountClick(acc.id) }
                    )
                    if idx != orderedAccounts.count - 1 {
                        GanjieDivider()
                    }
                }
            }
        }
    }

    // MARK: - Multi-Ledgers Section

    private var multiLedgersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("多账本管理（自由共享账户）")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(c.muted)
                Spacer()
                Button(action: onOpenAddLedger) {
                    HStack(spacing: 3) {
                        GanjieIcon(name: UIIcon.plusSm, tint: c.accent, size: 13)
                        Text("新建账本")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(c.accent)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(c.accentSoft)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)

            GanjieCard {
                ForEach(Array(state.ledgers.enumerated()), id: \.element.id) { idx, ledger in
                    let boundAccs = state.accounts.filter { $0.sharedLedgerIds.contains(ledger.id) }
                    let periodStats = state.summarize(state.ledgerPeriodTransactions(ledgerId: ledger.id))
                    let periodShort: String = {
                        if state.ledgerPeriodMode == .year {
                            return "\(state.ledgerYear)年支出"
                        }
                        let mNum = Int(state.ledgerMonth.split(separator: "-").last ?? "1") ?? 1
                        return "\(mNum)月支出"
                    }()
                    let accDesc = boundAccs.prefix(2).map(\.name).joined(separator: "、")
                        + (boundAccs.count > 2 ? "等" : "")

                    Button {
                        onSwitchLedger(ledger.id)
                    } label: {
                        HStack(spacing: 12) {
                            IconCircleBadge(
                                iconKey: ledger.icon,
                                tint: c.chartColor(ledger.colorKey),
                                size: 36,
                                iconSize: 17
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(ledger.name)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(c.ink)
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                                Text(boundAccs.isEmpty ? "暂未绑定账户" : "绑定 \(boundAccs.count) 账户 · \(accDesc)")
                                    .font(.system(size: 12))
                                    .foregroundColor(c.faint)
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            VStack(alignment: .trailing, spacing: 2) {
                                Text(periodShort)
                                    .font(.system(size: 11))
                                    .foregroundColor(c.faint)
                                TabularText(
                                    text: MoneyUtils.format(periodStats.expenseCents, hidden: state.prefs.hideAmounts),
                                    color: c.ink,
                                    fontSize: 13,
                                    fontWeight: .semibold
                                )
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if idx != state.ledgers.count - 1 {
                        GanjieDivider()
                    }
                }
            }
        }
    }

    // MARK: - Settings Card

    @ViewBuilder
    private func settingsCard(expenseCatCount: Int, incomeCatCount: Int) -> some View {
        GanjieCard(horizontalPadding: 16, verticalPadding: 4) {
            SettingsLinkRow(
                iconName: IconRegistry.categoryIcon("daily"),
                title: "自定义类别管理",
                subtitle: "支出 \(expenseCatCount) 类 · 收入 \(incomeCatCount) 类 · 含精选参考库",
                onClick: onOpenCategoryManager
            )
            GanjieDivider()
            SettingsLinkRow(
                iconName: UIIcon.export,
                title: "导出账单与备份",
                subtitle: "支持按范围导出 CSV 表格、JSON 备份或文本摘要",
                onClick: onOpenExportAll
            )
            GanjieDivider()
            SettingsLinkRow(
                iconName: UIIcon.import,
                title: "导入 JSON 备份",
                subtitle: "从本地备份文件恢复（支持原原型导出的 JSON）",
                onClick: onTriggerImport
            )
            GanjieDivider()

            // Theme Switcher
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    GanjieIcon(name: UIIcon.palette, tint: c.accent, size: 15)
                    Text("外观风格")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(c.ink)
                }

                HStack(spacing: 8) {
                    ForEach(AppThemeMode.allCases) { mode in
                        let active = state.prefs.themeMode == mode
                        let dotColor: Color = {
                            switch mode {
                            case .paper: return Color(argb: 0xFFFAF9F6)
                            case .pure: return Color(argb: 0xFFFFFFFF)
                            case .dark: return Color(argb: 0xFF181A1D)
                            }
                        }()
                        Button {
                            onSelectTheme(mode)
                        } label: {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(dotColor)
                                    .frame(width: 10, height: 10)
                                    .overlay(
                                        Circle().stroke(
                                            mode == .dark ? Color.white.opacity(0.28) : Color.black.opacity(0.18),
                                            lineWidth: 1
                                        )
                                    )
                                Text(mode.displayName)
                                    .font(.system(size: 12, weight: active ? .semibold : .regular))
                                    .foregroundColor(active ? c.accent : c.ink)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(active ? c.accentSoft : c.surface2)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(active ? c.accent : Color.clear, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.vertical, 12)

            GanjieDivider()
            SettingsToggleRow(
                title: "隐私隐藏金额",
                subtitle: "隐藏首页、汇总与账户页敏感数字",
                checked: state.prefs.hideAmounts,
                onCheckedChange: { _ in onTogglePrivacy() }
            )
            GanjieDivider()
            SettingsToggleRow(
                title: "极简单行流水",
                subtitle: "收起明细副标题，让列表更通透",
                checked: state.prefs.compactList,
                onCheckedChange: { _ in onToggleCompact() }
            )
            GanjieDivider()
            SettingsLinkRow(
                iconName: UIIcon.refresh,
                title: "重置或清空数据",
                subtitle: "恢复初始示例数据，或清空账单从零开始",
                tint: c.danger,
                onClick: onOpenResetDialog
            )
        }
    }
}

// MARK: - Subviews

private struct AccountRowItem: View {
    @Environment(\.ganjieColors) private var c

    let account: Account
    let balanceCents: Int64
    let hidden: Bool
    let sharedNames: [String]
    let onClick: () -> Void

    var body: some View {
        Button(action: onClick) {
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 12) {
                    IconCircleBadge(
                        iconKey: account.type.icon,
                        tint: c.chartColor(account.type.colorKey),
                        size: 36,
                        iconSize: 17
                    )

                    VStack(alignment: .leading, spacing: 2) {
                        Text(account.name)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(c.ink)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        Text(account.sub.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? account.type.label : account.sub)
                            .font(.system(size: 12))
                            .foregroundColor(c.faint)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .trailing, spacing: 2) {
                        TabularText(
                            text: MoneyUtils.format(balanceCents, hidden: hidden),
                            color: balanceCents < 0 ? c.danger : c.ink,
                            fontSize: 14,
                            fontWeight: .semibold
                        )
                        Text(shareCountLabel)
                            .font(.system(size: 11))
                            .foregroundColor(c.faint)
                    }
                }

                FlowLayout(horizontalSpacing: 6, verticalSpacing: 5) {
                    if sharedNames.isEmpty {
                        Text("点击配置共享账本")
                            .font(.system(size: 11))
                            .foregroundColor(c.faint)
                    } else {
                        ForEach(sharedNames, id: \.self) { name in
                            Text(name)
                                .font(.system(size: 11))
                                .foregroundColor(c.muted)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(c.surface2)
                                .clipShape(Capsule())
                        }
                    }
                }
                .padding(.leading, 48)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var shareCountLabel: String {
        if sharedNames.count > 1 { return "共享 \(sharedNames.count) 账本" }
        if sharedNames.count == 1 { return "单账本" }
        return "未绑定"
    }
}

private struct SettingsLinkRow: View {
    @Environment(\.ganjieColors) private var c

    let iconName: String
    let title: String
    let subtitle: String
    var tint: Color? = nil
    let onClick: () -> Void

    var body: some View {
        Button(action: onClick) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        GanjieIcon(name: iconName, tint: tint ?? c.accent, size: 15)
                        Text(title)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(tint ?? c.ink)
                    }
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundColor(c.faint)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                GanjieIcon(name: UIIcon.chevR, tint: c.faint, size: 16)
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct SettingsToggleRow: View {
    @Environment(\.ganjieColors) private var c

    let title: String
    let subtitle: String
    let checked: Bool
    let onCheckedChange: (Bool) -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(c.ink)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(c.faint)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            GanjieSwitch(checked: checked, onCheckedChange: onCheckedChange)
        }
        .padding(.vertical, 12)
    }
}
