package com.ganjie.app.data.local

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Transaction
import androidx.room.Update
import kotlinx.coroutines.flow.Flow

@Dao
interface GanjieDao {
    @Query("SELECT * FROM ledgers ORDER BY sortOrder ASC, id ASC")
    fun observeLedgers(): Flow<List<LedgerEntity>>

    @Query("SELECT * FROM accounts ORDER BY sortOrder ASC, id ASC")
    fun observeAccounts(): Flow<List<AccountEntity>>

    @Query("SELECT * FROM account_ledger_cross_ref")
    fun observeCrossRefs(): Flow<List<AccountLedgerCrossRef>>

    @Query("SELECT * FROM categories ORDER BY type ASC, sortOrder ASC, id ASC")
    fun observeCategories(): Flow<List<CategoryEntity>>

    @Query("SELECT * FROM transactions ORDER BY date DESC, time DESC, createdAt DESC")
    fun observeTransactions(): Flow<List<TransactionEntity>>

    @Query("SELECT COUNT(*) FROM ledgers")
    suspend fun ledgerCount(): Int

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertLedgers(items: List<LedgerEntity>)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertLedger(item: LedgerEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertAccounts(items: List<AccountEntity>)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertAccount(item: AccountEntity)

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    suspend fun insertCrossRefs(items: List<AccountLedgerCrossRef>)

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    suspend fun insertCrossRef(item: AccountLedgerCrossRef)

    @Query("DELETE FROM account_ledger_cross_ref WHERE accountId = :accountId AND ledgerId = :ledgerId")
    suspend fun deleteCrossRef(accountId: String, ledgerId: String)

    @Query("SELECT COUNT(*) FROM account_ledger_cross_ref WHERE accountId = :accountId AND ledgerId = :ledgerId")
    suspend fun hasCrossRef(accountId: String, ledgerId: String): Int

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertCategories(items: List<CategoryEntity>)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertCategory(item: CategoryEntity)

    @Query("UPDATE categories SET isActive = :isActive WHERE id = :id AND type = :type")
    suspend fun setCategoryActive(id: String, type: String, isActive: Boolean)

    @Query("SELECT * FROM categories WHERE id = :id AND type = :type LIMIT 1")
    suspend fun findCategory(id: String, type: String): CategoryEntity?

    @Query("SELECT COALESCE(MAX(sortOrder), -1) FROM categories WHERE type = :type")
    suspend fun maxCategorySort(type: String): Int

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertTransactions(items: List<TransactionEntity>)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertTransaction(item: TransactionEntity)

    @Update
    suspend fun updateTransaction(item: TransactionEntity)

    @Query("DELETE FROM transactions WHERE id = :id")
    suspend fun deleteTransaction(id: String)

    @Query("DELETE FROM transactions")
    suspend fun deleteAllTransactions()

    @Query("DELETE FROM account_ledger_cross_ref")
    suspend fun deleteAllCrossRefs()

    @Query("DELETE FROM accounts")
    suspend fun deleteAllAccounts()

    @Query("DELETE FROM ledgers")
    suspend fun deleteAllLedgers()

    @Query("DELETE FROM categories")
    suspend fun deleteAllCategories()

    @Transaction
    suspend fun toggleAccountLedger(accountId: String, ledgerId: String): Boolean {
        return if (hasCrossRef(accountId, ledgerId) > 0) {
            deleteCrossRef(accountId, ledgerId)
            false
        } else {
            insertCrossRef(AccountLedgerCrossRef(accountId, ledgerId))
            true
        }
    }

    @Transaction
    suspend fun replaceAllData(
        ledgers: List<LedgerEntity>,
        accounts: List<AccountEntity>,
        crossRefs: List<AccountLedgerCrossRef>,
        categories: List<CategoryEntity>,
        transactions: List<TransactionEntity>
    ) {
        deleteAllTransactions()
        deleteAllCrossRefs()
        deleteAllAccounts()
        deleteAllLedgers()
        deleteAllCategories()
        insertLedgers(ledgers)
        insertAccounts(accounts)
        insertCrossRefs(crossRefs)
        insertCategories(categories)
        insertTransactions(transactions)
    }

    @Transaction
    suspend fun mergeBackupData(
        ledgers: List<LedgerEntity>,
        accounts: List<AccountEntity>,
        crossRefs: List<AccountLedgerCrossRef>,
        categories: List<CategoryEntity>,
        transactions: List<TransactionEntity>
    ) {
        insertLedgers(ledgers)
        insertAccounts(accounts)
        insertCrossRefs(crossRefs)
        insertCategories(categories)
        insertTransactions(transactions)
    }
}
