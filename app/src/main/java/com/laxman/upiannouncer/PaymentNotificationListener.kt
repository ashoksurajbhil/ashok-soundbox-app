package com.laxman.upiannouncer

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import java.util.concurrent.ConcurrentHashMap

/**
 * Listens to notifications from major Indian UPI payment apps and WhatsApp / WhatsApp Business.
 * Announces received payments in natural Hindi and optionally announces personal WhatsApp messages.
 */
class PaymentNotificationListener : NotificationListenerService() {

    private lateinit var preferences: AppPreferences

    // Short-term dedupe cache for WhatsApp message bursts (same sender+message within 5 seconds)
    private val recentWhatsAppCache = ConcurrentHashMap<String, Long>()

    override fun onCreate() {
        super.onCreate()
        preferences = AppPreferences(applicationContext)
        VoiceAnnouncer.warmUp(applicationContext)
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        isServiceConnected = true
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        isServiceConnected = false
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        val packageName = sbn.packageName ?: return
        if (packageName == applicationContext.packageName) return

        // Only process notifications from supported UPI apps or WhatsApp
        if (!PaymentParser.SUPPORTED_UPI_PACKAGES.containsKey(packageName)) return

        val notification = sbn.notification ?: return

        // Skip group summary & persistent ongoing notifications (e.g., active calls, media)
        val flags = notification.flags
        if ((flags and Notification.FLAG_GROUP_SUMMARY) != 0) return
        if ((flags and Notification.FLAG_ONGOING_EVENT) != 0) return

        val extras = notification.extras ?: return
        val title = extractCharSequence(extras.getCharSequence(Notification.EXTRA_TITLE))
        val bigText = extractCharSequence(extras.getCharSequence(Notification.EXTRA_BIG_TEXT))
        val text = extractCharSequence(extras.getCharSequence(Notification.EXTRA_TEXT))
        val subText = extractCharSequence(extras.getCharSequence(Notification.EXTRA_SUB_TEXT))

        val effectiveBody = when {
            bigText.isNotBlank() -> bigText
            text.isNotBlank() -> text
            else -> subText
        }
        if (title.isBlank() && effectiveBody.isBlank()) return

        // Step 1: Attempt to parse as a credited UPI payment
        val parsedPayment = PaymentParser.parseUpiNotification(
            packageName = packageName,
            title = title,
            body = effectiveBody
        )

        if (parsedPayment != null) {
            handleParsedPayment(parsedPayment, sbn.postTime)
            return
        }

        // Step 2: If WhatsApp / WhatsApp Business and NOT a payment, check WhatsApp Announcer toggle
        if (PaymentParser.WHATSAPP_PACKAGES.contains(packageName) &&
            preferences.whatsappAnnouncerEnabled
        ) {
            handleWhatsAppMessage(title = title, message = effectiveBody)
        }
    }

    private fun handleParsedPayment(payment: PaymentParser.ParsedPayment, postTime: Long) {
        val timestamp = if (postTime > 0L) postTime else System.currentTimeMillis()
        val savedRecord = PaymentHistoryManager.recordPaymentIfNotDuplicate(
            context = applicationContext,
            amount = payment.amount,
            sender = payment.sender,
            gateway = payment.gateway,
            sourceType = "UPI_NOTIFICATION",
            timestampMillis = timestamp
        ) ?: return // Suppressed by 45-second duplicate prevention window

        if (preferences.voicePaymentEnabled) {
            VoiceAnnouncer.announcePayment(
                context = applicationContext,
                gateway = savedRecord.gateway,
                sender = savedRecord.sender,
                amount = savedRecord.amount,
                timeHindi = savedRecord.timeHindi
            )
        }
    }

    private fun handleWhatsAppMessage(title: String, message: String) {
        if (PaymentParser.isWhatsAppSummaryOrCall(title, message)) return
        if (message.isBlank()) return

        // Clean sender name (strip unread count suffixes like "Rahul (2 messages)")
        val cleanSender = title
            .replace(Regex("""\s*\(\d+\s+messages?\)\s*$""", RegexOption.IGNORE_CASE), "")
            .trim()
            .ifBlank { "अज्ञात" }

        val dedupeKey = "${cleanSender.lowercase()}|${message.trim().lowercase()}"
        val now = System.currentTimeMillis()
        val lastSeen = recentWhatsAppCache[dedupeKey]
        if (lastSeen != null && (now - lastSeen) < WHATSAPP_DEDUPE_WINDOW_MS) {
            return
        }
        recentWhatsAppCache[dedupeKey] = now
        pruneWhatsAppCache(now)

        VoiceAnnouncer.announceWhatsAppMessage(
            context = applicationContext,
            sender = cleanSender,
            message = message
        )
    }

    private fun pruneWhatsAppCache(now: Long) {
        if (recentWhatsAppCache.size > 40) {
            recentWhatsAppCache.entries.removeIf { (now - it.value) > 30_000L }
        }
    }

    private fun extractCharSequence(value: CharSequence?): String {
        return value?.toString()?.trim().orEmpty()
    }

    companion object {
        private const val WHATSAPP_DEDUPE_WINDOW_MS = 5_000L

        @Volatile
        var isServiceConnected: Boolean = false
            private set
    }
}
