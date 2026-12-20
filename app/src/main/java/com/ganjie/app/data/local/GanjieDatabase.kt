package com.ganjie.app.data.local

import android.content.Context
import androidx.room.Database
import androidx.room.Room
import androidx.room.RoomDatabase

@Database(
    entities = [
        LedgerEntity::class,
        AccountEntity::class,
        AccountLedgerCrossRef::class,
        CategoryEntity::class,
        TransactionEntity::class
    ],
    version = 1,
    exportSchema = true
)
abstract class GanjieDatabase : RoomDatabase() {
    abstract fun dao(): GanjieDao

    companion object {
        @Volatile
        private var instance: GanjieDatabase? = null

        fun getInstance(context: Context): GanjieDatabase {
            return instance ?: synchronized(this) {
                instance ?: Room.databaseBuilder(
                    context.applicationContext,
                    GanjieDatabase::class.java,
                    "ganjie.db"
                )
                    .fallbackToDestructiveMigration()
                    .build()
                    .also { instance = it }
            }
        }
    }
}
