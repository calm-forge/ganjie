package com.ganjie.app.ui.sheets

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ganjie.app.R
import com.ganjie.app.data.export.ExportPayload
import com.ganjie.app.data.export.ParsedBackup
import com.ganjie.app.data.model.AccountType
import com.ganjie.app.data.model.Category
import com.ganjie.app.data.model.CategoryCatalog
import com.ganjie.app.data.model.DateUtils
import com.ganjie.app.data.model.ExportFormat
import com.ganjie.app.data.model.LedgerPeriodMode
import com.ganjie.app.data.model.MoneyUtils
import com.ganjie.app.data.model.RangePresetId
import com.ganjie.app.data.model.TransactionItem
import com.ganjie.app.data.model.TxType
import com.ganjie.app.ui.AddAccountFormState
import com.ganjie.app.ui.AddLedgerFormState
import com.ganjie.app.ui.CatManagerState
import com.ganjie.app.ui.ExportDraftState
import com.ganjie.app.ui.GanjieUiState
import com.ganjie.app.ui.components.FilterPill
import com.ganjie.app.ui.components.GanjieDatePickerDialog
import com.ganjie.app.ui.components.GanjieIcon
import com.ganjie.app.ui.components.GanjieSwitch
import com.ganjie.app.ui.components.IconCircleBadge
import com.ganjie.app.ui.components.IconRegistry
import com.ganjie.app.ui.components.SheetHandle
import com.ganjie.app.ui.components.TabularText
import com.ganjie.app.ui.theme.Ganjie

@Composable
private fun StyledInputField(
    value: String,
    onValueChange: (String) -> Unit,
    placeholder: String,
    keyboardType: KeyboardType = KeyboardType.Text,
    backgroundColor: Color = Ganjie.colors.surface2,
    modifier: Modifier = Modifier
) {
    val c = Ganjie.colors
    Box(
        modifier = modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(backgroundColor)
            .border(1.dp, c.border, RoundedCornerShape(12.dp))
            .padding(horizontal = 12.dp, vertical = 11.dp)
    ) {
        if (value.isEmpty()) {
            Text(text = placeholder, color = c.faint, fontSize = 13.sp)
        }
        BasicTextField(
            value = value,
            onValueChange = onValueChange,
            singleLine = true,
            keyboardOptions = KeyboardOptions(keyboardType = keyboardType),
            textStyle = TextStyle(color = c.ink, fontSize = 13.sp),
            cursorBrush = SolidColor(c.accent),
            modifier = Modifier.fillMaxWidth()
        )
    }
}

@Composable
private fun PrimarySheetButton(
    label: String,
    iconRes: Int? = null,
    onClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    val c = Ganjie.colors
    Row(
        modifier = modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(16.dp))
            .background(c.accent)
            .clickable(onClick = onClick)
            .padding(vertical = 13.dp),
        horizontalArrangement = Arrangement.Center,
        verticalAlignment = Alignment.CenterVertically
    ) {
        if (iconRes != null) {
            GanjieIcon(resId = iconRes, tint = c.accentInk, size = 16.dp)
            Spacer(Modifier.width(6.dp))
        }
        Text(
            text = label,
            color = c.accentInk,
            fontSize = 14.sp,
            fontWeight = FontWeight.SemiBold
        )
    }
}

