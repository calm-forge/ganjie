package com.ganjie.app.data.model

import java.math.BigDecimal
import java.math.RoundingMode
import java.time.DayOfWeek
import java.time.LocalDate
import java.time.YearMonth
import java.time.format.DateTimeFormatter
import java.time.temporal.ChronoUnit

enum class AppThemeMode(val id: String, val displayName: String, val subtitle: String) {
    PAPER("paper", "素笺", "素笺暖白 · 纸感东方极简"),
    PURE("pure", "留白", "留白纯简 · 瑞士极简风格"),
    DARK("dark", "墨韵", "墨韵暗夜 · 哑光低眩光暗色");

    companion object {
        fun fromId(id: String?): AppThemeMode = entries.firstOrNull { it.id == id } ?: PAPER
    }
}

enum class MainTab(val id: String, val label: String) {
    LEDGER("ledger", "明细"),
    SUMMARY("summary", "汇总"),
    ACCOUNTS("accounts", "账户")
}

enum class LedgerPeriodMode(val id: String) {
    MONTH("month"),
    YEAR("year")
}

enum class TxType(val id: String, val label: String) {
    EXPENSE("expense", "支出"),
    INCOME("income", "收入");

    companion object {
        fun fromId(id: String): TxType = if (id == "income") INCOME else EXPENSE
    }
}

enum class AccountType(
    val id: String,
    val label: String,
    val icon: String,
    val isCredit: Boolean,
    val colorKey: String
) {
    DEBIT("debit", "储蓄卡", "card", false, "c1"),
    WALLET("wallet", "电子钱包", "wallet", false, "c3"),
    CREDIT("credit", "信用账户", "card", true, "c4"),
    CASH("cash", "现金", "salary", false, "c5");

    companion object {
        fun fromId(id: String): AccountType = entries.firstOrNull { it.id == id } ?: DEBIT
    }
}

enum class SummaryDim(val id: String, val label: String) {
    CATEGORY("category", "按分类"),
    ACCOUNT("account", "按账户"),
    LEDGER("ledger", "按账本")
}

enum class LedgerFilterType(val id: String, val label: String) {
    ALL("all", "全部"),
    EXPENSE("expense", "仅支出"),
    INCOME("income", "仅收入")
}

enum class RangePresetId(val id: String, val label: String) {
    THIS_MONTH("thisMonth", "本月"),
    LAST_MONTH("lastMonth", "上月"),
    THIS_YEAR("thisYear", "本年"),
    CUSTOM("custom", "自选日期")
}

enum class ExportFormat(val id: String, val title: String, val subtitle: String, val ext: String, val mime: String) {
    CSV("csv", "CSV 表格", "Excel / WPS 直开", "csv", "text/csv"),
    JSON("json", "JSON 备份", "含账本与共享关系", "json", "application/json"),
    TEXT("text", "文本摘要", "快捷粘贴分享", "txt", "text/plain")
}

data class Ledger(
    val id: String,
    val name: String,
    val desc: String,
    val icon: String,
    val colorKey: String,
    val sortOrder: Int = 0
)

data class Account(
    val id: String,
    val name: String,
    val sub: String,
    val type: AccountType,
    val initialBalanceCents: Long,
    val sharedLedgerIds: List<String>,
    val sortOrder: Int = 0
)

data class Category(
    val id: String,
    val type: TxType,
    val name: String,
    val icon: String,
    val colorKey: String,
    val isCustom: Boolean = false,
    val isActive: Boolean = true,
    val sortOrder: Int = 0
)

data class TransactionItem(
    val id: String,
    val ledgerId: String,
    val type: TxType,
    val categoryId: String,
    val amountCents: Long,
    val note: String,
    val date: String, // YYYY-MM-DD
    val time: String, // HH:mm
    val accountId: String,
    val createdAt: Long = 0L
)

data class TxSummary(
    val expenseCents: Long,
    val incomeCents: Long,
    val balanceCents: Long,
    val count: Int
)

data class NetWorthStats(
    val assetsCents: Long,
    val liabilitiesCents: Long,
    val netCents: Long
)

data class CategoryLibraryGroup(
    val groupName: String,
    val items: List<Category>
)

data class RangePreset(
    val id: RangePresetId,
    val label: String,
    val start: String,
    val end: String
)

object MoneyUtils {
    private val OP_AFTER_START = Regex("[+-]")
    private val TOKEN_REGEX = Regex("[+-]?[\\d.]+")

