package com.laxman.upiannouncer

import org.json.JSONObject
import java.util.UUID

/**
 * Immutable payment transaction entry persisted in SharedPreferences JSON.
 */
data class PaymentRecord(
    val id: String = UUID.randomUUID().toString(),
    val amount: Double,
    val sender: String,
    val gateway: String,
    val timeHindi: String,
    val timeDisplay: String,
    val timestampMillis: Long,
    val dateKey: String,
    val sourceType: String
) {
    fun toJson(): JSONObject = JSONObject().apply {
        put("id", id)
        put("amount", amount)
        put("sender", sender)
        put("gateway", gateway)
        put("timeHindi", timeHindi)
        put("timeDisplay", timeDisplay)
        put("timestampMillis", timestampMillis)
        put("dateKey", dateKey)
        put("sourceType", sourceType)
    }

    companion object {
        fun fromJson(json: JSONObject): PaymentRecord {
            val ts = json.optLong("timestampMillis", System.currentTimeMillis())
            return PaymentRecord(
                id = json.optString("id", UUID.randomUUID().toString()),
                amount = json.optDouble("amount", 0.0),
                sender = json.optString("sender", "ग्राहक"),
                gateway = json.optString("gateway", "UPI"),
                timeHindi = json.optString("timeHindi", HindiTimeFormatter.formatSpokenHindi(ts)),
                timeDisplay = json.optString("timeDisplay", HindiTimeFormatter.formatDisplayTime(ts)),
                timestampMillis = ts,
                dateKey = json.optString("dateKey", HindiTimeFormatter.formatDateKey(ts)),
                sourceType = json.optString("sourceType", "UPI")
            )
        }
    }
}
