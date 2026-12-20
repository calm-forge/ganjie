package com.ganjie.app

import android.app.Application
import com.ganjie.app.data.local.GanjieDatabase
import com.ganjie.app.data.local.PreferencesManager
import com.ganjie.app.data.repository.GanjieRepository

class GanjieApplication : Application() {
    lateinit var repository: GanjieRepository
        private set

    override fun onCreate() {
        super.onCreate()
        val db = GanjieDatabase.getInstance(this)
        val prefs = PreferencesManager(this)
        repository = GanjieRepository(db.dao(), prefs)
    }
}
