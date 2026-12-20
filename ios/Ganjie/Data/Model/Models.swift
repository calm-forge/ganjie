import Foundation

// MARK: - Enums

enum AppThemeMode: String, CaseIterable, Identifiable, Codable {
    case paper = "paper"
    case pure = "pure"
    case dark = "dark"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .paper: return "素笺"
        case .pure: return "留白"
        case .dark: return "墨韵"
        }
    }

    var subtitle: String {
        switch self {
        case .paper: return "素笺暖白 · 纸感东方极简"
        case .pure: return "留白纯简 · 瑞士极简风格"
        case .dark: return "墨韵暗夜 · 哑光低眩光暗色"
        }
    }

    static func fromId(_ id: String?) -> AppThemeMode {
        guard let id = id else { return .paper }
        return AppThemeMode(rawValue: id) ?? .paper
    }
}

enum MainTab: String, CaseIterable, Identifiable {
    case ledger = "ledger"
    case summary = "summary"
    case accounts = "accounts"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .ledger: return "明细"
        case .summary: return "汇总"
        case .accounts: return "账户"
        }
    }
}

enum LedgerPeriodMode: String, CaseIterable {
    case month = "month"
    case year = "year"
}

enum TxType: String, CaseIterable, Identifiable, Codable {
    case expense = "expense"
    case income = "income"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .expense: return "支出"
        case .income: return "收入"
        }
    }

    static func fromId(_ id: String) -> TxType {
        id == "income" ? .income : .expense
    }
}

enum AccountType: String, CaseIterable, Identifiable, Codable {
    case debit = "debit"
    case wallet = "wallet"
    case credit = "credit"
    case cash = "cash"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .debit: return "储蓄卡"
        case .wallet: return "电子钱包"
        case .credit: return "信用账户"
        case .cash: return "现金"
        }
    }

    var icon: String {
        switch self {
        case .debit: return "card"
        case .wallet: return "wallet"
        case .credit: return "card"
        case .cash: return "salary"
        }
    }

    var isCredit: Bool {
        self == .credit
    }

    var colorKey: String {
        switch self {
        case .debit: return "c1"
        case .wallet: return "c3"
        case .credit: return "c4"
        case .cash: return "c5"
        }
    }

    static func fromId(_ id: String) -> AccountType {
        AccountType(rawValue: id) ?? .debit
    }
}

enum SummaryDim: String, CaseIterable, Identifiable {
    case category = "category"
    case account = "account"
    case ledger = "ledger"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .category: return "按分类"
        case .account: return "按账户"
        case .ledger: return "按账本"
        }
    }
}

enum LedgerFilterType: String, CaseIterable, Identifiable {
    case all = "all"
    case expense = "expense"
    case income = "income"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: return "全部"
        case .expense: return "仅支出"
        case .income: return "仅收入"
        }
    }
}

enum RangePresetId: String, CaseIterable, Identifiable {
    case thisMonth = "thisMonth"
    case lastMonth = "lastMonth"
    case thisYear = "thisYear"
    case custom = "custom"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .thisMonth: return "本月"
        case .lastMonth: return "上月"
        case .thisYear: return "本年"
        case .custom: return "自选日期"
        }
    }
}

enum ExportFormat: String, CaseIterable, Identifiable {
    case csv = "csv"
    case json = "json"
    case text = "text"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .csv: return "CSV 表格"
        case .json: return "JSON 备份"
        case .text: return "文本摘要"
        }
    }

    var subtitle: String {
        switch self {
        case .csv: return "Excel / WPS 直开"
        case .json: return "含账本与共享关系"
        case .text: return "快捷粘贴分享"
        }
    }

    var ext: String {
        switch self {
        case .csv: return "csv"
        case .json: return "json"
        case .text: return "txt"
        }
    }

    var mime: String {
        switch self {
        case .csv: return "text/csv"
        case .json: return "application/json"
        case .text: return "text/plain"
        }
    }

    var uppercaseName: String {
        rawValue.uppercased()
    }
}

// MARK: - Domain Structs

struct Ledger: Identifiable, Equatable, Hashable {
    var id: String
    var name: String
    var desc: String
    var icon: String
    var colorKey: String
    var sortOrder: Int = 0
}

struct Account: Identifiable, Equatable, Hashable {
    var id: String
    var name: String
    var sub: String
    var type: AccountType
    var initialBalanceCents: Int64
    var sharedLedgerIds: [String]
    var sortOrder: Int = 0
}

struct Category: Identifiable, Equatable, Hashable {
    var id: String
    var type: TxType
    var name: String
    var icon: String
    var colorKey: String
    var isCustom: Bool = false
    var isActive: Bool = true
    var sortOrder: Int = 0

    var compositeKey: String { "\(type.rawValue):\(id)" }
}

