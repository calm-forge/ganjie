import Foundation
import SQLite3

private let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

struct DatabaseSnapshot: Equatable {
    var ledgers: [Ledger] = []
    var accounts: [Account] = []
    var categories: [Category] = []
    var transactions: [TransactionItem] = []
}

final class GanjieDatabase {
    private var db: OpaquePointer?
    private let lock = NSRecursiveLock()

    init(path: String? = nil) {
        let dbPath = path ?? Self.defaultDatabasePath()
        if dbPath != ":memory:" {
            let dir = (dbPath as NSString).deletingLastPathComponent
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        }
        let flags = SQLITE_OPEN_CREATE | SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX
        if sqlite3_open_v2(dbPath, &db, flags, nil) == SQLITE_OK {
            exec("PRAGMA foreign_keys = ON;")
            if dbPath != ":memory:" {
                exec("PRAGMA journal_mode = WAL;")
            }
            createTables()
        }
    }

    deinit {
        if let db = db {
            sqlite3_close_v2(db)
        }
    }

    private static func defaultDatabasePath() -> String {
        let urls = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
        let base = urls.first ?? FileManager.default.temporaryDirectory
        let folder = base.appendingPathComponent("Ganjie", isDirectory: true)
        return folder.appendingPathComponent("ganjie.db").path
    }

    private func createTables() {
        let schema = """
        CREATE TABLE IF NOT EXISTS ledgers (
            id TEXT NOT NULL PRIMARY KEY,
            name TEXT NOT NULL,
            description TEXT NOT NULL,
            icon TEXT NOT NULL,
            colorKey TEXT NOT NULL,
            sortOrder INTEGER NOT NULL
        );

        CREATE TABLE IF NOT EXISTS accounts (
            id TEXT NOT NULL PRIMARY KEY,
            name TEXT NOT NULL,
            subtitle TEXT NOT NULL,
            type TEXT NOT NULL,
            initialBalanceCents INTEGER NOT NULL,
            sortOrder INTEGER NOT NULL
        );

        CREATE TABLE IF NOT EXISTS account_ledger_cross_ref (
            accountId TEXT NOT NULL,
            ledgerId TEXT NOT NULL,
            PRIMARY KEY (accountId, ledgerId),
            FOREIGN KEY (accountId) REFERENCES accounts(id) ON DELETE CASCADE,
            FOREIGN KEY (ledgerId) REFERENCES ledgers(id) ON DELETE CASCADE
        );
        CREATE INDEX IF NOT EXISTS index_account_ledger_cross_ref_ledgerId
            ON account_ledger_cross_ref(ledgerId);

        CREATE TABLE IF NOT EXISTS categories (
            id TEXT NOT NULL,
            type TEXT NOT NULL,
            name TEXT NOT NULL,
            icon TEXT NOT NULL,
            colorKey TEXT NOT NULL,
            isCustom INTEGER NOT NULL,
            isActive INTEGER NOT NULL,
            sortOrder INTEGER NOT NULL,
            PRIMARY KEY (id, type)
        );

        CREATE TABLE IF NOT EXISTS transactions (
            id TEXT NOT NULL PRIMARY KEY,
            ledgerId TEXT NOT NULL,
            type TEXT NOT NULL,
            categoryId TEXT NOT NULL,
            amountCents INTEGER NOT NULL,
            note TEXT NOT NULL,
            date TEXT NOT NULL,
            time TEXT NOT NULL,
            accountId TEXT NOT NULL,
            createdAt INTEGER NOT NULL,
            FOREIGN KEY (ledgerId) REFERENCES ledgers(id) ON DELETE CASCADE,
            FOREIGN KEY (accountId) REFERENCES accounts(id) ON DELETE CASCADE
        );
        CREATE INDEX IF NOT EXISTS index_transactions_date ON transactions(date);
        CREATE INDEX IF NOT EXISTS index_transactions_ledgerId ON transactions(ledgerId);
        CREATE INDEX IF NOT EXISTS index_transactions_accountId ON transactions(accountId);
        """
        exec(schema)
    }

