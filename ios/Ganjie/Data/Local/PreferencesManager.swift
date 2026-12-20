import Combine
import Foundation

struct UserPrefs: Equatable {
    var themeMode: AppThemeMode = .paper
    var hideAmounts: Bool = false
    var compactList: Bool = false
    var activeLedgerId: String = "all"
}

final class PreferencesManager {
    private let defaults: UserDefaults
    let state: CurrentValueSubject<UserPrefs, Never>

    private static let keyTheme = "theme_mode"
    private static let keyHideAmounts = "hide_amounts"
    private static let keyCompactList = "compact_list"
    private static let keyActiveLedger = "active_ledger_id"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let initial = UserPrefs(
            themeMode: AppThemeMode.fromId(defaults.string(forKey: Self.keyTheme)),
            hideAmounts: defaults.bool(forKey: Self.keyHideAmounts),
            compactList: defaults.bool(forKey: Self.keyCompactList),
            activeLedgerId: defaults.string(forKey: Self.keyActiveLedger) ?? "all"
        )
        self.state = CurrentValueSubject(initial)
    }

    func setTheme(_ mode: AppThemeMode) {
        defaults.set(mode.rawValue, forKey: Self.keyTheme)
        var next = state.value
        next.themeMode = mode
        state.send(next)
    }

    func setHideAmounts(_ hidden: Bool) {
        defaults.set(hidden, forKey: Self.keyHideAmounts)
        var next = state.value
        next.hideAmounts = hidden
        state.send(next)
    }

    func setCompactList(_ compact: Bool) {
        defaults.set(compact, forKey: Self.keyCompactList)
        var next = state.value
        next.compactList = compact
        state.send(next)
    }

    func setActiveLedgerId(_ ledgerId: String) {
        defaults.set(ledgerId, forKey: Self.keyActiveLedger)
        var next = state.value
        next.activeLedgerId = ledgerId
        state.send(next)
    }
}