@Composable
private fun SelectableChip(
    label: String,
    selected: Boolean,
    onClick: () -> Unit
) {
    val c = Ganjie.colors
    Row(
        modifier = Modifier
            .clip(CircleShape)
            .background(if (selected) c.accent else c.surface2)
            .clickable(onClick = onClick)
            .padding(horizontal = 12.dp, vertical = 7.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(4.dp)
    ) {
        if (selected) {
            GanjieIcon(resId = R.drawable.ic_ui_check, tint = c.accentInk, size = 13.dp)
        }
        Text(
            text = label,
            color = if (selected) c.accentInk else c.muted,
            fontSize = 12.sp,
            fontWeight = if (selected) FontWeight.Medium else FontWeight.Normal,
            maxLines = 1
        )
    }
}

// ---------- 0. Ledger Year / Month Picker Sheet ----------
@Composable
fun LedgerDatePickerSheetContent(
    state: GanjieUiState,
    onClose: () -> Unit,
    onJumpCurrentMonth: () -> Unit,
    onShiftYear: (Int) -> Unit,
    onSelectYearTab: (Int) -> Unit,
    onPickWholeYear: (String) -> Unit,
    onPickMonth: (String) -> Unit
) {
    val c = Ganjie.colors
    val y = state.ledgerPickerYear
    val yStr = y.toString()
    val yearTxs = remember(state.transactions, yStr, state.activeLedgerId) {
        state.monthTransactions(yStr, state.activeLedgerId)
    }
    val yearStats = remember(yearTxs) { state.summarize(yearTxs) }
    val isYearSelected = state.ledgerPeriodMode == LedgerPeriodMode.YEAR && state.ledgerYear == yStr
    val quickYears = listOf(y - 2, y - 1, y, y + 1)
    val currentYm = DateUtils.currentYearMonth()

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp)
            .padding(bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        SheetHandle()
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text(text = "选择年份或月份", color = c.ink, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Box(
                    modifier = Modifier
                        .clip(CircleShape)
                        .background(c.accentSoft)
                        .clickable(onClick = onJumpCurrentMonth)
                        .padding(horizontal = 10.dp, vertical = 5.dp)
                ) {
                    Text(text = "回到本月", color = c.accent, fontSize = 12.sp, fontWeight = FontWeight.Medium)
                }
                Box(
                    modifier = Modifier
                        .size(30.dp)
                        .clip(CircleShape)
                        .clickable(onClick = onClose),
                    contentAlignment = Alignment.Center
                ) {
                    GanjieIcon(resId = R.drawable.ic_ui_close, tint = c.muted, size = 17.dp)
                }
            }
        }

        // Year Selector Bar
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Box(
                modifier = Modifier
                    .size(32.dp)
                    .clip(CircleShape)
                    .background(c.surface2)
                    .clickable { onShiftYear(-1) },
                contentAlignment = Alignment.Center
            ) {
                GanjieIcon(resId = R.drawable.ic_ui_chev_l, tint = c.muted, size = 16.dp)
            }
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                quickYears.forEach { yr ->
                    val active = yr == y
                    Box(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(if (active) c.accent else c.surface2)
                            .clickable { onSelectYearTab(yr) }
                            .padding(horizontal = 12.dp, vertical = 6.dp)
                    ) {
                        TabularText(
                            text = yr.toString(),
                            color = if (active) c.accentInk else c.muted,
                            fontSize = 12.sp,
                            fontWeight = if (active) FontWeight.SemiBold else FontWeight.Normal
                        )
                    }
                }
            }
            Box(
                modifier = Modifier
                    .size(32.dp)
                    .clip(CircleShape)
                    .background(c.surface2)
                    .clickable { onShiftYear(1) },
                contentAlignment = Alignment.Center
            ) {
                GanjieIcon(resId = R.drawable.ic_ui_chev_r, tint = c.muted, size = 16.dp)
            }
        }

        // Direct Whole-Year Option
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(16.dp))
                .background(if (isYearSelected) c.accentSoft else c.surface2)
                .border(1.dp, if (isYearSelected) c.accent else Color.Transparent, RoundedCornerShape(16.dp))
                .clickable { onPickWholeYear(yStr) }
                .padding(horizontal = 16.dp, vertical = 13.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = "查看 $yStr 全年明细",
                    color = if (isYearSelected) c.accent else c.ink,
                    fontSize = 14.sp,
                    fontWeight = FontWeight.SemiBold
                )
                Spacer(Modifier.height(2.dp))
                TabularText(
                    text = if (yearStats.count > 0) {
                        "共 ${yearStats.count} 笔 · 支出 ${MoneyUtils.format(yearStats.expenseCents, hidden = state.prefs.hideAmounts)}"
                    } else "该年暂无记录",
                    color = c.muted,
                    fontSize = 12.sp
                )
            }
            if (isYearSelected) {
                GanjieIcon(resId = R.drawable.ic_ui_check, tint = c.accent, size = 16.dp)
            } else {
                Text(text = "选全年 →", color = c.muted, fontSize = 12.sp)
            }
        }

        // 4x3 Direct Month Grid
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(
                text = "或直接选择 $yStr 年某个月",
                color = c.muted,
                fontSize = 12.sp,
                modifier = Modifier.padding(horizontal = 2.dp)
            )
            (1..12).chunked(4).forEach { rowMonths ->
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    rowMonths.forEach { mNum ->
                        val ym = "$yStr-${mNum.toString().padStart(2, '0')}"
                        val isSel = state.ledgerPeriodMode == LedgerPeriodMode.MONTH && state.ledgerMonth == ym
                        val isCur = ym == currentYm
                        val hasData = remember(state.transactions, ym, state.activeLedgerId) {
                            state.monthTransactions(ym, state.activeLedgerId).isNotEmpty()
                        }
                        Column(
                            modifier = Modifier
                                .weight(1f)
                                .clip(RoundedCornerShape(16.dp))
                                .background(if (isSel) c.accent else c.surface2)
                                .border(
                                    width = if (!isSel && isCur) 1.dp else 0.dp,
                                    color = if (!isSel && isCur) c.accent else Color.Transparent,
                                    shape = RoundedCornerShape(16.dp)
                                )
                                .clickable { onPickMonth(ym) }
                                .padding(vertical = 12.dp),
                            horizontalAlignment = Alignment.CenterHorizontally,
                            verticalArrangement = Arrangement.spacedBy(5.dp)
                        ) {
                            TabularText(
                                text = "${mNum}月",
                                color = when {
                                    isSel -> c.accentInk
                                    hasData -> c.ink
                                    else -> c.faint
                                },
                                fontSize = 12.sp,
                                fontWeight = if (isSel) FontWeight.SemiBold else FontWeight.Normal
                            )
                            Box(
                                modifier = Modifier
                                    .size(5.dp)
                                    .clip(CircleShape)
                                    .background(
                                        when {
                                            isSel -> c.accentInk.copy(alpha = 0.85f)
                                            hasData -> c.accent.copy(alpha = 0.65f)
                                            else -> Color.Transparent
                                        }
                                    )
                            )
                        }
                    }
                }
            }
        }
    }
}

// ---------- 1. Ledger Picker Sheet ----------
@Composable
fun LedgerPickerSheetContent(
    state: GanjieUiState,
    onSelectLedger: (String) -> Unit,
    onOpenAddLedger: () -> Unit
) {
    val c = Ganjie.colors
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp)
            .padding(bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        SheetHandle()
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text(text = "切换账本", color = c.ink, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
            Box(
                modifier = Modifier
                    .clip(CircleShape)
                    .background(c.accentSoft)
                    .clickable(onClick = onOpenAddLedger)
                    .padding(horizontal = 10.dp, vertical = 5.dp)
            ) {
                Text(text = "＋ 新建账本", color = c.accent, fontSize = 12.sp, fontWeight = FontWeight.Medium)
            }
        }

        val allSel = state.activeLedgerId == "all"
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(16.dp))
                .background(if (allSel) c.accentSoft else c.surface2)
                .border(1.dp, if (allSel) c.accent else Color.Transparent, RoundedCornerShape(16.dp))
                .clickable { onSelectLedger("all") }
                .padding(horizontal = 16.dp, vertical = 13.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Column {
                Text(text = "全部账本汇总", color = c.ink, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                Text(text = "合并查看所有 ${state.ledgers.size} 个账本的收支", color = c.muted, fontSize = 12.sp)
            }
            if (allSel) {
                GanjieIcon(resId = R.drawable.ic_ui_check, tint = c.accent, size = 16.dp)
            }
        }

        state.ledgers.forEach { l ->
            val sel = state.activeLedgerId == l.id
            val accCount = state.accounts.count { l.id in it.sharedLedgerIds }
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(16.dp))
                    .background(if (sel) c.accentSoft else c.surface2)
                    .border(1.dp, if (sel) c.accent else Color.Transparent, RoundedCornerShape(16.dp))
                    .clickable { onSelectLedger(l.id) }
                    .padding(horizontal = 16.dp, vertical = 13.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Row(
                    modifier = Modifier.weight(1f),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(12.dp)
                ) {
                    GanjieIcon(
                        resId = IconRegistry.categoryIcon(l.icon),
                        tint = c.chartColor(l.colorKey),
                        size = 20.dp
                    )
                    Column {
                        Text(text = l.name, color = c.ink, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                        Text(text = "${l.desc} · $accCount 共享账户", color = c.muted, fontSize = 12.sp)
                    }
                }
                if (sel) {
                    GanjieIcon(resId = R.drawable.ic_ui_check, tint = c.accent, size = 16.dp)
                }
            }
        }
    }
}

