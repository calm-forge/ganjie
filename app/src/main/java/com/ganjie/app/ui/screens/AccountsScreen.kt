package com.ganjie.app.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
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
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ganjie.app.R
import com.ganjie.app.data.model.Account
import com.ganjie.app.data.model.AppThemeMode
import com.ganjie.app.data.model.LedgerPeriodMode
import com.ganjie.app.data.model.MoneyUtils
import com.ganjie.app.data.model.TxType
import com.ganjie.app.ui.GanjieUiState
import com.ganjie.app.ui.components.GanjieCard
import com.ganjie.app.ui.components.GanjieIcon
import com.ganjie.app.ui.components.GanjieSwitch
import com.ganjie.app.ui.components.IconCircleBadge
import com.ganjie.app.ui.components.IconRegistry
import com.ganjie.app.ui.components.SplitAmountText
import com.ganjie.app.ui.components.TabularText
import com.ganjie.app.ui.theme.Ganjie

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun AccountsScreen(
    state: GanjieUiState,
    onTogglePrivacy: () -> Unit,
    onToggleCompact: () -> Unit,
    onSelectTheme: (AppThemeMode) -> Unit,
    onAccountClick: (String) -> Unit,
    onOpenAddAccount: () -> Unit,
    onOpenAddLedger: () -> Unit,
    onSwitchLedger: (String) -> Unit,
    onOpenCategoryManager: () -> Unit,
    onOpenExportAll: () -> Unit,
    onTriggerImport: () -> Unit,
    onOpenResetDialog: () -> Unit,
    modifier: Modifier = Modifier
) {
    val c = Ganjie.colors
    val nw = remember(state.accounts, state.transactions) { state.netWorthStats() }
    val orderedAccounts = remember(state.accounts) {
        val fund = state.accounts.filter { !it.type.isCredit }
        val credit = state.accounts.filter { it.type.isCredit }
        fund + credit
    }
    val expenseCatCount = state.activeCategories(TxType.EXPENSE).size
    val incomeCatCount = state.activeCategories(TxType.INCOME).size

    LazyColumn(
        modifier = modifier
            .fillMaxSize()
            .background(c.bg)
            .statusBarsPadding(),
        contentPadding = PaddingValues(start = 20.dp, end = 20.dp, top = 12.dp, bottom = 28.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        // Header
        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(
                    text = "账户与账本",
                    color = c.ink,
                    fontSize = 17.sp,
                    fontWeight = FontWeight.SemiBold
                )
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
            }
        }

        // Net Worth Card
        item {
            GanjieCard(contentPadding = PaddingValues(18.dp)) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.Top,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Column {
                        Text(text = "全部账户净资产", color = c.muted, fontSize = 12.sp)
                        Spacer(Modifier.height(6.dp))
                        SplitAmountText(
                            cents = nw.netCents,
                            hidden = state.prefs.hideAmounts,
                            mainSize = 24.sp,
                            symbolSize = 15.sp,
                            decSize = 15.sp,
                            color = c.ink
                        )
                    }
                    Box(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(c.accentSoft)
                            .padding(horizontal = 10.dp, vertical = 5.dp)
                    ) {
                        Text(
                            text = "${state.accounts.size} 账户 · ${state.ledgers.size} 账本",
                            color = c.accent,
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Medium
                        )
                    }
                }

                Spacer(Modifier.height(14.dp))
                HorizontalDivider(thickness = 1.dp, color = c.border)
                Spacer(Modifier.height(12.dp))

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Column {
                        Text(text = "总资产", color = c.muted, fontSize = 12.sp)
                        Spacer(Modifier.height(2.dp))
                        TabularText(
                            text = MoneyUtils.format(nw.assetsCents, hidden = state.prefs.hideAmounts),
                            color = c.ink,
                            fontSize = 14.sp,
                            fontWeight = FontWeight.SemiBold
                        )
                    }
                    Column(horizontalAlignment = Alignment.End) {
                        Text(text = "信用负债", color = c.muted, fontSize = 12.sp)
                        Spacer(Modifier.height(2.dp))
                        TabularText(
                            text = if (nw.liabilitiesCents > 0L) {
                                if (state.prefs.hideAmounts) "••••"
                                else "-${MoneyUtils.format(nw.liabilitiesCents)}"
                            } else MoneyUtils.format(0L, hidden = state.prefs.hideAmounts),
                            color = if (nw.liabilitiesCents > 0L) c.danger else c.ink,
                            fontSize = 14.sp,
                            fontWeight = FontWeight.SemiBold
                        )
                    }
                }
            }
        }

        // Bound Accounts Section
        item {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 4.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Text(
                        text = "已绑定账户（点击配置多账本共享）",
                        color = c.muted,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                    Row(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(c.accentSoft)
                            .clickable(onClick = onOpenAddAccount)
                            .padding(horizontal = 10.dp, vertical = 5.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(3.dp)
                    ) {
                        GanjieIcon(resId = R.drawable.ic_ui_plus_sm, tint = c.accent, size = 13.dp)
                        Text(text = "绑定账户", color = c.accent, fontSize = 12.sp, fontWeight = FontWeight.Medium)
                    }
                }

                GanjieCard {
                    orderedAccounts.forEachIndexed { idx, acc ->
                        val bal = state.accountBalanceCents(acc.id)
                        val sharedLedgers = acc.sharedLedgerIds.mapNotNull { state.resolveLedger(it) }
                        AccountRowItem(
                            account = acc,
                            balanceCents = bal,
                            hidden = state.prefs.hideAmounts,
                            sharedNames = sharedLedgers.map { it.name },
                            onClick = { onAccountClick(acc.id) }
                        )
                        if (idx != orderedAccounts.lastIndex) {
                            HorizontalDivider(thickness = 1.dp, color = c.border)
                        }
                    }
                }
            }
        }

        // Multi-Ledgers Section
        item {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 4.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Text(
                        text = "多账本管理（自由共享账户）",
                        color = c.muted,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                    Row(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(c.accentSoft)
                            .clickable(onClick = onOpenAddLedger)
                            .padding(horizontal = 10.dp, vertical = 5.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(3.dp)
                    ) {
                        GanjieIcon(resId = R.drawable.ic_ui_plus_sm, tint = c.accent, size = 13.dp)
                        Text(text = "新建账本", color = c.accent, fontSize = 12.sp, fontWeight = FontWeight.Medium)
                    }
                }

                GanjieCard {
                    state.ledgers.forEachIndexed { idx, ledger ->
                        val boundAccs = state.accounts.filter { ledger.id in it.sharedLedgerIds }
                        val periodStats = state.summarize(state.ledgerPeriodTransactions(ledger.id))
                        val periodShort = if (state.ledgerPeriodMode == LedgerPeriodMode.YEAR) {
                            "${state.ledgerYear}年支出"
                        } else {
                            val mNum = state.ledgerMonth.substringAfter('-').toIntOrNull() ?: 1
                            "${mNum}月支出"
                        }
                        val accDesc = boundAccs.take(2).joinToString("、") { it.name } +
                            if (boundAccs.size > 2) "等" else ""

                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clickable { onSwitchLedger(ledger.id) }
                                .padding(horizontal = 16.dp, vertical = 14.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(12.dp)
                        ) {
                            IconCircleBadge(
                                iconKey = ledger.icon,
                                tint = c.chartColor(ledger.colorKey),
                                size = 36.dp,
                                iconSize = 17.dp
                            )
                            Column(modifier = Modifier.weight(1f)) {
                                Text(
                                    text = ledger.name,
                                    color = c.ink,
                                    fontSize = 14.sp,
                                    fontWeight = FontWeight.Medium,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis
                                )
                                Spacer(Modifier.height(2.dp))
                                Text(
                                    text = if (boundAccs.isEmpty()) "暂未绑定账户" else "绑定 ${boundAccs.size} 账户 · $accDesc",
                                    color = c.faint,
                                    fontSize = 12.sp,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis
                                )
                            }
                            Column(horizontalAlignment = Alignment.End) {
                                Text(text = periodShort, color = c.faint, fontSize = 11.sp)
                                TabularText(
                                    text = MoneyUtils.format(periodStats.expenseCents, hidden = state.prefs.hideAmounts),
                                    color = c.ink,
                                    fontSize = 13.sp,
                                    fontWeight = FontWeight.SemiBold
                                )
                            }
                        }
                        if (idx != state.ledgers.lastIndex) {
                            HorizontalDivider(thickness = 1.dp, color = c.border)
                        }
                    }
                }
            }
        }

        // Settings, Categories, Backup/Import, Theme & Reset
        item {
            GanjieCard(contentPadding = PaddingValues(horizontal = 16.dp, vertical = 4.dp)) {
                SettingsLinkRow(
                    iconRes = R.drawable.ic_cat_daily,
                    title = "自定义类别管理",
                    subtitle = "支出 $expenseCatCount 类 · 收入 $incomeCatCount 类 · 含精选参考库",
                    onClick = onOpenCategoryManager
                )
                HorizontalDivider(thickness = 1.dp, color = c.border)
                SettingsLinkRow(
                    iconRes = R.drawable.ic_ui_export,
                    title = "导出账单与备份",
                    subtitle = "支持按范围导出 CSV 表格、JSON 备份或文本摘要",
                    onClick = onOpenExportAll
                )
                HorizontalDivider(thickness = 1.dp, color = c.border)
                SettingsLinkRow(
                    iconRes = R.drawable.ic_ui_import,
                    title = "导入 JSON 备份",
                    subtitle = "从本地备份文件恢复（支持原原型导出的 JSON）",
                    onClick = onTriggerImport
                )
                HorizontalDivider(thickness = 1.dp, color = c.border)

                // Theme Switcher Row
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 12.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        GanjieIcon(resId = R.drawable.ic_ui_palette, tint = c.accent, size = 15.dp)
                        Text(text = "外观风格", color = c.ink, fontSize = 12.sp, fontWeight = FontWeight.Medium)
                    }
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        listOf(
                            AppThemeMode.PAPER to Color(0xFFFAF9F6),
                            AppThemeMode.PURE to Color(0xFFFFFFFF),
                            AppThemeMode.DARK to Color(0xFF181A1D)
                        ).forEach { (mode, dotColor) ->
                            val active = state.prefs.themeMode == mode
                            Row(
                                modifier = Modifier
                                    .weight(1f)
                                    .clip(RoundedCornerShape(12.dp))
                                    .background(if (active) c.accentSoft else c.surface2)
                                    .border(
                                        width = 1.dp,
                                        color = if (active) c.accent else Color.Transparent,
                                        shape = RoundedCornerShape(12.dp)
                                    )
                                    .clickable { onSelectTheme(mode) }
                                    .padding(vertical = 9.dp),
                                horizontalArrangement = Arrangement.Center,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Box(
                                    modifier = Modifier
                                        .size(10.dp)
                                        .clip(CircleShape)
                                        .background(dotColor)
                                        .border(
                                            1.dp,
                                            if (mode == AppThemeMode.DARK) Color.White.copy(alpha = 0.28f)
                                            else Color.Black.copy(alpha = 0.18f),
                                            CircleShape
                                        )
                                )
                                Spacer(Modifier.size(6.dp))
                                Text(
                                    text = mode.displayName,
                                    color = if (active) c.accent else c.ink,
                                    fontSize = 12.sp,
                                    fontWeight = if (active) FontWeight.SemiBold else FontWeight.Normal
                                )
                            }
                        }
                    }
                }

                HorizontalDivider(thickness = 1.dp, color = c.border)
                SettingsToggleRow(
                    title = "隐私隐藏金额",
                    subtitle = "隐藏首页、汇总与账户页敏感数字",
                    checked = state.prefs.hideAmounts,
                    onCheckedChange = { onTogglePrivacy() }
                )
                HorizontalDivider(thickness = 1.dp, color = c.border)
                SettingsToggleRow(
                    title = "极简单行流水",
                    subtitle = "收起明细副标题，让列表更通透",
                    checked = state.prefs.compactList,
                    onCheckedChange = { onToggleCompact() }
                )
                HorizontalDivider(thickness = 1.dp, color = c.border)
                SettingsLinkRow(
                    iconRes = R.drawable.ic_ui_refresh,
                    title = "重置或清空数据",
                    subtitle = "恢复初始示例数据，或清空账单从零开始",
                    tint = c.danger,
                    onClick = onOpenResetDialog
                )
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun AccountRowItem(
    account: Account,
    balanceCents: Long,
    hidden: Boolean,
    sharedNames: List<String>,
    onClick: () -> Unit
) {
    val c = Ganjie.colors
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(onClick = onClick)
            .padding(horizontal = 16.dp, vertical = 14.dp)
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Row(
                modifier = Modifier.weight(1f),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                IconCircleBadge(
                    iconKey = account.type.icon,
                    tint = c.chartColor(account.type.colorKey),
                    size = 36.dp,
                    iconSize = 17.dp
                )
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = account.name,
                        color = c.ink,
                        fontSize = 14.sp,
                        fontWeight = FontWeight.Medium,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                    Text(
                        text = account.sub.ifBlank { account.type.label },
                        color = c.faint,
                        fontSize = 12.sp,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            }
            Column(horizontalAlignment = Alignment.End) {
                TabularText(
                    text = MoneyUtils.format(balanceCents, hidden = hidden),
                    color = if (balanceCents < 0L) c.danger else c.ink,
                    fontSize = 14.sp,
                    fontWeight = FontWeight.SemiBold
                )
                Text(
                    text = when {
                        sharedNames.size > 1 -> "共享 ${sharedNames.size} 账本"
                        sharedNames.size == 1 -> "单账本"
                        else -> "未绑定"
                    },
                    color = c.faint,
                    fontSize = 11.sp
                )
            }
        }
        Spacer(Modifier.height(9.dp))
        FlowRow(
            modifier = Modifier.padding(start = 48.dp),
            horizontalArrangement = Arrangement.spacedBy(6.dp),
            verticalArrangement = Arrangement.spacedBy(5.dp)
        ) {
            if (sharedNames.isEmpty()) {
                Text(text = "点击配置共享账本", color = c.faint, fontSize = 11.sp)
            } else {
                sharedNames.forEach { name ->
                    Box(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(c.surface2)
                            .padding(horizontal = 8.dp, vertical = 3.dp)
                    ) {
                        Text(text = name, color = c.muted, fontSize = 11.sp)
                    }
                }
            }
        }
    }
}