struct TransactionItem: Identifiable, Equatable, Hashable {
    var id: String
    var ledgerId: String
    var type: TxType
    var categoryId: String
    var amountCents: Int64
    var note: String
    var date: String // YYYY-MM-DD
    var time: String // HH:mm
    var accountId: String
    var createdAt: Int64 = 0
}

struct TxSummary: Equatable {
    var expenseCents: Int64
    var incomeCents: Int64
    var balanceCents: Int64
    var count: Int
}

struct NetWorthStats: Equatable {
    var assetsCents: Int64
    var liabilitiesCents: Int64
    var netCents: Int64
}

struct CategoryLibraryGroup: Identifiable, Equatable {
    var id: String { groupName }
    var groupName: String
    var items: [Category]
}

struct RangePreset: Identifiable, Equatable {
    var id: RangePresetId
    var label: String
    var start: String
    var end: String
}

// MARK: - MoneyUtils

enum MoneyUtils {
    private static let posixLocale = Locale(identifier: "en_US_POSIX")

    static func centsToParts(_ cents: Int64) -> (String, String) {
        let magnitude: UInt64 = cents == Int64.min ? UInt64(Int64.max) + 1 : UInt64(abs(cents))
        let intVal = magnitude / 100
        let decVal = magnitude % 100
        let rawInt = String(intVal)
        var intStr = ""
        for (idx, ch) in rawInt.reversed().enumerated() {
            if idx > 0 && idx % 3 == 0 {
                intStr.append(",")
            }
            intStr.append(ch)
        }
        intStr = String(intStr.reversed())
        let decStr = decVal < 10 ? "0\(decVal)" : "\(decVal)"
        return (intStr, decStr)
    }

    static func format(
        _ cents: Int64,
        hidden: Bool = false,
        showSign: Bool = false,
        showSymbol: Bool = true
    ) -> String {
        if hidden { return "••••" }
        let (intPart, decPart) = centsToParts(cents)
        let prefix: String
        if showSign {
            prefix = cents >= 0 ? "+" : "-"
        } else if cents < 0 {
            prefix = "-"
        } else {
            prefix = ""
        }
        let sym = showSymbol ? "¥ " : ""
        return "\(prefix)\(sym)\(intPart).\(decPart)"
    }

    static func centsToDecimalString(_ cents: Int64) -> String {
        let sign = cents < 0 ? "-" : ""
        let magnitude: UInt64 = cents == Int64.min ? UInt64(Int64.max) + 1 : UInt64(abs(cents))
        let intVal = magnitude / 100
        let decVal = magnitude % 100
        let decStr = decVal < 10 ? "0\(decVal)" : "\(decVal)"
        return "\(sign)\(intVal).\(decStr)"
    }

    static func centsToDouble(_ cents: Int64) -> Double {
        Double(cents) / 100.0
    }

    private static func decimalToCents(_ decimal: Decimal) -> Int64 {
        var scaled = decimal * Decimal(100)
        var rounded = Decimal()
        NSDecimalRound(&rounded, &scaled, 0, .plain)
        return NSDecimalNumber(decimal: rounded).int64Value
    }

    static func doubleToCents(_ value: Double) -> Int64 {
        guard value.isFinite else { return 0 }
        if let dec = Decimal(string: String(value), locale: posixLocale) {
            return decimalToCents(dec)
        }
        return Int64((value * 100.0).rounded(.toNearestOrAwayFromZero))
    }

    static func stringToCents(_ raw: String) -> Int64? {
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: "")
        if cleaned.isEmpty { return 0 }
        // Validate standard decimal format (+/- digits and optional single dot)
        let pattern = #"^[+-]?(\d+(\.\d*)?|\.\d+)$"#
        guard cleaned.range(of: pattern, options: .regularExpression) != nil,
              let dec = Decimal(string: cleaned, locale: posixLocale) else {
            return nil
        }
        return decimalToCents(dec)
    }

    static func hasOperator(_ expr: String) -> Bool {
        guard expr.count > 1 else { return false }
        let tail = expr.dropFirst()
        return tail.contains("+") || tail.contains("-")
    }

    static func evalExpressionToCents(_ expr: String) -> Int64 {
        let allowed = CharacterSet(charactersIn: "0123456789.+-")
        let cleaned = String(expr.unicodeScalars.filter { allowed.contains($0) })
        if cleaned.isEmpty { return 0 }

        guard let regex = try? NSRegularExpression(pattern: #"[+-]?[\d.]+"#) else { return 0 }
        let nsRange = NSRange(cleaned.startIndex..<cleaned.endIndex, in: cleaned)
        var total = Decimal.zero

        for match in regex.matches(in: cleaned, range: nsRange) {
            guard let range = Range(match.range, in: cleaned) else { continue }
            let token = String(cleaned[range])
            if token == "." || token == "+" || token == "-" || token == "+." || token == "-." {
                continue
            }
            if let num = Decimal(string: token, locale: posixLocale), !num.isNaN {
                total += num
            }
        }
        let cents = decimalToCents(total)
        return max(0, cents)
    }

    static func formatExprClean(_ cents: Int64) -> String {
        if cents <= 0 { return "" }
        let intVal = cents / 100
        let decVal = cents % 100
        if decVal == 0 {
            return "\(intVal)"
        } else if decVal % 10 == 0 {
            return "\(intVal).\(decVal / 10)"
        } else {
            let decStr = decVal < 10 ? "0\(decVal)" : "\(decVal)"
            return "\(intVal).\(decStr)"
        }
    }
}

