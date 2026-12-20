package com.ganjie.app.data.local

import androidx.room.Entity
import androidx.room.ForeignKey
import androidx.room.Index
import androidx.room.PrimaryKey

@Entity(tableName = "ledgers")
data class LedgerEntity(
    @PrimaryKey val id: String,
    val name: String,
    val description: String,
    val icon: String,
    val colorKey: String,
    val sortOrder: Int
)

@Entity(tableName = "accounts")
data class AccountEntity(
    @PrimaryKey val id: String,
    val name: String,
    val subtitle: String,
    val type: String,
    val initialBalanceCents: Long,
    val sortOrder: Int
)

@Entity(
    tableName = "account_ledger_cross_ref",
    primaryKeys = ["accountId", "ledgerId"],
    foreignKeys = [
        ForeignKey(
            entity = AccountEntity::class,
            parentColumns = ["id"],
            childColumns = ["accountId"],
            onDelete = ForeignKey.CASCADE
        ),
        ForeignKey(
            entity = LedgerEntity::class,
            parentColumns = ["id"],
            childColumns = ["ledgerId"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [Index("ledgerId")]
)
data class AccountLedgerCrossRef(
    val accountId: String,
    val ledgerId: String
)

@Entity(
    tableName = "categories",
    primaryKeys = ["id", "type"]
)
data class CategoryEntity(
    val id: String,
    val type: String, // "expense" | "income"
    val name: String,
    val icon: String,
    val colorKey: String,
    val isCustom: Boolean,
    val isActive: Boolean,
    val sortOrder: Int
)

@Entity(
    tableName = "transactions",
    foreignKeys = [
        ForeignKey(
            entity = LedgerEntity::class,
            parentColumns = ["id"],
            childColumns = ["ledgerId"],
            onDelete = ForeignKey.CASCADE
        ),
        ForeignKey(
            entity = AccountEntity::class,
            parentColumns = ["id"],
            childColumns = ["accountId"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [
        Index("date"),
        Index("ledgerId"),
        Index("accountId")
    ]
)
data class TransactionEntity(
    @PrimaryKey val id: String,
    val ledgerId: String,
    val type: String, // "expense" | "income"
    val categoryId: String,
    val amountCents: Long,
    val note: String,
    val date: String,
    val time: String,
    val accountId: String,
    val createdAt: Long
)