    @discardableResult
    private func exec(_ sql: String) -> Bool {
        guard let db = db else { return false }
        return sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK
    }

    private func inTransaction(_ block: () -> Void) {
        lock.lock()
        defer { lock.unlock() }
        exec("BEGIN IMMEDIATE;")
        block()
        exec("COMMIT;")
    }

    private func readString(_ stmt: OpaquePointer?, _ col: Int32) -> String {
        guard let cStr = sqlite3_column_text(stmt, col) else { return "" }
        return String(cString: cStr)
    }

    private func bindText(_ stmt: OpaquePointer?, _ idx: Int32, _ value: String) {
        sqlite3_bind_text(stmt, idx, (value as NSString).utf8String, -1, SQLITE_TRANSIENT)
    }

    // MARK: - Queries

    func ledgerCount() -> Int {
        lock.lock()
        defer { lock.unlock() }
        guard let db = db else { return 0 }
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        if sqlite3_prepare_v2(db, "SELECT COUNT(*) FROM ledgers;", -1, &stmt, nil) == SQLITE_OK,
           sqlite3_step(stmt) == SQLITE_ROW {
            return Int(sqlite3_column_int64(stmt, 0))
        }
        return 0
    }

    func fetchSnapshot() -> DatabaseSnapshot {
        lock.lock()
        defer { lock.unlock() }

        let ledgers = fetchLedgers()
        let refs = fetchCrossRefs()
        var refsByAccount: [String: [String]] = [:]
        for (accId, ledId) in refs {
            refsByAccount[accId, default: []].append(ledId)
        }
        let accounts = fetchAccounts(refsByAccount: refsByAccount)
        let categories = fetchCategories()
        let transactions = fetchTransactions()
        return DatabaseSnapshot(
            ledgers: ledgers,
            accounts: accounts,
            categories: categories,
            transactions: transactions
        )
    }

