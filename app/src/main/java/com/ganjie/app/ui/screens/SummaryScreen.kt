package com.ganjie.app.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ganjie.app.R
import com.ganjie.app.data.model.DateUtils
import com.ganjie.app.data.model.MoneyUtils
import com.ganjie.app.data.model.RangePresetId
import com.ganjie.app.data.model.SummaryDim
import com.ganjie.app.data.model.TransactionItem
import com.ganjie.app.data.model.TxType
import com.ganjie.app.ui.GanjieUiState
import com.ganjie.app.ui.components.DonutChart
import com.ganjie.app.ui.components.DonutSegment
import com.ganjie.app.ui.components.FilterPill
import com.ganjie.app.ui.components.GanjieCard
import com.ganjie.app.ui.components.GanjieIcon
import com.ganjie.app.ui.components.IconRegistry
import com.ganjie.app.ui.components.SplitAmountText
import com.ganjie.app.ui.components.TabularText
import com.ganjie.app.ui.components.TrendLineChart
import com.ganjie.app.ui.components.TrendPoint
import com.ganjie.app.ui.theme.Ganjie
import java.time.YearMonth
import java.time.temporal.ChronoUnit
import kotlin.math.roundToInt

private data class BreakdownEntry(
    val key: String,
    val name: String,
    val iconKey: String,
    val colorKey: String,
    val valueCents: Long,
    val count: Int,
    val txs: List<TransactionItem>
)

