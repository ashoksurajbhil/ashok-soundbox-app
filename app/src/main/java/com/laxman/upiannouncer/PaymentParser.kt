package com.laxman.upiannouncer

import java.util.Locale

/**
 * Multi-source parser for UPI app notifications, Bank payment SMS, WhatsApp messages,
 * and Normal SMS filtering (rejecting debits, OTPs, banking alerts, and promotional spam).
 */
object PaymentParser {

    data class ParsedPayment(
        val amount: Double,
        val sender: String,
        val gateway: String
    )

    val SUPPORTED_UPI_PACKAGES: Map<String, String> = mapOf(
        "com.google.android.apps.nbu.paisa.user" to "Google Pay",
        "com.phonepe.app" to "PhonePe",
        "com.phonepe.app.business" to "PhonePe",
        "net.one97.paytm" to "Paytm",
        "com.paytm.business" to "Paytm",
        "in.org.npci.upiapp" to "BHIM",
        "in.amazon.mShop.android.shopping" to "Amazon Pay",
        "com.whatsapp" to "WhatsApp Pay",
        "com.whatsapp.w4b" to "WhatsApp Pay"
    )

    val WHATSAPP_PACKAGES: Set<String> = setOf(
        "com.whatsapp",
        "com.whatsapp.w4b"
    )

    private val AMOUNT_REGEX = Regex(
        """(?i)(?:₹|rs\.?|inr)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)"""
    )

    private val AMOUNT_BEFORE_CURRENCY_REGEX = Regex(
        """(?i)\b([0-9][0-9,]*(?:\.[0-9]{1,2})?)\s*(?:rs\.?|inr|rupees?)\b"""
    )

    // Strict credit/received indicators
    private val CREDIT_KEYWORDS = listOf(
        "received",
        "credited",
        "paid you",
        "sent you",
        "deposited",
        "money received",
        "payment received",
        "has paid",
        "has sent",
        "received from",
        "credit alert",
        "प्राप्त हुए",
        "प्राप्त हुआ"
    )

    // Explicit debit / outgoing / non-credit indicators that must ALWAYS be excluded
    private val DEBIT_OR_NON_CREDIT_KEYWORDS = listOf(
        "debited",
        "you paid",
        "you sent",
        "paid to",
        "sent to",
        "transferred to",
        "withdrawn",
        "spent",
        "purchase",
        "autopay",
        "mandate",
        "collect request",
        "requested",
        "requesting",
        "has requested",
        "payment failed",
        "transaction failed",
        "declined",
        "pending",
        "otp",
        "one time password",
        "verification code",
        "cashback voucher",
        "scratch card",
        "offer",
        "win up to",
        "flat off",
        "bill due",
        "emi due"
    )

    // Transactional DLT SMS sender header pattern in India (e.g., VM-SBIUPI, AX-HDFCBK, AD-ICICIB-S)
    private val TRANSACTIONAL_HEADER_REGEX = Regex(
        """^[A-Z]{2}-[A-Z0-9]{4,9}(?:-[A-Z])?$"""
    )

    private val BANK_NAME_PATTERNS: List<Pair<Regex, String>> = listOf(
        Regex("(?i)\\b(sbi|sbiupi|state bank)\\b") to "SBI Bank",
        Regex("(?i)\\b(hdfc|hdfcbk|hdfcbank)\\b") to "HDFC Bank",
        Regex("(?i)\\b(icici|icicib)\\b") to "ICICI Bank",
        Regex("(?i)\\b(axis|axisbk)\\b") to "Axis Bank",
        Regex("(?i)\\b(kotak|kotakb)\\b") to "Kotak Bank",
        Regex("(?i)\\b(pnb|pnbsms|punjab national)\\b") to "PNB Bank",
        Regex("(?i)\\b(bob|bobtxn|bank of baroda)\\b") to "Bank of Baroda",
        Regex("(?i)\\b(canara|canbnk)\\b") to "Canara Bank",
        Regex("(?i)\\b(union bank|ubin|unionb)\\b") to "Union Bank",
        Regex("(?i)\\b(yes bank|yesbnk)\\b") to "Yes Bank",
        Regex("(?i)\\b(idfc|idfcfb)\\b") to "IDFC First Bank",
        Regex("(?i)\\b(indusind|indus)\\b") to "IndusInd Bank",
        Regex("(?i)\\b(federal|fedbnk)\\b") to "Federal Bank",
        Regex("(?i)\\b(paytmb|paytm payments bank)\\b") to "Paytm Payments Bank",
        Regex("(?i)\\b(airtel|airbnk)\\b") to "Airtel Payments Bank",
        Regex("(?i)\\b(jio|jiopay)\\b") to "Jio Payments Bank",
        Regex("(?i)\\b(boi|bkid|bank of india)\\b") to "Bank of India",
        Regex("(?i)\\b(iob|indian overseas)\\b") to "IOB Bank",
        Regex("(?i)\\b(indian bank|indbnk)\\b") to "Indian Bank"
    )

