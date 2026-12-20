package com.ganjie.app.data.repository

import com.ganjie.app.data.export.ParsedBackup
import com.ganjie.app.data.local.AccountEntity
import com.ganjie.app.data.local.AccountLedgerCrossRef
import com.ganjie.app.data.local.CategoryEntity
import com.ganjie.app.data.local.GanjieDao
import com.ganjie.app.data.local.LedgerEntity
import com.ganjie.app.data.local.PreferencesManager
import com.ganjie.app.data.local.TransactionEntity
import com.ganjie.app.data.local.UserPrefs
import com.ganjie.app.data.model.Account
import com.ganjie.app.data.model.AccountType
import com.ganjie.app.data.model.AppThemeMode
import com.ganjie.app.data.model.Category
import com.ganjie.app.data.model.CategoryCatalog
import com.ganjie.app.data.model.Ledger
import com.ganjie.app.data.model.SeedData
import com.ganjie.app.data.model.TransactionItem
import com.ganjie.app.data.model.TxType
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.combine

data class DatabaseSnapshot(
    val ledgers: List<Ledger> = emptyList(),
    val accounts: List<Account> = emptyList(),
    val categories: List<Category> = emptyList(),
    val transactions: List<TransactionItem> = emptyList()
)

class GanjieRepository(
    private val dao: GanjieDao,
    private val prefs: PreferencesManager
) {
    val userPrefs: StateFlow<UserPrefs> = prefs.state

    val snapshot: Flow<DatabaseSnapshot> = combine(
        dao.observeLedgers(),
        dao.observeAccounts(),
        dao.observeCrossRefs(),
        dao.observeCategories(),
        dao.observeTransactions()
    ) { ledEntities, accEntities, refs, catEntities, txEntities ->
        val refsByAccount = refs.groupBy({ it.accountId }, { it.ledgerId })
        val ledgers = ledEntities.map { it.toDomain() }
        val accounts = accEntities.map { it.toDomain(refsByAccount[it.id].orEmpty()) }
        val categories = catEntities.map { it.toDomain() }
        val transactions = txEntities.map { it.toDomain() }
        DatabaseSnapshot(
            ledgers = ledgers,
            accounts = accounts,
            categories = categories,
            transactions = transactions
        )
    }

    suspend fun ensureSeeded() {
        if (dao.ledgerCount() == 0) {
            resetToDemoData()
        }
    }

    suspend fun resetToDemoData() {
        val ledgers = SeedData.demoLedgers()
        val accounts = SeedData.demoAccounts()
        val categories = CategoryCatalog.initialCategories()
        val txs = SeedData.demoTransactions()
        dao.replaceAllData(
            ledgers = ledgers.map { it.toEntity() },
            accounts = accounts.map { it.toEntity() },
            crossRefs = accounts.flatMap { a ->
                a.sharedLedgerIds.map { lid -> AccountLedgerCrossRef(a.id, lid) }
            },
            categories = categories.map { it.toEntity() },
            transactions = txs.map { it.toEntity() }
        )
        prefs.setActiveLedgerId("all")
    }

    suspend fun clearAllToBlank() {
        val ledgers = SeedData.cleanStarterLedgers()
        val accounts = SeedData.cleanStarterAccounts()
        val categories = CategoryCatalog.initialCategories()
        dao.replaceAllData(
            ledgers = ledgers.map { it.toEntity() },
            accounts = accounts.map { it.toEntity() },
            crossRefs = accounts.flatMap { a ->
                a.sharedLedgerIds.map { lid -> AccountLedgerCrossRef(a.id, lid) }
            },
            categories = categories.map { it.toEntity() },
            transactions = emptyList()
        )
        prefs.setActiveLedgerId("all")
    }

    suspend fun saveTransaction(item: TransactionItem) {
        dao.insertTransaction(item.toEntity())
    }

    suspend fun deleteTransaction(id: String) {
        dao.deleteTransaction(id)
    }

    suspend fun toggleAccountLedger(accountId: String, ledgerId: String): Boolean {
        return dao.toggleAccountLedger(accountId, ledgerId)
    }

    suspend fun createAccount(account: Account) {
        dao.insertAccount(account.toEntity())
        if (account.sharedLedgerIds.isNotEmpty()) {
            dao.insertCrossRefs(
                account.sharedLedgerIds.map { lid -> AccountLedgerCrossRef(account.id, lid) }
            )
        }
    }

    suspend fun createLedger(ledger: Ledger, boundAccountIds: List<String>) {
        dao.insertLedger(ledger.toEntity())
        if (boundAccountIds.isNotEmpty()) {
            dao.insertCrossRefs(
                boundAccountIds.map { aid -> AccountLedgerCrossRef(aid, ledger.id) }
            )
        }
    }

    suspend fun toggleLibraryCategory(type: TxType, libraryItem: Category): Boolean {
        val existing = dao.findCategory(libraryItem.id, type.id)
        return if (existing != null && existing.isActive) {
            dao.setCategoryActive(libraryItem.id, type.id, false)
            false
        } else if (existing != null) {
            dao.setCategoryActive(libraryItem.id, type.id, true)
            true
        } else {
            val nextSort = dao.maxCategorySort(type.id) + 1
            dao.insertCategory(
                libraryItem.copy(type = type, isActive = true, sortOrder = nextSort).toEntity()
            )
            true
        }
    }

    suspend fun deactivateCategory(type: TxType, categoryId: String) {
        dao.setCategoryActive(categoryId, type.id, false)
    }

    suspend fun addCustomCategory(
        type: TxType,
        name: String,
        icon: String,
        colorKey: String
    ): Category {
        val nextSort = dao.maxCategorySort(type.id) + 1
        val cat = Category(
            id = "cat-${System.currentTimeMillis()}",
            type = type,
            name = name,
            icon = icon,
            colorKey = colorKey,
            isCustom = true,
            isActive = true,
            sortOrder = nextSort
        )
        dao.insertCategory(cat.toEntity())
        return cat
    }

    suspend fun importBackup(parsed: ParsedBackup, replaceAll: Boolean) {
        val ledEntities = parsed.ledgers.map { it.toEntity() }
        val accEntities = parsed.accounts.map { it.toEntity() }
        val refs = parsed.accounts.flatMap { a ->
            a.sharedLedgerIds.map { lid -> AccountLedgerCrossRef(a.id, lid) }
        }
        val catEntities = parsed.categories.map { it.toEntity() }
        val txEntities = parsed.transactions.map { it.toEntity() }
        if (replaceAll) {
            dao.replaceAllData(ledEntities, accEntities, refs, catEntities, txEntities)
            prefs.setActiveLedgerId("all")
        } else {
            dao.mergeBackupData(ledEntities, accEntities, refs, catEntities, txEntities)
        }
    }

    fun setTheme(mode: AppThemeMode) = prefs.setTheme(mode)
    fun setHideAmounts(hidden: Boolean) = prefs.setHideAmounts(hidden)
    fun setCompactList(compact: Boolean) = prefs.setCompactList(compact)
    fun setActiveLedgerId(ledgerId: String) = prefs.setActiveLedgerId(ledgerId)
}

