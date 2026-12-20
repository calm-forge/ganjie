package com.ganjie.app.ui

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import com.ganjie.app.data.export.ExportImportManager
import com.ganjie.app.data.export.ExportPayload
import com.ganjie.app.data.export.ParsedBackup
import com.ganjie.app.data.local.UserPrefs
import com.ganjie.app.data.model.Account
import com.ganjie.app.data.model.AccountType
import com.ganjie.app.data.model.AppThemeMode
import com.ganjie.app.data.model.Category
import com.ganjie.app.data.model.CategoryCatalog
import com.ganjie.app.data.model.DateUtils
import com.ganjie.app.data.model.ExportFormat
import com.ganjie.app.data.model.Ledger
import com.ganjie.app.data.model.LedgerFilterType
import com.ganjie.app.data.model.LedgerPeriodMode
import com.ganjie.app.data.model.MainTab
import com.ganjie.app.data.model.MoneyUtils
import com.ganjie.app.data.model.NetWorthStats
import com.ganjie.app.data.model.RangePreset
import com.ganjie.app.data.model.RangePresetId
import com.ganjie.app.data.model.SummaryDim
import com.ganjie.app.data.model.TransactionItem
import com.ganjie.app.data.model.TxSummary
import com.ganjie.app.data.model.TxType
import com.ganjie.app.data.repository.DatabaseSnapshot
import com.ganjie.app.data.repository.GanjieRepository
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import java.time.LocalTime
import java.time.format.DateTimeFormatter

sealed interface ActiveSheet {
    data object LedgerPicker : ActiveSheet
    data object LedgerDatePicker : ActiveSheet
    data object AddTx : ActiveSheet
    data class TxDetail(val txId: String) : ActiveSheet
    data object RangePicker : ActiveSheet
    data class AccountDetail(val accountId: String) : ActiveSheet
    data object AddAccount : ActiveSheet
    data object AddLedger : ActiveSheet
    data object Export : ActiveSheet
    data object CategoryManager : ActiveSheet
}

enum class AddTxPickerMode {
    DATE, ACCOUNT, LEDGER
}

data class AddTxFormState(
    val editingId: String? = null,
    val ledgerId: String = "daily",
    val type: TxType = TxType.EXPENSE,
    val categoryId: String = "food",
    val expr: String = "",
    val note: String = "",
    val date: String = DateUtils.todayStr(),
    val accountId: String = "wechat",
    val pickerMode: AddTxPickerMode? = null,
    val calendarYm: String = DateUtils.currentYearMonth()
)

data class AddAccountFormState(
    val name: String = "",
    val sub: String = "",
    val type: AccountType = AccountType.DEBIT,
    val balanceText: String = "",
    val sharedLedgerIds: Set<String> = emptySet()
)

data class AddLedgerFormState(
    val name: String = "",
    val desc: String = "",
    val icon: String = "book",
    val boundAccountIds: Set<String> = emptySet()
)

data class RangeDraftState(
    val start: String = "",
    val end: String = "",
    val ledgerId: String = "all",
    val accountId: String = "all"
)

data class ExportDraftState(
    val format: ExportFormat = ExportFormat.CSV,
    val scopeMode: String = "range", // range | all
    val start: String = "",
    val end: String = "",
    val ledgerId: String = "all",
    val accountId: String = "all",
    val includeSummaryRow: Boolean = true
)

data class CatManagerState(
    val type: TxType = TxType.EXPENSE,
    val returnToAddTx: Boolean = false,
    val customName: String = "",
    val selectedIcon: String = "pet",
    val selectedColorKey: String = "c1"
)

data class ToastState(
    val message: String,
    val undoTx: TransactionItem? = null
)