// ---------- 2. Transaction Detail Sheet ----------
@Composable
fun TxDetailSheetContent(
    state: GanjieUiState,
    tx: TransactionItem,
    onClose: () -> Unit,
    onEdit: () -> Unit,
    onDelete: () -> Unit
) {
    val c = Ganjie.colors
    val cat = state.resolveCategory(tx.type, tx.categoryId)
    val acc = state.resolveAccount(tx.accountId)
    val led = state.resolveLedger(tx.ledgerId)

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 20.dp)
            .padding(bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(18.dp)
    ) {
        SheetHandle()
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text(text = "账单详情", color = c.muted, fontSize = 12.sp)
            Box(
                modifier = Modifier
                    .size(30.dp)
                    .clip(CircleShape)
                    .clickable(onClick = onClose),
                contentAlignment = Alignment.Center
            ) {
                GanjieIcon(resId = R.drawable.ic_ui_close, tint = c.muted, size = 17.dp)
            }
        }

        Column(
            modifier = Modifier.fillMaxWidth(),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            IconCircleBadge(
                iconKey = cat.icon,
                tint = c.chartColor(cat.colorKey),
                size = 56.dp,
                iconSize = 26.dp
            )
            Text(text = cat.name, color = c.muted, fontSize = 14.sp, fontWeight = FontWeight.Medium)
            TabularText(
                text = "${if (tx.type == TxType.INCOME) "+" else "-"}${MoneyUtils.format(tx.amountCents)}",
                color = if (tx.type == TxType.INCOME) c.income else c.ink,
                fontSize = 30.sp,
                fontWeight = FontWeight.SemiBold
            )
        }

        Column(
            modifier = Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(16.dp))
                .background(c.surface2)
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            DetailMetaRow("所属账本", led?.name ?: tx.ledgerId)
            val accSuffix = if ((acc?.sharedLedgerIds?.size ?: 0) > 1) "（${acc?.sharedLedgerIds?.size}账本共享）" else ""
            DetailMetaRow("支付账户", (acc?.name ?: tx.accountId) + accSuffix)
            DetailMetaRow("备注", tx.note.ifBlank { "无备注" })
            DetailMetaRow("记录时间", "${tx.date} ${tx.time}")
        }

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Row(
                modifier = Modifier
                    .weight(1f)
                    .clip(RoundedCornerShape(16.dp))
                    .background(c.surface2)
                    .clickable(onClick = onDelete)
                    .padding(vertical = 13.dp),
                horizontalArrangement = Arrangement.Center,
                verticalAlignment = Alignment.CenterVertically
            ) {
                GanjieIcon(resId = R.drawable.ic_ui_trash, tint = c.danger, size = 16.dp)
                Spacer(Modifier.width(6.dp))
                Text(text = "删除", color = c.danger, fontSize = 14.sp, fontWeight = FontWeight.Medium)
            }
            PrimarySheetButton(
                label = "编辑账单",
                iconRes = R.drawable.ic_ui_edit,
                onClick = onEdit,
                modifier = Modifier.weight(1f)
            )
        }
    }
}

@Composable
private fun DetailMetaRow(label: String, value: String) {
    val c = Ganjie.colors
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(text = label, color = c.muted, fontSize = 12.sp)
        Text(text = value, color = c.ink, fontSize = 12.sp, fontWeight = FontWeight.Medium)
    }
}

// ---------- 3. Custom Range Picker Sheet ----------
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun RangePickerSheetContent(
    state: GanjieUiState,
    onClose: () -> Unit,
    onPreset: (RangePresetId) -> Unit,
    onStartChange: (String) -> Unit,
    onEndChange: (String) -> Unit,
    onLedgerScope: (String) -> Unit,
    onAccountScope: (String) -> Unit,
    onApply: () -> Unit
) {
    val c = Ganjie.colors
    val d = state.rangeDraft
    val previewTxs = remember(state.transactions, d) {
        state.filteredTransactions(d.start, d.end, d.ledgerId, d.accountId)
    }
    val preview = remember(previewTxs) { state.summarize(previewTxs) }
    val days = remember(d.start, d.end) { DateUtils.countDaysInclusive(d.start, d.end) }
    var pickingStart by remember { mutableStateOf(false) }
    var pickingEnd by remember { mutableStateOf(false) }

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp)
            .padding(bottom = 22.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        SheetHandle()
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text(text = "自定义范围账单汇总", color = c.ink, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
            Box(
                modifier = Modifier
                    .size(30.dp)
                    .clip(CircleShape)
                    .clickable(onClick = onClose),
                contentAlignment = Alignment.Center
            ) {
                GanjieIcon(resId = R.drawable.ic_ui_close, tint = c.muted, size = 17.dp)
            }
        }

        // Quick Presets
        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            state.presets.forEach { p ->
                val active = d.start == p.start && d.end == p.end
                FilterPill(label = p.label, selected = active, onClick = { onPreset(p.id) })
            }
        }

        // Start & End Date Pickers
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(text = "开始日期", color = c.muted, fontSize = 12.sp)
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(12.dp))
                        .background(c.surface2)
                        .border(1.dp, c.border, RoundedCornerShape(12.dp))
                        .clickable { pickingStart = true }
                        .padding(horizontal = 12.dp, vertical = 10.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    TabularText(text = d.start, color = c.ink, fontSize = 12.sp)
                    GanjieIcon(resId = R.drawable.ic_ui_calendar, tint = c.muted, size = 14.dp)
                }
            }
            Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(text = "结束日期", color = c.muted, fontSize = 12.sp)
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(12.dp))
                        .background(c.surface2)
                        .border(1.dp, c.border, RoundedCornerShape(12.dp))
                        .clickable { pickingEnd = true }
                        .padding(horizontal = 12.dp, vertical = 10.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    TabularText(text = d.end, color = c.ink, fontSize = 12.sp)
                    GanjieIcon(resId = R.drawable.ic_ui_calendar, tint = c.muted, size = 14.dp)
                }
            }
        }

        // Ledger scope
        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Text(text = "汇总账本范围", color = c.muted, fontSize = 12.sp)
            FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                FilterPill(label = "全部账本", selected = d.ledgerId == "all", onClick = { onLedgerScope("all") })
                state.ledgers.forEach { l ->
                    FilterPill(label = l.name, selected = d.ledgerId == l.id, onClick = { onLedgerScope(l.id) })
                }
            }
        }

        // Account scope
        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Text(text = "汇总账户范围", color = c.muted, fontSize = 12.sp)
            FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                FilterPill(label = "全部账户", selected = d.accountId == "all", onClick = { onAccountScope("all") })
                state.accounts.forEach { a ->
                    FilterPill(label = a.name, selected = d.accountId == a.id, onClick = { onAccountScope(a.id) })
                }
            }
        }

        // Live preview card
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(16.dp))
                .background(c.surface2)
                .padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(text = "实时汇总预览（共 ${days} 天 · ${preview.count} 笔）", color = c.muted, fontSize = 11.sp)
                TabularText(
                    text = "日均 ${MoneyUtils.format(preview.expenseCents / days.coerceAtLeast(1))}",
                    color = c.muted,
                    fontSize = 11.sp
                )
            }
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Column {
                    Text(text = "支出", color = c.faint, fontSize = 11.sp)
                    TabularText(
                        text = MoneyUtils.format(preview.expenseCents, showSymbol = false),
                        color = c.ink,
                        fontSize = 14.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                }
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(text = "收入", color = c.faint, fontSize = 11.sp)
                    TabularText(
                        text = "+${MoneyUtils.format(preview.incomeCents, showSymbol = false)}",
                        color = c.income,
                        fontSize = 14.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                }
                Column(horizontalAlignment = Alignment.End) {
                    Text(text = "净结余", color = c.faint, fontSize = 11.sp)
                    TabularText(
                        text = MoneyUtils.format(preview.balanceCents, showSign = true, showSymbol = false),
                        color = c.ink,
                        fontSize = 14.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                }
            }
        }

        PrimarySheetButton(label = "应用汇总范围", onClick = onApply)
    }

    if (pickingStart) {
        GanjieDatePickerDialog(
            initialDateStr = d.start,
            onDismiss = { pickingStart = false },
            onConfirm = { pickingStart = false; onStartChange(it) }
        )
    }
    if (pickingEnd) {
        GanjieDatePickerDialog(
            initialDateStr = d.end,
            onDismiss = { pickingEnd = false },
            onConfirm = { pickingEnd = false; onEndChange(it) }
        )
    }
}