    fun centsToParts(cents: Long): Pair<String, String> {
        val abs = kotlin.math.abs(cents)
        val intVal = abs / 100L
        val decVal = abs % 100L
        val intStr = intVal.toString().reversed().chunked(3).joinToString(",").reversed()
        val decStr = decVal.toString().padStart(2, '0')
        return intStr to decStr
    }

    fun format(
        cents: Long,
        hidden: Boolean = false,
        showSign: Boolean = false,
        showSymbol: Boolean = true
    ): String {
        if (hidden) return "••••"
        val (intPart, decPart) = centsToParts(cents)
        val prefix = when {
            showSign -> if (cents >= 0) "+" else "-"
            cents < 0 -> "-"
            else -> ""
        }
        val sym = if (showSymbol) "¥ " else ""
        return "$prefix$sym$intPart.$decPart"
    }

    fun centsToDecimalString(cents: Long): String {
        return BigDecimal.valueOf(cents, 2).toPlainString()
    }

    fun centsToDouble(cents: Long): Double {
        return BigDecimal.valueOf(cents, 2).toDouble()
    }

    fun doubleToCents(value: Double): Long {
        if (value.isNaN() || value.isInfinite()) return 0L
        return BigDecimal.valueOf(value)
            .movePointRight(2)
            .setScale(0, RoundingMode.HALF_UP)
            .longValueExact()
    }

    fun stringToCents(raw: String): Long? {
        val cleaned = raw.trim().replace(",", "")
        if (cleaned.isEmpty()) return 0L
        return runCatching {
            BigDecimal(cleaned)
                .movePointRight(2)
                .setScale(0, RoundingMode.HALF_UP)
                .longValueExact()
        }.getOrNull()
    }

    fun hasOperator(expr: String): Boolean {
        if (expr.length <= 1) return false
        return OP_AFTER_START.containsMatchIn(expr.substring(1))
    }

    fun evalExpressionToCents(expr: String): Long {
        val cleaned = expr.replace(Regex("[^\\d.+-]"), "")
        if (cleaned.isEmpty()) return 0L
        var total = BigDecimal.ZERO
        TOKEN_REGEX.findAll(cleaned).forEach { match ->
            val token = match.value
            if (token != "." && token != "+" && token != "-" && token != "+." && token != "-.") {
                runCatching { BigDecimal(token) }.getOrNull()?.let { num ->
                    total = total.add(num)
                }
            }
        }
        val cents = total.movePointRight(2).setScale(0, RoundingMode.HALF_UP).toLong()
        return cents.coerceAtLeast(0L)
    }

    fun formatExprClean(cents: Long): String {
        if (cents <= 0L) return ""
        val bd = BigDecimal.valueOf(cents, 2).stripTrailingZeros()
        return bd.toPlainString()
    }
}

object DateUtils {
    private val ISO = DateTimeFormatter.ISO_LOCAL_DATE
    private val YM = DateTimeFormatter.ofPattern("yyyy-MM")

    fun todayStr(): String = LocalDate.now().format(ISO)

    fun currentYearMonth(): String = YearMonth.now().format(YM)

    fun parseDate(dateStr: String): LocalDate =
        runCatching { LocalDate.parse(dateStr, ISO) }.getOrElse { LocalDate.now() }

    fun parseYm(ymStr: String): YearMonth =
        runCatching { YearMonth.parse(ymStr, YM) }.getOrElse { YearMonth.now() }

    fun shiftYm(ymStr: String, delta: Long): String = parseYm(ymStr).plusMonths(delta).format(YM)

    fun formatMonthLabel(ymStr: String): String {
        val ym = parseYm(ymStr)
        return "${ym.year}年${ym.monthValue}月"
    }

    fun formatShortDate(dateStr: String): String {
        val d = parseDate(dateStr)
        return "${d.monthValue}/${d.dayOfMonth}"
    }

    fun formatDateChip(dateStr: String, today: LocalDate = LocalDate.now()): String {
        val d = parseDate(dateStr)
        return when {
            d == today -> "今天 ${d.monthValue}/${d.dayOfMonth}"
            d == today.minusDays(1) -> "昨天 ${d.monthValue}/${d.dayOfMonth}"
            d == today.minusDays(2) -> "前天 ${d.monthValue}/${d.dayOfMonth}"
            d.year == today.year -> "${d.monthValue}月${d.dayOfMonth}日"
            else -> "${d.year}/${d.monthValue}/${d.dayOfMonth}"
        }
    }