    private val WHATSAPP_IGNORED_PHRASES = listOf(
        "new messages",
        "messages from",
        "checking for new messages",
        "checking for messages",
        "incoming voice call",
        "incoming video call",
        "incoming group voice call",
        "incoming group video call",
        "ongoing voice call",
        "ongoing video call",
        "missed voice call",
        "missed video call",
        "missed call",
        "calling",
        "ringing",
        "whatsapp web",
        "linked device",
        "backing up messages",
        "backup in progress",
        "restoring messages",
        "sending media",
        "uploading",
        "new message from"
    )

    private val OTP_OR_SPAM_KEYWORDS = listOf(
        "otp",
        "one time password",
        "one-time password",
        "verification code",
        "do not share",
        "don't share",
        "secret code",
        "login code",
        "security code",
        "passcode",
        "cvv",
        "mpin",
        "upi pin",
        "a/c",
        "acct",
        "account",
        "credited",
        "debited",
        "avl bal",
        "available balance",
        "avail bal",
        "txn",
        "utr",
        "imps",
        "neft",
        "rtgs",
        "upi ref",
        "recharge",
        "data pack",
        "validity",
        "unsubscribe",
        "stop to opt out",
        "apply now",
        "pre-approved loan",
        "credit card offer",
        "limited time offer",
        "discount",
        "coupon code",
        "sale",
        "win ₹",
        "cashback",
        "kyc"
    )

    /**
     * Parses a received payment from a supported UPI app notification.
     */
    fun parseUpiNotification(
        packageName: String,
        title: String,
        body: String
    ): ParsedPayment? {
        val gateway = SUPPORTED_UPI_PACKAGES[packageName] ?: return null
        val combined = "$title $body".trim()
        if (combined.isBlank()) return null

        if (!isCreditedPaymentText(combined)) return null

        val amount = extractAmount(combined) ?: return null
        if (amount <= 0.0 || amount > 10_000_000.0) return null

        val sender = extractSenderFromNotification(title, body, gateway)
        return ParsedPayment(
            amount = amount,
            sender = sender,
            gateway = gateway
        )
    }

    /**
     * Returns true if the SMS sender header looks like an Indian transactional/bank sender ID.
     */
    fun isTransactionalBankSender(senderAddress: String): Boolean {
        val clean = senderAddress.trim().uppercase(Locale.ENGLISH)
        if (clean.isBlank()) return false
        if (TRANSACTIONAL_HEADER_REGEX.matches(clean)) return true
        // Alphanumeric sender IDs without leading + and mostly letters (e.g., SBIUPI, HDFCBK)
        val hasLetters = clean.any { it.isLetter() }
        val isShortCode = clean.length in 5..12 && !clean.startsWith("+")
        return hasLetters && isShortCode
    }