// ---------- 4. Account Detail & Multi-Ledger Sharing Sheet ----------
@Composable
fun AccountDetailSheetContent(
    state: GanjieUiState,
    accountId: String,
    onClose: () -> Unit,
    onToggleShare: (String) -> Unit,
    onSummarizeAccount: () -> Unit
) {
    val c = Ganjie.colors
    val acc = state.resolveAccount(accountId) ?: return
    val bal = state.accountBalanceCents(acc.id)
    val recentTxs = remember(state.transactions, accountId) {
        state.transactions.filter { it.accountId == accountId }.take(5)
    }

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp)
            .padding(bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        SheetHandle()
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text(text = "账户详情与多账本共享", color = c.muted, fontSize = 12.sp)
            Box(
                modifier = Modifier
                    .size(30.dp)
                    .clip(CircleShape)
                    .clickable(onClick = onClose),
                contentAlignment = Alignment.Center
            ) {
                GanjieIcon(resId = R.drawable.ic_ui_close, tint = c.muted, size = 17.dp)
            }
        }

        // Account Header Card
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(16.dp))
                .background(c.surface2)
                .padding(16.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Row(
                modifier = Modifier.weight(1f),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                IconCircleBadge(
                    iconKey = acc.type.icon,
                    tint = c.chartColor(acc.type.colorKey),
                    size = 42.dp,
                    iconSize = 20.dp,
                    bg = c.surface
                )
                Column {
                    Text(text = acc.name, color = c.ink, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                    Text(text = acc.sub.ifBlank { acc.type.label }, color = c.muted, fontSize = 12.sp)
                }
            }
            Column(horizontalAlignment = Alignment.End) {
                Text(text = "当前真实余额", color = c.faint, fontSize = 11.sp)
                TabularText(
                    text = MoneyUtils.format(bal),
                    color = if (bal < 0L) c.danger else c.ink,
                    fontSize = 17.sp,
                    fontWeight = FontWeight.SemiBold
                )
            }
        }

        // Multi-Ledger Sharing Switches
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(text = "多账本共享设置", color = c.ink, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
                Text(text = "开启后该账本可共用此账户余额", color = c.faint, fontSize = 11.sp)
            }
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(16.dp))
                    .border(1.dp, c.border, RoundedCornerShape(16.dp))
            ) {
                state.ledgers.forEachIndexed { idx, l ->
                    val isShared = l.id in acc.sharedLedgerIds
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 16.dp, vertical = 12.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(
                            modifier = Modifier.weight(1f),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(10.dp)
                        ) {
                            GanjieIcon(
                                resId = IconRegistry.categoryIcon(l.icon),
                                tint = c.chartColor(l.colorKey),
                                size = 18.dp
                            )
                            Column {
                                Text(text = l.name, color = c.ink, fontSize = 12.sp, fontWeight = FontWeight.Medium)
                                Text(text = l.desc, color = c.faint, fontSize = 11.sp)
                            }
                        }
                        GanjieSwitch(
                            checked = isShared,
                            onCheckedChange = { onToggleShare(l.id) }
                        )
                    }
                    if (idx != state.ledgers.lastIndex) {
                        HorizontalDivider(thickness = 1.dp, color = c.border)
                    }
                }
            }
        }

        // Cross-ledger recent transactions
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(text = "跨账本最近流水", color = c.ink, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
                Text(
                    text = "按此账户汇总 →",
                    color = c.muted,
                    fontSize = 12.sp,
                    textDecoration = TextDecoration.Underline,
                    modifier = Modifier.clickable(onClick = onSummarizeAccount)
                )
            }
            if (recentTxs.isEmpty()) {
                Text(
                    text = "该账户暂无流水记录",
                    color = c.faint,
                    fontSize = 12.sp,
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 12.dp)
                )
            } else {
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    recentTxs.forEach { tx ->
                        val ledName = state.resolveLedger(tx.ledgerId)?.name ?: ""
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clip(RoundedCornerShape(12.dp))
                                .background(c.surface2)
                                .padding(horizontal = 12.dp, vertical = 9.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.SpaceBetween
                        ) {
                            Row(
                                modifier = Modifier.weight(1f),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(6.dp)
                            ) {
                                Text(
                                    text = tx.note,
                                    color = c.ink,
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.Medium,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis,
                                    modifier = Modifier.weight(1f, fill = false)
                                )
                                Box(
                                    modifier = Modifier
                                        .clip(RoundedCornerShape(4.dp))
                                        .background(c.surface)
                                        .padding(horizontal = 5.dp, vertical = 1.dp)
                                ) {
                                    Text(text = ledName, color = c.muted, fontSize = 10.sp)
                                }
                            }
                            Spacer(Modifier.width(8.dp))
                            TabularText(
                                text = "${if (tx.type == TxType.INCOME) "+" else "-"}${MoneyUtils.format(tx.amountCents, showSymbol = false)}",
                                color = if (tx.type == TxType.INCOME) c.income else c.ink,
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

// ---------- 5. Add Account Sheet ----------
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun AddAccountSheetContent(
    state: GanjieUiState,
    onClose: () -> Unit,
    onUpdate: ((AddAccountFormState) -> AddAccountFormState) -> Unit,
    onSave: () -> Unit
) {
    val c = Ganjie.colors
    val f = state.addAccountForm

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp)
            .padding(bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        SheetHandle()
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text(text = "绑定新账户", color = c.ink, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
            Box(
                modifier = Modifier
                    .size(30.dp)
                    .clip(CircleShape)
                    .clickable(onClick = onClose),
                contentAlignment = Alignment.Center
            ) {
                GanjieIcon(resId = R.drawable.ic_ui_close, tint = c.muted, size = 17.dp)
            }
        }

        // 4-type selector
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            AccountType.entries.forEach { t ->
                val sel = f.type == t
                Column(
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(16.dp))
                        .background(if (sel) c.accentSoft else c.surface2)
                        .border(1.dp, if (sel) c.accent else Color.Transparent, RoundedCornerShape(16.dp))
                        .clickable { onUpdate { it.copy(type = t) } }
                        .padding(vertical = 11.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(5.dp)
                ) {
                    GanjieIcon(
                        resId = IconRegistry.categoryIcon(t.icon),
                        tint = if (sel) c.accent else c.ink,
                        size = 18.dp
                    )
                    Text(
                        text = t.label,
                        color = if (sel) c.accent else c.muted,
                        fontSize = 12.sp,
                        fontWeight = if (sel) FontWeight.SemiBold else FontWeight.Normal
                    )
                }
            }
        }

        Column(verticalArrangement = Arrangement.spacedBy(5.dp)) {
            Text(text = "账户名称", color = c.muted, fontSize = 12.sp)
            StyledInputField(
                value = f.name,
                onValueChange = { v -> onUpdate { it.copy(name = v) } },
                placeholder = "例如：工行储蓄卡 / 京东白条"
            )
        }

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(5.dp)) {
                Text(text = "初始余额（元）", color = c.muted, fontSize = 12.sp)
                StyledInputField(
                    value = f.balanceText,
                    onValueChange = { v -> onUpdate { it.copy(balanceText = v) } },
                    placeholder = if (f.type == AccountType.CREDIT) "如 -500 表待还" else "如 5000",
                    keyboardType = KeyboardType.Text
                )
            }
            Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(5.dp)) {
                Text(text = "备注 / 尾号", color = c.muted, fontSize = 12.sp)
                StyledInputField(
                    value = f.sub,
                    onValueChange = { v -> onUpdate { it.copy(sub = v) } },
                    placeholder = "如 尾号 6618"
                )
            }
        }

        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Text(text = "共享给以下账本（可多选）", color = c.muted, fontSize = 12.sp)
            FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                state.ledgers.forEach { l ->
                    val checked = l.id in f.sharedLedgerIds
                    SelectableChip(
                        label = l.name,
                        selected = checked,
                        onClick = {
                            onUpdate { cur ->
                                val next = if (checked) cur.sharedLedgerIds - l.id else cur.sharedLedgerIds + l.id
                                cur.copy(sharedLedgerIds = next)
                            }
                        }
                    )
                }
            }
        }

        PrimarySheetButton(label = "确认绑定账户", onClick = onSave)
    }
}

