import Combine
import Foundation

// MARK: - Sheet & Form State

enum ActiveSheet: Equatable {
    case ledgerPicker
    case ledgerDatePicker
    case addTx
    case txDetail(txId: String)
    case rangePicker
    case accountDetail(accountId: String)
    case addAccount
    case addLedger
    case export
    case categoryManager
}

enum AddTxPickerMode: Equatable {
    case date
    case account
    case ledger
}

struct AddTxFormState: Equatable {
    var editingId: String? = nil
    var ledgerId: String = "daily"
    var type: TxType = .expense
    var categoryId: String = "food"
    var expr: String = ""
    var note: String = ""
    var date: String = DateUtils.todayStr()
    var accountId: String = "wechat"
    var pickerMode: AddTxPickerMode? = nil
    var calendarYm: String = DateUtils.currentYearMonth()
}

struct AddAccountFormState: Equatable {
    var name: String = ""
    var sub: String = ""
    var type: AccountType = .debit
    var balanceText: String = ""
    var sharedLedgerIds: Set<String> = []
}

struct AddLedgerFormState: Equatable {
    var name: String = ""
    var desc: String = ""
    var icon: String = "book"
    var boundAccountIds: Set<String> = []
}

struct RangeDraftState: Equatable {
    var start: String = ""
    var end: String = ""
    var ledgerId: String = "all"
    var accountId: String = "all"
}

struct ExportDraftState: Equatable {
    var format: ExportFormat = .csv
    var scopeMode: String = "range" // "range" | "all"
    var start: String = ""
    var end: String = ""
    var ledgerId: String = "all"
    var accountId: String = "all"
    var includeSummaryRow: Bool = true
}

struct CatManagerState: Equatable {
    var type: TxType = .expense
    var returnToAddTx: Bool = false
    var customName: String = ""
    var selectedIcon: String = "pet"
    var selectedColorKey: String = "c1"
}

struct ToastState: Equatable {
    var message: String
    var undoTx: TransactionItem? = nil
}

// MARK: - UI State

struct GanjieUiState: Equatable {
    var ready: Bool = false
    var tab: MainTab = .ledger
    var prefs: UserPrefs = UserPrefs()
    var ledgers: [Ledger] = []
    var accounts: [Account] = []
    var categories: [Category] = []
    var transactions: [TransactionItem] = []

    var ledgerPeriodMode: LedgerPeriodMode = .month
    var ledgerMonth: String = DateUtils.currentYearMonth()
    var ledgerYear: String = String(DateUtils.currentYearMonth().prefix(4))
    var ledgerPickerYear: Int = Int(String(DateUtils.currentYearMonth().prefix(4))) ?? 2026

    var searchOpen: Bool = false
    var searchQuery: String = ""
    var ledgerFilterType: LedgerFilterType = .all

    var presets: [RangePreset]
    var summaryStart: String
    var summaryEnd: String
    var summaryPresetId: RangePresetId = .thisMonth
    var summaryLedgerId: String = "all"
    var summaryAccountId: String = "all"
    var summaryType: TxType = .expense
    var summaryDim: SummaryDim = .category
    var summarySelectedKey: String? = nil
    var summarySelectedPtIdx: Int? = nil

    var activeSheet: ActiveSheet? = nil
    var addTxForm: AddTxFormState = AddTxFormState()
    var addAccountForm: AddAccountFormState = AddAccountFormState()
    var addLedgerForm: AddLedgerFormState = AddLedgerFormState()
    var rangeDraft: RangeDraftState = RangeDraftState()
    var exportDraft: ExportDraftState = ExportDraftState()
    var catManager: CatManagerState = CatManagerState()

    var pendingImportBackup: ParsedBackup? = nil
    var showResetDialog: Bool = false
    var toast: ToastState? = nil

    init() {
        let builtPresets = DateUtils.buildPresets()
        self.presets = builtPresets
        self.summaryStart = builtPresets.first?.start ?? DateUtils.todayStr()
        self.summaryEnd = builtPresets.first?.end ?? DateUtils.todayStr()
    }

