import Foundation

// MARK: - Backup DTOs (100% cross-compatible with Android v2 & legacy HTML prototype)

struct BackupScopeDto: Codable, Equatable {
    var mode: String = "all"
    var start: String? = nil
    var end: String? = nil
    var ledger: String = "全部账本"
    var account: String = "全部账户"

    init(
        mode: String = "all",
        start: String? = nil,
        end: String? = nil,
        ledger: String = "全部账本",
        account: String = "全部账户"
    ) {
        self.mode = mode
        self.start = start
        self.end = end
        self.ledger = ledger
        self.account = account
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        mode = try c.decodeIfPresent(String.self, forKey: .mode) ?? "all"
        start = try c.decodeIfPresent(String.self, forKey: .start)
        end = try c.decodeIfPresent(String.self, forKey: .end)
        ledger = try c.decodeIfPresent(String.self, forKey: .ledger) ?? "全部账本"
        account = try c.decodeIfPresent(String.self, forKey: .account) ?? "全部账户"
    }
}

struct BackupSummaryDto: Codable, Equatable {
    var expense: Double = 0.0
    var income: Double = 0.0
    var balance: Double = 0.0
    var count: Int = 0

    init(expense: Double = 0.0, income: Double = 0.0, balance: Double = 0.0, count: Int = 0) {
        self.expense = expense
        self.income = income
        self.balance = balance
        self.count = count
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        expense = try c.decodeIfPresent(Double.self, forKey: .expense) ?? 0.0
        income = try c.decodeIfPresent(Double.self, forKey: .income) ?? 0.0
        balance = try c.decodeIfPresent(Double.self, forKey: .balance) ?? 0.0
        count = try c.decodeIfPresent(Int.self, forKey: .count) ?? 0
    }
}

struct BackupLedgerDto: Codable, Equatable {
    var id: String
    var name: String
    var desc: String = ""
    var icon: String = "book"
    var colorKey: String? = nil
    var colorVar: String? = nil
    var sortOrder: Int = 0

    init(
        id: String,
        name: String,
        desc: String = "",
        icon: String = "book",
        colorKey: String? = nil,
        colorVar: String? = nil,
        sortOrder: Int = 0
    ) {
        self.id = id
        self.name = name
        self.desc = desc
        self.icon = icon
        self.colorKey = colorKey
        self.colorVar = colorVar
        self.sortOrder = sortOrder
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        desc = try c.decodeIfPresent(String.self, forKey: .desc) ?? ""
        icon = try c.decodeIfPresent(String.self, forKey: .icon) ?? "book"
        colorKey = try c.decodeIfPresent(String.self, forKey: .colorKey)
        colorVar = try c.decodeIfPresent(String.self, forKey: .colorVar)
        sortOrder = try c.decodeIfPresent(Int.self, forKey: .sortOrder) ?? 0
    }
}

struct BackupAccountDto: Codable, Equatable {
    var id: String
    var name: String
    var sub: String = ""
    var type: String = "debit"
    var initialBalance: Double = 0.0
    var currentBalance: Double? = nil
    var sharedLedgers: [String] = []
    var sortOrder: Int = 0

    init(
        id: String,
        name: String,
        sub: String = "",
        type: String = "debit",
        initialBalance: Double = 0.0,
        currentBalance: Double? = nil,
        sharedLedgers: [String] = [],
        sortOrder: Int = 0
    ) {
        self.id = id
        self.name = name
        self.sub = sub
        self.type = type
        self.initialBalance = initialBalance
        self.currentBalance = currentBalance
        self.sharedLedgers = sharedLedgers
        self.sortOrder = sortOrder
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        sub = try c.decodeIfPresent(String.self, forKey: .sub) ?? ""
        type = try c.decodeIfPresent(String.self, forKey: .type) ?? "debit"
        initialBalance = try c.decodeIfPresent(Double.self, forKey: .initialBalance) ?? 0.0
        currentBalance = try c.decodeIfPresent(Double.self, forKey: .currentBalance)
        sharedLedgers = try c.decodeIfPresent([String].self, forKey: .sharedLedgers) ?? []
        sortOrder = try c.decodeIfPresent(Int.self, forKey: .sortOrder) ?? 0
    }
}