    /**
     * Parses a credited payment from a Bank SMS.
     */
    fun parseBankPaymentSms(senderAddress: String, messageBody: String): ParsedPayment? {
        if (messageBody.isBlank()) return null
        val normalizedBody = messageBody.trim()

        // Ensure it looks like a real bank/UPI credit SMS and not an OTP or debit alert
        val isBankHeader = isTransactionalBankSender(senderAddress)
        val hasBankingCue = Regex(
            "(?i)\\b(a/c|acct|account|upi|imps|neft|rtgs|credited|vpa|bank|ref\\s*no|utr)\\b"
        ).containsMatchIn(normalizedBody)

        if (!isBankHeader && !hasBankingCue) return null
        if (!isCreditedPaymentText(normalizedBody)) return null

        val amount = extractAmount(normalizedBody) ?: return null
        if (amount <= 0.0 || amount > 10_000_000.0) return null

        val bankGateway = detectBankName(senderAddress, normalizedBody)
        val senderName = extractSenderFromBankSms(normalizedBody)

        return ParsedPayment(
            amount = amount,
            sender = senderName,
            gateway = bankGateway
        )
    }

    /**
     * Checks if a WhatsApp notification is a summary, system notice, or voice/video call alert
     * that must be ignored by the WhatsApp Message Announcer.
     */
    fun isWhatsAppSummaryOrCall(title: String, body: String): Boolean {
        val combined = "$title $body".lowercase(Locale.ENGLISH).trim()
        if (combined.isBlank()) return true

        if (WHATSAPP_IGNORED_PHRASES.any { combined.contains(it) }) {
            return true
        }

        // Ignore summary titles like "WhatsApp", "WhatsApp Business", or "3 messages from 2 chats"
        val normalizedTitle = title.trim().lowercase(Locale.ENGLISH)
        if (normalizedTitle == "whatsapp" || normalizedTitle == "whatsapp business") {
            return true
        }

        if (Regex("\\b\\d+\\s+new\\s+messages?\\b").containsMatchIn(combined)) {
            return true
        }
        if (Regex("\\b\\d+\\s+messages?\\s+from\\s+\\d+\\s+chats?\\b").containsMatchIn(combined)) {
            return true
        }

        return false
    }

    /**
     * Checks if an incoming SMS is an OTP, banking alert, or promotional spam that
     * must be ignored by the Normal SMS Announcer.
     */
    fun isOtpOrSpamOrBankAlert(senderAddress: String, messageBody: String): Boolean {
        val lower = messageBody.lowercase(Locale.ENGLISH)
        if (lower.isBlank()) return true

        // Any alphanumeric / transactional DLT sender ID is automated (bank, promo, service)
        if (isTransactionalBankSender(senderAddress)) return true

        // Short numeric service codes (5-6 digits) are automated alerts/promos
        val digitsOnly = senderAddress.filter { it.isDigit() }
        if (digitsOnly.length in 3..6) return true

        if (OTP_OR_SPAM_KEYWORDS.any { lower.contains(it) }) return true

        // Standalone 4-to-8 digit code paired with code/pin/otp language
        val hasCodePattern = Regex("(?i)\\b(code|pin|otp|verify)\\b.{0,20}\\b\\d{4,8}\\b").containsMatchIn(messageBody)
        if (hasCodePattern) return true

        return false
    }

    fun extractAmount(text: String): Double? {
        val match = AMOUNT_REGEX.find(text) ?: AMOUNT_BEFORE_CURRENCY_REGEX.find(text) ?: return null
        val numeric = match.groupValues[1].replace(",", "")
        return numeric.toDoubleOrNull()
    }

    private fun isCreditedPaymentText(text: String): Boolean {
        val lower = text.lowercase(Locale.ENGLISH)

        // Reject any debit, outgoing payment, request, failure, or OTP immediately
        if (DEBIT_OR_NON_CREDIT_KEYWORDS.any { lower.contains(it) }) {
            return false
        }

        return CREDIT_KEYWORDS.any { lower.contains(it) }
    }

