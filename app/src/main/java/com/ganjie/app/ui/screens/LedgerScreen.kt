package com.ganjie.app.ui.screens

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.material3.VerticalDivider
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ganjie.app.R
import com.ganjie.app.data.model.DateUtils
import com.ganjie.app.data.model.LedgerFilterType
import com.ganjie.app.data.model.LedgerPeriodMode
import com.ganjie.app.data.model.MoneyUtils
import com.ganjie.app.data.model.TransactionItem
import com.ganjie.app.data.model.TxType
import com.ganjie.app.ui.GanjieUiState
import com.ganjie.app.ui.components.FilterPill
import com.ganjie.app.ui.components.GanjieCard
import com.ganjie.app.ui.components.GanjieIcon
import com.ganjie.app.ui.components.IconCircleBadge
import com.ganjie.app.ui.components.IconRegistry
import com.ganjie.app.ui.components.SplitAmountText
import com.ganjie.app.ui.components.TabularText
import com.ganjie.app.ui.theme.Ganjie

private data class DayTxGroup(
    val date: String,
    val items: List<TransactionItem>,
    val dayExpenseCents: Long,
    val dayIncomeCents: Long
)

@Composable
fun LedgerScreen(
    state: GanjieUiState,
    onOpenLedgerPicker: () -> Unit,
    onOpenDatePicker: () -> Unit,
    onTogglePrivacy: () -> Unit,
    onToggleSearch: () -> Unit,
    onSearchQueryChange: (String) -> Unit,
    onFilterTypeChange: (LedgerFilterType) -> Unit,
    onPrevPeriod: () -> Unit,
    onNextPeriod: () -> Unit,
    onTxClick: (String) -> Unit,
    modifier: Modifier = Modifier
) {
    val c = Ganjie.colors
    val activeLedger = if (state.activeLedgerId == "all") null else state.resolveLedger(state.activeLedgerId)
    val baseTxs = remember(
        state.transactions,
        state.ledgerPeriodMode,
        state.ledgerMonth,
        state.ledgerYear,
        state.activeLedgerId
    ) {
        state.ledgerPeriodTransactions(state.activeLedgerId)
    }
    val stats = remember(baseTxs) { state.summarize(baseTxs) }
    val periodLabel = state.ledgerPeriodLabel()
    val periodButtonLabel = if (state.ledgerPeriodMode == LedgerPeriodMode.YEAR) {
        "$periodLabel 全年"
    } else periodLabel

    val filtered = remember(baseTxs, state.searchQuery, state.ledgerFilterType, state.categories, state.accounts, state.ledgers) {
        val q = state.searchQuery.trim().lowercase()
        baseTxs.filter { tx ->
            val matchType = when (state.ledgerFilterType) {
                LedgerFilterType.ALL -> true
                LedgerFilterType.EXPENSE -> tx.type == TxType.EXPENSE
                LedgerFilterType.INCOME -> tx.type == TxType.INCOME
            }
            if (!matchType) return@filter false
            if (q.isEmpty()) return@filter true
            val catName = state.resolveCategory(tx.type, tx.categoryId).name.lowercase()
            val accName = (state.resolveAccount(tx.accountId)?.name ?: "").lowercase()
            val ledName = (state.resolveLedger(tx.ledgerId)?.name ?: "").lowercase()
            tx.note.lowercase().contains(q) || catName.contains(q) || accName.contains(q) || ledName.contains(q)
        }
    }

    val groups = remember(filtered) {
        val map = LinkedHashMap<String, MutableList<TransactionItem>>()
        filtered.forEach { tx -> map.getOrPut(tx.date) { mutableListOf() }.add(tx) }
        map.entries.map { (date, list) ->
            var exp = 0L
            var inc = 0L
            list.forEach { if (it.type == TxType.EXPENSE) exp += it.amountCents else inc += it.amountCents }
            DayTxGroup(date, list, exp, inc)
        }
    }

    LazyColumn(
        modifier = modifier
            .fillMaxSize()
            .background(c.bg)
            .statusBarsPadding(),
        contentPadding = PaddingValues(start = 20.dp, end = 20.dp, top = 10.dp, bottom = 28.dp),
        verticalArrangement = Arrangement.spacedBy(15.dp)
    ) {
        // Top Row: Ledger switcher + privacy/search tools (+ collapsible search card inside same item so zero ghost gap)
        item {
            Column(modifier = Modifier.fillMaxWidth()) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Row(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(c.surface2)
                            .clickable(onClick = onOpenLedgerPicker)
                            .padding(horizontal = 13.dp, vertical = 7.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        GanjieIcon(
                            resId = IconRegistry.categoryIcon(activeLedger?.icon ?: "book"),
                            tint = if (activeLedger != null) c.chartColor(activeLedger.colorKey) else c.accent,
                            size = 16.dp
                        )
                        Text(
                            text = activeLedger?.name ?: "全部账本",
                            color = c.ink,
                            fontSize = 14.sp,
                            fontWeight = FontWeight.SemiBold,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                        GanjieIcon(resId = R.drawable.ic_ui_chev_down, tint = c.muted, size = 14.dp)
                    }

                    Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                        Box(
                            modifier = Modifier
                                .size(34.dp)
                                .clip(CircleShape)
                                .clickable(onClick = onTogglePrivacy),
                            contentAlignment = Alignment.Center
                        ) {
                            GanjieIcon(
                                resId = if (state.prefs.hideAmounts) R.drawable.ic_ui_eye_off else R.drawable.ic_ui_eye,
                                tint = c.muted,
                                size = 18.dp
                            )
                        }
                        Box(
                            modifier = Modifier
                                .size(34.dp)
                                .clip(CircleShape)
                                .background(if (state.searchOpen) c.accentSoft else c.bg)
                                .clickable(onClick = onToggleSearch),
                            contentAlignment = Alignment.Center
                        ) {
                            GanjieIcon(
                                resId = R.drawable.ic_ui_search,
                                tint = if (state.searchOpen) c.accent else c.muted,
                                size = 18.dp
                            )
                        }
                    }
                }

                AnimatedVisibility(visible = state.searchOpen) {
                    Column {
                        Spacer(Modifier.height(12.dp))
                        GanjieCard(contentPadding = PaddingValues(12.dp)) {
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clip(RoundedCornerShape(12.dp))
                                    .background(c.surface2)
                                    .padding(horizontal = 10.dp, vertical = 8.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(8.dp)
                            ) {
                                GanjieIcon(resId = R.drawable.ic_ui_search, tint = c.faint, size = 15.dp)
                                Box(modifier = Modifier.weight(1f)) {
                                    if (state.searchQuery.isEmpty()) {
                                        Text(
                                            text = "搜索备注、分类、账本或账户...",
                                            color = c.faint,
                                            fontSize = 12.sp
                                        )
                                    }
                                    BasicTextField(
                                        value = state.searchQuery,
                                        onValueChange = onSearchQueryChange,
                                        singleLine = true,
                                        textStyle = TextStyle(color = c.ink, fontSize = 12.sp),
                                        cursorBrush = SolidColor(c.accent),
                                        modifier = Modifier.fillMaxWidth()
                                    )
                                }
                                if (state.searchQuery.isNotEmpty()) {
                                    GanjieIcon(
                                        resId = R.drawable.ic_ui_close,
                                        tint = c.faint,
                                        size = 14.dp,
                                        modifier = Modifier.clickable { onSearchQueryChange("") }
                                    )
                                }
                            }
                            Spacer(Modifier.height(8.dp))
                            Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                LedgerFilterType.entries.forEach { ft ->
                                    FilterPill(
                                        label = ft.label,
                                        selected = state.ledgerFilterType == ft,
                                        onClick = { onFilterTypeChange(ft) }
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }

        // Unified Period Summary Card (Direct Year/Month Picker + Expense & Income Split)
        item {
            GanjieCard(contentPadding = PaddingValues(horizontal = 16.dp, vertical = 14.dp)) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Box(
                            modifier = Modifier
                                .size(30.dp)
                                .clip(CircleShape)
                                .clickable(onClick = onPrevPeriod),
                            contentAlignment = Alignment.Center
                        ) {
                            GanjieIcon(resId = R.drawable.ic_ui_chev_l, tint = c.muted, size = 16.dp)
                        }
                        Row(
                            modifier = Modifier
                                .clip(CircleShape)
                                .background(c.surface2)
                                .clickable(onClick = onOpenDatePicker)
                                .padding(horizontal = 11.dp, vertical = 5.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(4.dp)
                        ) {
                            TabularText(
                                text = periodButtonLabel,
                                color = c.ink,
                                fontSize = 13.sp,
                                fontWeight = FontWeight.SemiBold
                            )
                            GanjieIcon(resId = R.drawable.ic_ui_chev_down, tint = c.muted, size = 13.dp)
                        }
                        Box(
                            modifier = Modifier
                                .size(30.dp)
                                .clip(CircleShape)
                                .clickable(onClick = onNextPeriod),
                            contentAlignment = Alignment.Center
                        ) {
                            GanjieIcon(resId = R.drawable.ic_ui_chev_r, tint = c.muted, size = 16.dp)
                        }
                    }

                    Box(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(c.surface2)
                            .padding(horizontal = 10.dp, vertical = 4.dp)
                    ) {
                        TabularText(
                            text = "共 ${stats.count} 笔",
                            color = c.muted,
                            fontSize = 12.sp
                        )
                    }
                }

                Spacer(Modifier.height(11.dp))
                HorizontalDivider(thickness = 1.dp, color = c.border)
                Spacer(Modifier.height(12.dp))

                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(IntrinsicSize.Min),
                    verticalAlignment = Alignment.Bottom
                ) {
                    Column(modifier = Modifier.weight(1.25f)) {
                        Text(text = "支出", color = c.muted, fontSize = 12.sp)
                        Spacer(Modifier.height(6.dp))
                        SplitAmountText(
                            cents = stats.expenseCents,
                            hidden = state.prefs.hideAmounts,
                            mainSize = 24.sp,
                            symbolSize = 14.sp,
                            decSize = 14.sp,
                            color = c.ink
                        )
                    }
                    VerticalDivider(
                        thickness = 1.dp,
                        color = c.border,
                        modifier = Modifier.padding(horizontal = 14.dp, vertical = 2.dp)
                    )
                    Column(modifier = Modifier.weight(1f)) {
                        Text(text = "收入", color = c.muted, fontSize = 12.sp)
                        Spacer(Modifier.height(8.dp))
                        SplitAmountText(
                            cents = stats.incomeCents,
                            hidden = state.prefs.hideAmounts,
                            mainSize = 18.sp,
                            symbolSize = 12.sp,
                            decSize = 12.sp,
                            color = c.income
                        )
                    }
                }
            }
        }

        // Empty state or grouped chronological transactions
        if (groups.isEmpty()) {
            item {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 48.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Box(
                        modifier = Modifier
                            .size(50.dp)
                            .clip(RoundedCornerShape(16.dp))
                            .background(c.accentSoft),
                        contentAlignment = Alignment.Center
                    ) {
                        GanjieIcon(resId = R.drawable.ic_ui_ledger, tint = c.accent, size = 22.dp)
                    }
                    Text(
                        text = "${periodLabel}暂无账单",
                        color = c.ink,
                        fontSize = 14.sp,
                        fontWeight = FontWeight.Medium
                    )
                    Text(
                        text = "点击上方日期可直接选年或月份，或点「记一笔」添加",
                        color = c.muted,
                        fontSize = 12.sp
                    )
                }
            }
        } else {
            items(groups, key = { it.date }) { group ->
                Column(verticalArrangement = Arrangement.spacedBy(7.dp)) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 4.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Text(
                            text = DateUtils.formatDateHeading(group.date),
                            color = c.muted,
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Medium
                        )
                        val daySummaryParts = buildList {
                            if (group.dayExpenseCents > 0L) {
                                add("支 ${MoneyUtils.format(group.dayExpenseCents, hidden = state.prefs.hideAmounts, showSymbol = false)}")
                            }
                            if (group.dayIncomeCents > 0L) {
                                add("收 ${MoneyUtils.format(group.dayIncomeCents, hidden = state.prefs.hideAmounts, showSymbol = false)}")
                            }
                        }
                        TabularText(
                            text = daySummaryParts.joinToString(" · "),
                            color = c.muted,
                            fontSize = 12.sp
                        )
                    }

                    GanjieCard {
                        group.items.forEachIndexed { idx, tx ->
                            val cat = state.resolveCategory(tx.type, tx.categoryId)
                            val acc = state.resolveAccount(tx.accountId)
                            val led = state.resolveLedger(tx.ledgerId)
                            val noteText = tx.note.takeIf { it.isNotBlank() && it != cat.name }.orEmpty()
                            val subMeta = listOf(noteText, acc?.name.orEmpty(), tx.time)
                                .filter { it.isNotBlank() }
                                .joinToString(" · ")
                            val compact = state.prefs.compactList

                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clickable { onTxClick(tx.id) }
                                    .padding(horizontal = 16.dp, vertical = if (compact) 10.dp else 13.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(12.dp)
                            ) {
                                IconCircleBadge(
                                    iconKey = cat.icon,
                                    tint = c.chartColor(cat.colorKey),
                                    size = 36.dp,
                                    iconSize = 17.dp
                                )
                                Column(modifier = Modifier.weight(1f)) {
                                    Row(
                                        verticalAlignment = Alignment.CenterVertically,
                                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                                    ) {
                                        Text(
                                            text = cat.name,
                                            color = c.ink,
                                            fontSize = 14.sp,
                                            fontWeight = FontWeight.Medium,
                                            maxLines = 1
                                        )
                                        if (state.activeLedgerId == "all" && led != null) {
                                            Box(
                                                modifier = Modifier
                                                    .clip(RoundedCornerShape(6.dp))
                                                    .background(c.surface2)
                                                    .padding(horizontal = 6.dp, vertical = 2.dp)
                                            ) {
                                                Text(
                                                    text = led.name,
                                                    color = c.muted,
                                                    fontSize = 11.sp,
                                                    maxLines = 1
                                                )
                                            }
                                        }
                                        if (compact && noteText.isNotEmpty()) {
                                            Text(
                                                text = noteText,
                                                color = c.faint,
                                                fontSize = 12.sp,
                                                maxLines = 1,
                                                overflow = TextOverflow.Ellipsis
                                            )
                                        }
                                    }
                                    if (!compact && subMeta.isNotEmpty()) {
                                        Spacer(Modifier.height(2.dp))
                                        Text(
                                            text = subMeta,
                                            color = c.faint,
                                            fontSize = 12.sp,
                                            maxLines = 1,
                                            overflow = TextOverflow.Ellipsis
                                        )
                                    }
                                }
                                TabularText(
                                    text = if (state.prefs.hideAmounts) "••••"
                                    else "${if (tx.type == TxType.INCOME) "+" else "-"}${MoneyUtils.format(tx.amountCents, showSymbol = false)}",
                                    color = if (tx.type == TxType.INCOME) c.income else c.ink,
                                    fontSize = 14.sp,
                                    fontWeight = FontWeight.SemiBold
                                )
                            }
                            if (idx != group.items.lastIndex) {
                                HorizontalDivider(
                                    thickness = 1.dp,
                                    color = c.border
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}
