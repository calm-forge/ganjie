import XCTest
@testable import Ganjie

final class GanjieLogicTests: XCTestCase {

    // MARK: - Mirrors Android GanjieLogicTest

    func testEvalExpressionHandlesExactDecimals() {
        XCTAssertEqual(28000, MoneyUtils.evalExpressionToCents("185+95"))
        XCTAssertEqual(30, MoneyUtils.evalExpressionToCents("0.1+0.2"))
        XCTAssertEqual(12345, MoneyUtils.evalExpressionToCents("200-76.55"))
        XCTAssertEqual(0, MoneyUtils.evalExpressionToCents("10-50"))
        XCTAssertTrue(MoneyUtils.hasOperator("185+95"))
        XCTAssertFalse(MoneyUtils.hasOperator("185"))
        XCTAssertEqual("¥ 6,428.50", MoneyUtils.format(642850))
        XCTAssertEqual("+¥ 100.00", MoneyUtils.format(10000, showSign: true))
        XCTAssertEqual("••••", MoneyUtils.format(10000, hidden: true))
        XCTAssertEqual("185", MoneyUtils.formatExprClean(18500))
        XCTAssertEqual("18.5", MoneyUtils.formatExprClean(1850))
        XCTAssertEqual("18.05", MoneyUtils.formatExprClean(1805))
    }

    func testJsonExportAndImportRoundTrip() throws {
        let ledgers = SeedData.demoLedgers()
        let accounts = SeedData.demoAccounts()
        let categories = CategoryCatalog.initialCategories()
        let txs = SeedData.demoTransactions()

        let payload = ExportImportManager.buildExport(
            format: .json,
            scopeMode: "all",
            start: "2026-01-01",
            end: "2026-12-31",
            ledgerFilterId: "all",
            accountFilterId: "all",
            includeSummaryRow: true,
            allLedgers: ledgers,
            allAccounts: accounts,
            allCategories: categories,
            allTransactions: txs,
            computeBalance: { id in
                accounts.first(where: { $0.id == id })?.initialBalanceCents ?? 0
            }
        )

        let parsed = try ExportImportManager.parseBackupJson(payload.content).get()
        XCTAssertEqual(ledgers.count, parsed.ledgers.count)
        XCTAssertEqual(accounts.count, parsed.accounts.count)
        XCTAssertEqual(categories.count, parsed.categories.count)
        XCTAssertEqual(txs.count, parsed.transactions.count)
        XCTAssertEqual(
            txs.reduce(Int64(0)) { $0 + $1.amountCents },
            parsed.transactions.reduce(Int64(0)) { $0 + $1.amountCents }
        )
    }

    func testCsvExportHasBomAndChineseHeaders() {
        let ledgers = SeedData.demoLedgers()
        let accounts = SeedData.demoAccounts()
        let categories = CategoryCatalog.initialCategories()
        let txs = Array(SeedData.demoTransactions().prefix(2))

        let payload = ExportImportManager.buildExport(
            format: .csv,
            scopeMode: "all",
            start: "2026-12-01",
            end: "2026-12-31",
            ledgerFilterId: "all",
            accountFilterId: "all",
            includeSummaryRow: true,
            allLedgers: ledgers,
            allAccounts: accounts,
            allCategories: categories,
            allTransactions: txs,
            computeBalance: { _ in 0 }
        )

        XCTAssertTrue(payload.content.hasPrefix("\u{FEFF}"))
        XCTAssertTrue(payload.content.contains("\"日期\",\"时间\",\"账本\",\"类型\",\"分类\",\"金额\",\"支付账户\",\"备注\""))
        XCTAssertEqual(2, payload.summary.count)
        XCTAssertEqual(2, txs.filter { $0.type == .expense }.count)
    }