    private fun extractSenderFromNotification(title: String, body: String, gateway: String): String {
        val cleanTitle = title.trim()
        val cleanBody = body.trim()

        // Pattern 1: "<Name> paid you ₹500" / "<Name> sent you ₹500"
        Regex("""(?i)^([A-Za-z\u0900-\u097F][A-Za-z\u0900-\u097F.\s]{1,35}?)\s+(?:paid|sent|has paid|has sent)\s+you\b""")
            .find(cleanTitle)?.let { return sanitizePersonName(it.groupValues[1]) }

        Regex("""(?i)^([A-Za-z\u0900-\u097F][A-Za-z\u0900-\u097F.\s]{1,35}?)\s+(?:paid|sent|has paid|has sent)\s+you\b""")
            .find(cleanBody)?.let { return sanitizePersonName(it.groupValues[1]) }

        // Pattern 2: "Received ₹500 from <Name>" / "Money received from <Name>"
        Regex("""(?i)\bfrom\s+([A-Za-z\u0900-\u097F][A-Za-z\u0900-\u097F.\s]{1,35}?)(?:\s+(?:on|via|for|using|in|to|at|upi|ref|txnid)|[.,!]|$)""")
            .find(cleanBody)?.let { return sanitizePersonName(it.groupValues[1]) }

        Regex("""(?i)\bfrom\s+([A-Za-z\u0900-\u097F][A-Za-z\u0900-\u097F.\s]{1,35}?)(?:\s+(?:on|via|for|using|in|to|at|upi|ref)|[.,!]|$)""")
            .find(cleanTitle)?.let { return sanitizePersonName(it.groupValues[1]) }

        // Pattern 3: Title itself is the sender name (common in Google Pay & WhatsApp Pay)
        val lowerTitle = cleanTitle.lowercase(Locale.ENGLISH)
        val genericTitles = listOf(
            "payment received",
            "money received",
            "received",
            "credited",
            "upi",
            gateway.lowercase(Locale.ENGLISH),
            "phonepe business",
            "paytm for business"
        )
        if (cleanTitle.isNotBlank() &&
            !cleanTitle.contains("₹") &&
            !Regex("(?i)\\brs\\.?\\b|\\binr\\b").containsMatchIn(cleanTitle) &&
            genericTitles.none { lowerTitle.contains(it) }
        ) {
            return sanitizePersonName(cleanTitle)
        }

        return "ग्राहक"
    }

    private fun extractSenderFromBankSms(body: String): String {
        // Pattern 1: "by <Name>" or "from <Name>" or "by VPA name@upi"
        val patterns = listOf(
            Regex("""(?i)\b(?:from|by)\s+(?:vpa\s+)?([A-Za-z][A-Za-z.\s]{1,32}?)(?:\s+(?:on|via|ref|utr|upi|info|bal|avl|\()|[.,;]|$)"""),
            Regex("""(?i)\bcredited\s+by\s+([A-Za-z][A-Za-z.\s]{1,32}?)(?:\s+(?:on|via|ref|utr|upi|\()|[.,;]|$)"""),
            Regex("""(?i)\bupi/[^/]+/([A-Za-z][A-Za-z.\s]{1,30})(?:/|\s|$)"""),
            Regex("""(?i)\bvpa\s+([a-zA-Z0-9._-]+)@[a-zA-Z]+""")
        )

        for (pattern in patterns) {
            val match = pattern.find(body)
            if (match != null) {
                val raw = match.groupValues[1]
                    .replace(Regex("[._-]+"), " ")
                    .trim()
                val cleaned = sanitizePersonName(raw)
                if (cleaned.length >= 2 && !cleaned.equals("upi", ignoreCase = true) &&
                    !cleaned.equals("imps", ignoreCase = true) &&
                    !cleaned.equals("neft", ignoreCase = true)
                ) {
                    return cleaned
                }
            }
        }

        return "ग्राहक"
    }

    private fun detectBankName(senderAddress: String, body: String): String {
        val combined = "$senderAddress $body"
        for ((regex, bankName) in BANK_NAME_PATTERNS) {
            if (regex.containsMatchIn(combined)) {
                return bankName
            }
        }
        return "बैंक"
    }

    private fun sanitizePersonName(raw: String): String {
        val cleaned = raw
            .replace(Regex("""[^A-Za-z0-9\u0900-\u097F\s]"""), " ")
            .replace(Regex("""\s+"""), " ")
            .trim()
        return cleaned.ifBlank { "ग्राहक" }
    }
}
