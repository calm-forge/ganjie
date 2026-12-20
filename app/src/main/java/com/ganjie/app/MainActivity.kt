package com.ganjie.app

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Surface
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.ganjie.app.data.export.ExportPayload
import com.ganjie.app.data.model.AppThemeMode
import com.ganjie.app.data.model.ExportFormat
import com.ganjie.app.data.model.MainTab
import com.ganjie.app.ui.ActiveSheet
import com.ganjie.app.ui.GanjieUiState
import com.ganjie.app.ui.GanjieViewModel
import com.ganjie.app.ui.components.GanjieBottomBar
import com.ganjie.app.ui.components.GanjieToastOverlay
import com.ganjie.app.ui.screens.AccountsScreen
import com.ganjie.app.ui.screens.LedgerScreen
import com.ganjie.app.ui.screens.SummaryScreen
import com.ganjie.app.ui.sheets.AccountDetailSheetContent
import com.ganjie.app.ui.sheets.AddAccountSheetContent
import com.ganjie.app.ui.sheets.AddLedgerSheetContent
import com.ganjie.app.ui.sheets.CategoryManagerSheetContent
import com.ganjie.app.ui.sheets.ExportSheetContent
import com.ganjie.app.ui.sheets.ImportBackupDialog
import com.ganjie.app.ui.sheets.LedgerDatePickerSheetContent
import com.ganjie.app.ui.sheets.LedgerPickerSheetContent
import com.ganjie.app.ui.sheets.QuickAddSheetContent
import com.ganjie.app.ui.sheets.RangePickerSheetContent
import com.ganjie.app.ui.sheets.ResetDataDialog
import com.ganjie.app.ui.sheets.TxDetailSheetContent
import com.ganjie.app.ui.theme.Ganjie
import com.ganjie.app.ui.theme.GanjieTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        val app = application as GanjieApplication
        setContent {
            val vm: GanjieViewModel = viewModel(factory = GanjieViewModel.Factory(app.repository))
            val state by vm.uiState.collectAsStateWithLifecycle()
            val isDark = state.prefs.themeMode == AppThemeMode.DARK

            DisposableEffect(isDark) {
                enableEdgeToEdge(
                    statusBarStyle = if (isDark) {
                        SystemBarStyle.dark(android.graphics.Color.TRANSPARENT)
                    } else {
                        SystemBarStyle.light(android.graphics.Color.TRANSPARENT, android.graphics.Color.TRANSPARENT)
                    },
                    navigationBarStyle = if (isDark) {
                        SystemBarStyle.dark(android.graphics.Color.TRANSPARENT)
                    } else {
                        SystemBarStyle.light(android.graphics.Color.TRANSPARENT, android.graphics.Color.TRANSPARENT)
                    }
                )
                onDispose {}
            }

            GanjieTheme(mode = state.prefs.themeMode) {
                GanjieAppRoot(state = state, vm = vm)
            }
        }
    }
}

