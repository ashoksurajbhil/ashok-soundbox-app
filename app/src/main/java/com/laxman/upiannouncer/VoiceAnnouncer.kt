package com.laxman.upiannouncer

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.os.Bundle
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import java.util.ArrayDeque
import java.util.Locale
import java.util.UUID
import kotlin.math.ceil

/**
 * Thread-safe Hindi (hi-IN) & English (en-IN) Voice Announcer with automatic
 * STREAM_MUSIC 85% volume boost and guaranteed restoration on utterance completion.
 */
object VoiceAnnouncer {

    private const val SPEECH_RATE = 0.95f
    private const val VOLUME_BOOST_RATIO = 0.85f
    const val WELCOME_GREETING = "ASHOK SOUNDBOX में आपका स्वागत है। पेमेंट सर्विस चालू है।"

    private val lock = Any()
    private val pendingQueue = ArrayDeque<String>()

    @Volatile
    private var tts: TextToSpeech? = null

    @Volatile
    private var isInitialized = false

    @Volatile
    private var isInitializing = false

    private var appContext: Context? = null
    private var savedOriginalVolume: Int? = null
    private var activeUtterances = 0

    fun warmUp(context: Context) {
        ensureInitialized(context.applicationContext)
    }

    /**
     * Speaks the startup welcome greeting, safely queuing it if TextToSpeech onInit
     * has not completed yet so it plays immediately once initialization succeeds.
     */
    fun announceWelcome(context: Context? = null) {
        val resolvedContext = context?.applicationContext ?: appContext ?: return
        speak(resolvedContext, WELCOME_GREETING)
    }

    fun announcePayment(
        context: Context,
        gateway: String,
        sender: String,
        amount: Double,
        timeHindi: String
    ) {
        val cleanGateway = gateway.ifBlank { "UPI" }
        val cleanSender = sender.ifBlank { "ग्राहक" }
        val amountSpeech = HindiTimeFormatter.formatAmountForSpeech(amount)
        val announcement = "$cleanGateway से $cleanSender द्वारा $amountSpeech प्राप्त हुए, समय $timeHindi."
        speak(context, announcement)
    }

    fun announceWhatsAppMessage(context: Context, sender: String, message: String) {
        val cleanSender = sender.ifBlank { "अज्ञात" }
        val cleanMessage = sanitizeMessageForSpeech(message)
        if (cleanMessage.isBlank()) return
        val announcement = "$cleanSender का व्हाट्सएप संदेश आया है: $cleanMessage"
        speak(context, announcement)
    }

    fun announceNormalSms(context: Context, senderOrNumber: String, message: String) {
        val cleanSender = senderOrNumber.ifBlank { "अज्ञात नंबर" }
        val cleanMessage = sanitizeMessageForSpeech(message)
        if (cleanMessage.isBlank()) return
        val announcement = "$cleanSender का नया संदेश आया है: $cleanMessage"
        speak(context, announcement)
    }

    fun announceTestPayment(context: Context): PaymentRecord {
        val now = System.currentTimeMillis()
        val record = PaymentHistoryManager.recordPaymentIfNotDuplicate(
            context = context,
            amount = 500.0,
            sender = "राहुल शर्मा",
            gateway = "PhonePe",
            sourceType = "DEMO",
            timestampMillis = now,
            skipDuplicateCheck = true
        ) ?: PaymentRecord(
            amount = 500.0,
            sender = "राहुल शर्मा",
            gateway = "PhonePe",
            timeHindi = HindiTimeFormatter.formatSpokenHindi(now),
            timeDisplay = HindiTimeFormatter.formatDisplayTime(now),
            timestampMillis = now,
            dateKey = HindiTimeFormatter.formatDateKey(now),
            sourceType = "DEMO"
        )

        announcePayment(
            context = context,
            gateway = record.gateway,
            sender = record.sender,
            amount = record.amount,
            timeHindi = record.timeHindi
        )
        return record
    }

    fun speak(context: Context, text: String) {
        if (text.isBlank()) return
        val ctx = context.applicationContext
        synchronized(lock) {
            appContext = ctx
            if (isInitialized && tts != null) {
                enqueueUtteranceLocked(ctx, text)
            } else {
                pendingQueue.addLast(text)
                ensureInitializedLocked(ctx)
            }
        }
    }

