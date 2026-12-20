package com.ganjie.app.data.export

import com.ganjie.app.data.model.Account
import com.ganjie.app.data.model.AccountType
import com.ganjie.app.data.model.Category
import com.ganjie.app.data.model.CategoryCatalog
import com.ganjie.app.data.model.ExportFormat
import com.ganjie.app.data.model.Ledger
import com.ganjie.app.data.model.MoneyUtils
import com.ganjie.app.data.model.TransactionItem
import com.ganjie.app.data.model.TxSummary
import com.ganjie.app.data.model.TxType
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import java.time.Instant

@Serializable
data class BackupScopeDto(
    val mode: String = "all",
    val start: String? = null,
    val end: String? = null,
    val ledger: String = "全部账本",
    val account: String = "全部账户"
)

@Serializable
data class BackupSummaryDto(
    val expense: Double = 0.0,
    val income: Double = 0.0,
    val balance: Double = 0.0,
    val count: Int = 0
)

@Serializable
data class BackupLedgerDto(
    val id: String,
    val name: String,
    val desc: String = "",
    val icon: String = "book",
    val colorKey: String? = null,
    val colorVar: String? = null,
    val sortOrder: Int = 0
)

@Serializable
data class BackupAccountDto(
    val id: String,
    val name: String,
    val sub: String = "",
    val type: String = "debit",
    val initialBalance: Double = 0.0,
    val currentBalance: Double? = null,
    val sharedLedgers: List<String> = emptyList(),
    val sortOrder: Int = 0
)

@Serializable
data class BackupCategoryDto(
    val id: String,
    val type: String = "expense",
    val name: String,
    val icon: String = "other",
    val colorKey: String? = null,
    val colorVar: String? = null,
    val isCustom: Boolean = false,
    val isActive: Boolean = true,
    val sortOrder: Int = 0
)

@Serializable
data class BackupTransactionDto(
    val id: String,
    val ledgerId: String,
    val type: String = "expense",
    val category: String,
    val amount: Double,
    val note: String = "",
    val date: String,
    val time: String = "12:00",
    val account: String,
    val createdAt: Long = 0L
)

@Serializable
data class BackupPayloadDto(
    val app: String = "甘节极简记账",
    val version: Int = 2,
    val exportedAt: String = "",
    val scope: BackupScopeDto = BackupScopeDto(),
    val summary: BackupSummaryDto = BackupSummaryDto(),
    val categories: List<BackupCategoryDto> = emptyList(),
    val ledgers: List<BackupLedgerDto> = emptyList(),
    val accounts: List<BackupAccountDto> = emptyList(),
    val transactions: List<BackupTransactionDto> = emptyList()
)

data class ExportPayload(
    val filename: String,
    val mime: String,
    val content: String,
    val previewLines: String,
    val transactions: List<TransactionItem>,
    val summary: TxSummary
)

data class ParsedBackup(
    val ledgers: List<Ledger>,
    val accounts: List<Account>,
    val categories: List<Category>,
    val transactions: List<TransactionItem>,
    val exportedAt: String
)

object ExportImportManager {
    private val json = Json {
        prettyPrint = true
        ignoreUnknownKeys = true
        encodeDefaults = true
    }

    private fun normalizeColorKey(colorKey: String?, colorVar: String?): String {
        val raw = colorKey ?: colorVar ?: "c1"
        return raw.removePrefix("--p-").ifBlank { "c1" }
    }

