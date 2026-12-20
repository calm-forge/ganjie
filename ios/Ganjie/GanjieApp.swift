import SwiftUI
import UIKit
import UniformTypeIdentifiers

@main
struct GanjieApp: App {
    @StateObject private var store = GanjieStore.makeDefault()

    var body: some Scene {
        WindowGroup {
            GanjieAppRoot(store: store)
        }
    }
}

private struct ShareItemWrapper: Identifiable {
    let id = UUID()
    let subject: String
    let text: String
}

struct GanjieAppRoot: View {
    @ObservedObject var store: GanjieStore

    @State private var isExportingFile = false
    @State private var exportDocument = GanjieExportDocument()
    @State private var exportContentType: UTType = .commaSeparatedText
    @State private var exportDefaultFilename: String = ""
    @State private var pendingExportPayload: ExportPayload? = nil

    @State private var isImportingFile = false
    @State private var shareWrapper: ShareItemWrapper? = nil

    var body: some View {
        let state = store.state
        let palette = GanjieColors.palette(for: state.prefs.themeMode)

        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                palette.bg.ignoresSafeArea()

                // Main Content + Bottom Bar
                VStack(spacing: 0) {
                    ZStack {
                        switch state.tab {
                        case .ledger:
                            LedgerScreen(
                                state: state,
                                onOpenLedgerPicker: { store.openLedgerPicker() },
                                onOpenDatePicker: { store.openLedgerDatePicker() },
                                onTogglePrivacy: { store.togglePrivacy() },
                                onToggleSearch: { store.toggleSearch() },
                                onSearchQueryChange: { store.updateSearchQuery($0) },
                                onFilterTypeChange: { store.setLedgerFilterType($0) },
                                onPrevPeriod: { store.shiftLedgerPeriod(-1) },
                                onNextPeriod: { store.shiftLedgerPeriod(1) },
                                onTxClick: { store.openTxDetail($0) }
                            )
                            .transition(.opacity)

                        case .summary:
                            SummaryScreen(
                                state: state,
                                onOpenExport: { store.openExportFromSummary() },
                                onOpenRangePicker: { store.openRangePicker() },
                                onPresetClick: { store.applySummaryPreset($0) },
                                onTypeChange: { store.setSummaryType($0) },
                                onDimChange: { store.setSummaryDim($0) },
                                onSelectBreakdownKey: { store.toggleSummarySelectedKey($0) },
                                onSelectPoint: { store.selectSummaryPoint($0) },
                                onTxClick: { store.openTxDetail($0) }
                            )
                            .transition(.opacity)

                        case .accounts:
                            AccountsScreen(
                                state: state,
                                onTogglePrivacy: { store.togglePrivacy() },
                                onToggleCompact: { store.toggleCompactList() },
                                onSelectTheme: { store.setTheme($0) },
                                onAccountClick: { store.openAccountDetail($0) },
                                onOpenAddAccount: { store.openAddAccount() },
                                onOpenAddLedger: { store.openAddLedger() },
                                onSwitchLedger: { id in store.selectActiveLedger(id, switchToLedgerTab: true) },
                                onOpenCategoryManager: { store.openCategoryManager(fromAddTx: false) },
                                onOpenExportAll: { store.openExportAll() },
                                onTriggerImport: { isImportingFile = true },
                                onOpenResetDialog: { store.openResetDialog() }
                            )
                            .transition(.opacity)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .animation(.easeInOut(duration: 0.15), value: state.tab)

                    GanjieBottomBar(
                        activeTab: state.tab,
                        onSelectTab: { store.selectTab($0) },
                        onAddClick: { store.openAddTx(editingTx: nil) }
                    )
                }

                // Animated Modal Sheet Backdrop
                if state.activeSheet != nil {
                    palette.sheetBackdrop
                        .ignoresSafeArea()
                        .onTapGesture {
                            if case .addTx = state.activeSheet, state.addTxForm.pickerMode != nil {
                                store.setAddTxPicker(nil)
                            } else {
                                store.closeSheet()
                            }
                        }
                        .transition(.opacity)
                }

                // Animated Modal Sheet Panel
                if let currentSheet = state.activeSheet {
                    VStack(spacing: 0) {
                        GanjieDivider()
                        AdaptiveSheetScrollView(maxHeight: max(200, geo.size.height * 0.90 - 1)) {
                            sheetContent(for: currentSheet, state: state)
                        }
                        .id(sheetIdentity(currentSheet))
                    }
                    .frame(maxWidth: .infinity)
                    .background(
                        palette.surface
                            .clipShape(TopRoundedShape(radius: 26))
                            .ignoresSafeArea(edges: .bottom)
                    )
                    .clipShape(TopRoundedShape(radius: 26))
                    .shadow(color: Color.black.opacity(0.22), radius: 18, x: 0, y: -4)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(2)
                }

                // Dialogs
                if let backup = state.pendingImportBackup {
                    ImportBackupDialogOverlay(
                        backup: backup,
                        onDismiss: { store.cancelImportBackup() },
                        onMerge: { store.confirmImportBackup(replaceAll: false) },
                        onReplace: { store.confirmImportBackup(replaceAll: true) }
                    )
                    .transition(.opacity)
                    .zIndex(3)
                }

                if state.showResetDialog {
                    ResetDataDialogOverlay(
                        onDismiss: { store.dismissResetDialog() },
                        onRestoreDemo: { store.resetToDemoData() },
                        onClearBlank: { store.clearAllToBlank() }
                    )
                    .transition(.opacity)
                    .zIndex(3)
                }

                // Toast Overlay (Always on top, even over open sheets)
                GanjieToastOverlay(
                    message: state.toast?.message,
                    undoLabel: state.toast?.undoTx != nil ? "撤销" : nil,
                    onUndo: state.toast?.undoTx.map { tx in
                        { store.undoDelete(tx) }
                    }
                )
                .padding(.bottom, 84)
                .zIndex(4)
            }
            .animation(.easeOut(duration: 0.20), value: state.activeSheet)
            .animation(.easeInOut(duration: 0.18), value: state.toast)
            .animation(.easeInOut(duration: 0.16), value: state.pendingImportBackup != nil)
            .animation(.easeInOut(duration: 0.16), value: state.showResetDialog)
        }
        .environment(\.ganjieColors, palette)
        .preferredColorScheme(palette.isDark ? .dark : .light)
        .fileExporter(
            isPresented: $isExportingFile,
            document: exportDocument,
            contentType: exportContentType,
            defaultFilename: exportDefaultFilename
        ) { result in
            switch result {
            case .success:
                if let payload = pendingExportPayload {
                    store.closeSheet()
                    store.showToast("已导出 \(payload.filename)（\(payload.summary.count) 笔）")
                }
            case .failure(let error):
                store.showToast("导出失败：\(error.localizedDescription)")
            }
            pendingExportPayload = nil
        }
        .fileImporter(
            isPresented: $isImportingFile,
            allowedContentTypes: [.json, .plainText, .item],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                let accessed = url.startAccessingSecurityScopedResource()
                defer {
                    if accessed { url.stopAccessingSecurityScopedResource() }
                }
                do {
                    let raw = try String(contentsOf: url, encoding: .utf8)
                    store.onBackupFileRead(raw)
                } catch {
                    store.showToast("读取失败：\(error.localizedDescription)")
                }
            case .failure(let error):
                store.showToast("读取失败：\(error.localizedDescription)")
            }
        }
        .sheet(item: $shareWrapper) { wrapper in
            ActivityShareSheet(items: [wrapper.text], subject: wrapper.subject)
        }
    }

    @ViewBuilder
    private func sheetContent(for sheet: ActiveSheet, state: GanjieUiState) -> some View {
        switch sheet {
        case .ledgerPicker:
            LedgerPickerSheetContent(
                state: state,
                onSelectLedger: { id in store.selectActiveLedger(id, switchToLedgerTab: false) },
                onOpenAddLedger: { store.openAddLedger() }
            )

        case .ledgerDatePicker:
            LedgerDatePickerSheetContent(
                state: state,
                onClose: { store.closeSheet() },
                onJumpCurrentMonth: { store.jumpToCurrentMonth() },
                onShiftYear: { store.shiftLedgerPickerYear($0) },
                onSelectYearTab: { store.setLedgerPickerYear($0) },
                onPickWholeYear: { store.pickLedgerYear($0) },
                onPickMonth: { store.pickLedgerMonth($0) }
            )

        case .addTx:
            QuickAddSheetContent(
                state: state,
                onClose: { store.closeSheet() },
                onTypeChange: { store.setAddTxType($0) },
                onCategoryClick: { store.setAddTxCategory($0) },
                onOpenCustomCategories: { store.openCategoryManager(fromAddTx: true) },
                onNoteChange: { store.setAddTxNote($0) },
                onSetPicker: { store.setAddTxPicker($0) },
                onShiftCalMonth: { store.shiftAddTxCalMonth($0) },
                onPickDate: { store.pickAddTxDate($0) },
                onPickAccount: { store.pickAddTxAccount($0) },
                onPickLedger: { store.pickAddTxLedger($0) },
                onOpenAddAccount: { store.openAddAccount() },
                onKeypadPress: { store.handleKeypad($0) }
            )

        case .txDetail(let txId):
            if let tx = state.transactions.first(where: { $0.id == txId }) {
                TxDetailSheetContent(
                    state: state,
                    tx: tx,
                    onClose: { store.closeSheet() },
                    onEdit: { store.openAddTx(editingTx: tx) },
                    onDelete: { store.deleteTransaction(tx) }
                )
            }

        case .rangePicker:
            RangePickerSheetContent(
                state: state,
                onClose: { store.closeSheet() },
                onPreset: { store.updateRangeDraftPreset($0) },
                onStartChange: { store.updateRangeDraftStart($0) },
                onEndChange: { store.updateRangeDraftEnd($0) },
                onLedgerScope: { store.updateRangeDraftLedger($0) },
                onAccountScope: { store.updateRangeDraftAccount($0) },
                onApply: { store.applyRangeDraft() }
            )

        case .accountDetail(let accountId):
            AccountDetailSheetContent(
                state: state,
                accountId: accountId,
                onClose: { store.closeSheet() },
                onToggleShare: { lid in store.toggleAccountLedgerShare(accountId: accountId, ledgerId: lid) },
                onSummarizeAccount: { store.summarizeByAccount(accountId) }
            )

        case .addAccount:
            AddAccountSheetContent(
                state: state,
                onClose: { store.closeSheet() },
                onUpdate: { store.updateAddAccountForm($0) },
                onSave: { store.saveNewAccount() }
            )

        case .addLedger:
            AddLedgerSheetContent(
                state: state,
                onClose: { store.closeSheet() },
                onUpdate: { store.updateAddLedgerForm($0) },
                onSave: { store.saveNewLedger() }
            )

        case .export:
            let payload = state.buildExportPayload()
            ExportSheetContent(
                state: state,
                payload: payload,
                onClose: { store.closeSheet() },
                onUpdate: { store.updateExportDraft($0) },
                onCopy: { p in
                    if p.summary.count == 0 {
                        store.showToast("当前范围内暂无可复制的账单")
                    } else {
                        let plain = p.content.hasPrefix("\u{FEFF}") ? String(p.content.dropFirst()) : p.content
                        UIPasteboard.general.string = plain
                        store.showToast("已复制 \(state.exportDraft.format.uppercaseName) 内容（共 \(p.summary.count) 笔）")
                    }
                },
                onShare: { p in
                    if p.summary.count == 0 {
                        store.showToast("当前范围内暂无可分享的账单")
                    } else {
                        let plain = p.content.hasPrefix("\u{FEFF}") ? String(p.content.dropFirst()) : p.content
                        shareWrapper = ShareItemWrapper(subject: p.filename, text: plain)
                    }
                },
                onPrimaryExport: { p in
                    if p.summary.count == 0 {
                        store.showToast("当前范围内暂无可导出的账单")
                    } else if state.exportDraft.format == .text {
                        UIPasteboard.general.string = p.content
                        store.showToast("已复制文本摘要（共 \(p.summary.count) 笔）")
                        store.closeSheet()
                    } else {
                        pendingExportPayload = p
                        exportDocument = GanjieExportDocument(content: p.content)
                        exportContentType = state.exportDraft.format == .csv ? .commaSeparatedText : .json
                        exportDefaultFilename = p.filename
                        isExportingFile = true
                    }
                }
            )

        case .categoryManager:
            CategoryManagerSheetContent(
                state: state,
                onClose: { store.closeSheet() },
                onUpdate: { store.updateCatManager($0) },
                onRemoveActive: { store.removeActiveCategory($0) },
                onSaveCustom: { store.saveCustomCategory() },
                onToggleLibrary: { store.toggleLibraryCategory($0) }
            )
        }
    }

    private func sheetIdentity(_ sheet: ActiveSheet) -> String {
        switch sheet {
        case .ledgerPicker: return "ledgerPicker"
        case .ledgerDatePicker: return "ledgerDatePicker"
        case .addTx: return "addTx"
        case .txDetail(let id): return "txDetail:\(id)"
        case .rangePicker: return "rangePicker"
        case .accountDetail(let id): return "accountDetail:\(id)"
        case .addAccount: return "addAccount"
        case .addLedger: return "addLedger"
        case .export: return "export"
        case .categoryManager: return "categoryManager"
        }
    }
}
