package com.ganjie.app.data.local

import android.content.Context
import com.ganjie.app.data.model.AppThemeMode
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

data class UserPrefs(
    val themeMode: AppThemeMode = AppThemeMode.PAPER,
    val hideAmounts: Boolean = false,
    val compactList: Boolean = false,
    val activeLedgerId: String = "all"
)

class PreferencesManager(context: Context) {
    private val prefs = context.getSharedPreferences("ganjie_prefs", Context.MODE_PRIVATE)

    private val _state = MutableStateFlow(load())
    val state: StateFlow<UserPrefs> = _state.asStateFlow()

    private fun load(): UserPrefs = UserPrefs(
        themeMode = AppThemeMode.fromId(prefs.getString(KEY_THEME, AppThemeMode.PAPER.id)),
        hideAmounts = prefs.getBoolean(KEY_HIDE_AMOUNTS, false),
        compactList = prefs.getBoolean(KEY_COMPACT_LIST, false),
        activeLedgerId = prefs.getString(KEY_ACTIVE_LEDGER, "all") ?: "all"
    )

    fun setTheme(mode: AppThemeMode) {
        prefs.edit().putString(KEY_THEME, mode.id).apply()
        _state.value = _state.value.copy(themeMode = mode)
    }

    fun setHideAmounts(hidden: Boolean) {
        prefs.edit().putBoolean(KEY_HIDE_AMOUNTS, hidden).apply()
        _state.value = _state.value.copy(hideAmounts = hidden)
    }

    fun setCompactList(compact: Boolean) {
        prefs.edit().putBoolean(KEY_COMPACT_LIST, compact).apply()
        _state.value = _state.value.copy(compactList = compact)
    }

    fun setActiveLedgerId(ledgerId: String) {
        prefs.edit().putString(KEY_ACTIVE_LEDGER, ledgerId).apply()
        _state.value = _state.value.copy(activeLedgerId = ledgerId)
    }

    companion object {
        private const val KEY_THEME = "theme_mode"
        private const val KEY_HIDE_AMOUNTS = "hide_amounts"
        private const val KEY_COMPACT_LIST = "compact_list"
        private const val KEY_ACTIVE_LEDGER = "active_ledger_id"
    }
}