    var activeLedgerId: String { prefs.activeLedgerId }

    func activeCategories(_ type: TxType) -> [Category] {
        categories
            .filter { $0.type == type && $0.isActive }
            .sorted { $0.sortOrder < $1.sortOrder }
    }

    func resolveCategory(type: TxType, id: String) -> Category {
        categories.first { $0.type == type && $0.id == id }
            ?? CategoryCatalog.findFallback(type: type, id: id)
    }

    func resolveLedger(_ id: String) -> Ledger? {
        ledgers.first { $0.id == id }
    }

    func resolveAccount(_ id: String) -> Account? {
        accounts.first { $0.id == id }
    }

    func accountsForLedger(_ ledgerId: String) -> [Account] {
        if ledgerId == "all" { return accounts }
        let bound = accounts.filter { $0.sharedLedgerIds.contains(ledgerId) }
        return bound.isEmpty ? accounts : bound
    }

    func accountBalanceCents(_ accountId: String) -> Int64 {
        guard let acc = resolveAccount(accountId) else { return 0 }
        var bal = acc.initialBalanceCents
        for tx in transactions where tx.accountId == accountId {
            bal += tx.type == .income ? tx.amountCents : -tx.amountCents
        }
        return bal
    }

    func netWorthStats() -> NetWorthStats {
        var assets: Int64 = 0
        var liabilities: Int64 = 0
        for acc in accounts {
            let bal = accountBalanceCents(acc.id)
            if bal >= 0 {
                assets += bal
            } else {
                liabilities += -bal
            }
        }
        return NetWorthStats(assetsCents: assets, liabilitiesCents: liabilities, netCents: assets - liabilities)
    }

    func monthTransactions(_ prefix: String, ledgerId: String? = nil) -> [TransactionItem] {
        let lid = ledgerId ?? activeLedgerId
        return transactions.filter { tx in
            tx.date.hasPrefix(prefix) && (lid == "all" || tx.ledgerId == lid)
        }
    }

    func ledgerPeriodLabel() -> String {
        if ledgerPeriodMode == .year {
            return "\(ledgerYear)年"
        } else {
            return DateUtils.formatMonthLabel(ledgerMonth)
        }
    }

    func ledgerPeriodTransactions(ledgerId: String? = nil) -> [TransactionItem] {
        let prefix = ledgerPeriodMode == .year ? ledgerYear : ledgerMonth
        return monthTransactions(prefix, ledgerId: ledgerId)
    }

    func filteredTransactions(
        start: String? = nil,
        end: String? = nil,
        ledgerId: String? = nil,
        accountId: String? = nil
    ) -> [TransactionItem] {
        let s = start ?? summaryStart
        let e = end ?? summaryEnd
        let lid = ledgerId ?? summaryLedgerId
        let aid = accountId ?? summaryAccountId
        return transactions.filter { tx in
            tx.date >= s &&
                tx.date <= e &&
                (lid == "all" || tx.ledgerId == lid) &&
                (aid == "all" || tx.accountId == aid)
        }
    }

    func summarize(_ txs: [TransactionItem]) -> TxSummary {
        var exp: Int64 = 0
        var inc: Int64 = 0
        for tx in txs {
            if tx.type == .expense { exp += tx.amountCents } else { inc += tx.amountCents }
        }
        return TxSummary(expenseCents: exp, incomeCents: inc, balanceCents: inc - exp, count: txs.count)
    }

    func buildExportPayload() -> ExportPayload {
        ExportImportManager.buildExport(
            format: exportDraft.format,
            scopeMode: exportDraft.scopeMode,
            start: exportDraft.start,
            end: exportDraft.end,
            ledgerFilterId: exportDraft.ledgerId,
            accountFilterId: exportDraft.accountId,
            includeSummaryRow: exportDraft.includeSummaryRow,
            allLedgers: ledgers,
            allAccounts: accounts,
            allCategories: categories,
            allTransactions: transactions,
            computeBalance: accountBalanceCents
        )
    }
}