data class GanjieUiState(
    val ready: Boolean = false,
    val tab: MainTab = MainTab.LEDGER,
    val prefs: UserPrefs = UserPrefs(),
    val ledgers: List<Ledger> = emptyList(),
    val accounts: List<Account> = emptyList(),
    val categories: List<Category> = emptyList(),
    val transactions: List<TransactionItem> = emptyList(),
    val ledgerPeriodMode: LedgerPeriodMode = LedgerPeriodMode.MONTH,
    val ledgerMonth: String = DateUtils.currentYearMonth(),
    val ledgerYear: String = DateUtils.currentYearMonth().take(4),
    val ledgerPickerYear: Int = DateUtils.currentYearMonth().take(4).toInt(),
    val searchOpen: Boolean = false,
    val searchQuery: String = "",
    val ledgerFilterType: LedgerFilterType = LedgerFilterType.ALL,
    val presets: List<RangePreset> = DateUtils.buildPresets(),
    val summaryStart: String = DateUtils.buildPresets().first().start,
    val summaryEnd: String = DateUtils.buildPresets().first().end,
    val summaryPresetId: RangePresetId = RangePresetId.THIS_MONTH,
    val summaryLedgerId: String = "all",
    val summaryAccountId: String = "all",
    val summaryType: TxType = TxType.EXPENSE,
    val summaryDim: SummaryDim = SummaryDim.CATEGORY,
    val summarySelectedKey: String? = null,
    val summarySelectedPtIdx: Int? = null,
    val activeSheet: ActiveSheet? = null,
    val addTxForm: AddTxFormState = AddTxFormState(),
    val addAccountForm: AddAccountFormState = AddAccountFormState(),
    val addLedgerForm: AddLedgerFormState = AddLedgerFormState(),
    val rangeDraft: RangeDraftState = RangeDraftState(),
    val exportDraft: ExportDraftState = ExportDraftState(),
    val catManager: CatManagerState = CatManagerState(),
    val pendingImportBackup: ParsedBackup? = null,
    val showResetDialog: Boolean = false,
    val toast: ToastState? = null
) {
    val activeLedgerId: String get() = prefs.activeLedgerId

    fun activeCategories(type: TxType): List<Category> =
        categories.filter { it.type == type && it.isActive }.sortedBy { it.sortOrder }

    fun resolveCategory(type: TxType, id: String): Category =
        categories.firstOrNull { it.type == type && it.id == id }
            ?: CategoryCatalog.findFallback(type, id)

    fun resolveLedger(id: String): Ledger? = ledgers.firstOrNull { it.id == id }

    fun resolveAccount(id: String): Account? = accounts.firstOrNull { it.id == id }

    fun accountsForLedger(ledgerId: String): List<Account> {
        if (ledgerId == "all") return accounts
        val bound = accounts.filter { ledgerId in it.sharedLedgerIds }
        return bound.ifEmpty { accounts }
    }

    fun accountBalanceCents(accountId: String): Long {
        val acc = resolveAccount(accountId) ?: return 0L
        var bal = acc.initialBalanceCents
        transactions.forEach { tx ->
            if (tx.accountId == accountId) {
                bal += if (tx.type == TxType.INCOME) tx.amountCents else -tx.amountCents
            }
        }
        return bal
    }

    fun netWorthStats(): NetWorthStats {
        var assets = 0L
        var liabilities = 0L
        accounts.forEach { acc ->
            val bal = accountBalanceCents(acc.id)
            if (bal >= 0L) assets += bal else liabilities += -bal
        }
        return NetWorthStats(assets, liabilities, assets - liabilities)
    }

    fun monthTransactions(ym: String, ledgerId: String = activeLedgerId): List<TransactionItem> =
        transactions.filter { tx ->
            tx.date.startsWith(ym) && (ledgerId == "all" || tx.ledgerId == ledgerId)
        }

    fun ledgerPeriodLabel(): String = if (ledgerPeriodMode == LedgerPeriodMode.YEAR) {
        "${ledgerYear}年"
    } else {
        DateUtils.formatMonthLabel(ledgerMonth)
    }

    fun ledgerPeriodTransactions(ledgerId: String = activeLedgerId): List<TransactionItem> {
        val prefix = if (ledgerPeriodMode == LedgerPeriodMode.YEAR) ledgerYear else ledgerMonth
        return monthTransactions(prefix, ledgerId)
    }

    fun filteredTransactions(
        start: String = summaryStart,
        end: String = summaryEnd,
        ledgerId: String = summaryLedgerId,
        accountId: String = summaryAccountId
    ): List<TransactionItem> = transactions.filter { tx ->
        tx.date >= start &&
            tx.date <= end &&
            (ledgerId == "all" || tx.ledgerId == ledgerId) &&
            (accountId == "all" || tx.accountId == accountId)
    }

    fun summarize(txs: List<TransactionItem>): TxSummary {
        var exp = 0L
        var inc = 0L
        txs.forEach {
            if (it.type == TxType.EXPENSE) exp += it.amountCents else inc += it.amountCents
        }
        return TxSummary(exp, inc, inc - exp, txs.size)
    }

    fun buildExportPayload(): ExportPayload = ExportImportManager.buildExport(
        format = exportDraft.format,
        scopeMode = exportDraft.scopeMode,
        start = exportDraft.start,
        end = exportDraft.end,
        ledgerFilterId = exportDraft.ledgerId,
        accountFilterId = exportDraft.accountId,
        includeSummaryRow = exportDraft.includeSummaryRow,
        allLedgers = ledgers,
        allAccounts = accounts,
        allCategories = categories,
        allTransactions = transactions,
        computeBalance = ::accountBalanceCents
    )
}