    fun formatDateHeading(dateStr: String, today: LocalDate = LocalDate.now()): String {
        val d = parseDate(dateStr)
        val weekday = when (d.dayOfWeek) {
            DayOfWeek.MONDAY -> "周一"
            DayOfWeek.TUESDAY -> "周二"
            DayOfWeek.WEDNESDAY -> "周三"
            DayOfWeek.THURSDAY -> "周四"
            DayOfWeek.FRIDAY -> "周五"
            DayOfWeek.SATURDAY -> "周六"
            DayOfWeek.SUNDAY -> "周日"
        }
        return when (d) {
            today -> "今天 · ${d.monthValue}月${d.dayOfMonth}日 $weekday"
            today.minusDays(1) -> "昨天 · ${d.monthValue}月${d.dayOfMonth}日 $weekday"
            else -> "${d.monthValue}月${d.dayOfMonth}日 $weekday"
        }
    }

    fun countDaysInclusive(startStr: String, endStr: String): Int {
        val s = parseDate(startStr)
        val e = parseDate(endStr)
        val diff = ChronoUnit.DAYS.between(s, e)
        return (diff + 1).coerceAtLeast(1L).toInt()
    }

    fun buildPresets(today: LocalDate = LocalDate.now()): List<RangePreset> {
        val thisMonthStart = today.withDayOfMonth(1)
        val lastMonth = YearMonth.from(today).minusMonths(1)
        val yearStart = today.withDayOfYear(1)
        return listOf(
            RangePreset(
                id = RangePresetId.THIS_MONTH,
                label = "本月",
                start = thisMonthStart.format(ISO),
                end = today.format(ISO)
            ),
            RangePreset(
                id = RangePresetId.LAST_MONTH,
                label = "上月",
                start = lastMonth.atDay(1).format(ISO),
                end = lastMonth.atEndOfMonth().format(ISO)
            ),
            RangePreset(
                id = RangePresetId.THIS_YEAR,
                label = "本年",
                start = yearStart.format(ISO),
                end = today.format(ISO)
            )
        )
    }
}

object CategoryCatalog {
    val CUSTOM_ICON_POOL: List<String> = listOf(
        "food", "coffee", "snacks", "groceries", "transport", "shopping",
        "daily", "home", "utilities", "fun", "health", "study",
        "sports", "pet", "digital", "sub", "social", "gift"
    )

    val CUSTOM_COLOR_POOL: List<String> = listOf("c1", "c2", "c3", "c4", "c5", "c6")

    val LEDGER_ICON_POOL: List<String> = listOf("book", "home", "travel", "shopping", "daily", "invest")

    fun initialCategories(): List<Category> = listOf(
        // Expense (7 default minimalist)
        Category("food", TxType.EXPENSE, "餐饮", "food", "c1", sortOrder = 0),
        Category("coffee", TxType.EXPENSE, "茶咖", "coffee", "c2", sortOrder = 1),
        Category("transport", TxType.EXPENSE, "交通", "transport", "c3", sortOrder = 2),
        Category("shopping", TxType.EXPENSE, "购物", "shopping", "c5", sortOrder = 3),
        Category("daily", TxType.EXPENSE, "日用", "daily", "c6", sortOrder = 4),
        Category("home", TxType.EXPENSE, "居住", "home", "c4", sortOrder = 5),
        Category("travel", TxType.EXPENSE, "旅行", "travel", "c3", sortOrder = 6),
        // Income (3 default minimalist)
        Category("salary", TxType.INCOME, "薪资", "salary", "c1", sortOrder = 0),
        Category("side", TxType.INCOME, "兼职", "side", "c3", sortOrder = 1),
        Category("invest", TxType.INCOME, "理财", "invest", "c2", sortOrder = 2)
    )