// MARK: - DateUtils

struct YearMonthValue: Equatable, Hashable {
    var year: Int
    var month: Int // 1...12

    var stringValue: String {
        String(format: "%04d-%02d", year, month)
    }

    func addingMonths(_ delta: Int) -> YearMonthValue {
        let totalMonths = year * 12 + (month - 1) + delta
        let newYear = totalMonths >= 0 ? (totalMonths / 12) : ((totalMonths - 11) / 12)
        var newMonth = (totalMonths % 12) + 1
        if newMonth <= 0 { newMonth += 12 }
        return YearMonthValue(year: newYear, month: newMonth)
    }

    func lengthOfMonth() -> Int {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = 1
        let cal = DateUtils.calendar
        guard let date = cal.date(from: comps),
              let range = cal.range(of: .day, in: .month, for: date) else {
            return 30
        }
        return range.count
    }

    func date(day: Int) -> Date {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = day
        return DateUtils.calendar.date(from: comps) ?? Date()
    }

    func isAfter(_ other: YearMonthValue) -> Bool {
        if year != other.year { return year > other.year }
        return month > other.month
    }
}

enum DateUtils {
    static let calendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.locale = Locale(identifier: "en_US_POSIX")
        cal.timeZone = TimeZone.current
        return cal
    }()

    private static func makeFormatter(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.calendar = calendar
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone.current
        f.dateFormat = format
        return f
    }

    static func formatDate(_ date: Date) -> String {
        makeFormatter("yyyy-MM-dd").string(from: date)
    }

    static func todayStr(now: Date = Date()) -> String {
        formatDate(now)
    }

    static func currentYearMonth(now: Date = Date()) -> String {
        makeFormatter("yyyy-MM").string(from: now)
    }

    static func currentTimeStr(now: Date = Date()) -> String {
        makeFormatter("HH:mm").string(from: now)
    }

    static func parseDate(_ dateStr: String, fallback: Date = Date()) -> Date {
        let parts = dateStr.split(separator: "-")
        if parts.count == 3,
           let y = Int(parts[0]),
           let m = Int(parts[1]),
           let d = Int(parts[2]) {
            var comps = DateComponents()
            comps.year = y
            comps.month = m
            comps.day = d
            if let date = calendar.date(from: comps) {
                return calendar.startOfDay(for: date)
            }
        }
        return calendar.startOfDay(for: fallback)
    }

    static func parseYm(_ ymStr: String, fallback: Date = Date()) -> YearMonthValue {
        let parts = ymStr.split(separator: "-")
        if parts.count >= 2,
           let y = Int(parts[0]),
           let m = Int(parts[1]),
           (1...12).contains(m) {
            return YearMonthValue(year: y, month: m)
        }
        let comps = calendar.dateComponents([.year, .month], from: fallback)
        return YearMonthValue(year: comps.year ?? 2026, month: comps.month ?? 12)
    }

    static func shiftYm(_ ymStr: String, delta: Int) -> String {
        parseYm(ymStr).addingMonths(delta).stringValue
    }

    static func formatMonthLabel(_ ymStr: String) -> String {
        let ym = parseYm(ymStr)
        return "\(ym.year)年\(ym.month)月"
    }

    static func formatShortDate(_ dateStr: String) -> String {
        let d = parseDate(dateStr)
        let comps = calendar.dateComponents([.month, .day], from: d)
        return "\(comps.month ?? 1)/\(comps.day ?? 1)"
    }

    static func formatDateChip(_ dateStr: String, today: Date = Date()) -> String {
        let d = parseDate(dateStr)
        let t = calendar.startOfDay(for: today)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: t) ?? t
        let twoDaysAgo = calendar.date(byAdding: .day, value: -2, to: t) ?? t

        let dc = calendar.dateComponents([.year, .month, .day], from: d)
        let tc = calendar.dateComponents([.year], from: t)
        let y = dc.year ?? 2026
        let m = dc.month ?? 1
        let day = dc.day ?? 1

        if calendar.isDate(d, inSameDayAs: t) {
            return "今天 \(m)/\(day)"
        } else if calendar.isDate(d, inSameDayAs: yesterday) {
            return "昨天 \(m)/\(day)"
        } else if calendar.isDate(d, inSameDayAs: twoDaysAgo) {
            return "前天 \(m)/\(day)"
        } else if y == tc.year {
            return "\(m)月\(day)日"
        } else {
            return "\(y)/\(m)/\(day)"
        }
    }

    static func formatDateHeading(_ dateStr: String, today: Date = Date()) -> String {
        let d = parseDate(dateStr)
        let t = calendar.startOfDay(for: today)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: t) ?? t

        let comps = calendar.dateComponents([.month, .day, .weekday], from: d)
        let m = comps.month ?? 1
        let day = comps.day ?? 1
        let weekday: String
        switch comps.weekday {
        case 2: weekday = "周一"
        case 3: weekday = "周二"
        case 4: weekday = "周三"
        case 5: weekday = "周四"
        case 6: weekday = "周五"
        case 7: weekday = "周六"
        default: weekday = "周日"
        }

        if calendar.isDate(d, inSameDayAs: t) {
            return "今天 · \(m)月\(day)日 \(weekday)"
        } else if calendar.isDate(d, inSameDayAs: yesterday) {
            return "昨天 · \(m)月\(day)日 \(weekday)"
        } else {
            return "\(m)月\(day)日 \(weekday)"
        }
    }

    static func countDaysInclusive(_ startStr: String, _ endStr: String) -> Int {
        let s = parseDate(startStr)
        let e = parseDate(endStr)
        let diff = calendar.dateComponents([.day], from: s, to: e).day ?? 0
        return max(1, diff + 1)
    }

    static func addDays(_ dateStr: String, _ days: Int) -> String {
        let d = parseDate(dateStr)
        let next = calendar.date(byAdding: .day, value: days, to: d) ?? d
        return formatDate(next)
    }

    static func firstWeekdaySunZero(of ym: YearMonthValue) -> Int {
        let first = ym.date(day: 1)
        let wd = calendar.component(.weekday, from: first) // Sun=1 ... Sat=7
        return (wd - 1 + 7) % 7
    }

    static func buildPresets(today: Date = Date()) -> [RangePreset] {
        let t = calendar.startOfDay(for: today)
        let comps = calendar.dateComponents([.year, .month], from: t)
        let year = comps.year ?? 2026
        let month = comps.month ?? 12

        let curYm = YearMonthValue(year: year, month: month)
        let lastYm = curYm.addingMonths(-1)
        let thisMonthStart = curYm.date(day: 1)
        let lastMonthStart = lastYm.date(day: 1)
        let lastMonthEnd = lastYm.date(day: lastYm.lengthOfMonth())
        let yearStart = YearMonthValue(year: year, month: 1).date(day: 1)

        return [
            RangePreset(
                id: .thisMonth,
                label: "本月",
                start: formatDate(thisMonthStart),
                end: formatDate(t)
            ),
            RangePreset(
                id: .lastMonth,
                label: "上月",
                start: formatDate(lastMonthStart),
                end: formatDate(lastMonthEnd)
            ),
            RangePreset(
                id: .thisYear,
                label: "本年",
                start: formatDate(yearStart),
                end: formatDate(t)
            )
        ]
    }
}