// ---------- 6. Add Ledger Sheet ----------
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun AddLedgerSheetContent(
    state: GanjieUiState,
    onClose: () -> Unit,
    onUpdate: ((AddLedgerFormState) -> AddLedgerFormState) -> Unit,
    onSave: () -> Unit
) {
    val c = Ganjie.colors
    val f = state.addLedgerForm

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp)
            .padding(bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        SheetHandle()
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text(text = "新建账本并绑定共享账户", color = c.ink, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
            Box(
                modifier = Modifier
                    .size(30.dp)
                    .clip(CircleShape)
                    .clickable(onClick = onClose),
                contentAlignment = Alignment.Center
            ) {
                GanjieIcon(resId = R.drawable.ic_ui_close, tint = c.muted, size = 17.dp)
            }
        }

        Column(verticalArrangement = Arrangement.spacedBy(5.dp)) {
            Text(text = "账本名称", color = c.muted, fontSize = 12.sp)
            StyledInputField(
                value = f.name,
                onValueChange = { v -> onUpdate { it.copy(name = v) } },
                placeholder = "例如：装修专账 / 副业项目 / 双人生活"
            )
        }

        Column(verticalArrangement = Arrangement.spacedBy(5.dp)) {
            Text(text = "一句话用途", color = c.muted, fontSize = 12.sp)
            StyledInputField(
                value = f.desc,
                onValueChange = { v -> onUpdate { it.copy(desc = v) } },
                placeholder = "例如：专项记录收支，与日常共用账户"
            )
        }

        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Text(text = "账本图标", color = c.muted, fontSize = 12.sp)
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                CategoryCatalog.LEDGER_ICON_POOL.forEach { key ->
                    val sel = f.icon == key
                    Box(
                        modifier = Modifier
                            .size(38.dp)
                            .clip(RoundedCornerShape(12.dp))
                            .background(if (sel) c.accentSoft else c.surface2)
                            .border(1.dp, if (sel) c.accent else Color.Transparent, RoundedCornerShape(12.dp))
                            .clickable { onUpdate { it.copy(icon = key) } },
                        contentAlignment = Alignment.Center
                    ) {
                        GanjieIcon(
                            resId = IconRegistry.categoryIcon(key),
                            tint = if (sel) c.accent else c.ink,
                            size = 18.dp
                        )
                    }
                }
            }
        }

        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Text(text = "选择要共享绑定的已有账户", color = c.muted, fontSize = 12.sp)
            FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                state.accounts.forEach { a ->
                    val checked = a.id in f.boundAccountIds
                    SelectableChip(
                        label = a.name,
                        selected = checked,
                        onClick = {
                            onUpdate { cur ->
                                val next = if (checked) cur.boundAccountIds - a.id else cur.boundAccountIds + a.id
                                cur.copy(boundAccountIds = next)
                            }
                        }
                    )
                }
            }
        }

        PrimarySheetButton(label = "创建账本", onClick = onSave)
    }
}

