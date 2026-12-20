package com.ganjie.app.ui.sheets

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ganjie.app.R
import com.ganjie.app.data.model.DateUtils
import com.ganjie.app.data.model.MoneyUtils
import com.ganjie.app.data.model.TxType
import com.ganjie.app.ui.AddTxPickerMode
import com.ganjie.app.ui.GanjieUiState
import com.ganjie.app.ui.components.GanjieIcon
import com.ganjie.app.ui.components.IconRegistry
import com.ganjie.app.ui.components.SheetHandle
import com.ganjie.app.ui.components.TabularText
import com.ganjie.app.ui.theme.Ganjie
import java.time.LocalDate

@Composable
fun QuickAddSheetContent(
    state: GanjieUiState,
    onClose: () -> Unit,
    onTypeChange: (TxType) -> Unit,
    onCategoryClick: (String) -> Unit,
    onOpenCustomCategories: () -> Unit,
    onNoteChange: (String) -> Unit,
    onSetPicker: (AddTxPickerMode?) -> Unit,
    onShiftCalMonth: (Long) -> Unit,
    onPickDate: (String) -> Unit,
    onPickAccount: (String) -> Unit,
    onPickLedger: (String) -> Unit,
    onOpenAddAccount: () -> Unit,
    onKeypadPress: (String) -> Unit
) {
    val c = Ganjie.colors
    val form = state.addTxForm
    val led = state.resolveLedger(form.ledgerId) ?: state.ledgers.firstOrNull()
    val boundAccs = state.accountsForLedger(form.ledgerId)
    val acc = boundAccs.firstOrNull { it.id == form.accountId } ?: boundAccs.firstOrNull()
    val isSharedAcc = (acc?.sharedLedgerIds?.size ?: 0) > 1
    val activeCats = state.activeCategories(form.type)
    val activeCatName = state.resolveCategory(form.type, form.categoryId).name
    val hasOp = MoneyUtils.hasOperator(form.expr)
    val displayExpr = form.expr.ifEmpty { "0.00" }
    val amountColor = if (form.type == TxType.INCOME) c.income else c.ink

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 16.dp)
            .padding(bottom = 16.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        SheetHandle()

        // Top bar: Expense / Income toggle | Ledger picker pill | Close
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
                listOf(TxType.EXPENSE to "支出", TxType.INCOME to "收入").forEach { (type, label) ->
                    val sel = form.type == type
                    Box(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(if (sel) c.accent else Color.Transparent)
                            .clickable { onTypeChange(type) }
                            .padding(horizontal = 14.dp, vertical = 6.dp)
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

            Row(
                modifier = Modifier
                    .clip(CircleShape)
                    .background(if (form.pickerMode == AddTxPickerMode.LEDGER) c.accent else c.accentSoft)
                    .clickable { onSetPicker(AddTxPickerMode.LEDGER) }
                    .padding(horizontal = 10.dp, vertical = 6.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                Text(
                    text = led?.name ?: "账本",
                    color = if (form.pickerMode == AddTxPickerMode.LEDGER) c.accentInk else c.accent,
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Medium,
                    maxLines = 1
                )
                GanjieIcon(
                    resId = R.drawable.ic_ui_chev_down,
                    tint = if (form.pickerMode == AddTxPickerMode.LEDGER) c.accentInk else c.accent,
                    size = 13.dp
                )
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

        // Amount readout
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 6.dp, vertical = 4.dp),
            verticalAlignment = Alignment.Bottom,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text(
                text = activeCatName,
                color = c.ink,
                fontSize = 13.sp,
                fontWeight = FontWeight.Medium
            )
            Row(verticalAlignment = Alignment.Bottom) {
                Text(
                    text = "¥",
                    color = amountColor.copy(alpha = 0.6f),
                    fontSize = 18.sp,
                    fontWeight = FontWeight.Medium,
                    modifier = Modifier.padding(end = 4.dp, bottom = 3.dp)
                )
                TabularText(
                    text = displayExpr,
                    color = amountColor,
                    fontSize = 30.sp,
                    fontWeight = FontWeight.SemiBold
                )
            }
        }
        HorizontalDivider(thickness = 1.dp, color = c.border)

        // Clean 4-column category grid + dashed custom button
        val gridItems: List<com.ganjie.app.data.model.Category?> = activeCats + null
        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
            gridItems.chunked(4).forEach { rowItems ->
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    rowItems.forEach { cat ->
                        if (cat != null) {
                            val selected = cat.id == form.categoryId
                            Column(
                                modifier = Modifier
                                    .weight(1f)
                                    .clip(RoundedCornerShape(16.dp))
                                    .background(if (selected) c.accentSoft else Color.Transparent)
                                    .border(
                                        width = 1.dp,
                                        color = if (selected) c.accent else Color.Transparent,
                                        shape = RoundedCornerShape(16.dp)
                                    )
                                    .clickable { onCategoryClick(cat.id) }
                                    .padding(vertical = 8.dp, horizontal = 4.dp),
                                horizontalAlignment = Alignment.CenterHorizontally,
                                verticalArrangement = Arrangement.spacedBy(4.dp)
                            ) {
                                GanjieIcon(
                                    resId = IconRegistry.categoryIcon(cat.icon),
                                    tint = if (selected) c.accent else c.chartColor(cat.colorKey),
                                    size = 20.dp
                                )
                                Text(
                                    text = cat.name,
                                    color = if (selected) c.accent else c.muted,
                                    fontSize = 12.sp,
                                    fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Normal,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis
                                )
                            }
                        } else {
                            // Dashed "+ 自定义" cell
                            Box(
                                modifier = Modifier
                                    .weight(1f)
                                    .clip(RoundedCornerShape(16.dp))
                                    .clickable(onClick = onOpenCustomCategories),
                                contentAlignment = Alignment.Center
                            ) {
                                val dashColor = c.borderStrong
                                Canvas(modifier = Modifier.matchParentSize()) {
                                    drawRoundRect(
                                        color = dashColor,
                                        cornerRadius = CornerRadius(16.dp.toPx(), 16.dp.toPx()),
                                        style = Stroke(
                                            width = 1.dp.toPx(),
                                            pathEffect = PathEffect.dashPathEffect(floatArrayOf(10f, 8f))
                                        )
                                    )
                                }
                                Column(
                                    modifier = Modifier.padding(vertical = 8.dp),
                                    horizontalAlignment = Alignment.CenterHorizontally,
                                    verticalArrangement = Arrangement.spacedBy(4.dp)
                                ) {
                                    GanjieIcon(resId = R.drawable.ic_ui_plus_sm, tint = c.muted, size = 18.dp)
                                    Text(text = "自定义", color = c.muted, fontSize = 12.sp)
                                }
                            }
                        }
                    }
                    repeat(4 - rowItems.size) {
                        Spacer(Modifier.weight(1f))
                    }
                }
            }
        }

        // Meta row: Date pill, Account pill, Note input
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            val dateActive = form.pickerMode == AddTxPickerMode.DATE
            Row(
                modifier = Modifier
                    .height(34.dp)
                    .widthIn(min = 90.dp)
                    .clip(RoundedCornerShape(12.dp))
                    .background(if (dateActive) c.accentSoft else c.surface2)
                    .border(
                        1.dp,
                        if (dateActive) c.accent else Color.Transparent,
                        RoundedCornerShape(12.dp)
                    )
                    .clickable { onSetPicker(AddTxPickerMode.DATE) }
                    .padding(horizontal = 9.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(4.dp, Alignment.CenterHorizontally)
            ) {
                GanjieIcon(
                    resId = R.drawable.ic_ui_calendar,
                    tint = if (dateActive) c.accent else c.ink,
                    size = 13.dp
                )
                TabularText(
                    text = DateUtils.formatDateChip(form.date),
                    color = if (dateActive) c.accent else c.ink,
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Medium
                )
            }

            val accActive = form.pickerMode == AddTxPickerMode.ACCOUNT
            Row(
                modifier = Modifier
                    .height(34.dp)
                    .clip(RoundedCornerShape(12.dp))
                    .background(if (accActive) c.accentSoft else c.surface2)
                    .border(
                        1.dp,
                        if (accActive) c.accent else Color.Transparent,
                        RoundedCornerShape(12.dp)
                    )
                    .clickable { onSetPicker(AddTxPickerMode.ACCOUNT) }
                    .padding(horizontal = 9.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                Text(
                    text = acc?.name ?: "账户",
                    color = if (accActive) c.accent else c.ink,
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Medium,
                    maxLines = 1,
                    softWrap = false
                )
                if (isSharedAcc) {
                    Box(
                        modifier = Modifier
                            .size(6.dp)
                            .clip(CircleShape)
                            .background(c.accent)
                    )
                }
                GanjieIcon(
                    resId = R.drawable.ic_ui_chev_down,
                    tint = if (accActive) c.accent else c.muted,
                    size = 13.dp
                )
            }

            Box(
                modifier = Modifier
                    .weight(1f)
                    .height(34.dp)
                    .clip(RoundedCornerShape(12.dp))
                    .background(c.surface2)
                    .padding(horizontal = 10.dp),
                contentAlignment = Alignment.CenterStart
            ) {
                if (form.note.isEmpty()) {
                    Text(text = "备注...", color = c.faint, fontSize = 12.sp, maxLines = 1)
                }
                BasicTextField(
                    value = form.note,
                    onValueChange = onNoteChange,
                    singleLine = true,
                    textStyle = TextStyle(color = c.ink, fontSize = 12.sp),
                    cursorBrush = SolidColor(c.accent),
                    modifier = Modifier.fillMaxWidth()
                )
            }
        }

        // Fixed-height lower panel (226.dp): Calculator Keypad OR In-Place Picker Overlay
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(226.dp)
        ) {
            CalculatorKeypad(
                submitLabel = when {
                    hasOp -> "="
                    form.editingId != null -> "保存修改"
                    else -> "完成"
                },
                onKeyPress = onKeypadPress,
                modifier = Modifier
                    .fillMaxSize()
                    .alpha(if (form.pickerMode == null) 1f else 0f)
            )

            AnimatedContent(
                targetState = form.pickerMode,
                transitionSpec = {
                    (fadeIn() + slideInVertically { it / 12 }) togetherWith fadeOut()
                },
                label = "quickAddPicker",
                modifier = Modifier.fillMaxSize()
            ) { mode ->
                when (mode) {
                    AddTxPickerMode.DATE -> DatePickerOverlayCard(
                        calendarYm = form.calendarYm,
                        selectedDate = form.date,
                        onShiftMonth = onShiftCalMonth,
                        onPickDate = onPickDate,
                        onCollapse = { onSetPicker(null) }
                    )

                    AddTxPickerMode.ACCOUNT -> AccountPickerOverlayCard(
                        ledgerName = led?.name ?: "账本",
                        accounts = boundAccs,
                        selectedAccountId = form.accountId,
                        balanceProvider = state::accountBalanceCents,
                        onPickAccount = onPickAccount,
                        onAddAccount = onOpenAddAccount,
                        onCollapse = { onSetPicker(null) }
                    )

                    AddTxPickerMode.LEDGER -> LedgerPickerOverlayCard(
                        ledgers = state.ledgers,
                        selectedLedgerId = form.ledgerId,
                        accountCountForLedger = { lid -> state.accounts.count { lid in it.sharedLedgerIds } },
                        onPickLedger = onPickLedger,
                        onCollapse = { onSetPicker(null) }
                    )

                    null -> Spacer(Modifier.fillMaxSize())
                }
            }
        }
    }
}