// MARK: - Store (Mirrors Android GanjieViewModel 1:1)

@MainActor
final class GanjieStore: ObservableObject {
    @Published private(set) var state = GanjieUiState()

    private let repository: GanjieRepository
    private var cancellables: Set<AnyCancellable> = []
    private var toastTask: Task<Void, Never>?

    static func makeDefault() -> GanjieStore {
        let db = GanjieDatabase()
        let prefs = PreferencesManager()
        let repository = GanjieRepository(db: db, prefs: prefs)
        return GanjieStore(repository: repository)
    }

    init(repository: GanjieRepository) {
        self.repository = repository

        repository.userPrefs
            .sink { [weak self] prefs in
                self?.state.prefs = prefs
            }
            .store(in: &cancellables)

        repository.snapshot
            .sink { [weak self] snap in
                self?.applySnapshot(snap)
            }
            .store(in: &cancellables)

        repository.ensureSeeded()
    }

    private func applySnapshot(_ snap: DatabaseSnapshot) {
        let curActive = state.prefs.activeLedgerId
        let safeActive = (curActive == "all" || snap.ledgers.contains(where: { $0.id == curActive }))
            ? curActive
            : "all"
        if safeActive != curActive {
            repository.setActiveLedgerId(safeActive)
        }
        state.ready = true
        state.ledgers = snap.ledgers
        state.accounts = snap.accounts
        state.categories = snap.categories
        state.transactions = snap.transactions
    }

    // MARK: - Toast