// MARK: - CategoryCatalog

enum CategoryCatalog {
    static let customIconPool: [String] = [
        "food", "coffee", "snacks", "groceries", "transport", "shopping",
        "daily", "home", "utilities", "fun", "health", "study",
        "sports", "pet", "digital", "sub", "social", "gift"
    ]

    static let customColorPool: [String] = ["c1", "c2", "c3", "c4", "c5", "c6"]

    static let ledgerIconPool: [String] = ["book", "home", "travel", "shopping", "daily", "invest"]

    static func initialCategories() -> [Category] {
        [
            // Expense (7 default minimalist)
            Category(id: "food", type: .expense, name: "餐饮", icon: "food", colorKey: "c1", sortOrder: 0),
            Category(id: "coffee", type: .expense, name: "茶咖", icon: "coffee", colorKey: "c2", sortOrder: 1),
            Category(id: "transport", type: .expense, name: "交通", icon: "transport", colorKey: "c3", sortOrder: 2),
            Category(id: "shopping", type: .expense, name: "购物", icon: "shopping", colorKey: "c5", sortOrder: 3),
            Category(id: "daily", type: .expense, name: "日用", icon: "daily", colorKey: "c6", sortOrder: 4),
            Category(id: "home", type: .expense, name: "居住", icon: "home", colorKey: "c4", sortOrder: 5),
            Category(id: "travel", type: .expense, name: "旅行", icon: "travel", colorKey: "c3", sortOrder: 6),
            // Income (3 default minimalist)
            Category(id: "salary", type: .income, name: "薪资", icon: "salary", colorKey: "c1", sortOrder: 0),
            Category(id: "side", type: .income, name: "兼职", icon: "side", colorKey: "c3", sortOrder: 1),
            Category(id: "invest", type: .income, name: "理财", icon: "invest", colorKey: "c2", sortOrder: 2)
        ]
    }