@Composable
private fun CalculatorKeypad(
    submitLabel: String,
    onKeyPress: (String) -> Unit,
    modifier: Modifier = Modifier
) {
    val c = Ganjie.colors
    Column(
        modifier = modifier,
        verticalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        val rows = listOf(
            listOf("7", "8", "9", "back"),
            listOf("4", "5", "6", "+"),
            listOf("1", "2", "3", "-")
        )
        rows.forEach { row ->
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .weight(1f),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                row.forEach { key ->
                    val isOp = key == "+" || key == "-"
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .fillMaxHeight()
                            .clip(RoundedCornerShape(13.dp))
                            .background(if (isOp) c.accentSoft else c.surface2)
                            .clickable { onKeyPress(key) },
                        contentAlignment = Alignment.Center
                    ) {
                        if (key == "back") {
                            GanjieIcon(resId = R.drawable.ic_ui_back, tint = c.ink, size = 19.dp)
                        } else {
                            Text(
                                text = if (key == "-") "−" else key,
                                color = if (isOp) c.accent else c.ink,
                                fontSize = if (isOp) 21.sp else 19.sp,
                                fontWeight = FontWeight.Medium
                            )
                        }
                    }
                }
            }
        }
        // Bottom row: .  0  [submit col-span-2]
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .weight(1f),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            listOf(".", "0").forEach { key ->
                Box(
                    modifier = Modifier
                        .weight(1f)
                        .fillMaxHeight()
                        .clip(RoundedCornerShape(13.dp))
                        .background(c.surface2)
                        .clickable { onKeyPress(key) },
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = key,
                        color = c.ink,
                        fontSize = 19.sp,
                        fontWeight = FontWeight.Medium
                    )
                }
            }
            Box(
                modifier = Modifier
                    .weight(2f)
                    .fillMaxHeight()
                    .clip(RoundedCornerShape(13.dp))
                    .background(c.accent)
                    .clickable { onKeyPress("submit") },
                contentAlignment = Alignment.Center
            ) {
                Text(
                    text = submitLabel,
                    color = c.accentInk,
                    fontSize = 15.sp,
                    fontWeight = FontWeight.SemiBold
                )
            }
        }
    }
}