@Composable
fun SummaryScreen(
    state: GanjieUiState,
    onOpenExport: () -> Unit,
    onOpenRangePicker: () -> Unit,
    onPresetClick: (RangePresetId) -> Unit,
    onTypeChange: (TxType) -> Unit,
    onDimChange: (SummaryDim) -> Unit,
    onSelectBreakdownKey: (String?) -> Unit,
    onSelectPoint: (Int) -> Unit,
    onTxClick: (String) -> Unit,
    modifier: Modifier = Modifier
) {
    val c = Ganjie.colors
    val txs = remember(state.transactions, state.summaryStart, state.summaryEnd, state.summaryLedgerId, state.summaryAccountId) {
        state.filteredTransactions()
    }
    val stats = remember(txs) { state.summarize(txs) }
    val days = remember(state.summaryStart, state.summaryEnd) {
        DateUtils.countDaysInclusive(state.summaryStart, state.summaryEnd)
    }
    val typedTxs = remember(txs, state.summaryType) { txs.filter { it.type == state.summaryType } }
    val totalCents = if (state.summaryType == TxType.EXPENSE) stats.expenseCents else stats.incomeCents
    val dailyAvgCents = if (days > 0) totalCents / days else 0L

    // Build chronological trend buckets (monthly if span >= 120 days, else up to 12 evenly spaced buckets)
    val trendPoints = remember(typedTxs, state.summaryStart, state.summaryEnd, days) {
        val dateTotals = mutableMapOf<String, Long>()
        typedTxs.forEach { tx -> dateTotals[tx.date] = (dateTotals[tx.date] ?: 0L) + tx.amountCents }

        if (days >= 120) {
            val out = mutableListOf<TrendPoint>()
            var ym = DateUtils.parseYm(state.summaryStart.take(7))
            val endYm = DateUtils.parseYm(state.summaryEnd.take(7))
            var guard = 0
            while (!ym.isAfter(endYm) && guard < 24) {
                val ymPrefix = ym.toString()
                val sum = dateTotals.entries.filter { it.key.startsWith(ymPrefix) }.sumOf { it.value }
                out += TrendPoint(
                    label = "${ym.monthValue}月",
                    fullLabel = "${ym.year}年${ym.monthValue}月",
                    valueCents = sum
                )
                ym = ym.plusMonths(1)
                guard += 1
            }
            out
        } else {
            val bucketCount = days.coerceIn(1, 12)
            val sDate = DateUtils.parseDate(state.summaryStart)
            val eDate = DateUtils.parseDate(state.summaryEnd)
            val spanDays = (ChronoUnit.DAYS.between(sDate, eDate) + 1).coerceAtLeast(1L).toDouble()
            val step = spanDays / bucketCount
            (0 until bucketCount).map { i ->
                val startOffset = (i * step).toLong()
                val endOffset = maxOf(startOffset, ((i + 1) * step).toLong() - 1L)
                val bs = sDate.plusDays(startOffset)
                val be = if (i == bucketCount - 1) eDate else sDate.plusDays(endOffset)
                val bsStr = bs.toString()
                val beStr = be.toString()
                val sum = dateTotals.entries.filter { it.key in bsStr..beStr }.sumOf { it.value }
                TrendPoint(
                    label = DateUtils.formatShortDate(bsStr),
                    fullLabel = if (bsStr == beStr) bsStr.drop(5) else "${bsStr.drop(5)}~${beStr.drop(5)}",
                    valueCents = sum
                )
            }
        }
    }

    val activePtIdx = remember(trendPoints, state.summarySelectedPtIdx) {
        val explicit = state.summarySelectedPtIdx
        if (explicit != null && explicit in trendPoints.indices) explicit
        else trendPoints.indices.maxByOrNull { trendPoints[it].valueCents } ?: 0
    }
    val activePt = trendPoints.getOrNull(activePtIdx)

    // Breakdown by dimension
    val breakdown = remember(typedTxs, state.summaryDim, state.summaryType, state.categories, state.accounts, state.ledgers) {
        val map = LinkedHashMap<String, MutableList<TransactionItem>>()
        typedTxs.forEach { tx ->
            val key = when (state.summaryDim) {
                SummaryDim.CATEGORY -> tx.categoryId
                SummaryDim.ACCOUNT -> tx.accountId
                SummaryDim.LEDGER -> tx.ledgerId
            }
            map.getOrPut(key) { mutableListOf() }.add(tx)
        }
        val palette = listOf("c1", "c2", "c3", "c4", "c5", "c6")
        map.entries.mapIndexed { idx, (key, list) ->
            val value = list.sumOf { it.amountCents }
            when (state.summaryDim) {
                SummaryDim.CATEGORY -> {
                    val cat = state.resolveCategory(state.summaryType, key)
                    BreakdownEntry(key, cat.name, cat.icon, cat.colorKey, value, list.size, list)
                }

                SummaryDim.ACCOUNT -> {
                    val acc = state.resolveAccount(key)
                    BreakdownEntry(
                        key = key,
                        name = acc?.name ?: key,
                        iconKey = acc?.type?.icon ?: "card",
                        colorKey = palette[idx % palette.size],
                        valueCents = value,
                        count = list.size,
                        txs = list
                    )
                }

                SummaryDim.LEDGER -> {
                    val led = state.resolveLedger(key)
                    BreakdownEntry(
                        key = key,
                        name = led?.name ?: key,
                        iconKey = led?.icon ?: "book",
                        colorKey = led?.colorKey ?: palette[idx % palette.size],
                        valueCents = value,
                        count = list.size,
                        txs = list
                    )
                }
            }
        }.sortedByDescending { it.valueCents }
    }

    val sumAll = breakdown.sumOf { it.valueCents }.coerceAtLeast(1L)
    val selectedEntry = state.summarySelectedKey?.let { k -> breakdown.firstOrNull { it.key == k } }
    val scopeLedgerLabel = if (state.summaryLedgerId == "all") "全部账本" else (state.resolveLedger(state.summaryLedgerId)?.name ?: "账本")
    val scopeAccountLabel = if (state.summaryAccountId == "all") "全部账户" else (state.resolveAccount(state.summaryAccountId)?.name ?: "账户")

    LazyColumn(
        modifier = modifier
            .fillMaxSize()
            .background(c.bg)
            .statusBarsPadding(),
        contentPadding = PaddingValues(start = 20.dp, end = 20.dp, top = 12.dp, bottom = 28.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        // Header + export & custom range buttons
        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(
                    text = "自定义汇总",
                    color = c.ink,
                    fontSize = 17.sp,
                    fontWeight = FontWeight.SemiBold
                )
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    Row(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(c.surface2)
                            .clickable(onClick = onOpenExport)
                            .padding(horizontal = 10.dp, vertical = 7.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        GanjieIcon(resId = R.drawable.ic_ui_export, tint = c.muted, size = 14.dp)
                        Text(text = "导出", color = c.muted, fontSize = 12.sp, fontWeight = FontWeight.Medium)
                    }
                    Row(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(c.accentSoft)
                            .clickable(onClick = onOpenRangePicker)
                            .padding(horizontal = 12.dp, vertical = 7.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(5.dp)
                    ) {
                        GanjieIcon(resId = R.drawable.ic_ui_sliders, tint = c.accent, size = 14.dp)
                        Text(text = "自定义范围", color = c.accent, fontSize = 12.sp, fontWeight = FontWeight.Medium)
                    }
                }
            }
        }

        // Quick Range Presets
        item {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                state.presets.forEach { preset ->
                    val active = state.summaryPresetId == preset.id &&
                        state.summaryStart == preset.start && state.summaryEnd == preset.end
                    FilterPill(
                        label = preset.label,
                        selected = active,
                        onClick = { onPresetClick(preset.id) }
                    )
                }
                FilterPill(
                    label = "自选日期",
                    selected = state.summaryPresetId == RangePresetId.CUSTOM,
                    onClick = onOpenRangePicker
                )
            }
        }

        // Scope & Trend Summary Card
        item {
            GanjieCard(contentPadding = PaddingValues(18.dp)) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    TabularText(
                        text = "${state.summaryStart} ~ ${state.summaryEnd} · ${days}天",
                        color = c.muted,
                        fontSize = 11.sp
                    )
                    Box(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(c.surface2)
                            .clickable(onClick = onOpenRangePicker)
                            .padding(horizontal = 8.dp, vertical = 3.dp)
                    ) {
                        Text(
                            text = "$scopeLedgerLabel · $scopeAccountLabel",
                            color = c.muted,
                            fontSize = 11.sp,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                    }
                }

                Spacer(Modifier.height(14.dp))

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                        listOf(TxType.EXPENSE to "区间支出", TxType.INCOME to "区间收入").forEach { (type, label) ->
                            val active = state.summaryType == type
                            Column(
                                modifier = Modifier.clickable { onTypeChange(type) },
                                horizontalAlignment = Alignment.CenterHorizontally
                            ) {
                                Text(
                                    text = label,
                                    color = if (active) c.ink else c.muted,
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.Medium
                                )
                                Spacer(Modifier.height(4.dp))
                                Box(
                                    modifier = Modifier
                                        .width(44.dp)
                                        .height(2.dp)
                                        .background(if (active) c.accent else Color.Transparent)
                                )
                            }
                        }
                    }
                    TabularText(
                        text = "日均 ${MoneyUtils.format(dailyAvgCents, hidden = state.prefs.hideAmounts)}",
                        color = c.muted,
                        fontSize = 12.sp
                    )
                }

                Spacer(Modifier.height(12.dp))

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.Bottom,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    SplitAmountText(
                        cents = totalCents,
                        hidden = state.prefs.hideAmounts,
                        mainSize = 24.sp,
                        symbolSize = 15.sp,
                        decSize = 15.sp,
                        color = if (state.summaryType == TxType.INCOME) c.income else c.ink
                    )
                    if (activePt != null) {
                        Column(horizontalAlignment = Alignment.End) {
                            Text(text = activePt.fullLabel, color = c.faint, fontSize = 11.sp)
                            TabularText(
                                text = MoneyUtils.format(activePt.valueCents, hidden = state.prefs.hideAmounts),
                                color = c.accent,
                                fontSize = 12.sp,
                                fontWeight = FontWeight.SemiBold
                            )
                        }
                    }
                }

                Spacer(Modifier.height(10.dp))
                TrendLineChart(
                    points = trendPoints,
                    activeIndex = activePtIdx,
                    onSelectIndex = onSelectPoint
                )

                Spacer(Modifier.height(12.dp))
                HorizontalDivider(thickness = 1.dp, color = c.border)
                Spacer(Modifier.height(12.dp))

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(text = "范围内净结余", color = c.muted, fontSize = 12.sp)
                    TabularText(
                        text = "${MoneyUtils.format(stats.balanceCents, hidden = state.prefs.hideAmounts, showSign = true)}（共 ${stats.count} 笔）",
                        color = c.ink,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                }
            }
        }

        // Multi-Dimension Breakdown Card
        item {
            GanjieCard(contentPadding = PaddingValues(18.dp)) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Row(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(c.surface2)
                            .padding(3.dp),
                        horizontalArrangement = Arrangement.spacedBy(2.dp)
                    ) {
                        SummaryDim.entries.forEach { d ->
                            val active = state.summaryDim == d
                            Box(
                                modifier = Modifier
                                    .clip(CircleShape)
                                    .background(if (active) c.accent else Color.Transparent)
                                    .clickable { onDimChange(d) }
                                    .padding(horizontal = 11.dp, vertical = 5.dp)
                            ) {
                                Text(
                                    text = d.label,
                                    color = if (active) c.accentInk else c.muted,
                                    fontSize = 12.sp,
                                    fontWeight = if (active) FontWeight.Medium else FontWeight.Normal
                                )
                            }
                        }
                    }

                    if (selectedEntry != null) {
                        Text(
                            text = "全部",
                            color = c.muted,
                            fontSize = 12.sp,
                            textDecoration = TextDecoration.Underline,
                            modifier = Modifier.clickable { onSelectBreakdownKey(null) }
                        )
                    }
                }

                Spacer(Modifier.height(16.dp))

                if (breakdown.isEmpty()) {
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(vertical = 24.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(text = "该范围内暂无数据", color = c.muted, fontSize = 12.sp)
                    }
                } else {
                    val centerEntry = selectedEntry ?: breakdown.first()
                    val centerPct = ((centerEntry.valueCents.toFloat() / sumAll) * 100f).roundToInt()
                    val segments = breakdown.map { item ->
                        DonutSegment(item.key, item.name, item.valueCents, c.chartColor(item.colorKey))
                    }

                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(18.dp)
                    ) {
                        DonutChart(
                            segments = segments,
                            selectedKey = state.summarySelectedKey,
                            centerName = centerEntry.name,
                            centerPercent = centerPct,
                            onSelectKey = { onSelectBreakdownKey(it) },
                            modifier = Modifier.size(112.dp)
                        )

                        Column(
                            modifier = Modifier.weight(1f),
                            verticalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            breakdown.take(4).forEach { item ->
                                val pct = ((item.valueCents.toFloat() / sumAll) * 100f).roundToInt()
                                val isActive = state.summarySelectedKey == item.key
                                val dimmed = state.summarySelectedKey != null && !isActive
                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .alpha(if (dimmed) 0.45f else 1f)
                                        .clickable { onSelectBreakdownKey(item.key) }
                                        .padding(vertical = 1.dp),
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.SpaceBetween
                                ) {
                                    Row(
                                        modifier = Modifier.weight(1f),
                                        verticalAlignment = Alignment.CenterVertically,
                                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                                    ) {
                                        Box(
                                            modifier = Modifier
                                                .size(9.dp)
                                                .clip(CircleShape)
                                                .background(c.chartColor(item.colorKey))
                                        )
                                        Text(
                                            text = item.name,
                                            color = c.ink,
                                            fontSize = 12.sp,
                                            fontWeight = FontWeight.Medium,
                                            maxLines = 1,
                                            overflow = TextOverflow.Ellipsis
                                        )
                                    }
                                    TabularText(
                                        text = "$pct%",
                                        color = c.muted,
                                        fontSize = 12.sp
                                    )
                                }
                            }
                        }
                    }

                    Spacer(Modifier.height(16.dp))
                    HorizontalDivider(thickness = 1.dp, color = c.border)
                    Spacer(Modifier.height(12.dp))

                    // Ranking List with Progress Bars
                    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                        breakdown.forEach { item ->
                            val frac = (item.valueCents.toFloat() / sumAll).coerceIn(0f, 1f)
                            val isActive = state.summarySelectedKey == item.key
                            val dimmed = state.summarySelectedKey != null && !isActive
                            Column(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .alpha(if (dimmed) 0.42f else 1f)
                                    .clickable { onSelectBreakdownKey(item.key) },
                                verticalArrangement = Arrangement.spacedBy(6.dp)
                            ) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.SpaceBetween
                                ) {
                                    Row(
                                        modifier = Modifier.weight(1f),
                                        verticalAlignment = Alignment.CenterVertically,
                                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                                    ) {
                                        GanjieIcon(
                                            resId = IconRegistry.categoryIcon(item.iconKey),
                                            tint = c.chartColor(item.colorKey),
                                            size = 16.dp
                                        )
                                        Text(
                                            text = item.name,
                                            color = c.ink,
                                            fontSize = 12.sp,
                                            fontWeight = FontWeight.Medium,
                                            maxLines = 1,
                                            overflow = TextOverflow.Ellipsis
                                        )
                                        Text(
                                            text = "${item.count}笔",
                                            color = c.faint,
                                            fontSize = 11.sp
                                        )
                                    }
                                    TabularText(
                                        text = MoneyUtils.format(item.valueCents, hidden = state.prefs.hideAmounts),
                                        color = c.ink,
                                        fontSize = 12.sp,
                                        fontWeight = FontWeight.SemiBold
                                    )
                                }
                                Box(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .height(6.dp)
                                        .clip(CircleShape)
                                        .background(c.surface2)
                                ) {
                                    Box(
                                        modifier = Modifier
                                            .fillMaxWidth(frac)
                                            .fillMaxHeight()
                                            .clip(CircleShape)
                                            .background(c.chartColor(item.colorKey))
                                    )
                                }
                            }
                        }
                    }

                    // Inline Drill-Down Transactions
                    if (selectedEntry != null) {
                        Spacer(Modifier.height(14.dp))
                        HorizontalDivider(thickness = 1.dp, color = c.border)
                        Spacer(Modifier.height(12.dp))
                        Text(
                            text = "${selectedEntry.name} · 区间明细（${selectedEntry.txs.size}笔）",
                            color = c.muted,
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Medium
                        )
                        Spacer(Modifier.height(8.dp))
                        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                            selectedEntry.txs.forEach { tx ->
                                val ledName = state.resolveLedger(tx.ledgerId)?.name ?: ""
                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .clip(RoundedCornerShape(12.dp))
                                        .background(c.surface2)
                                        .clickable { onTxClick(tx.id) }
                                        .padding(horizontal = 12.dp, vertical = 9.dp),
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.SpaceBetween
                                ) {
                                    Text(
                                        text = "${tx.note} · $ledName · ${tx.date.drop(5)}",
                                        color = c.ink,
                                        fontSize = 12.sp,
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis,
                                        modifier = Modifier
                                            .weight(1f)
                                            .padding(end = 8.dp)
                                    )
                                    TabularText(
                                        text = MoneyUtils.format(tx.amountCents, hidden = state.prefs.hideAmounts),
                                        color = c.ink,
                                        fontSize = 12.sp,
                                        fontWeight = FontWeight.SemiBold
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
