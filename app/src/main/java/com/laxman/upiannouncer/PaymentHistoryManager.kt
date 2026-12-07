package com.laxman.upiannouncer

import android.content.Context
import android.content.Intent
import org.json.JSONArray
import kotlin.math.roundToLong

/**
 * Persists recent payments as JSON in SharedPreferences, computes Today's Total Collection,
 * and enforces a 45-second duplicate prevention window across UPI notifications and Bank SMS.
 */
object PaymentHistoryManager {

    const val ACTION_PAYMENT_UPDATED = "com.laxman.upiannouncer.ACTION_PAYMENT_UPDATED"

    private const val PREFS_NAME = "laxman_payment_history"
    private const val KEY_HISTORY_JSON = "payment_history_json"
    private const val KEY_WELCOME_GREETING_ENABLED = "welcome_greeting_enabled"
    private const val MAX_RECORDS = 150
    private const val DUPLICATE_WINDOW_MS = 45_000L

    private val lock = Any()

    fun isWelcomeGreetingEnabled(context: Context): Boolean {
        val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return prefs.getBoolean(KEY_WELCOME_GREETING_ENABLED, true)
    }

    fun setWelcomeGreetingEnabled(context: Context, enabled: Boolean) {
        val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putBoolean(KEY_WELCOME_GREETING_ENABLED, enabled).apply()
    }

    /**
     * Records a new payment unless an identical amount was already recorded within the last 45 seconds.
     *
     * @param skipDuplicateCheck Set true for manual demo tests so repeated clicks always speak.
     * @return The saved [PaymentRecord] if accepted, or null if suppressed as a duplicate.
     */
    fun recordPaymentIfNotDuplicate(
        context: Context,
        amount: Double,
        sender: String,
        gateway: String,
        sourceType: String,
        timestampMillis: Long = System.currentTimeMillis(),
        skipDuplicateCheck: Boolean = false
    ): PaymentRecord? {
        synchronized(lock) {
            val history = loadHistoryLocked(context)

            if (!skipDuplicateCheck && isDuplicateWithinWindowLocked(history, amount, timestampMillis)) {
                return null
            }

            val record = PaymentRecord(
                amount = amount,
                sender = sender.ifBlank { "ग्राहक" },
                gateway = gateway.ifBlank { "UPI" },
                timeHindi = HindiTimeFormatter.formatSpokenHindi(timestampMillis),
                timeDisplay = HindiTimeFormatter.formatDisplayTime(timestampMillis),
                timestampMillis = timestampMillis,
                dateKey = HindiTimeFormatter.formatDateKey(timestampMillis),
                sourceType = sourceType
            )

            val updated = mutableListOf(record)
            updated.addAll(history)
            if (updated.size > MAX_RECORDS) {
                saveHistoryLocked(context, updated.subList(0, MAX_RECORDS))
            } else {
                saveHistoryLocked(context, updated)
            }

            notifyDashboard(context)
            return record
        }
    }

    fun isDuplicateWithinWindow(
        context: Context,
        amount: Double,
        nowMillis: Long = System.currentTimeMillis()
    ): Boolean {
        synchronized(lock) {
            val history = loadHistoryLocked(context)
            return isDuplicateWithinWindowLocked(history, amount, nowMillis)
        }
    }

    fun getHistory(context: Context): List<PaymentRecord> {
        synchronized(lock) {
            return loadHistoryLocked(context)
        }
    }

    fun getTodayTotalCollection(context: Context): Double {
        val todayKey = HindiTimeFormatter.formatDateKey()
        return getHistory(context)
            .asSequence()
            .filter { it.dateKey == todayKey }
            .sumOf { it.amount }
    }

    fun getTodayTransactionCount(context: Context): Int {
        val todayKey = HindiTimeFormatter.formatDateKey()
        return getHistory(context).count { it.dateKey == todayKey }
    }

    fun clearHistory(context: Context) {
        synchronized(lock) {
            val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit().remove(KEY_HISTORY_JSON).apply()
            notifyDashboard(context)
        }
    }

    private fun isDuplicateWithinWindowLocked(
        history: List<PaymentRecord>,
        amount: Double,
        nowMillis: Long
    ): Boolean {
        val targetPaise = (amount * 100.0).roundToLong()
        for (item in history) {
            val ageMs = nowMillis - item.timestampMillis
            if (ageMs < 0L) {
                continue
            }
            if (ageMs > DUPLICATE_WINDOW_MS) {
                break
            }
            val itemPaise = (item.amount * 100.0).roundToLong()
            if (itemPaise == targetPaise) {
                return true
            }
        }
        return false
    }

    private fun loadHistoryLocked(context: Context): List<PaymentRecord> {
        val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_HISTORY_JSON, null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            val result = ArrayList<PaymentRecord>(array.length())
            for (i in 0 until array.length()) {
                val obj = array.optJSONObject(i) ?: continue
                result.add(PaymentRecord.fromJson(obj))
            }
            result.sortByDescending { it.timestampMillis }
            result
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun saveHistoryLocked(context: Context, records: List<PaymentRecord>) {
        val array = JSONArray()
        for (record in records) {
            array.put(record.toJson())
        }
        val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putString(KEY_HISTORY_JSON, array.toString()).apply()
    }

    private fun notifyDashboard(context: Context) {
        val intent = Intent(ACTION_PAYMENT_UPDATED).apply {
            setPackage(context.packageName)
        }
        context.applicationContext.sendBroadcast(intent)
    }
}
