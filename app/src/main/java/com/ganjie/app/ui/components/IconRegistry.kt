package com.ganjie.app.ui.components

import androidx.annotation.DrawableRes
import com.ganjie.app.R

object IconRegistry {
    @DrawableRes
    fun categoryIcon(key: String): Int = when (key) {
        "food" -> R.drawable.ic_cat_food
        "coffee" -> R.drawable.ic_cat_coffee
        "transport" -> R.drawable.ic_cat_transport
        "home" -> R.drawable.ic_cat_home
        "shopping" -> R.drawable.ic_cat_shopping
        "daily" -> R.drawable.ic_cat_daily
        "travel" -> R.drawable.ic_cat_travel
        "health" -> R.drawable.ic_cat_health
        "snacks" -> R.drawable.ic_cat_snacks
        "groceries" -> R.drawable.ic_cat_groceries
        "utilities" -> R.drawable.ic_cat_utilities
        "phone" -> R.drawable.ic_cat_phone
        "fun" -> R.drawable.ic_cat_fun
        "study" -> R.drawable.ic_cat_study
        "beauty" -> R.drawable.ic_cat_beauty
        "sports" -> R.drawable.ic_cat_sports
        "social" -> R.drawable.ic_cat_social
        "pet" -> R.drawable.ic_cat_pet
        "digital" -> R.drawable.ic_cat_digital
        "takeout" -> R.drawable.ic_cat_takeout
        "sub" -> R.drawable.ic_cat_sub
        "repair" -> R.drawable.ic_cat_repair
        "reimburse" -> R.drawable.ic_cat_reimburse
        "refund" -> R.drawable.ic_cat_refund
        "salary" -> R.drawable.ic_cat_salary
        "side" -> R.drawable.ic_cat_side
        "invest" -> R.drawable.ic_cat_invest
        "gift" -> R.drawable.ic_cat_gift
        "card" -> R.drawable.ic_cat_card
        "wallet" -> R.drawable.ic_cat_wallet
        "book" -> R.drawable.ic_cat_book
        "link" -> R.drawable.ic_cat_link
        else -> R.drawable.ic_cat_other
    }
}