@Composable
private fun DatePickerOverlayCard(
    calendarYm: String,
    selectedDate: String,
    onShiftMonth: (Long) -> Unit,
    onPickDate: (String) -> Unit,
    onCollapse: () -> Unit
) {
    val c = Ganjie.colors
    val ym = DateUtils.parseYm(calendarYm)
    val today = LocalDate.now()
    val yesterday = today.minusDays(1)
    val firstDow = ym.atDay(1).dayOfWeek.value % 7 // Sun=0, Mon=1 ... Sat=6
    val totalDays = ym.lengthOfMonth()
    val cells = buildList<LocalDate?> {
        repeat(firstDow) { add(null) }
        for (d in 1..totalDays) add(ym.atDay(d))
    }
    val weeks = cells.chunked(7)

    Surface(
        modifier = Modifier.fillMaxSize(),
        shape = RoundedCornerShape(18.dp),
        color = c.surface2,
        border = BorderStroke(1.dp, c.border)
    ) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(horizontal = 10.dp, vertical = 8.dp),
            verticalArrangement = Arrangement.SpaceBetween
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(
                        modifier = Modifier
                            .size(26.dp)
                            .clip(CircleShape)
                            .clickable { onShiftMonth(-1) },
                        contentAlignment = Alignment.Center
                    ) {
                        GanjieIcon(resId = R.drawable.ic_ui_chev_l, tint = c.muted, size = 16.dp)
                    }
                    TabularText(
                        text = "${ym.year}年${ym.monthValue}月",
                        color = c.ink,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold,
                        modifier = Modifier.padding(horizontal = 4.dp)
                    )
                    Box(
                        modifier = Modifier
                            .size(26.dp)
                            .clip(CircleShape)
                            .clickable { onShiftMonth(1) },
                        contentAlignment = Alignment.Center
                    ) {
                        GanjieIcon(resId = R.drawable.ic_ui_chev_r, tint = c.muted, size = 16.dp)
                    }
                }

                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(5.dp)
                ) {
                    listOf(today to "今天", yesterday to "昨天").forEach { (date, label) ->
                        val dateStr = date.toString()
                        val sel = selectedDate == dateStr
                        Box(
                            modifier = Modifier
                                .clip(CircleShape)
                                .background(if (sel) c.accent else c.surface)
                                .clickable { onPickDate(dateStr) }
                                .padding(horizontal = 8.dp, vertical = 3.dp)
                        ) {
                            Text(
                                text = label,
                                color = if (sel) c.accentInk else c.muted,
                                fontSize = 11.sp,
                                fontWeight = if (sel) FontWeight.Medium else FontWeight.Normal
                            )
                        }
                    }
                    Text(
                        text = "收起",
                        color = c.accent,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Medium,
                        modifier = Modifier
                            .clickable(onClick = onCollapse)
                            .padding(start = 4.dp)
                    )
                }
            }

            // Weekday labels
            Row(modifier = Modifier.fillMaxWidth()) {
                listOf("日", "一", "二", "三", "四", "五", "六").forEach { wd ->
                    Text(
                        text = wd,
                        color = c.faint,
                        fontSize = 11.sp,
                        textAlign = TextAlign.Center,
                        modifier = Modifier.weight(1f)
                    )
                }
            }

            // Calendar rows
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .weight(1f),
                verticalArrangement = Arrangement.SpaceEvenly
            ) {
                weeks.forEach { week ->
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(2.dp)
                    ) {
                        for (i in 0 until 7) {
                            val day = week.getOrNull(i)
                            if (day == null) {
                                Spacer(modifier = Modifier.weight(1f).height(24.dp))
                            } else {
                                val dateStr = day.toString()
                                val isSel = dateStr == selectedDate
                                val isToday = day == today
                                Box(
                                    modifier = Modifier
                                        .weight(1f)
                                        .height(if (weeks.size > 5) 23.dp else 27.dp)
                                        .clip(RoundedCornerShape(8.dp))
                                        .background(if (isSel) c.accent else Color.Transparent)
                                        .border(
                                            width = if (!isSel && isToday) 1.dp else 0.dp,
                                            color = if (!isSel && isToday) c.accent else Color.Transparent,
                                            shape = RoundedCornerShape(8.dp)
                                        )
                                        .clickable { onPickDate(dateStr) },
                                    contentAlignment = Alignment.Center
                                ) {
                                    TabularText(
                                        text = day.dayOfMonth.toString(),
                                        color = when {
                                            isSel -> c.accentInk
                                            isToday -> c.accent
                                            else -> c.ink
                                        },
                                        fontSize = 12.sp,
                                        fontWeight = if (isSel || isToday) FontWeight.SemiBold else FontWeight.Normal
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

@Composable
private fun AccountPickerOverlayCard(
    ledgerName: String,
    accounts: List<com.ganjie.app.data.model.Account>,
    selectedAccountId: String,
    balanceProvider: (String) -> Long,
    onPickAccount: (String) -> Unit,
    onAddAccount: () -> Unit,
    onCollapse: () -> Unit
) {
    val c = Ganjie.colors
    Surface(
        modifier = Modifier.fillMaxSize(),
        shape = RoundedCornerShape(18.dp),
        color = c.surface2,
        border = BorderStroke(1.dp, c.border)
    ) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(10.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 4.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(
                    text = "选择账户（${ledgerName}已绑 ${accounts.size} 个）",
                    color = c.ink,
                    fontSize = 12.sp,
                    fontWeight = FontWeight.SemiBold
                )
                Text(
                    text = "收起",
                    color = c.accent,
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Medium,
                    modifier = Modifier.clickable(onClick = onCollapse)
                )
            }

            LazyColumn(
                modifier = Modifier
                    .weight(1f)
                    .fillMaxWidth(),
                verticalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                items(accounts, key = { it.id }) { a ->
                    val sel = a.id == selectedAccountId
                    val bal = balanceProvider(a.id)
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(12.dp))
                            .background(c.surface)
                            .border(
                                1.dp,
                                if (sel) c.accent else Color.Transparent,
                                RoundedCornerShape(12.dp)
                            )
                            .clickable { onPickAccount(a.id) }
                            .padding(horizontal = 12.dp, vertical = 9.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(
                            modifier = Modifier.weight(1f),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            GanjieIcon(
                                resId = IconRegistry.categoryIcon(a.type.icon),
                                tint = c.chartColor(a.type.colorKey),
                                size = 16.dp
                            )
                            Text(
                                text = a.name,
                                color = c.ink,
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Medium,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                            if (a.sharedLedgerIds.size > 1) {
                                Box(
                                    modifier = Modifier
                                        .clip(RoundedCornerShape(4.dp))
                                        .background(c.accentSoft)
                                        .padding(horizontal = 5.dp, vertical = 1.dp)
                                ) {
                                    Text(text = "共享", color = c.accent, fontSize = 10.sp)
                                }
                            }
                        }
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            TabularText(
                                text = MoneyUtils.format(bal),
                                color = if (bal < 0L) c.danger else c.ink,
                                fontSize = 12.sp,
                                fontWeight = FontWeight.SemiBold
                            )
                            if (sel) {
                                GanjieIcon(resId = R.drawable.ic_ui_check, tint = c.accent, size = 14.dp)
                            }
                        }
                    }
                }
            }

            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(12.dp))
                    .background(c.surface)
                    .clickable(onClick = onAddAccount)
                    .padding(vertical = 8.dp),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    text = "＋ 绑定更多账户",
                    color = c.accent,
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Medium
                )
            }
        }
    }
}