struct BackupCategoryDto: Codable, Equatable {
    var id: String
    var type: String = "expense"
    var name: String
    var icon: String = "other"
    var colorKey: String? = nil
    var colorVar: String? = nil
    var isCustom: Bool = false
    var isActive: Bool = true
    var sortOrder: Int = 0

    init(
        id: String,
        type: String = "expense",
        name: String,
        icon: String = "other",
        colorKey: String? = nil,
        colorVar: String? = nil,
        isCustom: Bool = false,
        isActive: Bool = true,
        sortOrder: Int = 0
    ) {
        self.id = id
        self.type = type
        self.name = name
        self.icon = icon
        self.colorKey = colorKey
        self.colorVar = colorVar
        self.isCustom = isCustom
        self.isActive = isActive
        self.sortOrder = sortOrder
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        type = try c.decodeIfPresent(String.self, forKey: .type) ?? "expense"
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        icon = try c.decodeIfPresent(String.self, forKey: .icon) ?? "other"
        colorKey = try c.decodeIfPresent(String.self, forKey: .colorKey)
        colorVar = try c.decodeIfPresent(String.self, forKey: .colorVar)
        isCustom = try c.decodeIfPresent(Bool.self, forKey: .isCustom) ?? false
        isActive = try c.decodeIfPresent(Bool.self, forKey: .isActive) ?? true
        sortOrder = try c.decodeIfPresent(Int.self, forKey: .sortOrder) ?? 0
    }
}

struct BackupTransactionDto: Codable, Equatable {
    var id: String
    var ledgerId: String
    var type: String = "expense"
    var category: String
    var amount: Double
    var note: String = ""
    var date: String
    var time: String = "12:00"
    var account: String
    var createdAt: Int64 = 0

    init(
        id: String,
        ledgerId: String,
        type: String = "expense",
        category: String,
        amount: Double,
        note: String = "",
        date: String,
        time: String = "12:00",
        account: String,
        createdAt: Int64 = 0
    ) {
        self.id = id
        self.ledgerId = ledgerId
        self.type = type
        self.category = category
        self.amount = amount
        self.note = note
        self.date = date
        self.time = time
        self.account = account
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        ledgerId = try c.decodeIfPresent(String.self, forKey: .ledgerId) ?? ""
        type = try c.decodeIfPresent(String.self, forKey: .type) ?? "expense"
        category = try c.decodeIfPresent(String.self, forKey: .category) ?? "other"
        amount = try c.decodeIfPresent(Double.self, forKey: .amount) ?? 0.0
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
        date = try c.decodeIfPresent(String.self, forKey: .date) ?? ""
        time = try c.decodeIfPresent(String.self, forKey: .time) ?? "12:00"
        account = try c.decodeIfPresent(String.self, forKey: .account) ?? ""
        createdAt = try c.decodeIfPresent(Int64.self, forKey: .createdAt) ?? 0
    }
}

struct BackupPayloadDto: Codable, Equatable {
    var app: String = "甘节极简记账"
    var version: Int = 2
    var exportedAt: String = ""
    var scope: BackupScopeDto = BackupScopeDto()
    var summary: BackupSummaryDto = BackupSummaryDto()
    var categories: [BackupCategoryDto] = []
    var ledgers: [BackupLedgerDto] = []
    var accounts: [BackupAccountDto] = []
    var transactions: [BackupTransactionDto] = []