    private fun ensureInitialized(context: Context) {
        synchronized(lock) {
            appContext = context
            ensureInitializedLocked(context)
        }
    }

    private fun ensureInitializedLocked(context: Context) {
        if (isInitialized || isInitializing) return
        isInitializing = true

        tts = TextToSpeech(context) { status ->
            synchronized(lock) {
                isInitializing = false
                if (status == TextToSpeech.SUCCESS) {
                    val engine = tts
                    if (engine != null) {
                        configureEngine(engine)
                        isInitialized = true
                        while (pendingQueue.isNotEmpty()) {
                            val nextText = pendingQueue.removeFirst()
                            enqueueUtteranceLocked(context, nextText)
                        }
                    }
                } else {
                    isInitialized = false
                    pendingQueue.clear()
                }
            }
        }
    }

    private fun configureEngine(engine: TextToSpeech) {
        val hindiLocale = Locale("hi", "IN")
        val hindiResult = engine.setLanguage(hindiLocale)
        if (hindiResult == TextToSpeech.LANG_MISSING_DATA ||
            hindiResult == TextToSpeech.LANG_NOT_SUPPORTED
        ) {
            val indianEnglish = Locale("en", "IN")
            val enInResult = engine.setLanguage(indianEnglish)
            if (enInResult == TextToSpeech.LANG_MISSING_DATA ||
                enInResult == TextToSpeech.LANG_NOT_SUPPORTED
            ) {
                engine.language = Locale.US
            }
        }

        engine.setSpeechRate(SPEECH_RATE)
        engine.setPitch(1.0f)

        val audioAttributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ASSISTANCE_ACCESSIBILITY)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()
        engine.setAudioAttributes(audioAttributes)

        engine.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(utteranceId: String?) {
                // Volume already boosted prior to speak() call
            }

            override fun onDone(utteranceId: String?) {
                onUtteranceFinished()
            }

            @Deprecated("Deprecated in Java")
            override fun onError(utteranceId: String?) {
                onUtteranceFinished()
            }

            override fun onError(utteranceId: String?, errorCode: Int) {
                onUtteranceFinished()
            }
        })
    }

    private fun enqueueUtteranceLocked(context: Context, text: String) {
        val engine = tts ?: return
        boostVolumeIfNeededLocked(context)
        activeUtterances += 1

        val utteranceId = "laxman_${UUID.randomUUID()}"
        val params = Bundle().apply {
            putInt(TextToSpeech.Engine.KEY_PARAM_STREAM, AudioManager.STREAM_MUSIC)
            putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1.0f)
        }
        val result = engine.speak(text, TextToSpeech.QUEUE_ADD, params, utteranceId)
        if (result == TextToSpeech.ERROR) {
            activeUtterances = (activeUtterances - 1).coerceAtLeast(0)
            if (activeUtterances == 0) {
                restoreVolumeIfNeededLocked(context)
            }
        }
    }

    private fun onUtteranceFinished() {
        synchronized(lock) {
            activeUtterances = (activeUtterances - 1).coerceAtLeast(0)
            if (activeUtterances == 0) {
                appContext?.let { restoreVolumeIfNeededLocked(it) }
            }
        }
    }

    private fun boostVolumeIfNeededLocked(context: Context) {
        val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        val maxVolume = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
        if (maxVolume <= 0) return

        val currentVolume = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
        val targetVolume = ceil(maxVolume * VOLUME_BOOST_RATIO).toInt().coerceIn(1, maxVolume)

        if (savedOriginalVolume == null && currentVolume < targetVolume) {
            savedOriginalVolume = currentVolume
            try {
                audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, targetVolume, 0)
            } catch (_: SecurityException) {
                savedOriginalVolume = null
            }
        }
    }

    private fun restoreVolumeIfNeededLocked(context: Context) {
        val original = savedOriginalVolume ?: return
        savedOriginalVolume = null
        val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        try {
            audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, original, 0)
        } catch (_: SecurityException) {
            // Device policy prevented stream adjustment; ignore gracefully
        }
    }

    private fun sanitizeMessageForSpeech(raw: String): String {
        val withoutUrls = raw.replace(Regex("https?://\\S+"), "लिंक")
        val normalized = withoutUrls.replace(Regex("\\s+"), " ").trim()
        return if (normalized.length > 220) {
            normalized.take(220)
        } else {
            normalized
        }
    }
}