// ---------- 7. Export & Backup Sheet ----------
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun ExportSheetContent(
    state: GanjieUiState,
    payload: ExportPayload,
    onClose: () -> Unit,
    onUpdate: ((ExportDraftState) -> ExportDraftState) -> Unit,
    onCopy: (ExportPayload) -> Unit,
    onShare: (ExportPayload) -> Unit,
    onPrimaryExport: (ExportPayload) -> Unit
) {
    val c = Ganjie.colors
    val d = state.exportDraft
    var pickingStart by remember { mutableStateOf(false) }
    var pickingEnd by remember { mutableStateOf(false) }

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp)
            .padding(bottom = 22.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        SheetHandle()
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text(text = "导出账单与备份", color = c.ink, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
            Box(
                modifier = Modifier
                    .size(30.dp)
                    .clip(CircleShape)
                    .clickable(onClick = onClose),
                contentAlignment = Alignment.Center
            ) {
                GanjieIcon(resId = R.drawable.ic_ui_close, tint = c.muted, size = 17.dp)
            }
        }

        // Format Picker
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            ExportFormat.entries.forEach { fmt ->
                val sel = d.format == fmt
                Column(
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(16.dp))
                        .background(if (sel) c.accentSoft else c.surface2)
                        .border(1.dp, if (sel) c.accent else Color.Transparent, RoundedCornerShape(16.dp))
                        .clickable { onUpdate { it.copy(format = fmt) } }
                        .padding(10.dp)
                ) {
                    Text(
                        text = fmt.title,
                        color = if (sel) c.accent else c.ink,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                    Spacer(Modifier.height(2.dp))
                    Text(text = fmt.subtitle, color = c.faint, fontSize = 10.sp, maxLines = 1)
                }
            }
        }

        // Time Scope
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(text = "时间范围", color = c.muted, fontSize = 12.sp)
                Row(
                    modifier = Modifier.horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(5.dp)
                ) {
                    state.presets.forEach { p ->
                        val active = d.scopeMode == "range" && d.start == p.start && d.end == p.end
                        FilterPill(
                            label = p.label,
                            selected = active,
                            onClick = {
                                onUpdate { it.copy(scopeMode = "range", start = p.start, end = p.end) }
                            }
                        )
                    }
                    FilterPill(
                        label = "全部",
                        selected = d.scopeMode == "all",
                        onClick = { onUpdate { it.copy(scopeMode = "all") } }
                    )
                }
            }
            if (d.scopeMode == "range") {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Row(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(12.dp))
                            .background(c.surface2)
                            .border(1.dp, c.border, RoundedCornerShape(12.dp))
                            .clickable { pickingStart = true }
                            .padding(horizontal = 10.dp, vertical = 9.dp),
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        TabularText(text = d.start, color = c.ink, fontSize = 12.sp)
                        GanjieIcon(resId = R.drawable.ic_ui_calendar, tint = c.muted, size = 13.dp)
                    }
                    Row(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(12.dp))
                            .background(c.surface2)
                            .border(1.dp, c.border, RoundedCornerShape(12.dp))
                            .clickable { pickingEnd = true }
                            .padding(horizontal = 10.dp, vertical = 9.dp),
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        TabularText(text = d.end, color = c.ink, fontSize = 12.sp)
                        GanjieIcon(resId = R.drawable.ic_ui_calendar, tint = c.muted, size = 13.dp)
                    }
                }
            }
        }

        // Ledger & Account Filters
        Column(verticalArrangement = Arrangement.spacedBy(7.dp)) {
            Text(text = "账本与账户", color = c.muted, fontSize = 12.sp)
            FlowRow(horizontalArrangement = Arrangement.spacedBy(5.dp), verticalArrangement = Arrangement.spacedBy(5.dp)) {
                FilterPill("全部账本", d.ledgerId == "all", { onUpdate { it.copy(ledgerId = "all") } })
                state.ledgers.forEach { l ->
                    FilterPill(l.name, d.ledgerId == l.id, { onUpdate { it.copy(ledgerId = l.id) } })
                }
            }
            FlowRow(horizontalArrangement = Arrangement.spacedBy(5.dp), verticalArrangement = Arrangement.spacedBy(5.dp)) {
                FilterPill("全部账户", d.accountId == "all", { onUpdate { it.copy(accountId = "all") } })
                state.accounts.forEach { a ->
                    FilterPill(a.name, d.accountId == a.id, { onUpdate { it.copy(accountId = a.id) } })
                }
            }
        }

        // Live Preview Card
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(16.dp))
                .background(c.surface2)
                .padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(
                    text = payload.filename,
                    color = c.ink,
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Medium,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    modifier = Modifier.weight(1f).padding(end = 8.dp)
                )
                TabularText(text = "${payload.summary.count} 笔", color = c.muted, fontSize = 12.sp)
            }
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                TabularText(text = "支出 ¥${MoneyUtils.centsToDecimalString(payload.summary.expenseCents)}", color = c.muted, fontSize = 11.sp)
                TabularText(text = "收入 +¥${MoneyUtils.centsToDecimalString(payload.summary.incomeCents)}", color = c.income, fontSize = 11.sp)
            }
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(12.dp))
                    .background(c.surface)
                    .border(1.dp, c.border, RoundedCornerShape(12.dp))
                    .horizontalScroll(rememberScrollState())
                    .padding(10.dp)
            ) {
                Text(
                    text = payload.previewLines,
                    color = c.muted,
                    fontSize = 11.sp,
                    fontFamily = FontFamily.Monospace,
                    lineHeight = 16.sp
                )
            }
        }

        // Actions
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Box(
                modifier = Modifier
                    .clip(RoundedCornerShape(16.dp))
                    .background(c.surface2)
                    .clickable { onCopy(payload) }
                    .padding(horizontal = 13.dp, vertical = 13.dp),
                contentAlignment = Alignment.Center
            ) {
                GanjieIcon(resId = R.drawable.ic_ui_copy, tint = c.ink, size = 16.dp)
            }
            Box(
                modifier = Modifier
                    .clip(RoundedCornerShape(16.dp))
                    .background(c.surface2)
                    .clickable { onShare(payload) }
                    .padding(horizontal = 13.dp, vertical = 13.dp),
                contentAlignment = Alignment.Center
            ) {
                GanjieIcon(resId = R.drawable.ic_ui_share_sys, tint = c.ink, size = 16.dp)
            }
            PrimarySheetButton(
                label = if (d.format == ExportFormat.TEXT) "复制文本摘要" else "导出 .${d.format.ext.uppercase()} 文件",
                iconRes = R.drawable.ic_ui_export,
                onClick = { onPrimaryExport(payload) },
                modifier = Modifier.weight(1f)
            )
        }
    }

    if (pickingStart) {
        GanjieDatePickerDialog(
            initialDateStr = d.start,
            onDismiss = { pickingStart = false },
            onConfirm = { newS ->
                pickingStart = false
                onUpdate {
                    it.copy(
                        scopeMode = "range",
                        start = newS,
                        end = if (newS > it.end) newS else it.end
                    )
                }
            }
        )
    }
    if (pickingEnd) {
        GanjieDatePickerDialog(
            initialDateStr = d.end,
            onDismiss = { pickingEnd = false },
            onConfirm = { newE ->
                pickingEnd = false
                onUpdate {
                    it.copy(
                        scopeMode = "range",
                        end = newE,
                        start = if (newE < it.start) newE else it.start
                    )
                }
            }
        )
    }
}