@Composable
private fun GanjieAppRoot(
    state: GanjieUiState,
    vm: GanjieViewModel
) {
    val c = Ganjie.colors
    val context = LocalContext.current
    var pendingExport by remember { mutableStateOf<ExportPayload?>(null) }

    val writeExportToUri: (android.net.Uri?, ExportPayload?) -> Unit = { uri, payload ->
        if (uri != null && payload != null) {
            runCatching {
                context.contentResolver.openOutputStream(uri)?.use { os ->
                    os.write(payload.content.toByteArray(Charsets.UTF_8))
                } ?: error("无法打开目标文件")
            }.onSuccess {
                vm.closeSheet()
                vm.showToast("已导出 ${payload.filename}（${payload.summary.count} 笔）")
            }.onFailure { err ->
                vm.showToast("导出失败：${err.message ?: "请重试"}")
            }
        }
        pendingExport = null
    }

    val csvLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.CreateDocument("text/csv")
    ) { uri -> writeExportToUri(uri, pendingExport) }

    val jsonLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.CreateDocument("application/json")
    ) { uri -> writeExportToUri(uri, pendingExport) }

    val importLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri != null) {
            runCatching {
                context.contentResolver.openInputStream(uri)?.use { input ->
                    input.bufferedReader(Charsets.UTF_8).readText()
                } ?: error("无法读取所选文件")
            }.onSuccess { raw ->
                vm.onBackupFileRead(raw)
            }.onFailure { err ->
                vm.showToast("读取失败：${err.message ?: "请检查文件权限"}")
            }
        }
    }

    val copyText: (String, String) -> Unit = { text, toastMsg ->
        val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        cm.setPrimaryClip(ClipData.newPlainText("甘节账单", text))
        vm.showToast(toastMsg)
    }

    val shareText: (ExportPayload) -> Unit = { payload ->
        val plain = payload.content.removePrefix("\uFEFF")
        val sendIntent = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_SUBJECT, payload.filename)
            putExtra(Intent.EXTRA_TEXT, plain)
        }
        context.startActivity(Intent.createChooser(sendIntent, "分享甘节账单"))
    }

    BackHandler(enabled = state.activeSheet != null || state.pendingImportBackup != null || state.showResetDialog) {
        when {
            state.pendingImportBackup != null -> vm.cancelImportBackup()
            state.showResetDialog -> vm.dismissResetDialog()
            state.activeSheet is ActiveSheet.AddTx && state.addTxForm.pickerMode != null -> vm.setAddTxPicker(null)
            else -> vm.closeSheet()
        }
    }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(c.bg)
    ) {
        Column(modifier = Modifier.fillMaxSize()) {
            Box(modifier = Modifier.weight(1f)) {
                AnimatedContent(
                    targetState = state.tab,
                    transitionSpec = { fadeIn(tween(150)) togetherWith fadeOut(tween(120)) },
                    label = "mainTabContent"
                ) { tab ->
                    when (tab) {
                        MainTab.LEDGER -> LedgerScreen(
                            state = state,
                            onOpenLedgerPicker = vm::openLedgerPicker,
                            onOpenDatePicker = vm::openLedgerDatePicker,
                            onTogglePrivacy = vm::togglePrivacy,
                            onToggleSearch = vm::toggleSearch,
                            onSearchQueryChange = vm::updateSearchQuery,
                            onFilterTypeChange = vm::setLedgerFilterType,
                            onPrevPeriod = { vm.shiftLedgerPeriod(-1) },
                            onNextPeriod = { vm.shiftLedgerPeriod(1) },
                            onTxClick = vm::openTxDetail
                        )

                        MainTab.SUMMARY -> SummaryScreen(
                            state = state,
                            onOpenExport = vm::openExportFromSummary,
                            onOpenRangePicker = vm::openRangePicker,
                            onPresetClick = vm::applySummaryPreset,
                            onTypeChange = vm::setSummaryType,
                            onDimChange = vm::setSummaryDim,
                            onSelectBreakdownKey = vm::toggleSummarySelectedKey,
                            onSelectPoint = vm::selectSummaryPoint,
                            onTxClick = vm::openTxDetail
                        )

                        MainTab.ACCOUNTS -> AccountsScreen(
                            state = state,
                            onTogglePrivacy = vm::togglePrivacy,
                            onToggleCompact = vm::toggleCompactList,
                            onSelectTheme = vm::setTheme,
                            onAccountClick = vm::openAccountDetail,
                            onOpenAddAccount = vm::openAddAccount,
                            onOpenAddLedger = vm::openAddLedger,
                            onSwitchLedger = { id -> vm.selectActiveLedger(id, switchToLedgerTab = true) },
                            onOpenCategoryManager = { vm.openCategoryManager(fromAddTx = false) },
                            onOpenExportAll = vm::openExportAll,
                            onTriggerImport = {
                                importLauncher.launch(arrayOf("application/json", "text/plain", "*/*"))
                            },
                            onOpenResetDialog = vm::openResetDialog
                        )
                    }
                }
            }

            GanjieBottomBar(
                activeTab = state.tab,
                onSelectTab = vm::selectTab,
                onAddClick = { vm.openAddTx(null) }
            )
        }

        // Animated Modal Sheet Backdrop & Panel
        val currentSheet = state.activeSheet
        AnimatedVisibility(
            visible = currentSheet != null,
            enter = fadeIn(tween(170)),
            exit = fadeOut(tween(150))
        ) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .background(c.sheetBackdrop)
                    .clickable(
                        interactionSource = remember { MutableInteractionSource() },
                        indication = null,
                        onClick = vm::closeSheet
                    )
            )
        }

        val maxSheetHeight = (LocalConfiguration.current.screenHeightDp * 0.90f).dp
        AnimatedVisibility(
            visible = currentSheet != null,
            enter = slideInVertically(tween(220)) { it } + fadeIn(tween(160)),
            exit = slideOutVertically(tween(180)) { it } + fadeOut(tween(130)),
            modifier = Modifier.align(Alignment.BottomCenter)
        ) {
            Surface(
                modifier = Modifier
                    .fillMaxWidth()
                    .heightIn(max = maxSheetHeight)
                    .imePadding()
                    .shadow(18.dp, RoundedCornerShape(topStart = 26.dp, topEnd = 26.dp)),
                shape = RoundedCornerShape(topStart = 26.dp, topEnd = 26.dp),
                color = c.surface
            ) {
                Column(modifier = Modifier.navigationBarsPadding()) {
                    HorizontalDivider(thickness = 1.dp, color = c.border)
                    when (currentSheet) {
                        is ActiveSheet.LedgerPicker -> LedgerPickerSheetContent(
                            state = state,
                            onSelectLedger = { id -> vm.selectActiveLedger(id, switchToLedgerTab = false) },
                            onOpenAddLedger = vm::openAddLedger
                        )

                        is ActiveSheet.LedgerDatePicker -> LedgerDatePickerSheetContent(
                            state = state,
                            onClose = vm::closeSheet,
                            onJumpCurrentMonth = vm::jumpToCurrentMonth,
                            onShiftYear = vm::shiftLedgerPickerYear,
                            onSelectYearTab = vm::setLedgerPickerYear,
                            onPickWholeYear = vm::pickLedgerYear,
                            onPickMonth = vm::pickLedgerMonth
                        )

                        is ActiveSheet.AddTx -> QuickAddSheetContent(
                            state = state,
                            onClose = vm::closeSheet,
                            onTypeChange = vm::setAddTxType,
                            onCategoryClick = vm::setAddTxCategory,
                            onOpenCustomCategories = { vm.openCategoryManager(fromAddTx = true) },
                            onNoteChange = vm::setAddTxNote,
                            onSetPicker = vm::setAddTxPicker,
                            onShiftCalMonth = vm::shiftAddTxCalMonth,
                            onPickDate = vm::pickAddTxDate,
                            onPickAccount = vm::pickAddTxAccount,
                            onPickLedger = vm::pickAddTxLedger,
                            onOpenAddAccount = vm::openAddAccount,
                            onKeypadPress = vm::handleKeypad
                        )

                        is ActiveSheet.TxDetail -> {
                            val tx = state.transactions.firstOrNull { it.id == currentSheet.txId }
                            if (tx != null) {
                                TxDetailSheetContent(
                                    state = state,
                                    tx = tx,
                                    onClose = vm::closeSheet,
                                    onEdit = { vm.openAddTx(tx) },
                                    onDelete = { vm.deleteTransaction(tx) }
                                )
                            }
                        }

                        is ActiveSheet.RangePicker -> RangePickerSheetContent(
                            state = state,
                            onClose = vm::closeSheet,
                            onPreset = vm::updateRangeDraftPreset,
                            onStartChange = vm::updateRangeDraftStart,
                            onEndChange = vm::updateRangeDraftEnd,
                            onLedgerScope = vm::updateRangeDraftLedger,
                            onAccountScope = vm::updateRangeDraftAccount,
                            onApply = vm::applyRangeDraft
                        )

                        is ActiveSheet.AccountDetail -> AccountDetailSheetContent(
                            state = state,
                            accountId = currentSheet.accountId,
                            onClose = vm::closeSheet,
                            onToggleShare = { lid -> vm.toggleAccountLedgerShare(currentSheet.accountId, lid) },
                            onSummarizeAccount = { vm.summarizeByAccount(currentSheet.accountId) }
                        )

                        is ActiveSheet.AddAccount -> AddAccountSheetContent(
                            state = state,
                            onClose = vm::closeSheet,
                            onUpdate = vm::updateAddAccountForm,
                            onSave = vm::saveNewAccount
                        )

                        is ActiveSheet.AddLedger -> AddLedgerSheetContent(
                            state = state,
                            onClose = vm::closeSheet,
                            onUpdate = vm::updateAddLedgerForm,
                            onSave = vm::saveNewLedger
                        )

                        is ActiveSheet.Export -> {
                            val payload = remember(
                                state.exportDraft,
                                state.transactions,
                                state.accounts,
                                state.ledgers,
                                state.categories
                            ) { state.buildExportPayload() }

                            ExportSheetContent(
                                state = state,
                                payload = payload,
                                onClose = vm::closeSheet,
                                onUpdate = vm::updateExportDraft,
                                onCopy = { p ->
                                    if (p.summary.count == 0) {
                                        vm.showToast("当前范围内暂无可复制的账单")
                                    } else {
                                        copyText(
                                            p.content.removePrefix("\uFEFF"),
                                            "已复制 ${state.exportDraft.format.name} 内容（共 ${p.summary.count} 笔）"
                                        )
                                    }
                                },
                                onShare = { p ->
                                    if (p.summary.count == 0) {
                                        vm.showToast("当前范围内暂无可分享的账单")
                                    } else {
                                        shareText(p)
                                    }
                                },
                                onPrimaryExport = { p ->
                                    if (p.summary.count == 0) {
                                        vm.showToast("当前范围内暂无可导出的账单")
                                    } else if (state.exportDraft.format == ExportFormat.TEXT) {
                                        copyText(p.content, "已复制文本摘要（共 ${p.summary.count} 笔）")
                                        vm.closeSheet()
                                    } else {
                                        pendingExport = p
                                        if (state.exportDraft.format == ExportFormat.CSV) {
                                            csvLauncher.launch(p.filename)
                                        } else {
                                            jsonLauncher.launch(p.filename)
                                        }
                                    }
                                }
                            )
                        }

                        is ActiveSheet.CategoryManager -> CategoryManagerSheetContent(
                            state = state,
                            onClose = vm::closeSheet,
                            onUpdate = vm::updateCatManager,
                            onRemoveActive = vm::removeActiveCategory,
                            onSaveCustom = vm::saveCustomCategory,
                            onToggleLibrary = vm::toggleLibraryCategory
                        )

                        null -> {}
                    }
                }
            }
        }

        // Toast Overlay (with optional Undo action)
        GanjieToastOverlay(
            message = state.toast?.message,
            undoLabel = if (state.toast?.undoTx != null) "撤销" else null,
            onUndo = state.toast?.undoTx?.let { tx -> { vm.undoDelete(tx) } },
            modifier = Modifier
                .align(Alignment.BottomCenter)
                .navigationBarsPadding()
                .padding(bottom = 84.dp)
        )

        // Dialogs
        state.pendingImportBackup?.let { backup ->
            ImportBackupDialog(
                backup = backup,
                onDismiss = vm::cancelImportBackup,
                onMerge = { vm.confirmImportBackup(replaceAll = false) },
                onReplace = { vm.confirmImportBackup(replaceAll = true) }
            )
        }

        if (state.showResetDialog) {
            ResetDataDialog(
                onDismiss = vm::dismissResetDialog,
                onRestoreDemo = vm::resetToDemoData,
                onClearBlank = vm::clearAllToBlank
            )
        }
    }
}