@Composable
private fun LedgerPickerOverlayCard(
    ledgers: List<com.ganjie.app.data.model.Ledger>,
    selectedLedgerId: String,
    accountCountForLedger: (String) -> Int,
    onPickLedger: (String) -> Unit,
    onCollapse: () -> Unit
) {
    val c = Ganjie.colors
    Surface(
        modifier = Modifier.fillMaxSize(),
        shape = RoundedCornerShape(18.dp),
        color = c.surface2,
        border = BorderStroke(1.dp, c.border)
    ) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(10.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 4.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(text = "选择记入账本", color = c.ink, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
                Text(
                    text = "收起",
                    color = c.accent,
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Medium,
                    modifier = Modifier.clickable(onClick = onCollapse)
                )
            }

            LazyColumn(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                items(ledgers, key = { it.id }) { l ->
                    val sel = l.id == selectedLedgerId
                    val accCount = accountCountForLedger(l.id)
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(12.dp))
                            .background(c.surface)
                            .border(
                                1.dp,
                                if (sel) c.accent else Color.Transparent,
                                RoundedCornerShape(12.dp)
                            )
                            .clickable { onPickLedger(l.id) }
                            .padding(horizontal = 12.dp, vertical = 9.dp),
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
                                size = 16.dp
                            )
                            Column(modifier = Modifier.weight(1f)) {
                                Text(
                                    text = l.name,
                                    color = c.ink,
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.Medium,
                                    maxLines = 1
                                )
                                Text(
                                    text = "${l.desc} · $accCount 账户",
                                    color = c.faint,
                                    fontSize = 11.sp,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis
                                )
                            }
                        }
                        if (sel) {
                            Spacer(Modifier.width(6.dp))
                            GanjieIcon(resId = R.drawable.ic_ui_check, tint = c.accent, size = 14.dp)
                        }
                    }
                }
            }
        }
    }
}