    static func libraryFor(_ type: TxType) -> [CategoryLibraryGroup] {
        switch type {
        case .expense:
            return [
                CategoryLibraryGroup(
                    groupName: "饮食加餐",
                    items: [
                        Category(id: "snacks", type: .expense, name: "零食", icon: "snacks", colorKey: "c5"),
                        Category(id: "groceries", type: .expense, name: "生鲜", icon: "groceries", colorKey: "c1"),
                        Category(id: "takeout", type: .expense, name: "外卖", icon: "takeout", colorKey: "c2")
                    ]
                ),
                CategoryLibraryGroup(
                    groupName: "居家生活",
                    items: [
                        Category(id: "utilities", type: .expense, name: "水电", icon: "utilities", colorKey: "c3"),
                        Category(id: "phone", type: .expense, name: "通讯", icon: "phone", colorKey: "c6"),
                        Category(id: "health", type: .expense, name: "医疗", icon: "health", colorKey: "c4"),
                        Category(id: "beauty", type: .expense, name: "美容", icon: "beauty", colorKey: "c4"),
                        Category(id: "pet", type: .expense, name: "宠物", icon: "pet", colorKey: "c5"),
                        Category(id: "repair", type: .expense, name: "维修", icon: "repair", colorKey: "c6")
                    ]
                ),
                CategoryLibraryGroup(
                    groupName: "兴趣与成长",
                    items: [
                        Category(id: "fun", type: .expense, name: "娱乐", icon: "fun", colorKey: "c2"),
                        Category(id: "study", type: .expense, name: "学习", icon: "study", colorKey: "c1"),
                        Category(id: "sports", type: .expense, name: "运动", icon: "sports", colorKey: "c1"),
                        Category(id: "digital", type: .expense, name: "数码", icon: "digital", colorKey: "c6"),
                        Category(id: "sub", type: .expense, name: "订阅", icon: "sub", colorKey: "c3"),
                        Category(id: "social", type: .expense, name: "人情", icon: "social", colorKey: "c2"),
                        Category(id: "other", type: .expense, name: "其他", icon: "other", colorKey: "c6")
                    ]
                ),
                CategoryLibraryGroup(
                    groupName: "基础常用（默认已启用）",
                    items: [
                        Category(id: "food", type: .expense, name: "餐饮", icon: "food", colorKey: "c1"),
                        Category(id: "coffee", type: .expense, name: "茶咖", icon: "coffee", colorKey: "c2"),
                        Category(id: "transport", type: .expense, name: "交通", icon: "transport", colorKey: "c3"),
                        Category(id: "shopping", type: .expense, name: "购物", icon: "shopping", colorKey: "c5"),
                        Category(id: "daily", type: .expense, name: "日用", icon: "daily", colorKey: "c6"),
                        Category(id: "home", type: .expense, name: "居住", icon: "home", colorKey: "c4"),
                        Category(id: "travel", type: .expense, name: "旅行", icon: "travel", colorKey: "c3")
                    ]
                )
            ]

        case .income:
            return [
                CategoryLibraryGroup(
                    groupName: "更多常见入账",
                    items: [
                        Category(id: "bonus", type: .income, name: "奖金", icon: "beauty", colorKey: "c2"),
                        Category(id: "reimburse", type: .income, name: "报销", icon: "reimburse", colorKey: "c3"),
                        Category(id: "refund", type: .income, name: "退款", icon: "refund", colorKey: "c6"),
                        Category(id: "gift", type: .income, name: "红包", icon: "gift", colorKey: "c4"),
                        Category(id: "rent", type: .income, name: "租金", icon: "home", colorKey: "c1"),
                        Category(id: "otherIn", type: .income, name: "其他", icon: "other", colorKey: "c6")
                    ]
                ),
                CategoryLibraryGroup(
                    groupName: "基础常用（默认已启用）",
                    items: [
                        Category(id: "salary", type: .income, name: "薪资", icon: "salary", colorKey: "c1"),
                        Category(id: "side", type: .income, name: "兼职", icon: "side", colorKey: "c3"),
                        Category(id: "invest", type: .income, name: "理财", icon: "invest", colorKey: "c2")
                    ]
                )
            ]
        }
    }

    static func allLibraryItems(_ type: TxType) -> [Category] {
        libraryFor(type).flatMap { $0.items }
    }

    static func findFallback(type: TxType, id: String) -> Category {
        allLibraryItems(type).first { $0.id == id }
            ?? initialCategories().first { $0.type == type && $0.id == id }
            ?? Category(id: "other", type: type, name: "其他", icon: "other", colorKey: "c6")
    }
}

// MARK: - SeedData