    fun libraryFor(type: TxType): List<CategoryLibraryGroup> = when (type) {
        TxType.EXPENSE -> listOf(
            CategoryLibraryGroup(
                "饮食加餐",
                listOf(
                    Category("snacks", TxType.EXPENSE, "零食", "snacks", "c5"),
                    Category("groceries", TxType.EXPENSE, "生鲜", "groceries", "c1"),
                    Category("takeout", TxType.EXPENSE, "外卖", "takeout", "c2")
                )
            ),
            CategoryLibraryGroup(
                "居家生活",
                listOf(
                    Category("utilities", TxType.EXPENSE, "水电", "utilities", "c3"),
                    Category("phone", TxType.EXPENSE, "通讯", "phone", "c6"),
                    Category("health", TxType.EXPENSE, "医疗", "health", "c4"),
                    Category("beauty", TxType.EXPENSE, "美容", "beauty", "c4"),
                    Category("pet", TxType.EXPENSE, "宠物", "pet", "c5"),
                    Category("repair", TxType.EXPENSE, "维修", "repair", "c6")
                )
            ),
            CategoryLibraryGroup(
                "兴趣与成长",
                listOf(
                    Category("fun", TxType.EXPENSE, "娱乐", "fun", "c2"),
                    Category("study", TxType.EXPENSE, "学习", "study", "c1"),
                    Category("sports", TxType.EXPENSE, "运动", "sports", "c1"),
                    Category("digital", TxType.EXPENSE, "数码", "digital", "c6"),
                    Category("sub", TxType.EXPENSE, "订阅", "sub", "c3"),
                    Category("social", TxType.EXPENSE, "人情", "social", "c2"),
                    Category("other", TxType.EXPENSE, "其他", "other", "c6")
                )
            ),
            CategoryLibraryGroup(
                "基础常用（默认已启用）",
                listOf(
                    Category("food", TxType.EXPENSE, "餐饮", "food", "c1"),
                    Category("coffee", TxType.EXPENSE, "茶咖", "coffee", "c2"),
                    Category("transport", TxType.EXPENSE, "交通", "transport", "c3"),
                    Category("shopping", TxType.EXPENSE, "购物", "shopping", "c5"),
                    Category("daily", TxType.EXPENSE, "日用", "daily", "c6"),
                    Category("home", TxType.EXPENSE, "居住", "home", "c4"),
                    Category("travel", TxType.EXPENSE, "旅行", "travel", "c3")
                )
            )
        )

        TxType.INCOME -> listOf(
            CategoryLibraryGroup(
                "更多常见入账",
                listOf(
                    Category("bonus", TxType.INCOME, "奖金", "beauty", "c2"),
                    Category("reimburse", TxType.INCOME, "报销", "reimburse", "c3"),
                    Category("refund", TxType.INCOME, "退款", "refund", "c6"),
                    Category("gift", TxType.INCOME, "红包", "gift", "c4"),
                    Category("rent", TxType.INCOME, "租金", "home", "c1"),
                    Category("otherIn", TxType.INCOME, "其他", "other", "c6")
                )
            ),
            CategoryLibraryGroup(
                "基础常用（默认已启用）",
                listOf(
                    Category("salary", TxType.INCOME, "薪资", "salary", "c1"),
                    Category("side", TxType.INCOME, "兼职", "side", "c3"),
                    Category("invest", TxType.INCOME, "理财", "invest", "c2")
                )
            )
        )
    }

    fun allLibraryItems(type: TxType): List<Category> = libraryFor(type).flatMap { it.items }

    fun findFallback(type: TxType, id: String): Category {
        return allLibraryItems(type).firstOrNull { it.id == id }
            ?: initialCategories().firstOrNull { it.type == type && it.id == id }
            ?: Category("other", type, "其他", "other", "c6")
    }
}

object SeedData {
    fun demoLedgers(): List<Ledger> = listOf(
        Ledger("daily", "日常账本", "个人每日收支流水", "book", "c1", 0),
        Ledger("family", "家庭共用", "房租、水电与共同采购", "home", "c2", 1),
        Ledger("trip", "京都冬旅", "关西出行专项记录", "travel", "c3", 2)
    )

    fun demoAccounts(): List<Account> = listOf(
        Account("bank", "招行储蓄卡", "尾号 4821", AccountType.DEBIT, 3820000L, listOf("daily", "family", "trip"), 0),
        Account("wechat", "微信零钱", "日常高频", AccountType.WALLET, 548000L, listOf("daily", "family"), 1),
        Account("alipay", "支付宝", "余额与花呗绑定", AccountType.WALLET, 892000L, listOf("daily", "trip"), 2),
        Account("credit", "招行信用卡", "尾号 9032 · 25日出账", AccountType.CREDIT, -62000L, listOf("daily", "family", "trip"), 3),
        Account("cash", "日常现金", "随身零钞", AccountType.CASH, 96000L, listOf("daily"), 4)
    )