@Composable
private fun SettingsLinkRow(
    iconRes: Int,
    title: String,
    subtitle: String,
    tint: Color? = null,
    onClick: () -> Unit
) {
    val c = Ganjie.colors
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(onClick = onClick)
            .padding(vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.SpaceBetween
    ) {
        Column(modifier = Modifier.weight(1f)) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                GanjieIcon(resId = iconRes, tint = tint ?: c.accent, size = 15.dp)
                Text(
                    text = title,
                    color = tint ?: c.ink,
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Medium
                )
            }
            Spacer(Modifier.height(2.dp))
            Text(text = subtitle, color = c.faint, fontSize = 11.sp)
        }
        GanjieIcon(resId = R.drawable.ic_ui_chev_r, tint = c.faint, size = 16.dp)
    }
}

@Composable
private fun SettingsToggleRow(
    title: String,
    subtitle: String,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit
) {
    val c = Ganjie.colors
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.SpaceBetween
    ) {
        Column(modifier = Modifier.weight(1f).padding(end = 12.dp)) {
            Text(text = title, color = c.ink, fontSize = 12.sp, fontWeight = FontWeight.Medium)
            Spacer(Modifier.height(2.dp))
            Text(text = subtitle, color = c.faint, fontSize = 11.sp)
        }
        GanjieSwitch(checked = checked, onCheckedChange = onCheckedChange)
    }
}