    init(
        app: String = "甘节极简记账",
        version: Int = 2,
        exportedAt: String = "",
        scope: BackupScopeDto = BackupScopeDto(),
        summary: BackupSummaryDto = BackupSummaryDto(),
        categories: [BackupCategoryDto] = [],
        ledgers: [BackupLedgerDto] = [],
        accounts: [BackupAccountDto] = [],
        transactions: [BackupTransactionDto] = []
    ) {
        self.app = app
        self.version = version
        self.exportedAt = exportedAt
        self.scope = scope
        self.summary = summary
        self.categories = categories
        self.ledgers = ledgers
        self.accounts = accounts
        self.transactions = transactions
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        app = try c.decodeIfPresent(String.self, forKey: .app) ?? "甘节极简记账"
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 2
        exportedAt = try c.decodeIfPresent(String.self, forKey: .exportedAt) ?? ""
        scope = try c.decodeIfPresent(BackupScopeDto.self, forKey: .scope) ?? BackupScopeDto()
        summary = try c.decodeIfPresent(BackupSummaryDto.self, forKey: .summary) ?? BackupSummaryDto()
        categories = try c.decodeIfPresent([BackupCategoryDto].self, forKey: .categories) ?? []
        ledgers = try c.decodeIfPresent([BackupLedgerDto].self, forKey: .ledgers) ?? []
        accounts = try c.decodeIfPresent([BackupAccountDto].self, forKey: .accounts) ?? []
        transactions = try c.decodeIfPresent([BackupTransactionDto].self, forKey: .transactions) ?? []
    }
}

// MARK: - Results & Errors

struct ExportPayload: Equatable {
    var filename: String
    var mime: String
    var content: String
    var previewLines: String
    var transactions: [TransactionItem]
    var summary: TxSummary
}

struct ParsedBackup: Equatable {
    var ledgers: [Ledger]
    var accounts: [Account]
    var categories: [Category]
    var transactions: [TransactionItem]
    var exportedAt: String
}

enum BackupParseError: LocalizedError {
    case emptyFile
    case missingLedgers
    case missingAccounts
    case invalidUtf8
    case decodeFailed(String)

    var errorDescription: String? {
        switch self {
        case .emptyFile: return "文件内容为空"
        case .missingLedgers: return "备份中未找到账本数据"
        case .missingAccounts: return "备份中未找到账户数据"
        case .invalidUtf8: return "文件编码无效"
        case .decodeFailed(let msg): return msg
        }
    }
}

// MARK: - ExportImportManager

enum ExportImportManager {
    private static func normalizeColorKey(_ colorKey: String?, _ colorVar: String?) -> String {
        let raw = (colorKey ?? colorVar ?? "c1")
        let stripped = raw.hasPrefix("--p-") ? String(raw.dropFirst(4)) : raw
        return stripped.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "c1" : stripped
    }