    func showToast(_ message: String, undoTx: TransactionItem? = nil) {
        toastTask?.cancel()
        state.toast = ToastState(message: message, undoTx: undoTx)
        toastTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 3_600_000_000)
            guard !Task.isCancelled else { return }
            self?.state.toast = nil
        }
    }

    func dismissToast() {
        toastTask?.cancel()
        state.toast = nil
    }

    // MARK: - Navigation & Global Prefs

    func selectTab(_ tab: MainTab) {
        state.tab = tab
        state.activeSheet = nil
    }

    func setTheme(_ mode: AppThemeMode) {
        repository.setTheme(mode)
    }

    func togglePrivacy() {
        repository.setHideAmounts(!state.prefs.hideAmounts)
    }

    func toggleCompactList() {
        repository.setCompactList(!state.prefs.compactList)
    }

    func selectActiveLedger(_ ledgerId: String, switchToLedgerTab: Bool = false) {
        repository.setActiveLedgerId(ledgerId)
        if switchToLedgerTab {
            state.tab = .ledger
        }
        state.activeSheet = nil
        state.summarySelectedKey = nil
    }

    func closeSheet() {
        if case .categoryManager = state.activeSheet, state.catManager.returnToAddTx {
            let activeCats = state.activeCategories(state.addTxForm.type)
            let curCatId = state.addTxForm.categoryId
            let safeCatId = activeCats.contains(where: { $0.id == curCatId })
                ? curCatId
                : (activeCats.first?.id ?? curCatId)
            state.addTxForm.categoryId = safeCatId
            state.activeSheet = .addTx
        } else {
            state.activeSheet = nil
        }
    }

    // MARK: - Ledger Tab

    func shiftLedgerPeriod(_ delta: Int) {
        if state.ledgerPeriodMode == .year {
            let nextYear = (Int(state.ledgerYear) ?? 2026) + delta
            state.ledgerYear = String(nextYear)
        } else {
            let nextYm = DateUtils.shiftYm(state.ledgerMonth, delta: delta)
            state.ledgerMonth = nextYm
            state.ledgerYear = String(nextYm.prefix(4))
        }
    }

    func openLedgerDatePicker() {
        let y: Int
        if state.ledgerPeriodMode == .year {
            y = Int(state.ledgerYear) ?? 2026
        } else {
            y = Int(String(state.ledgerMonth.prefix(4))) ?? 2026
        }
        state.ledgerPickerYear = y
        state.activeSheet = .ledgerDatePicker
    }

    func shiftLedgerPickerYear(_ delta: Int) {
        state.ledgerPickerYear += delta
    }

    func setLedgerPickerYear(_ year: Int) {
        state.ledgerPickerYear = year
    }

    func pickLedgerYear(_ yearStr: String) {
        state.ledgerPeriodMode = .year
        state.ledgerYear = yearStr
        state.activeSheet = nil
    }

    func pickLedgerMonth(_ ym: String) {
        state.ledgerPeriodMode = .month
        state.ledgerMonth = ym
        state.ledgerYear = String(ym.prefix(4))
        state.activeSheet = nil
    }

    func jumpToCurrentMonth() {
        let ym = DateUtils.currentYearMonth()
        let y = String(ym.prefix(4))
        state.ledgerPeriodMode = .month
        state.ledgerMonth = ym
        state.ledgerYear = y
        state.ledgerPickerYear = Int(y) ?? 2026
        state.activeSheet = nil
    }

    func toggleSearch() {
        let open = !state.searchOpen
        state.searchOpen = open
        if !open {
            state.searchQuery = ""
            state.ledgerFilterType = .all
        }
    }

    func updateSearchQuery(_ q: String) {
        state.searchQuery = q
    }

    func setLedgerFilterType(_ type: LedgerFilterType) {
        state.ledgerFilterType = type
    }

    func openLedgerPicker() {
        state.activeSheet = .ledgerPicker
    }

    func openTxDetail(_ txId: String) {
        state.activeSheet = .txDetail(txId: txId)
    }

    // MARK: - Summary Tab

    func applySummaryPreset(_ presetId: RangePresetId) {
        guard let preset = state.presets.first(where: { $0.id == presetId }) else { return }
        state.summaryStart = preset.start
        state.summaryEnd = preset.end
        state.summaryPresetId = preset.id
        state.summarySelectedKey = nil
        state.summarySelectedPtIdx = nil
    }

    func setSummaryType(_ type: TxType) {
        state.summaryType = type
        state.summarySelectedKey = nil
        state.summarySelectedPtIdx = nil
    }

    func setSummaryDim(_ dim: SummaryDim) {
        state.summaryDim = dim
        state.summarySelectedKey = nil
    }

    func toggleSummarySelectedKey(_ key: String?) {
        if key == nil || state.summarySelectedKey == key {
            state.summarySelectedKey = nil
        } else {
            state.summarySelectedKey = key
        }
    }

    func selectSummaryPoint(_ idx: Int) {
        state.summarySelectedPtIdx = idx
    }

    func openRangePicker() {
        state.rangeDraft = RangeDraftState(
            start: state.summaryStart,
            end: state.summaryEnd,
            ledgerId: state.summaryLedgerId,
            accountId: state.summaryAccountId
        )
        state.activeSheet = .rangePicker
    }

    func updateRangeDraftPreset(_ presetId: RangePresetId) {
        guard let preset = state.presets.first(where: { $0.id == presetId }) else { return }
        state.rangeDraft.start = preset.start
        state.rangeDraft.end = preset.end
    }

    func updateRangeDraftStart(_ start: String) {
        state.rangeDraft.start = start
        if start > state.rangeDraft.end {
            state.rangeDraft.end = start
        }
    }

    func updateRangeDraftEnd(_ end: String) {
        state.rangeDraft.end = end
        if end < state.rangeDraft.start {
            state.rangeDraft.start = end
        }
    }

    func updateRangeDraftLedger(_ ledgerId: String) {
        state.rangeDraft.ledgerId = ledgerId
    }

    func updateRangeDraftAccount(_ accountId: String) {
        state.rangeDraft.accountId = accountId
    }

    func applyRangeDraft() {
        let d = state.rangeDraft
        let matchedPreset = state.presets.first { $0.start == d.start && $0.end == d.end }?.id ?? .custom
        state.summaryStart = d.start
        state.summaryEnd = d.end
        state.summaryPresetId = matchedPreset
        state.summaryLedgerId = d.ledgerId
        state.summaryAccountId = d.accountId
        state.summarySelectedKey = nil
        state.summarySelectedPtIdx = nil
        state.tab = .summary
        state.activeSheet = nil
        showToast("已汇总 \(DateUtils.formatShortDate(d.start)) – \(DateUtils.formatShortDate(d.end))")
    }

    func summarizeByAccount(_ accountId: String) {
        state.summaryAccountId = accountId
        state.summaryLedgerId = "all"
        state.summaryDim = .ledger
        state.summarySelectedKey = nil
        state.summarySelectedPtIdx = nil
        state.tab = .summary
        state.activeSheet = nil
    }

    // MARK: - Quick Add / Edit Tx

    func openAddTx(editingTx: TransactionItem? = nil) {
        let form: AddTxFormState
        if let tx = editingTx {
            form = AddTxFormState(
                editingId: tx.id,
                ledgerId: tx.ledgerId,
                type: tx.type,
                categoryId: tx.categoryId,
                expr: MoneyUtils.formatExprClean(tx.amountCents),
                note: tx.note,
                date: tx.date,
                accountId: tx.accountId,
                pickerMode: nil,
                calendarYm: String(tx.date.prefix(7))
            )
        } else {
            let defaultLedger = state.activeLedgerId == "all"
                ? (state.ledgers.first?.id ?? "daily")
                : state.activeLedgerId
            let bound = state.accountsForLedger(defaultLedger)
            let defaultAcc = bound.first?.id ?? state.accounts.first?.id ?? "wechat"
            let defaultCat = state.activeCategories(.expense).first?.id ?? "food"
            let today = DateUtils.todayStr()
            form = AddTxFormState(
                editingId: nil,
                ledgerId: defaultLedger,
                type: .expense,
                categoryId: defaultCat,
                expr: "",
                note: "",
                date: today,
                accountId: defaultAcc,
                pickerMode: nil,
                calendarYm: String(today.prefix(7))
            )
        }
        state.addTxForm = form
        state.activeSheet = .addTx
    }

    func setAddTxType(_ type: TxType) {
        guard state.addTxForm.type != type else { return }
        let nextCat = state.activeCategories(type).first?.id ?? "other"
        state.addTxForm.type = type
        state.addTxForm.categoryId = nextCat
    }

    func setAddTxCategory(_ catId: String) {
        state.addTxForm.categoryId = catId
    }

    func setAddTxNote(_ note: String) {
        state.addTxForm.note = note
    }

    func setAddTxPicker(_ mode: AddTxPickerMode?) {
        let next = (state.addTxForm.pickerMode == mode) ? nil : mode
        state.addTxForm.pickerMode = next
        if next == .date {
            state.addTxForm.calendarYm = String(state.addTxForm.date.prefix(7))
        }
    }

    func shiftAddTxCalMonth(_ delta: Int) {
        state.addTxForm.calendarYm = DateUtils.shiftYm(state.addTxForm.calendarYm, delta: delta)
    }

    func pickAddTxDate(_ dateStr: String) {
        state.addTxForm.date = dateStr
        state.addTxForm.calendarYm = String(dateStr.prefix(7))
        state.addTxForm.pickerMode = nil
    }

    func pickAddTxAccount(_ accountId: String) {
        state.addTxForm.accountId = accountId
        state.addTxForm.pickerMode = nil
    }

    func pickAddTxLedger(_ ledgerId: String) {
        let bound = state.accountsForLedger(ledgerId)
        let curAcc = state.addTxForm.accountId
        let nextAcc = bound.contains(where: { $0.id == curAcc })
            ? curAcc
            : (bound.first?.id ?? curAcc)
        state.addTxForm.ledgerId = ledgerId
        state.addTxForm.accountId = nextAcc
        state.addTxForm.pickerMode = nil
    }

    func handleKeypad(_ key: String) {
        let f = state.addTxForm
        switch key {
        case "back":
            if !f.expr.isEmpty {
                state.addTxForm.expr = String(f.expr.dropLast())
            }

        case "submit":
            if MoneyUtils.hasOperator(f.expr) {
                let evalCents = MoneyUtils.evalExpressionToCents(f.expr)
                state.addTxForm.expr = MoneyUtils.formatExprClean(evalCents)
                return
            }
            let cents = MoneyUtils.evalExpressionToCents(f.expr)
            if cents <= 0 {
                showToast("请输入大于 0 的金额")
                return
            }
            let catName = state.resolveCategory(type: f.type, id: f.categoryId).name
            let trimmedNote = f.note.trimmingCharacters(in: .whitespacesAndNewlines)
            let finalNote = trimmedNote.isEmpty ? catName : trimmedNote
            let ledName = state.resolveLedger(f.ledgerId)?.name ?? "账本"
            let accName = state.resolveAccount(f.accountId)?.name ?? "账户"
            let nowMs = Int64(Date().timeIntervalSince1970 * 1000.0)

            if let editId = f.editingId {
                let old = state.transactions.first { $0.id == editId }
                let updated = TransactionItem(
                    id: editId,
                    ledgerId: f.ledgerId,
                    type: f.type,
                    categoryId: f.categoryId,
                    amountCents: cents,
                    note: finalNote,
                    date: f.date,
                    time: old?.time ?? DateUtils.currentTimeStr(),
                    accountId: f.accountId,
                    createdAt: old?.createdAt ?? nowMs
                )
                repository.saveTransaction(updated)
                state.activeSheet = nil
                showToast("已更新账单并同步共享账户余额")
            } else {
                let created = TransactionItem(
                    id: "tx-\(nowMs)",
                    ledgerId: f.ledgerId,
                    type: f.type,
                    categoryId: f.categoryId,
                    amountCents: cents,
                    note: finalNote,
                    date: f.date,
                    time: DateUtils.currentTimeStr(),
                    accountId: f.accountId,
                    createdAt: nowMs
                )
                repository.saveTransaction(created)
                if state.ledgerPeriodMode == .month {
                    state.ledgerMonth = String(f.date.prefix(7))
                }
                state.ledgerYear = String(f.date.prefix(4))
                if f.date > state.summaryEnd {
                    state.summaryEnd = f.date
                }
                state.activeSheet = nil
                showToast("已入账「\(ledName)」· \(accName) 同步更新")
            }

        case "+", "-":
            guard !f.expr.isEmpty else { return }
            if f.expr.hasSuffix("+") || f.expr.hasSuffix("-") {
                state.addTxForm.expr = String(f.expr.dropLast()) + key
            } else {
                state.addTxForm.expr = f.expr + key
            }

        case ".":
            let lastChunk = lastExprChunk(f.expr)
            guard !lastChunk.contains(".") else { return }
            state.addTxForm.expr = f.expr + (lastChunk.isEmpty ? "0." : ".")

        default:
            guard f.expr.count < 14 else { return }
            let lastChunk = lastExprChunk(f.expr)
            if let dotIdx = lastChunk.firstIndex(of: ".") {
                let decimals = lastChunk[lastChunk.index(after: dotIdx)...]
                if decimals.count >= 2 { return }
            }
            if lastChunk == "0" {
                state.addTxForm.expr = String(f.expr.dropLast()) + key
            } else {
                state.addTxForm.expr = f.expr + key
            }
        }
    }

    private func lastExprChunk(_ expr: String) -> String {
        if let idx = expr.lastIndex(where: { $0 == "+" || $0 == "-" }) {
            return String(expr[expr.index(after: idx)...])
        }
        return expr
    }

    func deleteTransaction(_ tx: TransactionItem) {
        repository.deleteTransaction(id: tx.id)
        state.activeSheet = nil
        showToast("已删除账单，共享账户余额已还原", undoTx: tx)
    }

    func undoDelete(_ tx: TransactionItem) {
        repository.saveTransaction(tx)
        dismissToast()
        showToast("已恢复账单")
    }

    // MARK: - Accounts & Multi-Ledger

    func openAccountDetail(_ accountId: String) {
        state.activeSheet = .accountDetail(accountId: accountId)
    }

    func toggleAccountLedgerShare(accountId: String, ledgerId: String) {
        repository.toggleAccountLedger(accountId: accountId, ledgerId: ledgerId)
    }

    func openAddAccount() {
        let defaultShares = Set(state.ledgers.prefix(2).map { $0.id })
        state.addAccountForm = AddAccountFormState(sharedLedgerIds: defaultShares)
        state.activeSheet = .addAccount
    }

    func updateAddAccountForm(_ transform: (inout AddAccountFormState) -> Void) {
        transform(&state.addAccountForm)
    }

    func saveNewAccount() {
        let f = state.addAccountForm
        let name = f.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            showToast("请输入账户名称")
            return
        }
        let balCents = MoneyUtils.stringToCents(f.balanceText) ?? 0
        let subTrimmed = f.sub.trimmingCharacters(in: .whitespacesAndNewlines)
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000.0)
        let newAcc = Account(
            id: "acc-\(nowMs)",
            name: name,
            sub: subTrimmed.isEmpty ? f.type.label : subTrimmed,
            type: f.type,
            initialBalanceCents: balCents,
            sharedLedgerIds: Array(f.sharedLedgerIds),
            sortOrder: state.accounts.count
        )
        repository.createAccount(newAcc)
        state.activeSheet = nil
        showToast("已绑定「\(name)」，共享给 \(newAcc.sharedLedgerIds.count) 个账本")
    }

    func openAddLedger() {
        let defaultAccs = Set(state.accounts.prefix(2).map { $0.id })
        state.addLedgerForm = AddLedgerFormState(boundAccountIds: defaultAccs)
        state.activeSheet = .addLedger
    }

    func updateAddLedgerForm(_ transform: (inout AddLedgerFormState) -> Void) {
        transform(&state.addLedgerForm)
    }

    func saveNewLedger() {
        let f = state.addLedgerForm
        let name = f.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            showToast("请输入账本名称")
            return
        }
        let palette = ["c4", "c5", "c6", "c1"]
        let descTrimmed = f.desc.trimmingCharacters(in: .whitespacesAndNewlines)
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000.0)
        let newLed = Ledger(
            id: "led-\(nowMs)",
            name: name,
            desc: descTrimmed.isEmpty ? "自定义场景账本" : descTrimmed,
            icon: f.icon,
            colorKey: palette[state.ledgers.count % palette.count],
            sortOrder: state.ledgers.count
        )
        repository.createLedger(newLed, boundAccountIds: Array(f.boundAccountIds))
        repository.setActiveLedgerId(newLed.id)
        state.activeSheet = nil
        showToast("已创建「\(name)」，绑定 \(f.boundAccountIds.count) 个共享账户")
    }

    // MARK: - Category Manager

    func openCategoryManager(fromAddTx: Bool) {
        let type: TxType = fromAddTx ? state.addTxForm.type : .expense
        state.catManager = CatManagerState(
            type: type,
            returnToAddTx: fromAddTx,
            customName: "",
            selectedIcon: "pet",
            selectedColorKey: "c1"
        )
        state.activeSheet = .categoryManager
    }

    func updateCatManager(_ transform: (inout CatManagerState) -> Void) {
        transform(&state.catManager)
    }

    func removeActiveCategory(_ category: Category) {
        let active = state.activeCategories(category.type)
        guard active.count > 1 else {
            showToast("至少保留 1 个类别")
            return
        }
        repository.deactivateCategory(type: category.type, categoryId: category.id)
        showToast("已移除「\(category.name)」类别")
    }

    func toggleLibraryCategory(_ libraryItem: Category) {
        let cm = state.catManager
        let active = state.activeCategories(cm.type)
        let currentlyActive = active.contains(where: { $0.id == libraryItem.id })
        if currentlyActive && active.count <= 1 {
            showToast("至少保留 1 个类别")
            return
        }
        let added = repository.toggleLibraryCategory(type: cm.type, libraryItem: libraryItem)
        if added && cm.returnToAddTx && state.addTxForm.type == cm.type {
            state.addTxForm.categoryId = libraryItem.id
        }
        showToast(added ? "已从参考库添加「\(libraryItem.name)」" : "已取消「\(libraryItem.name)」")
    }

    func saveCustomCategory() {
        let cm = state.catManager
        let name = cm.customName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            showToast("请输入自定义类别名称")
            return
        }
        if state.activeCategories(cm.type).contains(where: { $0.name == name }) {
            showToast("「\(name)」已存在")
            return
        }
        let created = repository.addCustomCategory(
            type: cm.type,
            name: name,
            icon: cm.selectedIcon,
            colorKey: cm.selectedColorKey
        )
        state.catManager.customName = ""
        if cm.returnToAddTx && state.addTxForm.type == cm.type {
            state.addTxForm.categoryId = created.id
        }
        showToast("已创建自定义类别「\(name)」")
    }

    // MARK: - Export & Import

    func openExportFromSummary() {
        state.exportDraft = ExportDraftState(
            format: .csv,
            scopeMode: "range",
            start: state.summaryStart,
            end: state.summaryEnd,
            ledgerId: state.summaryLedgerId,
            accountId: state.summaryAccountId,
            includeSummaryRow: true
        )
        state.activeSheet = .export
    }

    func openExportAll() {
        state.exportDraft = ExportDraftState(
            format: .json,
            scopeMode: "all",
            start: state.summaryStart,
            end: state.summaryEnd,
            ledgerId: "all",
            accountId: "all",
            includeSummaryRow: true
        )
        state.activeSheet = .export
    }

    func updateExportDraft(_ transform: (inout ExportDraftState) -> Void) {
        transform(&state.exportDraft)
    }

    func onBackupFileRead(_ rawContent: String) {
        switch ExportImportManager.parseBackupJson(rawContent) {
        case .success(let parsed):
            state.pendingImportBackup = parsed
        case .failure(let err):
            showToast("备份解析失败：\(err.localizedDescription)")
        }
    }

    func cancelImportBackup() {
        state.pendingImportBackup = nil
    }

    func confirmImportBackup(replaceAll: Bool) {
        guard let parsed = state.pendingImportBackup else { return }
        repository.importBackup(parsed, replaceAll: replaceAll)
        state.pendingImportBackup = nil
        state.activeSheet = nil
        let modeLabel = replaceAll ? "已覆盖恢复" : "已合并导入"
        showToast("\(modeLabel) \(parsed.transactions.count) 笔账单、\(parsed.accounts.count) 个账户")
    }

    // MARK: - Reset / Clear Data

    func openResetDialog() {
        state.showResetDialog = true
    }

    func dismissResetDialog() {
        state.showResetDialog = false
    }

    func resetToDemoData() {
        repository.resetToDemoData()
        resetTransientFilters()
        showToast("已恢复初始示例数据")
    }

    func clearAllToBlank() {
        repository.clearAllToBlank()
        resetTransientFilters()
        showToast("已清空全部数据，可从零开始记账")
    }

    private func resetTransientFilters() {
        let presets = DateUtils.buildPresets()
        let curYm = DateUtils.currentYearMonth()
        let curYear = String(curYm.prefix(4))
        state.showResetDialog = false
        state.presets = presets
        state.ledgerPeriodMode = .month
        state.ledgerMonth = curYm
        state.ledgerYear = curYear
        state.ledgerPickerYear = Int(curYear) ?? 2026
        state.summaryStart = presets.first?.start ?? DateUtils.todayStr()
        state.summaryEnd = presets.first?.end ?? DateUtils.todayStr()
        state.summaryPresetId = .thisMonth
        state.summaryLedgerId = "all"
        state.summaryAccountId = "all"
        state.summarySelectedKey = nil
        state.summarySelectedPtIdx = nil
        state.searchOpen = false
        state.searchQuery = ""
        state.ledgerFilterType = .all
    }
}