    func testImportsLegacyPrototypeJsonWithoutCategories() throws {
        let legacyJson = """
        {
          "app": "甘节极简记账",
          "ledgers": [{"id": "daily", "name": "日常账本", "desc": "个人", "icon": "book", "colorVar": "--p-c1"}],
          "accounts": [{"id": "wechat", "name": "微信零钱", "sub": "高频", "type": "wallet", "initialBalance": 100.5, "sharedLedgers": ["daily"]}],
          "transactions": [{"id": "t1", "ledgerId": "daily", "type": "expense", "category": "pet", "amount": 68.4, "note": "猫粮", "date": "2026-12-16", "time": "10:00", "account": "wechat"}]
        }
        """

        let parsed = try ExportImportManager.parseBackupJson(legacyJson).get()
        XCTAssertEqual(1, parsed.ledgers.count)
        XCTAssertEqual("c1", parsed.ledgers.first?.colorKey)
        XCTAssertEqual(10050, parsed.accounts.first?.initialBalanceCents)
        XCTAssertEqual(6840, parsed.transactions.first?.amountCents)
        XCTAssertTrue(parsed.categories.contains(where: { $0.id == "pet" && $0.name == "宠物" }))
    }

    // MARK: - SQLite Repository & Store Tests

    func testInMemoryDatabaseSeedAndMergePreservesExistingTransactions() throws {
        let db = GanjieDatabase(path: ":memory:")
        let suiteName = "com.ganjie.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let prefs = PreferencesManager(defaults: defaults)
        let repo = GanjieRepository(db: db, prefs: prefs)
        repo.ensureSeeded()

        let initialCount = repo.snapshot.value.transactions.count
        XCTAssertEqual(SeedData.demoTransactions().count, initialCount)

        // Merge a single new transaction referencing existing ledger & account must NOT cascade-delete old txs
        let mergeJson = """
        {
          "app": "甘节极简记账",
          "version": 2,
          "ledgers": [{"id": "daily", "name": "日常账本", "desc": "个人每日收支流水", "icon": "book", "colorKey": "c1"}],
          "accounts": [{"id": "wechat", "name": "微信零钱", "sub": "日常高频", "type": "wallet", "initialBalance": 5480.0, "sharedLedgers": ["daily"]}],
          "transactions": [{"id": "tx-new-merge", "ledgerId": "daily", "type": "expense", "category": "food", "amount": 25.0, "note": "加餐", "date": "2026-12-20", "time": "13:00", "account": "wechat"}]
        }
        """
        let parsed = try ExportImportManager.parseBackupJson(mergeJson).get()
        repo.importBackup(parsed, replaceAll: false)

        XCTAssertEqual(initialCount + 1, repo.snapshot.value.transactions.count)
        XCTAssertTrue(repo.snapshot.value.transactions.contains(where: { $0.id == "tx-new-merge" }))
    }

    @MainActor
    func testStoreKeypadEvaluationAndTransactionLifecycle() {
        let db = GanjieDatabase(path: ":memory:")
        let suiteName = "com.ganjie.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let repo = GanjieRepository(db: db, prefs: PreferencesManager(defaults: defaults))
        let store = GanjieStore(repository: repo)

        let beforeCount = store.state.transactions.count
        store.openAddTx(editingTx: nil)
        store.handleKeypad("1")
        store.handleKeypad("2")
        store.handleKeypad("+")
        store.handleKeypad("8")
        store.handleKeypad(".")
        store.handleKeypad("5")
        XCTAssertEqual("12+8.5", store.state.addTxForm.expr)

        // First submit evaluates expression
        store.handleKeypad("submit")
        XCTAssertEqual("20.5", store.state.addTxForm.expr)
        XCTAssertEqual(beforeCount, store.state.transactions.count)

        // Second submit saves transaction
        store.handleKeypad("submit")
        XCTAssertEqual(beforeCount + 1, store.state.transactions.count)
        XCTAssertNil(store.state.activeSheet)
    }

    func testDateUtilsCalculations() {
        XCTAssertEqual("2026-11", DateUtils.shiftYm("2026-12", delta: -1))
        XCTAssertEqual("2027-01", DateUtils.shiftYm("2026-12", delta: 1))
        XCTAssertEqual("2026年12月", DateUtils.formatMonthLabel("2026-12"))
        XCTAssertEqual(16, DateUtils.countDaysInclusive("2026-12-01", "2026-12-16"))
        XCTAssertEqual(1, DateUtils.countDaysInclusive("2026-12-16", "2026-12-10"))
    }
}