    private fun csvEscape(v: String): String = "\"${v.replace("\"", "\"\"")}\""

    fun buildExport(
        format: ExportFormat,
        scopeMode: String, // "range" | "all"
        start: String,
        end: String,
        ledgerFilterId: String,
        accountFilterId: String,
        includeSummaryRow: Boolean,
        allLedgers: List<Ledger>,
        allAccounts: List<Account>,
        allCategories: List<Category>,
        allTransactions: List<TransactionItem>,
        computeBalance: (String) -> Long
    ): ExportPayload {
        val filtered = allTransactions
            .filter { tx ->
                val matchTime = scopeMode == "all" || (tx.date >= start && tx.date <= end)
                val matchLedger = ledgerFilterId == "all" || tx.ledgerId == ledgerFilterId
                val matchAcc = accountFilterId == "all" || tx.accountId == accountFilterId
                matchTime && matchLedger && matchAcc
            }
            .sortedByDescending { "${it.date} ${it.time}" }

        var exp = 0L
        var inc = 0L
        filtered.forEach {
            if (it.type == TxType.EXPENSE) exp += it.amountCents else inc += it.amountCents
        }
        val stats = TxSummary(exp, inc, inc - exp, filtered.size)

        val ledMap = allLedgers.associateBy { it.id }
        val accMap = allAccounts.associateBy { it.id }
        val catMap = allCategories.associateBy { "${it.type.id}:${it.id}" }

        fun findCatName(type: TxType, id: String): String =
            catMap["${type.id}:$id"]?.name ?: CategoryCatalog.findFallback(type, id).name

        val ledLabel = if (ledgerFilterId == "all") "全部账本" else (ledMap[ledgerFilterId]?.name ?: "未知账本")
        val accLabel = if (accountFilterId == "all") "全部账户" else (accMap[accountFilterId]?.name ?: "未知账户")
        val spanTag = if (scopeMode == "all") {
            "全量记录"
        } else {
            "${start.replace("-", "")}-${end.replace("-", "")}"
        }

        return when (format) {
            ExportFormat.CSV -> {
                val rows = mutableListOf<String>()
                rows += listOf("日期", "时间", "账本", "类型", "分类", "金额", "支付账户", "备注")
                    .joinToString(",") { csvEscape(it) }
                filtered.forEach { t ->
                    val amountStr = (if (t.type == TxType.INCOME) "+" else "-") + MoneyUtils.centsToDecimalString(t.amountCents)
                    rows += listOf(
                        t.date,
                        t.time,
                        ledMap[t.ledgerId]?.name ?: t.ledgerId,
                        t.type.label,
                        findCatName(t.type, t.categoryId),
                        amountStr,
                        accMap[t.accountId]?.name ?: t.accountId,
                        t.note
                    ).joinToString(",") { csvEscape(it) }
                }
                if (includeSummaryRow) {
                    val balSign = if (stats.balanceCents >= 0) "+" else ""
                    rows += listOf(
                        "汇总",
                        "",
                        ledLabel,
                        "共${stats.count}笔",
                        "支出 -${MoneyUtils.centsToDecimalString(stats.expenseCents)}",
                        "收入 +${MoneyUtils.centsToDecimalString(stats.incomeCents)}",
                        accLabel,
                        "净结余 $balSign${MoneyUtils.centsToDecimalString(stats.balanceCents)}"
                    ).joinToString(",") { csvEscape(it) }
                }
                val raw = rows.joinToString("\n")
                ExportPayload(
                    filename = "甘节账单_${ledLabel}_${spanTag}.csv",
                    mime = "text/csv",
                    content = "\uFEFF$raw",
                    previewLines = rows.take(4).joinToString("\n"),
                    transactions = filtered,
                    summary = stats
                )
            }

            ExportFormat.JSON -> {
                val dto = BackupPayloadDto(
                    app = "甘节极简记账",
                    version = 2,
                    exportedAt = Instant.now().toString(),
                    scope = BackupScopeDto(
                        mode = scopeMode,
                        start = if (scopeMode == "all") null else start,
                        end = if (scopeMode == "all") null else end,
                        ledger = ledLabel,
                        account = accLabel
                    ),
                    summary = BackupSummaryDto(
                        expense = MoneyUtils.centsToDouble(stats.expenseCents),
                        income = MoneyUtils.centsToDouble(stats.incomeCents),
                        balance = MoneyUtils.centsToDouble(stats.balanceCents),
                        count = stats.count
                    ),
                    categories = allCategories.map { c ->
                        BackupCategoryDto(
                            id = c.id,
                            type = c.type.id,
                            name = c.name,
                            icon = c.icon,
                            colorKey = c.colorKey,
                            isCustom = c.isCustom,
                            isActive = c.isActive,
                            sortOrder = c.sortOrder
                        )
                    },
                    ledgers = allLedgers.map { l ->
                        BackupLedgerDto(
                            id = l.id,
                            name = l.name,
                            desc = l.desc,
                            icon = l.icon,
                            colorKey = l.colorKey,
                            sortOrder = l.sortOrder
                        )
                    },
                    accounts = allAccounts.map { a ->
                        BackupAccountDto(
                            id = a.id,
                            name = a.name,
                            sub = a.sub,
                            type = a.type.id,
                            initialBalance = MoneyUtils.centsToDouble(a.initialBalanceCents),
                            currentBalance = MoneyUtils.centsToDouble(computeBalance(a.id)),
                            sharedLedgers = a.sharedLedgerIds,
                            sortOrder = a.sortOrder
                        )
                    },
                    transactions = filtered.map { t ->
                        BackupTransactionDto(
                            id = t.id,
                            ledgerId = t.ledgerId,
                            type = t.type.id,
                            category = t.categoryId,
                            amount = MoneyUtils.centsToDouble(t.amountCents),
                            note = t.note,
                            date = t.date,
                            time = t.time,
                            account = t.accountId,
                            createdAt = t.createdAt
                        )
                    }
                )
                val text = json.encodeToString(dto)
                ExportPayload(
                    filename = "甘节备份_${ledLabel}_${spanTag}.json",
                    mime = "application/json",
                    content = text,
                    previewLines = text.lines().take(7).joinToString("\n"),
                    transactions = filtered,
                    summary = stats
                )
            }

            ExportFormat.TEXT -> {
                val rangeText = if (scopeMode == "all") "全部时间" else "$start ~ $end"
                val lines = mutableListOf(
                    "【甘节账单汇总】$rangeText",
                    "范围：$ledLabel · $accLabel（共 ${stats.count} 笔）",
                    "支出：¥ ${MoneyUtils.centsToDecimalString(stats.expenseCents)} ｜ 收入：+¥ ${MoneyUtils.centsToDecimalString(stats.incomeCents)}",
                    "------------------------------"
                )
                filtered.take(20).forEach { t ->
                    val sign = if (t.type == TxType.INCOME) "+" else "-"
                    val shortDate = if (t.date.length >= 10) t.date.substring(5) else t.date
                    val lName = ledMap[t.ledgerId]?.name ?: t.ledgerId
                    val cName = findCatName(t.type, t.categoryId)
                    val aName = accMap[t.accountId]?.name ?: t.accountId
                    lines += "$shortDate [$lName] $cName $sign${MoneyUtils.centsToDecimalString(t.amountCents)} · ${t.note}（$aName）"
                }
                if (filtered.size > 20) {
                    lines += "... 其余 ${filtered.size - 20} 笔请使用 CSV 导出查看"
                }
                val text = lines.joinToString("\n")
                ExportPayload(
                    filename = "甘节摘要_${ledLabel}_${spanTag}.txt",
                    mime = "text/plain",
                    content = text,
                    previewLines = lines.take(6).joinToString("\n"),
                    transactions = filtered,
                    summary = stats
                )
            }
        }
    }

    fun parseBackupJson(rawText: String): Result<ParsedBackup> = runCatching {
        val cleaned = rawText.removePrefix("\uFEFF").trim()
        require(cleaned.isNotEmpty()) { "文件内容为空" }
        val dto = json.decodeFromString<BackupPayloadDto>(cleaned)
        require(dto.ledgers.isNotEmpty()) { "备份中未找到账本数据" }
        require(dto.accounts.isNotEmpty()) { "备份中未找到账户数据" }

        val ledgers = dto.ledgers.mapIndexed { idx, l ->
            Ledger(
                id = l.id.ifBlank { "led-$idx" },
                name = l.name.ifBlank { "未命名账本" },
                desc = l.desc,
                icon = l.icon.ifBlank { "book" },
                colorKey = normalizeColorKey(l.colorKey, l.colorVar),
                sortOrder = if (l.sortOrder != 0) l.sortOrder else idx
            )
        }
        val ledgerIds = ledgers.map { it.id }.toSet()

        val accounts = dto.accounts.mapIndexed { idx, a ->
            Account(
                id = a.id.ifBlank { "acc-$idx" },
                name = a.name.ifBlank { "未命名账户" },
                sub = a.sub,
                type = AccountType.fromId(a.type),
                initialBalanceCents = MoneyUtils.doubleToCents(a.initialBalance),
                sharedLedgerIds = a.sharedLedgers.filter { it in ledgerIds }.distinct(),
                sortOrder = if (a.sortOrder != 0) a.sortOrder else idx
            )
        }
        val accountIds = accounts.map { it.id }.toSet()

        val categories = if (dto.categories.isNotEmpty()) {
            dto.categories.mapIndexed { idx, c ->
                Category(
                    id = c.id.ifBlank { "cat-$idx" },
                    type = TxType.fromId(c.type),
                    name = c.name.ifBlank { "其他" },
                    icon = c.icon.ifBlank { "other" },
                    colorKey = normalizeColorKey(c.colorKey, c.colorVar),
                    isCustom = c.isCustom,
                    isActive = c.isActive,
                    sortOrder = if (c.sortOrder != 0) c.sortOrder else idx
                )
            }
        } else {
            // Backwards compatibility with v2.0 HTML prototype exports (which omit categories)
            val base = CategoryCatalog.initialCategories().toMutableList()
            val seen = base.map { "${it.type.id}:${it.id}" }.toMutableSet()
            dto.transactions.forEach { t ->
                val txType = TxType.fromId(t.type)
                val k = "${txType.id}:${t.category}"
                if (seen.add(k)) {
                    val fb = CategoryCatalog.findFallback(txType, t.category)
                    base += fb.copy(id = t.category, isActive = true, sortOrder = base.size)
                }
            }
            base
        }

        val nowMs = System.currentTimeMillis()
        val transactions = dto.transactions.mapIndexedNotNull { idx, t ->
            if (t.ledgerId !in ledgerIds || t.account !in accountIds) return@mapIndexedNotNull null
            val cents = MoneyUtils.doubleToCents(t.amount).coerceAtLeast(0L)
            if (cents <= 0L) return@mapIndexedNotNull null
            TransactionItem(
                id = t.id.ifBlank { "tx-imp-$idx-$nowMs" },
                ledgerId = t.ledgerId,
                type = TxType.fromId(t.type),
                categoryId = t.category.ifBlank { "other" },
                amountCents = cents,
                note = t.note,
                date = t.date,
                time = t.time.ifBlank { "12:00" },
                accountId = t.account,
                createdAt = if (t.createdAt > 0L) t.createdAt else nowMs - idx * 100L
            )
        }

        ParsedBackup(
            ledgers = ledgers,
            accounts = accounts,
            categories = categories,
            transactions = transactions,
            exportedAt = dto.exportedAt
        )
    }
}
