package com.laxman.upiannouncer

import android.Manifest
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.ContactsContract
import android.provider.Telephony
import androidx.core.content.ContextCompat

/**
 * High-priority SMS BroadcastReceiver (priority 999) supporting:
 * 1. Bank Payment SMS parsing (e.g., VM-SBIUPI, AX-HDFCBK) with 45-second duplicate prevention.
 * 2. Normal SMS Voice Announcer with OTP/promo/bank-alert filtering and ContactsContract lookup.
 */
class SmsPaymentReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return

        val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent)
        if (messages.isNullOrEmpty()) return

        // Reassemble multi-part SMS segments grouped by originating address
        val groupedBySender = LinkedHashMap<String, StringBuilder>()
        var latestTimestamp = System.currentTimeMillis()

        for (sms in messages) {
            val address = sms.displayOriginatingAddress?.trim().orEmpty()
            val bodyPart = sms.displayMessageBody.orEmpty()
            if (address.isNotBlank()) {
                groupedBySender.getOrPut(address) { StringBuilder() }.append(bodyPart)
            }
            if (sms.timestampMillis > 0L) {
                latestTimestamp = sms.timestampMillis
            }
        }

        val appContext = context.applicationContext
        val prefs = AppPreferences(appContext)

        for ((senderAddress, bodyBuilder) in groupedBySender) {
            val fullMessage = bodyBuilder.toString().trim()
            if (fullMessage.isBlank()) continue

            // Step 1: Try parsing as a Bank Payment SMS
            val parsedBankPayment = PaymentParser.parseBankPaymentSms(senderAddress, fullMessage)
            if (parsedBankPayment != null) {
                val savedRecord = PaymentHistoryManager.recordPaymentIfNotDuplicate(
                    context = appContext,
                    amount = parsedBankPayment.amount,
                    sender = parsedBankPayment.sender,
                    gateway = parsedBankPayment.gateway,
                    sourceType = "BANK_SMS",
                    timestampMillis = latestTimestamp
                )
                if (savedRecord != null && prefs.voicePaymentEnabled) {
                    VoiceAnnouncer.announcePayment(
                        context = appContext,
                        gateway = savedRecord.gateway,
                        sender = savedRecord.sender,
                        amount = savedRecord.amount,
                        timeHindi = savedRecord.timeHindi
                    )
                }
                continue
            }

            // Step 2: If not a Bank Payment SMS and Normal SMS Announcer toggle is ON
            if (prefs.normalSmsEnabled) {
                if (PaymentParser.isOtpOrSpamOrBankAlert(senderAddress, fullMessage)) {
                    continue
                }
                val resolvedSender = resolveContactNameOrFallback(appContext, senderAddress)
                VoiceAnnouncer.announceNormalSms(
                    context = appContext,
                    senderOrNumber = resolvedSender,
                    message = fullMessage
                )
            }
        }
    }

    private fun resolveContactNameOrFallback(context: Context, phoneNumber: String): String {
        val hasContactsPermission = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.READ_CONTACTS
        ) == PackageManager.PERMISSION_GRANTED

        if (!hasContactsPermission || phoneNumber.isBlank()) {
            return phoneNumber
        }

        val lookupUri = Uri.withAppendedPath(
            ContactsContract.PhoneLookup.CONTENT_FILTER_URI,
            Uri.encode(phoneNumber)
        )

        return try {
            context.contentResolver.query(
                lookupUri,
                arrayOf(ContactsContract.PhoneLookup.DISPLAY_NAME),
                null,
                null,
                null
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val nameIndex = cursor.getColumnIndex(ContactsContract.PhoneLookup.DISPLAY_NAME)
                    val displayName = if (nameIndex >= 0) cursor.getString(nameIndex) else null
                    displayName?.takeIf { it.isNotBlank() } ?: phoneNumber
                } else {
                    phoneNumber
                }
            } ?: phoneNumber
        } catch (_: Exception) {
            phoneNumber
        }
    }
}
