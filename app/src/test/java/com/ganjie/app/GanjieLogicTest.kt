package com.ganjie.app

import com.ganjie.app.data.export.ExportImportManager
import com.ganjie.app.data.model.CategoryCatalog
import com.ganjie.app.data.model.ExportFormat
import com.ganjie.app.data.model.MoneyUtils
import com.ganjie.app.data.model.SeedData
import com.ganjie.app.data.model.TxType
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class GanjieLogicTest {
    @Test
    fun evalExpressionHandlesExactDecimals() {
        assertEquals(28000L, MoneyUtils.evalExpressionToCents("185+95"))
        assertEquals(30L, MoneyUtils.evalExpressionToCents("0.1+0.2"))
        assertEquals(12345L, MoneyUtils.evalExpressionToCents("200-76.55"))
        assertEquals(0L, MoneyUtils.evalExpressionToCents("10-50"))
        assertTrue(MoneyUtils.hasOperator("185+95"))
        assertFalse(MoneyUtils.hasOperator("185"))
        assertEquals("¥ 6,428.50", MoneyUtils.format(642850L))
        assertEquals("+¥ 100.00", MoneyUtils.format(10000L, showSign = true))
    }

    @Test
    fun jsonExportAndImportRoundTrip() {
        val ledgers = SeedData.demoLedgers()
        val accounts = SeedData.demoAccounts()
        val categories = CategoryCatalog.initialCategories()
        val txs = SeedData.demoTransactions()

        val payload = ExportImportManager.buildExport(
            format = ExportFormat.JSON,
            scopeMode = "all",
            start = "2026-01-01",
            end = "2026-12-31",
            ledgerFilterId = "all",
            accountFilterId = "all",
            includeSummaryRow = true,
            allLedgers = ledgers,
            allAccounts = accounts,
            allCategories = categories,
            allTransactions = txs,
            computeBalance = { id -> accounts.first { it.id == id }.initialBalanceCents }
        )

        val parsed = ExportImportManager.parseBackupJson(payload.content).getOrThrow()
        assertEquals(ledgers.size, parsed.ledgers.size)
        assertEquals(accounts.size, parsed.accounts.size)
        assertEquals(categories.size, parsed.categories.size)
        assertEquals(txs.size, parsed.transactions.size)
        assertEquals(txs.sumOf { it.amountCents }, parsed.transactions.sumOf { it.amountCents })
    }

    @Test
    fun csvExportHasBomAndChineseHeaders() {
        val ledgers = SeedData.demoLedgers()
        val accounts = SeedData.demoAccounts()
        val categories = CategoryCatalog.initialCategories()
        val txs = SeedData.demoTransactions().take(2)

        val payload = ExportImportManager.buildExport(
            format = ExportFormat.CSV,
            scopeMode = "all",
            start = "2026-12-01",
            end = "2026-12-31",
            ledgerFilterId = "all",
            accountFilterId = "all",
            includeSummaryRow = true,
            allLedgers = ledgers,
            allAccounts = accounts,
            allCategories = categories,
            allTransactions = txs,
            computeBalance = { 0L }
        )

        assertTrue(payload.content.startsWith("\uFEFF"))
        assertTrue(payload.content.contains("\"日期\",\"时间\",\"账本\",\"类型\",\"分类\",\"金额\",\"支付账户\",\"备注\""))
        assertEquals(2, payload.summary.count)
        assertEquals(2, txs.count { it.type == TxType.EXPENSE })
    }

    @Test
    fun importsLegacyPrototypeJsonWithoutCategories() {
        val legacyJson = """
            {
              "app": "甘节极简记账",
              "ledgers": [{"id": "daily", "name": "日常账本", "desc": "个人", "icon": "book", "colorVar": "--p-c1"}],
              "accounts": [{"id": "wechat", "name": "微信零钱", "sub": "高频", "type": "wallet", "initialBalance": 100.5, "sharedLedgers": ["daily"]}],
              "transactions": [{"id": "t1", "ledgerId": "daily", "type": "expense", "category": "pet", "amount": 68.4, "note": "猫粮", "date": "2026-12-16", "time": "10:00", "account": "wechat"}]
            }
        """.trimIndent()

        val parsed = ExportImportManager.parseBackupJson(legacyJson).getOrThrow()
        assertEquals(1, parsed.ledgers.size)
        assertEquals(10050L, parsed.accounts.first().initialBalanceCents)
        assertEquals(6840L, parsed.transactions.first().amountCents)
        assertTrue(parsed.categories.any { it.id == "pet" && it.name == "宠物" })
    }
}