    fun demoTransactions(): List<TransactionItem> {
        val base = 1765800000000L
        val items = listOf(
            // Dec 2026
            TransactionItem("t1", "daily", TxType.EXPENSE, "coffee", 1600L, "生椰拿铁", "2026-12-16", "09:15", "wechat"),
            TransactionItem("t2", "daily", TxType.EXPENSE, "food", 3850L, "午餐轻食沙拉", "2026-12-16", "12:24", "alipay"),
            TransactionItem("t3", "daily", TxType.EXPENSE, "transport", 600L, "晚高峰地铁", "2026-12-16", "18:40", "wechat"),
            TransactionItem("t4", "family", TxType.EXPENSE, "food", 18640L, "山姆采购鲜奶与水果", "2026-12-15", "19:30", "wechat"),
            TransactionItem("t5", "daily", TxType.EXPENSE, "daily", 8600L, "无印收纳盒与替换笔芯", "2026-12-15", "16:12", "alipay"),
            TransactionItem("t6", "daily", TxType.EXPENSE, "transport", 3420L, "夜间打车回家", "2026-12-15", "21:45", "wechat"),
            TransactionItem("t7", "family", TxType.EXPENSE, "home", 280000L, "12月房租与物业费", "2026-12-14", "10:00", "bank"),
            TransactionItem("t8", "trip", TxType.EXPENSE, "travel", 146000L, "京都岚山温泉旅馆定金", "2026-12-13", "20:10", "bank"),
            TransactionItem("t9", "daily", TxType.EXPENSE, "shopping", 36800L, "冬季羊绒围巾", "2026-12-12", "15:20", "credit"),
            TransactionItem("t10", "trip", TxType.EXPENSE, "travel", 228000L, "往返关西国际机票", "2026-12-11", "11:05", "credit"),
            TransactionItem("t11", "daily", TxType.INCOME, "salary", 1680000L, "12月工资入账", "2026-12-10", "09:30", "bank"),
            TransactionItem("t12", "family", TxType.EXPENSE, "home", 24550L, "冬季水电燃气账单", "2026-12-09", "14:20", "bank"),
            TransactionItem("t13", "daily", TxType.EXPENSE, "daily", 19800L, "家庭洗护与常备物品", "2026-12-07", "14:00", "bank"),
            TransactionItem("t14", "trip", TxType.EXPENSE, "transport", 41200L, "JR 关西周游券预订", "2026-12-05", "16:40", "alipay"),
            TransactionItem("t15", "daily", TxType.INCOME, "side", 240000L, "极简图标设计尾款", "2026-12-03", "17:40", "bank"),
            TransactionItem("t16", "daily", TxType.EXPENSE, "coffee", 7900L, "挂耳咖啡礼盒", "2026-12-02", "11:20", "alipay"),
            TransactionItem("t17", "daily", TxType.EXPENSE, "food", 4200L, "街角手工拉面", "2026-12-01", "19:05", "cash"),
            // Nov 2026
            TransactionItem("n1", "trip", TxType.EXPENSE, "travel", 32000L, "签证代办与材料打印", "2026-11-26", "15:10", "alipay"),
            TransactionItem("n2", "family", TxType.EXPENSE, "shopping", 52000L, "鹅绒冬被更换", "2026-11-22", "20:40", "credit"),
            TransactionItem("n3", "daily", TxType.EXPENSE, "food", 16800L, "朋友聚餐寿喜锅", "2026-11-19", "19:50", "wechat"),
            TransactionItem("n4", "family", TxType.EXPENSE, "home", 280000L, "11月房租与物业费", "2026-11-14", "10:00", "bank"),
            TransactionItem("n5", "daily", TxType.INCOME, "salary", 1680000L, "11月工资入账", "2026-11-10", "09:30", "bank"),
            TransactionItem("n6", "daily", TxType.EXPENSE, "shopping", 46000L, "秋冬羊毛开衫", "2026-11-06", "21:15", "credit"),
            // Oct 2026
            TransactionItem("o1", "family", TxType.EXPENSE, "home", 280000L, "10月房租与物业费", "2026-10-14", "10:00", "bank"),
            TransactionItem("o2", "daily", TxType.INCOME, "salary", 1680000L, "10月工资入账", "2026-10-10", "09:30", "bank"),
            TransactionItem("o3", "daily", TxType.EXPENSE, "food", 21400L, "秋季大闸蟹家宴", "2026-10-18", "18:30", "wechat"),
            // Jan - Sep 2026
            TransactionItem("y9a", "family", TxType.EXPENSE, "home", 280000L, "9月房租与物业费", "2026-09-14", "10:00", "bank"),
            TransactionItem("y9b", "daily", TxType.EXPENSE, "food", 64000L, "中秋聚餐与月饼礼盒", "2026-09-20", "18:20", "wechat"),
            TransactionItem("y9c", "daily", TxType.INCOME, "salary", 1680000L, "9月工资入账", "2026-09-10", "09:30", "bank"),
            TransactionItem("y8a", "family", TxType.EXPENSE, "home", 280000L, "8月房租与物业费", "2026-08-14", "10:00", "bank"),
            TransactionItem("y8b", "daily", TxType.EXPENSE, "shopping", 78000L, "夏季换季衣物", "2026-08-06", "15:10", "alipay"),
            TransactionItem("y8c", "daily", TxType.INCOME, "salary", 1680000L, "8月工资入账", "2026-08-10", "09:30", "bank"),
            TransactionItem("y7a", "family", TxType.EXPENSE, "home", 280000L, "7月房租与物业费", "2026-07-14", "10:00", "bank"),
            TransactionItem("y7b", "daily", TxType.EXPENSE, "travel", 168000L, "青岛周末海滨短途游", "2026-07-18", "11:30", "credit"),
            TransactionItem("y7c", "daily", TxType.INCOME, "salary", 1680000L, "7月工资入账", "2026-07-10", "09:30", "bank"),
            TransactionItem("y6a", "family", TxType.EXPENSE, "home", 280000L, "6月房租与物业费", "2026-06-14", "10:00", "bank"),
            TransactionItem("y6b", "daily", TxType.EXPENSE, "daily", 89000L, "618 日用品与咖啡豆囤货", "2026-06-18", "20:10", "alipay"),
            TransactionItem("y6c", "daily", TxType.INCOME, "salary", 1680000L, "6月工资入账", "2026-06-10", "09:30", "bank"),
            TransactionItem("y5a", "family", TxType.EXPENSE, "home", 280000L, "5月房租与物业费", "2026-05-14", "10:00", "bank"),
            TransactionItem("y5b", "daily", TxType.EXPENSE, "food", 52000L, "五一好友露营采购", "2026-05-02", "14:15", "wechat"),
            TransactionItem("y5c", "daily", TxType.INCOME, "salary", 1680000L, "5月工资入账", "2026-05-10", "09:30", "bank"),
            TransactionItem("y4a", "family", TxType.EXPENSE, "home", 280000L, "4月房租与物业费", "2026-04-14", "10:00", "bank"),
            TransactionItem("y4b", "daily", TxType.EXPENSE, "transport", 31000L, "春季高铁往返票", "2026-04-04", "08:40", "alipay"),
            TransactionItem("y4c", "daily", TxType.INCOME, "salary", 1680000L, "4月工资入账", "2026-04-10", "09:30", "bank"),
            TransactionItem("y3a", "family", TxType.EXPENSE, "home", 280000L, "3月房租与物业费", "2026-03-14", "10:00", "bank"),
            TransactionItem("y3b", "daily", TxType.EXPENSE, "coffee", 26000L, "手冲滤杯与咖啡豆", "2026-03-12", "16:20", "wechat"),
            TransactionItem("y3c", "daily", TxType.INCOME, "salary", 1680000L, "3月工资入账", "2026-03-10", "09:30", "bank"),
            TransactionItem("y2a", "family", TxType.EXPENSE, "home", 280000L, "2月房租与物业费", "2026-02-14", "10:00", "bank"),
            TransactionItem("y2b", "daily", TxType.EXPENSE, "food", 98000L, "春节团圆年货采买", "2026-02-15", "17:30", "wechat"),
            TransactionItem("y2c", "daily", TxType.INCOME, "salary", 1680000L, "2月工资入账", "2026-02-10", "09:30", "bank"),
            TransactionItem("y1a", "family", TxType.EXPENSE, "home", 280000L, "1月房租与物业费", "2026-01-14", "10:00", "bank"),
            TransactionItem("y1b", "daily", TxType.EXPENSE, "shopping", 112000L, "新年羽绒外套", "2026-01-08", "19:00", "credit"),
            TransactionItem("y1c", "daily", TxType.INCOME, "salary", 1680000L, "1月工资入账", "2026-01-10", "09:30", "bank")
        )
        return items.mapIndexed { idx, tx -> tx.copy(createdAt = base - idx * 1000L) }
    }

    fun cleanStarterLedgers(): List<Ledger> = listOf(
        Ledger("daily", "日常账本", "个人每日收支流水", "book", "c1", 0)
    )

    fun cleanStarterAccounts(): List<Account> = listOf(
        Account("wechat", "微信零钱", "日常高频", AccountType.WALLET, 0L, listOf("daily"), 0),
        Account("cash", "日常现金", "随身零钞", AccountType.CASH, 0L, listOf("daily"), 1)
    )
}