private fun LedgerEntity.toDomain() = Ledger(id, name, description, icon, colorKey, sortOrder)
private fun Ledger.toEntity() = LedgerEntity(id, name, desc, icon, colorKey, sortOrder)

private fun AccountEntity.toDomain(sharedLedgerIds: List<String>) = Account(
    id = id,
    name = name,
    sub = subtitle,
    type = AccountType.fromId(type),
    initialBalanceCents = initialBalanceCents,
    sharedLedgerIds = sharedLedgerIds,
    sortOrder = sortOrder
)

private fun Account.toEntity() = AccountEntity(
    id = id,
    name = name,
    subtitle = sub,
    type = type.id,
    initialBalanceCents = initialBalanceCents,
    sortOrder = sortOrder
)

private fun CategoryEntity.toDomain() = Category(
    id = id,
    type = TxType.fromId(type),
    name = name,
    icon = icon,
    colorKey = colorKey,
    isCustom = isCustom,
    isActive = isActive,
    sortOrder = sortOrder
)

private fun Category.toEntity() = CategoryEntity(
    id = id,
    type = type.id,
    name = name,
    icon = icon,
    colorKey = colorKey,
    isCustom = isCustom,
    isActive = isActive,
    sortOrder = sortOrder
)

private fun TransactionEntity.toDomain() = TransactionItem(
    id = id,
    ledgerId = ledgerId,
    type = TxType.fromId(type),
    categoryId = categoryId,
    amountCents = amountCents,
    note = note,
    date = date,
    time = time,
    accountId = accountId,
    createdAt = createdAt
)

private fun TransactionItem.toEntity() = TransactionEntity(
    id = id,
    ledgerId = ledgerId,
    type = type.id,
    categoryId = categoryId,
    amountCents = amountCents,
    note = note,
    date = date,
    time = time,
    accountId = accountId,
    createdAt = createdAt
)