    private func fetchLedgers() -> [Ledger] {
        guard let db = db else { return [] }
        var result: [Ledger] = []
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        let sql = "SELECT id, name, description, icon, colorKey, sortOrder FROM ledgers ORDER BY sortOrder ASC, id ASC;"
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(
                    Ledger(
                        id: readString(stmt, 0),
                        name: readString(stmt, 1),
                        desc: readString(stmt, 2),
                        icon: readString(stmt, 3),
                        colorKey: readString(stmt, 4),
                        sortOrder: Int(sqlite3_column_int(stmt, 5))
                    )
                )
            }
        }
        return result
    }

    private func fetchCrossRefs() -> [(String, String)] {
        guard let db = db else { return [] }
        var result: [(String, String)] = []
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        let sql = "SELECT accountId, ledgerId FROM account_ledger_cross_ref;"
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append((readString(stmt, 0), readString(stmt, 1)))
            }
        }
        return result
    }

    private func fetchAccounts(refsByAccount: [String: [String]]) -> [Account] {
        guard let db = db else { return [] }
        var result: [Account] = []
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        let sql = "SELECT id, name, subtitle, type, initialBalanceCents, sortOrder FROM accounts ORDER BY sortOrder ASC, id ASC;"
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            while sqlite3_step(stmt) == SQLITE_ROW {
                let id = readString(stmt, 0)
                result.append(
                    Account(
                        id: id,
                        name: readString(stmt, 1),
                        sub: readString(stmt, 2),
                        type: AccountType.fromId(readString(stmt, 3)),
                        initialBalanceCents: sqlite3_column_int64(stmt, 4),
                        sharedLedgerIds: refsByAccount[id] ?? [],
                        sortOrder: Int(sqlite3_column_int(stmt, 5))
                    )
                )
            }
        }
        return result
    }

    private func fetchCategories() -> [Category] {
        guard let db = db else { return [] }
        var result: [Category] = []
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        let sql = "SELECT id, type, name, icon, colorKey, isCustom, isActive, sortOrder FROM categories ORDER BY type ASC, sortOrder ASC, id ASC;"
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(
                    Category(
                        id: readString(stmt, 0),
                        type: TxType.fromId(readString(stmt, 1)),
                        name: readString(stmt, 2),
                        icon: readString(stmt, 3),
                        colorKey: readString(stmt, 4),
                        isCustom: sqlite3_column_int(stmt, 5) != 0,
                        isActive: sqlite3_column_int(stmt, 6) != 0,
                        sortOrder: Int(sqlite3_column_int(stmt, 7))
                    )
                )
            }
        }
        return result
    }

    private func fetchTransactions() -> [TransactionItem] {
        guard let db = db else { return [] }
        var result: [TransactionItem] = []
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        let sql = "SELECT id, ledgerId, type, categoryId, amountCents, note, date, time, accountId, createdAt FROM transactions ORDER BY date DESC, time DESC, createdAt DESC;"
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(
                    TransactionItem(
                        id: readString(stmt, 0),
                        ledgerId: readString(stmt, 1),
                        type: TxType.fromId(readString(stmt, 2)),
                        categoryId: readString(stmt, 3),
                        amountCents: sqlite3_column_int64(stmt, 4),
                        note: readString(stmt, 5),
                        date: readString(stmt, 6),
                        time: readString(stmt, 7),
                        accountId: readString(stmt, 8),
                        createdAt: sqlite3_column_int64(stmt, 9)
                    )
                )
            }
        }
        return result
    }

    func findCategory(id: String, type: TxType) -> Category? {
        lock.lock()
        defer { lock.unlock() }
        guard let db = db else { return nil }
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        let sql = "SELECT id, type, name, icon, colorKey, isCustom, isActive, sortOrder FROM categories WHERE id = ? AND type = ? LIMIT 1;"
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            bindText(stmt, 1, id)
            bindText(stmt, 2, type.rawValue)
            if sqlite3_step(stmt) == SQLITE_ROW {
                return Category(
                    id: readString(stmt, 0),
                    type: TxType.fromId(readString(stmt, 1)),
                    name: readString(stmt, 2),
                    icon: readString(stmt, 3),
                    colorKey: readString(stmt, 4),
                    isCustom: sqlite3_column_int(stmt, 5) != 0,
                    isActive: sqlite3_column_int(stmt, 6) != 0,
                    sortOrder: Int(sqlite3_column_int(stmt, 7))
                )
            }
        }
        return nil
    }

    func maxCategorySort(type: TxType) -> Int {
        lock.lock()
        defer { lock.unlock() }
        guard let db = db else { return -1 }
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        let sql = "SELECT COALESCE(MAX(sortOrder), -1) FROM categories WHERE type = ?;"
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            bindText(stmt, 1, type.rawValue)
            if sqlite3_step(stmt) == SQLITE_ROW {
                return Int(sqlite3_column_int(stmt, 0))
            }
        }
        return -1
    }

    // MARK: - Writes (Upsert without triggering CASCADE deletes)

    private func upsertLedgerLocked(_ l: Ledger) {
        guard let db = db else { return }
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        let sql = """
        INSERT INTO ledgers (id, name, description, icon, colorKey, sortOrder)
        VALUES (?, ?, ?, ?, ?, ?)
        ON CONFLICT(id) DO UPDATE SET
            name = excluded.name,
            description = excluded.description,
            icon = excluded.icon,
            colorKey = excluded.colorKey,
            sortOrder = excluded.sortOrder;
        """
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            bindText(stmt, 1, l.id)
            bindText(stmt, 2, l.name)
            bindText(stmt, 3, l.desc)
            bindText(stmt, 4, l.icon)
            bindText(stmt, 5, l.colorKey)
            sqlite3_bind_int(stmt, 6, Int32(l.sortOrder))
            sqlite3_step(stmt)
        }
    }

    private func upsertAccountLocked(_ a: Account) {
        guard let db = db else { return }
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        let sql = """
        INSERT INTO accounts (id, name, subtitle, type, initialBalanceCents, sortOrder)
        VALUES (?, ?, ?, ?, ?, ?)
        ON CONFLICT(id) DO UPDATE SET
            name = excluded.name,
            subtitle = excluded.subtitle,
            type = excluded.type,
            initialBalanceCents = excluded.initialBalanceCents,
            sortOrder = excluded.sortOrder;
        """
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            bindText(stmt, 1, a.id)
            bindText(stmt, 2, a.name)
            bindText(stmt, 3, a.sub)
            bindText(stmt, 4, a.type.rawValue)
            sqlite3_bind_int64(stmt, 5, a.initialBalanceCents)
            sqlite3_bind_int(stmt, 6, Int32(a.sortOrder))
            sqlite3_step(stmt)
        }
    }

    private func insertCrossRefLocked(accountId: String, ledgerId: String) {
        guard let db = db else { return }
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        let sql = "INSERT OR IGNORE INTO account_ledger_cross_ref (accountId, ledgerId) VALUES (?, ?);"
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            bindText(stmt, 1, accountId)
            bindText(stmt, 2, ledgerId)
            sqlite3_step(stmt)
        }
    }

    private func upsertCategoryLocked(_ c: Category) {
        guard let db = db else { return }
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        let sql = """
        INSERT INTO categories (id, type, name, icon, colorKey, isCustom, isActive, sortOrder)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(id, type) DO UPDATE SET
            name = excluded.name,
            icon = excluded.icon,
            colorKey = excluded.colorKey,
            isCustom = excluded.isCustom,
            isActive = excluded.isActive,
            sortOrder = excluded.sortOrder;
        """
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            bindText(stmt, 1, c.id)
            bindText(stmt, 2, c.type.rawValue)
            bindText(stmt, 3, c.name)
            bindText(stmt, 4, c.icon)
            bindText(stmt, 5, c.colorKey)
            sqlite3_bind_int(stmt, 6, c.isCustom ? 1 : 0)
            sqlite3_bind_int(stmt, 7, c.isActive ? 1 : 0)
            sqlite3_bind_int(stmt, 8, Int32(c.sortOrder))
            sqlite3_step(stmt)
        }
    }

    private func upsertTransactionLocked(_ t: TransactionItem) {
        guard let db = db else { return }
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        let sql = """
        INSERT INTO transactions (id, ledgerId, type, categoryId, amountCents, note, date, time, accountId, createdAt)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(id) DO UPDATE SET
            ledgerId = excluded.ledgerId,
            type = excluded.type,
            categoryId = excluded.categoryId,
            amountCents = excluded.amountCents,
            note = excluded.note,
            date = excluded.date,
            time = excluded.time,
            accountId = excluded.accountId,
            createdAt = excluded.createdAt;
        """
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            bindText(stmt, 1, t.id)
            bindText(stmt, 2, t.ledgerId)
            bindText(stmt, 3, t.type.rawValue)
            bindText(stmt, 4, t.categoryId)
            sqlite3_bind_int64(stmt, 5, t.amountCents)
            bindText(stmt, 6, t.note)
            bindText(stmt, 7, t.date)
            bindText(stmt, 8, t.time)
            bindText(stmt, 9, t.accountId)
            sqlite3_bind_int64(stmt, 10, t.createdAt)
            sqlite3_step(stmt)
        }
    }

    // MARK: - Public Operations

    func saveTransaction(_ item: TransactionItem) {
        inTransaction {
            upsertTransactionLocked(item)
        }
    }

    func deleteTransaction(id: String) {
        inTransaction {
            guard let db = db else { return }
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            if sqlite3_prepare_v2(db, "DELETE FROM transactions WHERE id = ?;", -1, &stmt, nil) == SQLITE_OK {
                bindText(stmt, 1, id)
                sqlite3_step(stmt)
            }
        }
    }

    @discardableResult
    func toggleAccountLedger(accountId: String, ledgerId: String) -> Bool {
        var added = false
        inTransaction {
            guard let db = db else { return }
            var exists = false
            var checkStmt: OpaquePointer?
            if sqlite3_prepare_v2(
                db,
                "SELECT COUNT(*) FROM account_ledger_cross_ref WHERE accountId = ? AND ledgerId = ?;",
                -1,
                &checkStmt,
                nil
            ) == SQLITE_OK {
                bindText(checkStmt, 1, accountId)
                bindText(checkStmt, 2, ledgerId)
                if sqlite3_step(checkStmt) == SQLITE_ROW {
                    exists = sqlite3_column_int(checkStmt, 0) > 0
                }
            }
            sqlite3_finalize(checkStmt)

            if exists {
                var delStmt: OpaquePointer?
                if sqlite3_prepare_v2(
                    db,
                    "DELETE FROM account_ledger_cross_ref WHERE accountId = ? AND ledgerId = ?;",
                    -1,
                    &delStmt,
                    nil
                ) == SQLITE_OK {
                    bindText(delStmt, 1, accountId)
                    bindText(delStmt, 2, ledgerId)
                    sqlite3_step(delStmt)
                }
                sqlite3_finalize(delStmt)
                added = false
            } else {
                insertCrossRefLocked(accountId: accountId, ledgerId: ledgerId)
                added = true
            }
        }
        return added
    }

    func createAccount(_ account: Account) {
        inTransaction {
            upsertAccountLocked(account)
            for lid in account.sharedLedgerIds {
                insertCrossRefLocked(accountId: account.id, ledgerId: lid)
            }
        }
    }

    func createLedger(_ ledger: Ledger, boundAccountIds: [String]) {
        inTransaction {
            upsertLedgerLocked(ledger)
            for aid in boundAccountIds {
                insertCrossRefLocked(accountId: aid, ledgerId: ledger.id)
            }
        }
    }

    func upsertCategory(_ category: Category) {
        inTransaction {
            upsertCategoryLocked(category)
        }
    }

    func setCategoryActive(id: String, type: TxType, isActive: Bool) {
        inTransaction {
            guard let db = db else { return }
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            let sql = "UPDATE categories SET isActive = ? WHERE id = ? AND type = ?;"
            if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
                sqlite3_bind_int(stmt, 1, isActive ? 1 : 0)
                bindText(stmt, 2, id)
                bindText(stmt, 3, type.rawValue)
                sqlite3_step(stmt)
            }
        }
    }

    func replaceAllData(
        ledgers: [Ledger],
        accounts: [Account],
        categories: [Category],
        transactions: [TransactionItem]
    ) {
        inTransaction {
            exec("DELETE FROM transactions;")
            exec("DELETE FROM account_ledger_cross_ref;")
            exec("DELETE FROM accounts;")
            exec("DELETE FROM ledgers;")
            exec("DELETE FROM categories;")

            for l in ledgers { upsertLedgerLocked(l) }
            for a in accounts { upsertAccountLocked(a) }
            for a in accounts {
                for lid in a.sharedLedgerIds {
                    insertCrossRefLocked(accountId: a.id, ledgerId: lid)
                }
            }
            for c in categories { upsertCategoryLocked(c) }
            for t in transactions { upsertTransactionLocked(t) }
        }
    }

    func mergeBackupData(
        ledgers: [Ledger],
        accounts: [Account],
        categories: [Category],
        transactions: [TransactionItem]
    ) {
        inTransaction {
            for l in ledgers { upsertLedgerLocked(l) }
            for a in accounts { upsertAccountLocked(a) }
            for a in accounts {
                for lid in a.sharedLedgerIds {
                    insertCrossRefLocked(accountId: a.id, ledgerId: lid)
                }
            }
            for c in categories { upsertCategoryLocked(c) }
            for t in transactions { upsertTransactionLocked(t) }
        }
    }
}