enum SeedData {
    static func demoLedgers() -> [Ledger] {
        [
            Ledger(id: "daily", name: "日常账本", desc: "个人每日收支流水", icon: "book", colorKey: "c1", sortOrder: 0),
            Ledger(id: "family", name: "家庭共用", desc: "房租、水电与共同采购", icon: "home", colorKey: "c2", sortOrder: 1),
            Ledger(id: "trip", name: "京都冬旅", desc: "关西出行专项记录", icon: "travel", colorKey: "c3", sortOrder: 2)
        ]
    }

    static func demoAccounts() -> [Account] {
        [
            Account(id: "bank", name: "招行储蓄卡", sub: "尾号 4821", type: .debit, initialBalanceCents: 3820000, sharedLedgerIds: ["daily", "family", "trip"], sortOrder: 0),
            Account(id: "wechat", name: "微信零钱", sub: "日常高频", type: .wallet, initialBalanceCents: 548000, sharedLedgerIds: ["daily", "family"], sortOrder: 1),
            Account(id: "alipay", name: "支付宝", sub: "余额与花呗绑定", type: .wallet, initialBalanceCents: 892000, sharedLedgerIds: ["daily", "trip"], sortOrder: 2),
            Account(id: "credit", name: "招行信用卡", sub: "尾号 9032 · 25日出账", type: .credit, initialBalanceCents: -62000, sharedLedgerIds: ["daily", "family", "trip"], sortOrder: 3),
            Account(id: "cash", name: "日常现金", sub: "随身零钞", type: .cash, initialBalanceCents: 96000, sharedLedgerIds: ["daily"], sortOrder: 4)
        ]
    }