    private static func csvEscape(_ v: String) -> String {
        "\"\(v.replacingOccurrences(of: "\"", with: "\"\""))\""
    }

    static func buildExport(
        format: ExportFormat,
        scopeMode: String, // "range" | "all"
        start: String,
        end: String,
        ledgerFilterId: String,
        accountFilterId: String,
        includeSummaryRow: Bool,
        allLedgers: [Ledger],
        allAccounts: [Account],
        allCategories: [Category],
        allTransactions: [TransactionItem],
        computeBalance: (String) -> Int64
    ) -> ExportPayload {
        let filtered = allTransactions
            .filter { tx in
                let matchTime = scopeMode == "all" || (tx.date >= start && tx.date <= end)
                let matchLedger = ledgerFilterId == "all" || tx.ledgerId == ledgerFilterId
                let matchAcc = accountFilterId == "all" || tx.accountId == accountFilterId
                return matchTime && matchLedger && matchAcc
            }
            .sorted { "\($0.date) \($0.time)" > "\($1.date) \($1.time)" }

        var exp: Int64 = 0
        var inc: Int64 = 0
        for tx in filtered {
            if tx.type == .expense { exp += tx.amountCents } else { inc += tx.amountCents }
        }
        let stats = TxSummary(expenseCents: exp, incomeCents: inc, balanceCents: inc - exp, count: filtered.count)

        let ledMap = Dictionary(uniqueKeysWithValues: allLedgers.map { ($0.id, $0) })
        let accMap = Dictionary(uniqueKeysWithValues: allAccounts.map { ($0.id, $0) })
        let catMap = Dictionary(uniqueKeysWithValues: allCategories.map { ("\($0.type.rawValue):\($0.id)", $0) })

        func findCatName(_ type: TxType, _ id: String) -> String {
            catMap["\(type.rawValue):\(id)"]?.name ?? CategoryCatalog.findFallback(type: type, id: id).name
        }

        let ledLabel = ledgerFilterId == "all" ? "全部账本" : (ledMap[ledgerFilterId]?.name ?? "未知账本")
        let accLabel = accountFilterId == "all" ? "全部账户" : (accMap[accountFilterId]?.name ?? "未知账户")
        let spanTag = scopeMode == "all"
            ? "全量记录"
            : "\(start.replacingOccurrences(of: "-", with: ""))-\(end.replacingOccurrences(of: "-", with: ""))"

        switch format {
        case .csv:
            var rows: [String] = []
            rows.append(["日期", "时间", "账本", "类型", "分类", "金额", "支付账户", "备注"].map(csvEscape).joined(separator: ","))
            for t in filtered {
                let amountStr = (t.type == .income ? "+" : "-") + MoneyUtils.centsToDecimalString(t.amountCents)
                rows.append([
                    t.date,
                    t.time,
                    ledMap[t.ledgerId]?.name ?? t.ledgerId,
                    t.type.label,
                    findCatName(t.type, t.categoryId),
                    amountStr,
                    accMap[t.accountId]?.name ?? t.accountId,
                    t.note
                ].map(csvEscape).joined(separator: ","))
            }
            if includeSummaryRow {
                let balSign = stats.balanceCents >= 0 ? "+" : ""
                rows.append([
                    "汇总",
                    "",
                    ledLabel,
                    "共\(stats.count)笔",
                    "支出 -\(MoneyUtils.centsToDecimalString(stats.expenseCents))",
                    "收入 +\(MoneyUtils.centsToDecimalString(stats.incomeCents))",
                    accLabel,
                    "净结余 \(balSign)\(MoneyUtils.centsToDecimalString(stats.balanceCents))"
                ].map(csvEscape).joined(separator: ","))
            }
            let raw = rows.joined(separator: "\n")
            return ExportPayload(
                filename: "甘节账单_\(ledLabel)_\(spanTag).csv",
                mime: "text/csv",
                content: "\u{FEFF}\(raw)",
                previewLines: rows.prefix(4).joined(separator: "\n"),
                transactions: filtered,
                summary: stats
            )

        case .json:
            let isoFormatter = ISO8601DateFormatter()
            isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

            let dto = BackupPayloadDto(
                app: "甘节极简记账",
                version: 2,
                exportedAt: isoFormatter.string(from: Date()),
                scope: BackupScopeDto(
                    mode: scopeMode,
                    start: scopeMode == "all" ? nil : start,
                    end: scopeMode == "all" ? nil : end,
                    ledger: ledLabel,
                    account: accLabel
                ),
                summary: BackupSummaryDto(
                    expense: MoneyUtils.centsToDouble(stats.expenseCents),
                    income: MoneyUtils.centsToDouble(stats.incomeCents),
                    balance: MoneyUtils.centsToDouble(stats.balanceCents),
                    count: stats.count
                ),
                categories: allCategories.map { c in
                    BackupCategoryDto(
                        id: c.id,
                        type: c.type.rawValue,
                        name: c.name,
                        icon: c.icon,
                        colorKey: c.colorKey,
                        isCustom: c.isCustom,
                        isActive: c.isActive,
                        sortOrder: c.sortOrder
                    )
                },
                ledgers: allLedgers.map { l in
                    BackupLedgerDto(
                        id: l.id,
                        name: l.name,
                        desc: l.desc,
                        icon: l.icon,
                        colorKey: l.colorKey,
                        sortOrder: l.sortOrder
                    )
                },
                accounts: allAccounts.map { a in
                    BackupAccountDto(
                        id: a.id,
                        name: a.name,
                        sub: a.sub,
                        type: a.type.rawValue,
                        initialBalance: MoneyUtils.centsToDouble(a.initialBalanceCents),
                        currentBalance: MoneyUtils.centsToDouble(computeBalance(a.id)),
                        sharedLedgers: a.sharedLedgerIds,
                        sortOrder: a.sortOrder
                    )
                },
                transactions: filtered.map { t in
                    BackupTransactionDto(
                        id: t.id,
                        ledgerId: t.ledgerId,
                        type: t.type.rawValue,
                        category: t.categoryId,
                        amount: MoneyUtils.centsToDouble(t.amountCents),
                        note: t.note,
                        date: t.date,
                        time: t.time,
                        account: t.accountId,
                        createdAt: t.createdAt
                    )
                }
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted]
            let data = (try? encoder.encode(dto)) ?? Data("{}".utf8)
            let text = String(data: data, encoding: .utf8) ?? "{}"
            let lines = text.components(separatedBy: .newlines)
            return ExportPayload(
                filename: "甘节备份_\(ledLabel)_\(spanTag).json",
                mime: "application/json",
                content: text,
                previewLines: lines.prefix(7).joined(separator: "\n"),
                transactions: filtered,
                summary: stats
            )

        case .text:
            let rangeText = scopeMode == "all" ? "全部时间" : "\(start) ~ \(end)"
            var lines: [String] = [
                "【甘节账单汇总】\(rangeText)",
                "范围：\(ledLabel) · \(accLabel)（共 \(stats.count) 笔）",
                "支出：¥ \(MoneyUtils.centsToDecimalString(stats.expenseCents)) ｜ 收入：+¥ \(MoneyUtils.centsToDecimalString(stats.incomeCents))",
                "------------------------------"
            ]
            for t in filtered.prefix(20) {
                let sign = t.type == .income ? "+" : "-"
                let shortDate = t.date.count >= 10 ? String(t.date.dropFirst(5)) : t.date
                let lName = ledMap[t.ledgerId]?.name ?? t.ledgerId
                let cName = findCatName(t.type, t.categoryId)
                let aName = accMap[t.accountId]?.name ?? t.accountId
                lines.append("\(shortDate) [\(lName)] \(cName) \(sign)\(MoneyUtils.centsToDecimalString(t.amountCents)) · \(t.note)（\(aName)）")
            }
            if filtered.count > 20 {
                lines.append("... 其余 \(filtered.count - 20) 笔请使用 CSV 导出查看")
            }
            let text = lines.joined(separator: "\n")
            return ExportPayload(
                filename: "甘节摘要_\(ledLabel)_\(spanTag).txt",
                mime: "text/plain",
                content: text,
                previewLines: lines.prefix(6).joined(separator: "\n"),
                transactions: filtered,
                summary: stats
            )
        }
    }

    static func parseBackupJson(_ rawText: String) -> Result<ParsedBackup, Error> {
        var cleaned = rawText
        if cleaned.hasPrefix("\u{FEFF}") {
            cleaned.removeFirst()
        }
        cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            return .failure(BackupParseError.emptyFile)
        }
        guard let data = cleaned.data(using: .utf8) else {
            return .failure(BackupParseError.invalidUtf8)
        }

        do {
            let dto = try JSONDecoder().decode(BackupPayloadDto.self, from: data)
            guard !dto.ledgers.isEmpty else {
                return .failure(BackupParseError.missingLedgers)
            }
            guard !dto.accounts.isEmpty else {
                return .failure(BackupParseError.missingAccounts)
            }

            let ledgers: [Ledger] = dto.ledgers.enumerated().map { idx, l in
                let trimmedId = l.id.trimmingCharacters(in: .whitespacesAndNewlines)
                let trimmedName = l.name.trimmingCharacters(in: .whitespacesAndNewlines)
                let trimmedIcon = l.icon.trimmingCharacters(in: .whitespacesAndNewlines)
                return Ledger(
                    id: trimmedId.isEmpty ? "led-\(idx)" : l.id,
                    name: trimmedName.isEmpty ? "未命名账本" : l.name,
                    desc: l.desc,
                    icon: trimmedIcon.isEmpty ? "book" : l.icon,
                    colorKey: normalizeColorKey(l.colorKey, l.colorVar),
                    sortOrder: l.sortOrder != 0 ? l.sortOrder : idx
                )
            }
            let ledgerIds = Set(ledgers.map { $0.id })

            let accounts: [Account] = dto.accounts.enumerated().map { idx, a in
                let trimmedId = a.id.trimmingCharacters(in: .whitespacesAndNewlines)
                let trimmedName = a.name.trimmingCharacters(in: .whitespacesAndNewlines)
                var seenLed = Set<String>()
                let validShared = a.sharedLedgers.filter { ledgerIds.contains($0) && seenLed.insert($0).inserted }
                return Account(
                    id: trimmedId.isEmpty ? "acc-\(idx)" : a.id,
                    name: trimmedName.isEmpty ? "未命名账户" : a.name,
                    sub: a.sub,
                    type: AccountType.fromId(a.type),
                    initialBalanceCents: MoneyUtils.doubleToCents(a.initialBalance),
                    sharedLedgerIds: validShared,
                    sortOrder: a.sortOrder != 0 ? a.sortOrder : idx
                )
            }
            let accountIds = Set(accounts.map { $0.id })

            let categories: [Category]
            if !dto.categories.isEmpty {
                categories = dto.categories.enumerated().map { idx, c in
                    let trimmedId = c.id.trimmingCharacters(in: .whitespacesAndNewlines)
                    let trimmedName = c.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    let trimmedIcon = c.icon.trimmingCharacters(in: .whitespacesAndNewlines)
                    return Category(
                        id: trimmedId.isEmpty ? "cat-\(idx)" : c.id,
                        type: TxType.fromId(c.type),
                        name: trimmedName.isEmpty ? "其他" : c.name,
                        icon: trimmedIcon.isEmpty ? "other" : c.icon,
                        colorKey: normalizeColorKey(c.colorKey, c.colorVar),
                        isCustom: c.isCustom,
                        isActive: c.isActive,
                        sortOrder: c.sortOrder != 0 ? c.sortOrder : idx
                    )
                }
            } else {
                // Backwards compatibility with v2.0 HTML prototype exports (which omit categories)
                var base = CategoryCatalog.initialCategories()
                var seen = Set(base.map { "\($0.type.rawValue):\($0.id)" })
                for t in dto.transactions {
                    let txType = TxType.fromId(t.type)
                    let k = "\(txType.rawValue):\(t.category)"
                    if seen.insert(k).inserted {
                        var fb = CategoryCatalog.findFallback(type: txType, id: t.category)
                        fb.id = t.category
                        fb.isActive = true
                        fb.sortOrder = base.count
                        base.append(fb)
                    }
                }
                categories = base
            }

            let nowMs = Int64(Date().timeIntervalSince1970 * 1000.0)
            var transactions: [TransactionItem] = []
            for (idx, t) in dto.transactions.enumerated() {
                guard ledgerIds.contains(t.ledgerId), accountIds.contains(t.account) else { continue }
                let cents = max(0, MoneyUtils.doubleToCents(t.amount))
                guard cents > 0 else { continue }
                let trimmedId = t.id.trimmingCharacters(in: .whitespacesAndNewlines)
                let trimmedCat = t.category.trimmingCharacters(in: .whitespacesAndNewlines)
                let trimmedTime = t.time.trimmingCharacters(in: .whitespacesAndNewlines)
                transactions.append(
                    TransactionItem(
                        id: trimmedId.isEmpty ? "tx-imp-\(idx)-\(nowMs)" : t.id,
                        ledgerId: t.ledgerId,
                        type: TxType.fromId(t.type),
                        categoryId: trimmedCat.isEmpty ? "other" : t.category,
                        amountCents: cents,
                        note: t.note,
                        date: t.date,
                        time: trimmedTime.isEmpty ? "12:00" : t.time,
                        accountId: t.account,
                        createdAt: t.createdAt > 0 ? t.createdAt : nowMs - Int64(idx) * 100
                    )
                )
            }

            return .success(
                ParsedBackup(
                    ledgers: ledgers,
                    accounts: accounts,
                    categories: categories,
                    transactions: transactions,
                    exportedAt: dto.exportedAt
                )
            )
        } catch {
            return .failure(BackupParseError.decodeFailed(error.localizedDescription))
        }
    }
}