// ---------- 8. Category Manager Sheet ----------
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun CategoryManagerSheetContent(
    state: GanjieUiState,
    onClose: () -> Unit,
    onUpdate: ((CatManagerState) -> CatManagerState) -> Unit,
    onRemoveActive: (Category) -> Unit,
    onSaveCustom: () -> Unit,
    onToggleLibrary: (Category) -> Unit
) {
    val c = Ganjie.colors
    val cm = state.catManager
    val activeCats = state.activeCategories(cm.type)
    val activeIds = remember(activeCats) { activeCats.map { it.id }.toSet() }
    val libGroups = remember(cm.type) { CategoryCatalog.libraryFor(cm.type) }

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp)
            .padding(bottom = 22.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        SheetHandle()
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
                listOf(TxType.EXPENSE to "支出类别", TxType.INCOME to "收入类别").forEach { (type, label) ->
                    val sel = cm.type == type
                    Box(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(if (sel) c.accent else Color.Transparent)
                            .clickable { onUpdate { it.copy(type = type) } }
                            .padding(horizontal = 12.dp, vertical = 5.dp)
                    ) {
                        Text(
                            text = label,
                            color = if (sel) c.accentInk else c.muted,
                            fontSize = 12.sp,
                            fontWeight = if (sel) FontWeight.Medium else FontWeight.Normal
                        )
                    }
                }
            }
            Box(
                modifier = Modifier
                    .size(30.dp)
                    .clip(CircleShape)
                    .clickable(onClick = onClose),
                contentAlignment = Alignment.Center
            ) {
                GanjieIcon(resId = R.drawable.ic_ui_close, tint = c.muted, size = 17.dp)
            }
        }

        // Section 1: Active Categories
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(text = "当前已启用（${activeCats.size}）", color = c.ink, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
                Text(text = "点击 × 可精简移除", color = c.faint, fontSize = 11.sp)
            }
            FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                activeCats.forEach { cat ->
                    Row(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(c.surface2)
                            .border(1.dp, c.border, CircleShape)
                            .padding(start = 10.dp, end = 6.dp, top = 6.dp, bottom = 6.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(5.dp)
                    ) {
                        GanjieIcon(
                            resId = IconRegistry.categoryIcon(cat.icon),
                            tint = c.chartColor(cat.colorKey),
                            size = 14.dp
                        )
                        Text(text = cat.name, color = c.ink, fontSize = 12.sp, fontWeight = FontWeight.Medium)
                        if (activeCats.size > 1) {
                            Text(
                                text = "×",
                                color = c.faint,
                                fontSize = 14.sp,
                                modifier = Modifier
                                    .clickable { onRemoveActive(cat) }
                                    .padding(horizontal = 3.dp)
                            )
                        }
                    }
                }
            }
        }

        // Section 2: Create Custom Category
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(16.dp))
                .background(c.surface2)
                .padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Text(text = "新建自定义类别", color = c.ink, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                StyledInputField(
                    value = cm.customName,
                    onValueChange = { v -> if (v.length <= 8) onUpdate { it.copy(customName = v) } },
                    placeholder = "输入名称，如：猫粮、订阅、手办",
                    backgroundColor = c.surface,
                    modifier = Modifier.weight(1f)
                )
                Box(
                    modifier = Modifier
                        .clip(RoundedCornerShape(12.dp))
                        .background(c.accent)
                        .clickable(onClick = onSaveCustom)
                        .padding(horizontal = 14.dp, vertical = 11.dp)
                ) {
                    Text(text = "添加", color = c.accentInk, fontSize = 12.sp, fontWeight = FontWeight.Medium)
                }
            }

            // Icon Pool (6 columns)
            Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                CategoryCatalog.CUSTOM_ICON_POOL.chunked(6).forEach { rowIcons ->
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        rowIcons.forEach { key ->
                            val sel = cm.selectedIcon == key
                            Box(
                                modifier = Modifier
                                    .weight(1f)
                                    .height(34.dp)
                                    .clip(RoundedCornerShape(10.dp))
                                    .background(if (sel) c.accentSoft else c.surface)
                                    .border(1.dp, if (sel) c.accent else Color.Transparent, RoundedCornerShape(10.dp))
                                    .clickable { onUpdate { it.copy(selectedIcon = key) } },
                                contentAlignment = Alignment.Center
                            ) {
                                GanjieIcon(
                                    resId = IconRegistry.categoryIcon(key),
                                    tint = if (sel) c.accent else c.ink,
                                    size = 16.dp
                                )
                            }
                        }
                    }
                }
            }

            // Color Pool
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(text = "图标色调", color = c.faint, fontSize = 11.sp)
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    CategoryCatalog.CUSTOM_COLOR_POOL.forEach { ck ->
                        val sel = cm.selectedColorKey == ck
                        Box(
                            modifier = Modifier
                                .size(22.dp)
                                .border(
                                    width = if (sel) 2.dp else 0.dp,
                                    color = if (sel) c.ink else Color.Transparent,
                                    shape = CircleShape
                                )
                                .padding(if (sel) 3.dp else 0.dp)
                                .clip(CircleShape)
                                .background(c.chartColor(ck))
                                .clickable { onUpdate { it.copy(selectedColorKey = ck) } }
                        )
                    }
                }
            }
        }

        // Section 3: Curated Category Reference Library
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(text = "精选参考类别库", color = c.ink, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
                Text(text = "轻点即可加入或取消", color = c.faint, fontSize = 11.sp)
            }
            libGroups.forEach { grp ->
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text(text = grp.groupName, color = c.faint, fontSize = 11.sp)
                    grp.items.chunked(3).forEach { rowItems ->
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            rowItems.forEach { item ->
                                val added = item.id in activeIds
                                Row(
                                    modifier = Modifier
                                        .weight(1f)
                                        .clip(RoundedCornerShape(12.dp))
                                        .background(if (added) c.accentSoft else c.surface2)
                                        .border(1.dp, if (added) c.accent else Color.Transparent, RoundedCornerShape(12.dp))
                                        .clickable { onToggleLibrary(item) }
                                        .padding(horizontal = 10.dp, vertical = 9.dp),
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.SpaceBetween
                                ) {
                                    Row(
                                        verticalAlignment = Alignment.CenterVertically,
                                        horizontalArrangement = Arrangement.spacedBy(5.dp),
                                        modifier = Modifier.weight(1f)
                                    ) {
                                        GanjieIcon(
                                            resId = IconRegistry.categoryIcon(item.icon),
                                            tint = if (added) c.accent else c.chartColor(item.colorKey),
                                            size = 14.dp
                                        )
                                        Text(
                                            text = item.name,
                                            color = if (added) c.accent else c.ink,
                                            fontSize = 12.sp,
                                            fontWeight = FontWeight.Medium,
                                            maxLines = 1,
                                            overflow = TextOverflow.Ellipsis
                                        )
                                    }
                                    if (added) {
                                        GanjieIcon(resId = R.drawable.ic_ui_check, tint = c.accent, size = 12.dp)
                                    } else {
                                        Text(text = "+", color = c.faint, fontSize = 13.sp)
                                    }
                                }
                            }
                            repeat(3 - rowItems.size) {
                                Spacer(Modifier.weight(1f))
                            }
                        }
                    }
                }
            }
        }

        if (cm.returnToAddTx) {
            PrimarySheetButton(label = "完成并返回记账", onClick = onClose)
        }
    }
}