    static func demoTransactions() -> [TransactionItem] {
        let base: Int64 = 1_765_800_000_000
        let raw: [TransactionItem] = [
            // Dec 2026
            TransactionItem(id: "t1", ledgerId: "daily", type: .expense, categoryId: "coffee", amountCents: 1600, note: "生椰拿铁", date: "2026-12-16", time: "09:15", accountId: "wechat"),
            TransactionItem(id: "t2", ledgerId: "daily", type: .expense, categoryId: "food", amountCents: 3850, note: "午餐轻食沙拉", date: "2026-12-16", time: "12:24", accountId: "alipay"),
            TransactionItem(id: "t3", ledgerId: "daily", type: .expense, categoryId: "transport", amountCents: 600, note: "晚高峰地铁", date: "2026-12-16", time: "18:40", accountId: "wechat"),
            TransactionItem(id: "t4", ledgerId: "family", type: .expense, categoryId: "food", amountCents: 18640, note: "山姆采购鲜奶与水果", date: "2026-12-15", time: "19:30", accountId: "wechat"),
            TransactionItem(id: "t5", ledgerId: "daily", type: .expense, categoryId: "daily", amountCents: 8600, note: "无印收纳盒与替换笔芯", date: "2026-12-15", time: "16:12", accountId: "alipay"),
            TransactionItem(id: "t6", ledgerId: "daily", type: .expense, categoryId: "transport", amountCents: 3420, note: "夜间打车回家", date: "2026-12-15", time: "21:45", accountId: "wechat"),
            TransactionItem(id: "t7", ledgerId: "family", type: .expense, categoryId: "home", amountCents: 280000, note: "12月房租与物业费", date: "2026-12-14", time: "10:00", accountId: "bank"),
            TransactionItem(id: "t8", ledgerId: "trip", type: .expense, categoryId: "travel", amountCents: 146000, note: "京都岚山温泉旅馆定金", date: "2026-12-13", time: "20:10", accountId: "bank"),
            TransactionItem(id: "t9", ledgerId: "daily", type: .expense, categoryId: "shopping", amountCents: 36800, note: "冬季羊绒围巾", date: "2026-12-12", time: "15:20", accountId: "credit"),
            TransactionItem(id: "t10", ledgerId: "trip", type: .expense, categoryId: "travel", amountCents: 228000, note: "往返关西国际机票", date: "2026-12-11", time: "11:05", accountId: "credit"),
            TransactionItem(id: "t11", ledgerId: "daily", type: .income, categoryId: "salary", amountCents: 1680000, note: "12月工资入账", date: "2026-12-10", time: "09:30", accountId: "bank"),
            TransactionItem(id: "t12", ledgerId: "family", type: .expense, categoryId: "home", amountCents: 24550, note: "冬季水电燃气账单", date: "2026-12-09", time: "14:20", accountId: "bank"),
            TransactionItem(id: "t13", ledgerId: "daily", type: .expense, categoryId: "daily", amountCents: 19800, note: "家庭洗护与常备物品", date: "2026-12-07", time: "14:00", accountId: "bank"),
            TransactionItem(id: "t14", ledgerId: "trip", type: .expense, categoryId: "transport", amountCents: 41200, note: "JR 关西周游券预订", date: "2026-12-05", time: "16:40", accountId: "alipay"),
            TransactionItem(id: "t15", ledgerId: "daily", type: .income, categoryId: "side", amountCents: 240000, note: "极简图标设计尾款", date: "2026-12-03", time: "17:40", accountId: "bank"),
            TransactionItem(id: "t16", ledgerId: "daily", type: .expense, categoryId: "coffee", amountCents: 7900, note: "挂耳咖啡礼盒", date: "2026-12-02", time: "11:20", accountId: "alipay"),
            TransactionItem(id: "t17", ledgerId: "daily", type: .expense, categoryId: "food", amountCents: 4200, note: "街角手工拉面", date: "2026-12-01", time: "19:05", accountId: "cash"),
            // Nov 2026
            TransactionItem(id: "n1", ledgerId: "trip", type: .expense, categoryId: "travel", amountCents: 32000, note: "签证代办与材料打印", date: "2026-11-26", time: "15:10", accountId: "alipay"),
            TransactionItem(id: "n2", ledgerId: "family", type: .expense, categoryId: "shopping", amountCents: 52000, note: "鹅绒冬被更换", date: "2026-11-22", time: "20:40", accountId: "credit"),
            TransactionItem(id: "n3", ledgerId: "daily", type: .expense, categoryId: "food", amountCents: 16800, note: "朋友聚餐寿喜锅", date: "2026-11-19", time: "19:50", accountId: "wechat"),
            TransactionItem(id: "n4", ledgerId: "family", type: .expense, categoryId: "home", amountCents: 280000, note: "11月房租与物业费", date: "2026-11-14", time: "10:00", accountId: "bank"),
            TransactionItem(id: "n5", ledgerId: "daily", type: .income, categoryId: "salary", amountCents: 1680000, note: "11月工资入账", date: "2026-11-10", time: "09:30", accountId: "bank"),
            TransactionItem(id: "n6", ledgerId: "daily", type: .expense, categoryId: "shopping", amountCents: 46000, note: "秋冬羊毛开衫", date: "2026-11-06", time: "21:15", accountId: "credit"),
            // Oct 2026
            TransactionItem(id: "o1", ledgerId: "family", type: .expense, categoryId: "home", amountCents: 280000, note: "10月房租与物业费", date: "2026-10-14", time: "10:00", accountId: "bank"),
            TransactionItem(id: "o2", ledgerId: "daily", type: .income, categoryId: "salary", amountCents: 1680000, note: "10月工资入账", date: "2026-10-10", time: "09:30", accountId: "bank"),
            TransactionItem(id: "o3", ledgerId: "daily", type: .expense, categoryId: "food", amountCents: 21400, note: "秋季大闸蟹家宴", date: "2026-10-18", time: "18:30", accountId: "wechat"),
            // Jan - Sep 2026
            TransactionItem(id: "y9a", ledgerId: "family", type: .expense, categoryId: "home", amountCents: 280000, note: "9月房租与物业费", date: "2026-09-14", time: "10:00", accountId: "bank"),
            TransactionItem(id: "y9b", ledgerId: "daily", type: .expense, categoryId: "food", amountCents: 64000, note: "中秋聚餐与月饼礼盒", date: "2026-09-20", time: "18:20", accountId: "wechat"),
            TransactionItem(id: "y9c", ledgerId: "daily", type: .income, categoryId: "salary", amountCents: 1680000, note: "9月工资入账", date: "2026-09-10", time: "09:30", accountId: "bank"),
            TransactionItem(id: "y8a", ledgerId: "family", type: .expense, categoryId: "home", amountCents: 280000, note: "8月房租与物业费", date: "2026-08-14", time: "10:00", accountId: "bank"),
            TransactionItem(id: "y8b", ledgerId: "daily", type: .expense, categoryId: "shopping", amountCents: 78000, note: "夏季换季衣物", date: "2026-08-06", time: "15:10", accountId: "alipay"),
            TransactionItem(id: "y8c", ledgerId: "daily", type: .income, categoryId: "salary", amountCents: 1680000, note: "8月工资入账", date: "2026-08-10", time: "09:30", accountId: "bank"),
            TransactionItem(id: "y7a", ledgerId: "family", type: .expense, categoryId: "home", amountCents: 280000, note: "7月房租与物业费", date: "2026-07-14", time: "10:00", accountId: "bank"),
            TransactionItem(id: "y7b", ledgerId: "daily", type: .expense, categoryId: "travel", amountCents: 168000, note: "青岛周末海滨短途游", date: "2026-07-18", time: "11:30", accountId: "credit"),
            TransactionItem(id: "y7c", ledgerId: "daily", type: .income, categoryId: "salary", amountCents: 1680000, note: "7月工资入账", date: "2026-07-10", time: "09:30", accountId: "bank"),
            TransactionItem(id: "y6a", ledgerId: "family", type: .expense, categoryId: "home", amountCents: 280000, note: "6月房租与物业费", date: "2026-06-14", time: "10:00", accountId: "bank"),
            TransactionItem(id: "y6b", ledgerId: "daily", type: .expense, categoryId: "daily", amountCents: 89000, note: "618 日用品与咖啡豆囤货", date: "2026-06-18", time: "20:10", accountId: "alipay"),
            TransactionItem(id: "y6c", ledgerId: "daily", type: .income, categoryId: "salary", amountCents: 1680000, note: "6月工资入账", date: "2026-06-10", time: "09:30", accountId: "bank"),
            TransactionItem(id: "y5a", ledgerId: "family", type: .expense, categoryId: "home", amountCents: 280000, note: "5月房租与物业费", date: "2026-05-14", time: "10:00", accountId: "bank"),
            TransactionItem(id: "y5b", ledgerId: "daily", type: .expense, categoryId: "food", amountCents: 52000, note: "五一好友露营采购", date: "2026-05-02", time: "14:15", accountId: "wechat"),
            TransactionItem(id: "y5c", ledgerId: "daily", type: .income, categoryId: "salary", amountCents: 1680000, note: "5月工资入账", date: "2026-05-10", time: "09:30", accountId: "bank"),
            TransactionItem(id: "y4a", ledgerId: "family", type: .expense, categoryId: "home", amountCents: 280000, note: "4月房租与物业费", date: "2026-04-14", time: "10:00", accountId: "bank"),
            TransactionItem(id: "y4b", ledgerId: "daily", type: .expense, categoryId: "transport", amountCents: 31000, note: "春季高铁往返票", date: "2026-04-04", time: "08:40", accountId: "alipay"),
            TransactionItem(id: "y4c", ledgerId: "daily", type: .income, categoryId: "salary", amountCents: 1680000, note: "4月工资入账", date: "2026-04-10", time: "09:30", accountId: "bank"),
            TransactionItem(id: "y3a", ledgerId: "family", type: .expense, categoryId: "home", amountCents: 280000, note: "3月房租与物业费", date: "2026-03-14", time: "10:00", accountId: "bank"),
            TransactionItem(id: "y3b", ledgerId: "daily", type: .expense, categoryId: "coffee", amountCents: 26000, note: "手冲滤杯与咖啡豆", date: "2026-03-12", time: "16:20", accountId: "wechat"),
            TransactionItem(id: "y3c", ledgerId: "daily", type: .income, categoryId: "salary", amountCents: 1680000, note: "3月工资入账", date: "2026-03-10", time: "09:30", accountId: "bank"),
            TransactionItem(id: "y2a", ledgerId: "family", type: .expense, categoryId: "home", amountCents: 280000, note: "2月房租与物业费", date: "2026-02-14", time: "10:00", accountId: "bank"),
            TransactionItem(id: "y2b", ledgerId: "daily", type: .expense, categoryId: "food", amountCents: 98000, note: "春节团圆年货采买", date: "2026-02-15", time: "17:30", accountId: "wechat"),
            TransactionItem(id: "y2c", ledgerId: "daily", type: .income, categoryId: "salary", amountCents: 1680000, note: "2月工资入账", date: "2026-02-10", time: "09:30", accountId: "bank"),
            TransactionItem(id: "y1a", ledgerId: "family", type: .expense, categoryId: "home", amountCents: 280000, note: "1月房租与物业费", date: "2026-01-14", time: "10:00", accountId: "bank"),
            TransactionItem(id: "y1b", ledgerId: "daily", type: .expense, categoryId: "shopping", amountCents: 112000, note: "新年羽绒外套", date: "2026-01-08", time: "19:00", accountId: "credit"),
            TransactionItem(id: "y1c", ledgerId: "daily", type: .income, categoryId: "salary", amountCents: 1680000, note: "1月工资入账", date: "2026-01-10", time: "09:30", accountId: "bank")
        ]
        return raw.enumerated().map { idx, tx in
            var copy = tx
            copy.createdAt = base - Int64(idx) * 1000
            return copy
        }
    }

    static func cleanStarterLedgers() -> [Ledger] {
        [
            Ledger(id: "daily", name: "日常账本", desc: "个人每日收支流水", icon: "book", colorKey: "c1", sortOrder: 0)
        ]
    }

    static func cleanStarterAccounts() -> [Account] {
        [
            Account(id: "wechat", name: "微信零钱", sub: "日常高频", type: .wallet, initialBalanceCents: 0, sharedLedgerIds: ["daily"], sortOrder: 0),
            Account(id: "cash", name: "日常现金", sub: "随身零钞", type: .cash, initialBalanceCents: 0, sharedLedgerIds: ["daily"], sortOrder: 1)
        ]
    }
}
