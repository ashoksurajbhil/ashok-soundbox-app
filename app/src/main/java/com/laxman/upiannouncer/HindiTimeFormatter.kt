package com.laxman.upiannouncer

import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/**
 * Formats timestamps into natural spoken Hindi ("11 बजकर 15 मिनट") and clean UI display strings.
 */
object HindiTimeFormatter {

    fun formatSpokenHindi(timestampMillis: Long = System.currentTimeMillis()): String {
        val calendar = Calendar.getInstance().apply {
            timeInMillis = timestampMillis
        }
        val hour12Raw = calendar.get(Calendar.HOUR)
        val hour12 = if (hour12Raw == 0) 12 else hour12Raw
        val minute = calendar.get(Calendar.MINUTE)

        return if (minute == 0) {
            "$hour12 बजे"
        } else {
            "$hour12 बजकर $minute मिनट"
        }
    }

    fun formatDisplayTime(timestampMillis: Long = System.currentTimeMillis()): String {
        val formatter = SimpleDateFormat("hh:mm a", Locale.ENGLISH)
        return formatter.format(Date(timestampMillis))
    }

    fun formatDateKey(timestampMillis: Long = System.currentTimeMillis()): String {
        val formatter = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        return formatter.format(Date(timestampMillis))
    }

    fun formatAmountForDisplay(amount: Double): String {
        return if (amount % 1.0 == 0.0) {
            String.format(Locale("en", "IN"), "₹%,.0f", amount)
        } else {
            String.format(Locale("en", "IN"), "₹%,.2f", amount)
        }
    }

    fun formatAmountForSpeech(amount: Double): String {
        val whole = amount.toLong()
        val paise = Math.round((amount - whole) * 100).toInt()
        return if (paise == 0) {
            "$whole रुपये"
        } else {
            "$whole रुपये $paise पैसे"
        }
    }
}