// ---------- 9. Import Confirmation Dialog ----------
@Composable
fun ImportBackupDialog(
    backup: ParsedBackup,
    onDismiss: () -> Unit,
    onMerge: () -> Unit,
    onReplace: () -> Unit
) {
    val c = Ganjie.colors
    AlertDialog(
        onDismissRequest = onDismiss,
        containerColor = c.surface,
        title = {
            Text(text = "确认导入 JSON 备份", color = c.ink, fontSize = 16.sp, fontWeight = FontWeight.SemiBold)
        },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(
                    text = "已解析备份内容：\n• 账本：${backup.ledgers.size} 个\n• 账户：${backup.accounts.size} 个\n• 类别：${backup.categories.size} 个\n• 账单：${backup.transactions.size} 笔",
                    color = c.muted,
                    fontSize = 13.sp,
                    lineHeight = 20.sp
                )
                Text(
                    text = "选择「覆盖恢复」将用备份完全替换当前本地数据；选择「合并导入」将按 ID 写入或更新现有数据。",
                    color = c.faint,
                    fontSize = 12.sp,
                    lineHeight = 18.sp
                )
            }
        },
        confirmButton = {
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                TextButton(onClick = onMerge) {
                    Text("合并导入", color = c.ink, fontWeight = FontWeight.Medium)
                }
                TextButton(onClick = onReplace) {
                    Text("覆盖恢复", color = c.accent, fontWeight = FontWeight.SemiBold)
                }
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text("取消", color = c.muted)
            }
        }
    )
}

// ---------- 10. Reset / Clear Data Dialog ----------
@Composable
fun ResetDataDialog(
    onDismiss: () -> Unit,
    onRestoreDemo: () -> Unit,
    onClearBlank: () -> Unit
) {
    val c = Ganjie.colors
    AlertDialog(
        onDismissRequest = onDismiss,
        containerColor = c.surface,
        title = {
            Text(text = "重置或清空数据", color = c.ink, fontSize = 16.sp, fontWeight = FontWeight.SemiBold)
        },
        text = {
            Text(
                text = "你可以重新载入原型图中的完整示例数据，或清空全部账单并仅保留「日常账本」、两个基础账户及默认 7 支出 / 3 收入类别。\n\n操作前建议先导出 JSON 备份。",
                color = c.muted,
                fontSize = 13.sp,
                lineHeight = 20.sp
            )
        },
        confirmButton = {
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                TextButton(onClick = onRestoreDemo) {
                    Text("恢复示例数据", color = c.accent, fontWeight = FontWeight.SemiBold)
                }
                TextButton(onClick = onClearBlank) {
                    Text("清空空白起步", color = c.danger, fontWeight = FontWeight.SemiBold)
                }
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text("取消", color = c.muted)
            }
        }
    )
}
