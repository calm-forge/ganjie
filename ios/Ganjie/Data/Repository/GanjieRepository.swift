import Combine
import Foundation

final class GanjieRepository {
    private let db: GanjieDatabase
    private let prefs: PreferencesManager

    let snapshot: CurrentValueSubject<DatabaseSnapshot, Never>
    var userPrefs: CurrentValueSubject<UserPrefs, Never> { prefs.state }

    init(db: GanjieDatabase, prefs: PreferencesManager) {
        self.db = db
        self.prefs = prefs
        self.snapshot = CurrentValueSubject(db.fetchSnapshot())
    }

    private func reloadSnapshot() {
        snapshot.send(db.fetchSnapshot())
    }

    func ensureSeeded() {
        if db.ledgerCount() == 0 {
            resetToDemoData()
        } else {
            reloadSnapshot()
        }
    }

    func resetToDemoData() {
        db.replaceAllData(
            ledgers: SeedData.demoLedgers(),
            accounts: SeedData.demoAccounts(),
            categories: CategoryCatalog.initialCategories(),
            transactions: SeedData.demoTransactions()
        )
        prefs.setActiveLedgerId("all")
        reloadSnapshot()
    }

    func clearAllToBlank() {
        db.replaceAllData(
            ledgers: SeedData.cleanStarterLedgers(),
            accounts: SeedData.cleanStarterAccounts(),
            categories: CategoryCatalog.initialCategories(),
            transactions: []
        )
        prefs.setActiveLedgerId("all")
        reloadSnapshot()
    }

    func saveTransaction(_ item: TransactionItem) {
        db.saveTransaction(item)
        reloadSnapshot()
    }

    func deleteTransaction(id: String) {
        db.deleteTransaction(id: id)
        reloadSnapshot()
    }

    @discardableResult
    func toggleAccountLedger(accountId: String, ledgerId: String) -> Bool {
        let added = db.toggleAccountLedger(accountId: accountId, ledgerId: ledgerId)
        reloadSnapshot()
        return added
    }

    func createAccount(_ account: Account) {
        db.createAccount(account)
        reloadSnapshot()
    }

    func createLedger(_ ledger: Ledger, boundAccountIds: [String]) {
        db.createLedger(ledger, boundAccountIds: boundAccountIds)
        reloadSnapshot()
    }

    @discardableResult
    func toggleLibraryCategory(type: TxType, libraryItem: Category) -> Bool {
        let added: Bool
        if let existing = db.findCategory(id: libraryItem.id, type: type) {
            if existing.isActive {
                db.setCategoryActive(id: libraryItem.id, type: type, isActive: false)
                added = false
            } else {
                db.setCategoryActive(id: libraryItem.id, type: type, isActive: true)
                added = true
            }
        } else {
            let nextSort = db.maxCategorySort(type: type) + 1
            var item = libraryItem
            item.type = type
            item.isActive = true
            item.sortOrder = nextSort
            db.upsertCategory(item)
            added = true
        }
        reloadSnapshot()
        return added
    }

    func deactivateCategory(type: TxType, categoryId: String) {
        db.setCategoryActive(id: categoryId, type: type, isActive: false)
        reloadSnapshot()
    }

    func addCustomCategory(
        type: TxType,
        name: String,
        icon: String,
        colorKey: String
    ) -> Category {
        let nextSort = db.maxCategorySort(type: type) + 1
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000.0)
        let cat = Category(
            id: "cat-\(nowMs)",
            type: type,
            name: name,
            icon: icon,
            colorKey: colorKey,
            isCustom: true,
            isActive: true,
            sortOrder: nextSort
        )
        db.upsertCategory(cat)
        reloadSnapshot()
        return cat
    }

    func importBackup(_ parsed: ParsedBackup, replaceAll: Bool) {
        if replaceAll {
            db.replaceAllData(
                ledgers: parsed.ledgers,
                accounts: parsed.accounts,
                categories: parsed.categories,
                transactions: parsed.transactions
            )
            prefs.setActiveLedgerId("all")
        } else {
            db.mergeBackupData(
                ledgers: parsed.ledgers,
                accounts: parsed.accounts,
                categories: parsed.categories,
                transactions: parsed.transactions
            )
        }
        reloadSnapshot()
    }

    func setTheme(_ mode: AppThemeMode) { prefs.setTheme(mode) }
    func setHideAmounts(_ hidden: Bool) { prefs.setHideAmounts(hidden) }
    func setCompactList(_ compact: Bool) { prefs.setCompactList(compact) }
    func setActiveLedgerId(_ ledgerId: String) { prefs.setActiveLedgerId(ledgerId) }
}