class GanjieViewModel(
    private val repository: GanjieRepository
) : ViewModel() {

    private val _uiState = MutableStateFlow(GanjieUiState())
    val uiState: StateFlow<GanjieUiState> = _uiState.asStateFlow()

    private var toastJob: Job? = null

    init {
        viewModelScope.launch {
            repository.ensureSeeded()
        }
        viewModelScope.launch {
            repository.userPrefs.collect { prefs ->
                _uiState.update { it.copy(prefs = prefs) }
            }
        }
        viewModelScope.launch {
            repository.snapshot.collect { snap ->
                applySnapshot(snap)
            }
        }
    }

    private fun applySnapshot(snap: DatabaseSnapshot) {
        _uiState.update { cur ->
            val safeActiveLedger = if (
                cur.prefs.activeLedgerId == "all" ||
                snap.ledgers.any { it.id == cur.prefs.activeLedgerId }
            ) cur.prefs.activeLedgerId else "all"
            if (safeActiveLedger != cur.prefs.activeLedgerId) {
                repository.setActiveLedgerId(safeActiveLedger)
            }
            cur.copy(
                ready = true,
                ledgers = snap.ledgers,
                accounts = snap.accounts,
                categories = snap.categories,
                transactions = snap.transactions
            )
        }
    }

    fun showToast(message: String, undoTx: TransactionItem? = null) {
        toastJob?.cancel()
        _uiState.update { it.copy(toast = ToastState(message, undoTx)) }
        toastJob = viewModelScope.launch {
            delay(3600L)
            _uiState.update { it.copy(toast = null) }
        }
    }

    fun dismissToast() {
        toastJob?.cancel()
        _uiState.update { it.copy(toast = null) }
    }

    // Navigation & global prefs
    fun selectTab(tab: MainTab) {
        _uiState.update { it.copy(tab = tab, activeSheet = null) }
    }

    fun setTheme(mode: AppThemeMode) {
        repository.setTheme(mode)
    }

    fun togglePrivacy() {
        repository.setHideAmounts(!_uiState.value.prefs.hideAmounts)
    }

    fun toggleCompactList() {
        repository.setCompactList(!_uiState.value.prefs.compactList)
    }

    fun selectActiveLedger(ledgerId: String, switchToLedgerTab: Boolean = false) {
        repository.setActiveLedgerId(ledgerId)
        _uiState.update {
            it.copy(
                tab = if (switchToLedgerTab) MainTab.LEDGER else it.tab,
                activeSheet = null,
                summarySelectedKey = null
            )
        }
    }

    fun closeSheet() {
        _uiState.update { cur ->
            val next = if (cur.activeSheet is ActiveSheet.CategoryManager && cur.catManager.returnToAddTx) {
                val form = cur.addTxForm
                val activeCats = cur.activeCategories(form.type)
                val safeCatId = if (activeCats.any { it.id == form.categoryId }) form.categoryId
                else (activeCats.firstOrNull()?.id ?: form.categoryId)
                cur.copy(activeSheet = ActiveSheet.AddTx, addTxForm = form.copy(categoryId = safeCatId))
            } else {
                cur.copy(activeSheet = null)
            }
            next
        }
    }

    // Ledger tab
    fun shiftLedgerPeriod(delta: Long) {
        _uiState.update { cur ->
            if (cur.ledgerPeriodMode == LedgerPeriodMode.YEAR) {
                val nextYear = ((cur.ledgerYear.toIntOrNull() ?: 2026) + delta.toInt()).toString()
                cur.copy(ledgerYear = nextYear)
            } else {
                val nextYm = DateUtils.shiftYm(cur.ledgerMonth, delta)
                cur.copy(ledgerMonth = nextYm, ledgerYear = nextYm.take(4))
            }
        }
    }

    fun openLedgerDatePicker() {
        _uiState.update { cur ->
            val y = if (cur.ledgerPeriodMode == LedgerPeriodMode.YEAR) {
                cur.ledgerYear.toIntOrNull() ?: 2026
            } else {
                cur.ledgerMonth.take(4).toIntOrNull() ?: 2026
            }
            cur.copy(ledgerPickerYear = y, activeSheet = ActiveSheet.LedgerDatePicker)
        }
    }

    fun shiftLedgerPickerYear(delta: Int) {
        _uiState.update { it.copy(ledgerPickerYear = it.ledgerPickerYear + delta) }
    }

    fun setLedgerPickerYear(year: Int) {
        _uiState.update { it.copy(ledgerPickerYear = year) }
    }

    fun pickLedgerYear(yearStr: String) {
        _uiState.update {
            it.copy(
                ledgerPeriodMode = LedgerPeriodMode.YEAR,
                ledgerYear = yearStr,
                activeSheet = null
            )
        }
    }

    fun pickLedgerMonth(ym: String) {
        _uiState.update {
            it.copy(
                ledgerPeriodMode = LedgerPeriodMode.MONTH,
                ledgerMonth = ym,
                ledgerYear = ym.take(4),
                activeSheet = null
            )
        }
    }

    fun jumpToCurrentMonth() {
        val ym = DateUtils.currentYearMonth()
        val y = ym.take(4)
        _uiState.update {
            it.copy(
                ledgerPeriodMode = LedgerPeriodMode.MONTH,
                ledgerMonth = ym,
                ledgerYear = y,
                ledgerPickerYear = y.toIntOrNull() ?: 2026,
                activeSheet = null
            )
        }
    }

    fun toggleSearch() {
        _uiState.update { cur ->
            val open = !cur.searchOpen
            cur.copy(
                searchOpen = open,
                searchQuery = if (open) cur.searchQuery else "",
                ledgerFilterType = if (open) cur.ledgerFilterType else LedgerFilterType.ALL
            )
        }
    }

    fun updateSearchQuery(q: String) {
        _uiState.update { it.copy(searchQuery = q) }
    }

    fun setLedgerFilterType(type: LedgerFilterType) {
        _uiState.update { it.copy(ledgerFilterType = type) }
    }

    fun openLedgerPicker() {
        _uiState.update { it.copy(activeSheet = ActiveSheet.LedgerPicker) }
    }

    fun openTxDetail(txId: String) {
        _uiState.update { it.copy(activeSheet = ActiveSheet.TxDetail(txId)) }
    }

    // Summary tab
    fun applySummaryPreset(presetId: RangePresetId) {
        val preset = _uiState.value.presets.firstOrNull { it.id == presetId } ?: return
        _uiState.update {
            it.copy(
                summaryStart = preset.start,
                summaryEnd = preset.end,
                summaryPresetId = preset.id,
                summarySelectedKey = null,
                summarySelectedPtIdx = null
            )
        }
    }

    fun setSummaryType(type: TxType) {
        _uiState.update {
            it.copy(summaryType = type, summarySelectedKey = null, summarySelectedPtIdx = null)
        }
    }

    fun setSummaryDim(dim: SummaryDim) {
        _uiState.update { it.copy(summaryDim = dim, summarySelectedKey = null) }
    }

    fun toggleSummarySelectedKey(key: String?) {
        _uiState.update { cur ->
            val next = if (key == null || cur.summarySelectedKey == key) null else key
            cur.copy(summarySelectedKey = next)
        }
    }

    fun selectSummaryPoint(idx: Int) {
        _uiState.update { it.copy(summarySelectedPtIdx = idx) }
    }

    fun openRangePicker() {
        val cur = _uiState.value
        _uiState.update {
            it.copy(
                rangeDraft = RangeDraftState(
                    start = cur.summaryStart,
                    end = cur.summaryEnd,
                    ledgerId = cur.summaryLedgerId,
                    accountId = cur.summaryAccountId
                ),
                activeSheet = ActiveSheet.RangePicker
            )
        }
    }

    fun updateRangeDraftPreset(presetId: RangePresetId) {
        val preset = _uiState.value.presets.firstOrNull { it.id == presetId } ?: return
        _uiState.update {
            it.copy(rangeDraft = it.rangeDraft.copy(start = preset.start, end = preset.end))
        }
    }

    fun updateRangeDraftStart(start: String) {
        _uiState.update { cur ->
            val d = cur.rangeDraft
            val newEnd = if (start > d.end) start else d.end
            cur.copy(rangeDraft = d.copy(start = start, end = newEnd))
        }
    }

    fun updateRangeDraftEnd(end: String) {
        _uiState.update { cur ->
            val d = cur.rangeDraft
            val newStart = if (end < d.start) end else d.start
            cur.copy(rangeDraft = d.copy(start = newStart, end = end))
        }
    }

    fun updateRangeDraftLedger(ledgerId: String) {
        _uiState.update { it.copy(rangeDraft = it.rangeDraft.copy(ledgerId = ledgerId)) }
    }

    fun updateRangeDraftAccount(accountId: String) {
        _uiState.update { it.copy(rangeDraft = it.rangeDraft.copy(accountId = accountId)) }
    }

    fun applyRangeDraft() {
        val cur = _uiState.value
        val d = cur.rangeDraft
        val matchedPreset = cur.presets.firstOrNull { it.start == d.start && it.end == d.end }?.id
            ?: RangePresetId.CUSTOM
        _uiState.update {
            it.copy(
                summaryStart = d.start,
                summaryEnd = d.end,
                summaryPresetId = matchedPreset,
                summaryLedgerId = d.ledgerId,
                summaryAccountId = d.accountId,
                summarySelectedKey = null,
                summarySelectedPtIdx = null,
                tab = MainTab.SUMMARY,
                activeSheet = null
            )
        }
        showToast("已汇总 ${DateUtils.formatShortDate(d.start)} – ${DateUtils.formatShortDate(d.end)}")
    }

    fun summarizeByAccount(accountId: String) {
        _uiState.update {
            it.copy(
                summaryAccountId = accountId,
                summaryLedgerId = "all",
                summaryDim = SummaryDim.LEDGER,
                summarySelectedKey = null,
                summarySelectedPtIdx = null,
                tab = MainTab.SUMMARY,
                activeSheet = null
            )
        }
    }

    // Quick Add / Edit Tx
    fun openAddTx(editingTx: TransactionItem? = null) {
        val cur = _uiState.value
        val form = if (editingTx != null) {
            AddTxFormState(
                editingId = editingTx.id,
                ledgerId = editingTx.ledgerId,
                type = editingTx.type,
                categoryId = editingTx.categoryId,
                expr = MoneyUtils.formatExprClean(editingTx.amountCents),
                note = editingTx.note,
                date = editingTx.date,
                accountId = editingTx.accountId,
                pickerMode = null,
                calendarYm = editingTx.date.take(7)
            )
        } else {
            val defaultLedger = if (cur.activeLedgerId == "all") {
                cur.ledgers.firstOrNull()?.id ?: "daily"
            } else cur.activeLedgerId
            val bound = cur.accountsForLedger(defaultLedger)
            val defaultAcc = bound.firstOrNull()?.id ?: cur.accounts.firstOrNull()?.id ?: "wechat"
            val defaultCat = cur.activeCategories(TxType.EXPENSE).firstOrNull()?.id ?: "food"
            val today = DateUtils.todayStr()
            AddTxFormState(
                editingId = null,
                ledgerId = defaultLedger,
                type = TxType.EXPENSE,
                categoryId = defaultCat,
                expr = "",
                note = "",
                date = today,
                accountId = defaultAcc,
                pickerMode = null,
                calendarYm = today.take(7)
            )
        }
        _uiState.update { it.copy(addTxForm = form, activeSheet = ActiveSheet.AddTx) }
    }

    fun setAddTxType(type: TxType) {
        _uiState.update { cur ->
            if (cur.addTxForm.type == type) return@update cur
            val nextCat = cur.activeCategories(type).firstOrNull()?.id ?: "other"
            cur.copy(addTxForm = cur.addTxForm.copy(type = type, categoryId = nextCat))
        }
    }

    fun setAddTxCategory(catId: String) {
        _uiState.update { it.copy(addTxForm = it.addTxForm.copy(categoryId = catId)) }
    }

    fun setAddTxNote(note: String) {
        _uiState.update { it.copy(addTxForm = it.addTxForm.copy(note = note)) }
    }

    fun setAddTxPicker(mode: AddTxPickerMode?) {
        _uiState.update { cur ->
            val next = if (cur.addTxForm.pickerMode == mode) null else mode
            val calYm = if (next == AddTxPickerMode.DATE) cur.addTxForm.date.take(7) else cur.addTxForm.calendarYm
            cur.copy(addTxForm = cur.addTxForm.copy(pickerMode = next, calendarYm = calYm))
        }
    }

    fun shiftAddTxCalMonth(delta: Long) {
        _uiState.update { cur ->
            cur.copy(addTxForm = cur.addTxForm.copy(calendarYm = DateUtils.shiftYm(cur.addTxForm.calendarYm, delta)))
        }
    }

    fun pickAddTxDate(dateStr: String) {
        _uiState.update { cur ->
            cur.copy(
                addTxForm = cur.addTxForm.copy(
                    date = dateStr,
                    calendarYm = dateStr.take(7),
                    pickerMode = null
                )
            )
        }
    }

    fun pickAddTxAccount(accountId: String) {
        _uiState.update { it.copy(addTxForm = it.addTxForm.copy(accountId = accountId, pickerMode = null)) }
    }

    fun pickAddTxLedger(ledgerId: String) {
        _uiState.update { cur ->
            val bound = cur.accountsForLedger(ledgerId)
            val nextAcc = if (bound.any { it.id == cur.addTxForm.accountId }) cur.addTxForm.accountId
            else (bound.firstOrNull()?.id ?: cur.addTxForm.accountId)
            cur.copy(
                addTxForm = cur.addTxForm.copy(
                    ledgerId = ledgerId,
                    accountId = nextAcc,
                    pickerMode = null
                )
            )
        }
    }

    fun handleKeypad(key: String) {
        val cur = _uiState.value
        val f = cur.addTxForm
        when (key) {
            "back" -> {
                _uiState.update { it.copy(addTxForm = it.addTxForm.copy(expr = it.addTxForm.expr.dropLast(1))) }
            }

            "submit" -> {
                if (MoneyUtils.hasOperator(f.expr)) {
                    val evalCents = MoneyUtils.evalExpressionToCents(f.expr)
                    _uiState.update {
                        it.copy(addTxForm = it.addTxForm.copy(expr = MoneyUtils.formatExprClean(evalCents)))
                    }
                    return
                }
                val cents = MoneyUtils.evalExpressionToCents(f.expr)
                if (cents <= 0L) {
                    showToast("请输入大于 0 的金额")
                    return
                }
                val catName = cur.resolveCategory(f.type, f.categoryId).name
                val finalNote = f.note.trim().ifEmpty { catName }
                val ledName = cur.resolveLedger(f.ledgerId)?.name ?: "账本"
                val accName = cur.resolveAccount(f.accountId)?.name ?: "账户"

                viewModelScope.launch {
                    if (f.editingId != null) {
                        val old = cur.transactions.firstOrNull { it.id == f.editingId }
                        val updated = TransactionItem(
                            id = f.editingId,
                            ledgerId = f.ledgerId,
                            type = f.type,
                            categoryId = f.categoryId,
                            amountCents = cents,
                            note = finalNote,
                            date = f.date,
                            time = old?.time ?: currentTimeStr(),
                            accountId = f.accountId,
                            createdAt = old?.createdAt ?: System.currentTimeMillis()
                        )
                        repository.saveTransaction(updated)
                        _uiState.update { it.copy(activeSheet = null) }
                        showToast("已更新账单并同步共享账户余额")
                    } else {
                        val created = TransactionItem(
                            id = "tx-${System.currentTimeMillis()}",
                            ledgerId = f.ledgerId,
                            type = f.type,
                            categoryId = f.categoryId,
                            amountCents = cents,
                            note = finalNote,
                            date = f.date,
                            time = currentTimeStr(),
                            accountId = f.accountId,
                            createdAt = System.currentTimeMillis()
                        )
                        repository.saveTransaction(created)
                        _uiState.update { state ->
                            state.copy(
                                ledgerMonth = if (state.ledgerPeriodMode == LedgerPeriodMode.MONTH) f.date.take(7) else state.ledgerMonth,
                                ledgerYear = f.date.take(4),
                                summaryEnd = if (f.date > state.summaryEnd) f.date else state.summaryEnd,
                                activeSheet = null
                            )
                        }
                        showToast("已入账「$ledName」· $accName 同步更新")
                    }
                }
            }

            "+", "-" -> {
                if (f.expr.isEmpty()) return
                val nextExpr = if (f.expr.endsWith("+") || f.expr.endsWith("-")) {
                    f.expr.dropLast(1) + key
                } else {
                    f.expr + key
                }
                _uiState.update { it.copy(addTxForm = it.addTxForm.copy(expr = nextExpr)) }
            }

            "." -> {
                val lastChunk = f.expr.split('+', '-').last()
                if (lastChunk.contains('.')) return
                val nextExpr = f.expr + if (lastChunk.isEmpty()) "0." else "."
                _uiState.update { it.copy(addTxForm = it.addTxForm.copy(expr = nextExpr)) }
            }

            else -> {
                if (f.expr.length >= 14) return
                val lastChunk = f.expr.split('+', '-').last()
                if (lastChunk.contains('.') && lastChunk.substringAfter('.').length >= 2) return
                val nextExpr = if (lastChunk == "0") f.expr.dropLast(1) + key else f.expr + key
                _uiState.update { it.copy(addTxForm = it.addTxForm.copy(expr = nextExpr)) }
            }
        }
    }

    fun deleteTransaction(tx: TransactionItem) {
        viewModelScope.launch {
            repository.deleteTransaction(tx.id)
            _uiState.update { it.copy(activeSheet = null) }
            showToast("已删除账单，共享账户余额已还原", undoTx = tx)
        }
    }

    fun undoDelete(tx: TransactionItem) {
        viewModelScope.launch {
            repository.saveTransaction(tx)
            dismissToast()
            showToast("已恢复账单")
        }
    }

    // Accounts & Multi-Ledger
    fun openAccountDetail(accountId: String) {
        _uiState.update { it.copy(activeSheet = ActiveSheet.AccountDetail(accountId)) }
    }

    fun toggleAccountLedgerShare(accountId: String, ledgerId: String) {
        viewModelScope.launch {
            repository.toggleAccountLedger(accountId, ledgerId)
        }
    }

    fun openAddAccount() {
        val defaultShares = _uiState.value.ledgers.take(2).map { it.id }.toSet()
        _uiState.update {
            it.copy(
                addAccountForm = AddAccountFormState(sharedLedgerIds = defaultShares),
                activeSheet = ActiveSheet.AddAccount
            )
        }
    }

    fun updateAddAccountForm(transform: (AddAccountFormState) -> AddAccountFormState) {
        _uiState.update { it.copy(addAccountForm = transform(it.addAccountForm)) }
    }

    fun saveNewAccount() {
        val cur = _uiState.value
        val f = cur.addAccountForm
        val name = f.name.trim()
        if (name.isEmpty()) {
            showToast("请输入账户名称")
            return
        }
        val balCents = MoneyUtils.stringToCents(f.balanceText) ?: 0L
        val newAcc = Account(
            id = "acc-${System.currentTimeMillis()}",
            name = name,
            sub = f.sub.trim().ifEmpty { f.type.label },
            type = f.type,
            initialBalanceCents = balCents,
            sharedLedgerIds = f.sharedLedgerIds.toList(),
            sortOrder = cur.accounts.size
        )
        viewModelScope.launch {
            repository.createAccount(newAcc)
            _uiState.update { it.copy(activeSheet = null) }
            showToast("已绑定「$name」，共享给 ${newAcc.sharedLedgerIds.size} 个账本")
        }
    }

    fun openAddLedger() {
        val defaultAccs = _uiState.value.accounts.take(2).map { it.id }.toSet()
        _uiState.update {
            it.copy(
                addLedgerForm = AddLedgerFormState(boundAccountIds = defaultAccs),
                activeSheet = ActiveSheet.AddLedger
            )
        }
    }

    fun updateAddLedgerForm(transform: (AddLedgerFormState) -> AddLedgerFormState) {
        _uiState.update { it.copy(addLedgerForm = transform(it.addLedgerForm)) }
    }

    fun saveNewLedger() {
        val cur = _uiState.value
        val f = cur.addLedgerForm
        val name = f.name.trim()
        if (name.isEmpty()) {
            showToast("请输入账本名称")
            return
        }
        val palette = listOf("c4", "c5", "c6", "c1")
        val newLed = Ledger(
            id = "led-${System.currentTimeMillis()}",
            name = name,
            desc = f.desc.trim().ifEmpty { "自定义场景账本" },
            icon = f.icon,
            colorKey = palette[cur.ledgers.size % palette.size],
            sortOrder = cur.ledgers.size
        )
        viewModelScope.launch {
            repository.createLedger(newLed, f.boundAccountIds.toList())
            repository.setActiveLedgerId(newLed.id)
            _uiState.update { it.copy(activeSheet = null) }
            showToast("已创建「$name」，绑定 ${f.boundAccountIds.size} 个共享账户")
        }
    }

    // Category Manager
    fun openCategoryManager(fromAddTx: Boolean) {
        val type = if (fromAddTx) _uiState.value.addTxForm.type else TxType.EXPENSE
        _uiState.update {
            it.copy(
                catManager = CatManagerState(
                    type = type,
                    returnToAddTx = fromAddTx,
                    customName = "",
                    selectedIcon = "pet",
                    selectedColorKey = "c1"
                ),
                activeSheet = ActiveSheet.CategoryManager
            )
        }
    }

    fun updateCatManager(transform: (CatManagerState) -> CatManagerState) {
        _uiState.update { it.copy(catManager = transform(it.catManager)) }
    }

    fun removeActiveCategory(category: Category) {
        val active = _uiState.value.activeCategories(category.type)
        if (active.size <= 1) {
            showToast("至少保留 1 个类别")
            return
        }
        viewModelScope.launch {
            repository.deactivateCategory(category.type, category.id)
            showToast("已移除「${category.name}」类别")
        }
    }

    fun toggleLibraryCategory(libraryItem: Category) {
        val cm = _uiState.value.catManager
        val active = _uiState.value.activeCategories(cm.type)
        val currentlyActive = active.any { it.id == libraryItem.id }
        if (currentlyActive && active.size <= 1) {
            showToast("至少保留 1 个类别")
            return
        }
        viewModelScope.launch {
            val added = repository.toggleLibraryCategory(cm.type, libraryItem)
            if (added && cm.returnToAddTx && _uiState.value.addTxForm.type == cm.type) {
                _uiState.update { it.copy(addTxForm = it.addTxForm.copy(categoryId = libraryItem.id)) }
            }
            showToast(if (added) "已从参考库添加「${libraryItem.name}」" else "已取消「${libraryItem.name}」")
        }
    }

    fun saveCustomCategory() {
        val cur = _uiState.value
        val cm = cur.catManager
        val name = cm.customName.trim()
        if (name.isEmpty()) {
            showToast("请输入自定义类别名称")
            return
        }
        if (cur.activeCategories(cm.type).any { it.name == name }) {
            showToast("「$name」已存在")
            return
        }
        viewModelScope.launch {
            val created = repository.addCustomCategory(cm.type, name, cm.selectedIcon, cm.selectedColorKey)
            _uiState.update { state ->
                val nextForm = if (cm.returnToAddTx && state.addTxForm.type == cm.type) {
                    state.addTxForm.copy(categoryId = created.id)
                } else state.addTxForm
                state.copy(
                    catManager = state.catManager.copy(customName = ""),
                    addTxForm = nextForm
                )
            }
            showToast("已创建自定义类别「$name」")
        }
    }

    // Export & Import
    fun openExportFromSummary() {
        val cur = _uiState.value
        _uiState.update {
            it.copy(
                exportDraft = ExportDraftState(
                    format = ExportFormat.CSV,
                    scopeMode = "range",
                    start = cur.summaryStart,
                    end = cur.summaryEnd,
                    ledgerId = cur.summaryLedgerId,
                    accountId = cur.summaryAccountId,
                    includeSummaryRow = true
                ),
                activeSheet = ActiveSheet.Export
            )
        }
    }

    fun openExportAll() {
        val cur = _uiState.value
        _uiState.update {
            it.copy(
                exportDraft = ExportDraftState(
                    format = ExportFormat.JSON,
                    scopeMode = "all",
                    start = cur.summaryStart,
                    end = cur.summaryEnd,
                    ledgerId = "all",
                    accountId = "all",
                    includeSummaryRow = true
                ),
                activeSheet = ActiveSheet.Export
            )
        }
    }

    fun updateExportDraft(transform: (ExportDraftState) -> ExportDraftState) {
        _uiState.update { it.copy(exportDraft = transform(it.exportDraft)) }
    }

    fun onBackupFileRead(rawContent: String) {
        val result = ExportImportManager.parseBackupJson(rawContent)
        result.onSuccess { parsed ->
            _uiState.update { it.copy(pendingImportBackup = parsed) }
        }.onFailure { err ->
            showToast("备份解析失败：${err.message ?: "格式无效"}")
        }
    }

    fun cancelImportBackup() {
        _uiState.update { it.copy(pendingImportBackup = null) }
    }

    fun confirmImportBackup(replaceAll: Boolean) {
        val parsed = _uiState.value.pendingImportBackup ?: return
        viewModelScope.launch {
            repository.importBackup(parsed, replaceAll)
            _uiState.update { it.copy(pendingImportBackup = null, activeSheet = null) }
            val modeLabel = if (replaceAll) "已覆盖恢复" else "已合并导入"
            showToast("$modeLabel ${parsed.transactions.size} 笔账单、${parsed.accounts.size} 个账户")
        }
    }

    // Reset / Clear data
    fun openResetDialog() {
        _uiState.update { it.copy(showResetDialog = true) }
    }

    fun dismissResetDialog() {
        _uiState.update { it.copy(showResetDialog = false) }
    }

    fun resetToDemoData() {
        viewModelScope.launch {
            repository.resetToDemoData()
            val presets = DateUtils.buildPresets()
            val curYm = DateUtils.currentYearMonth()
            _uiState.update {
                it.copy(
                    showResetDialog = false,
                    ledgerPeriodMode = LedgerPeriodMode.MONTH,
                    ledgerMonth = curYm,
                    ledgerYear = curYm.take(4),
                    ledgerPickerYear = curYm.take(4).toIntOrNull() ?: 2026,
                    summaryStart = presets.first().start,
                    summaryEnd = presets.first().end,
                    summaryPresetId = RangePresetId.THIS_MONTH,
                    summaryLedgerId = "all",
                    summaryAccountId = "all",
                    summarySelectedKey = null,
                    summarySelectedPtIdx = null,
                    searchOpen = false,
                    searchQuery = "",
                    ledgerFilterType = LedgerFilterType.ALL
                )
            }
            showToast("已恢复初始示例数据")
        }
    }

    fun clearAllToBlank() {
        viewModelScope.launch {
            repository.clearAllToBlank()
            val presets = DateUtils.buildPresets()
            val curYm = DateUtils.currentYearMonth()
            _uiState.update {
                it.copy(
                    showResetDialog = false,
                    ledgerPeriodMode = LedgerPeriodMode.MONTH,
                    ledgerMonth = curYm,
                    ledgerYear = curYm.take(4),
                    ledgerPickerYear = curYm.take(4).toIntOrNull() ?: 2026,
                    summaryStart = presets.first().start,
                    summaryEnd = presets.first().end,
                    summaryPresetId = RangePresetId.THIS_MONTH,
                    summaryLedgerId = "all",
                    summaryAccountId = "all",
                    summarySelectedKey = null,
                    summarySelectedPtIdx = null,
                    searchOpen = false,
                    searchQuery = "",
                    ledgerFilterType = LedgerFilterType.ALL
                )
            }
            showToast("已清空全部数据，可从零开始记账")
        }
    }

    private fun currentTimeStr(): String =
        LocalTime.now().format(DateTimeFormatter.ofPattern("HH:mm"))

    class Factory(private val repository: GanjieRepository) : ViewModelProvider.Factory {
        @Suppress("UNCHECKED_CAST")
        override fun <T : ViewModel> create(modelClass: Class<T>): T {
            return GanjieViewModel(repository) as T
        }
    }
}
