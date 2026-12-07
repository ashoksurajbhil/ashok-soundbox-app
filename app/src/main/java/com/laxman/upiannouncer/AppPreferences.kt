package com.laxman.upiannouncer

import android.content.Context
import android.content.SharedPreferences

/**
 * Centralized SharedPreferences store for ASHOK SOUNDBOX toggles and setup state.
 */
class AppPreferences(context: Context) {

    private val prefs: SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    var setupCompleted: Boolean
        get() = prefs.getBoolean(KEY_SETUP_COMPLETED, false)
        set(value) = prefs.edit().putBoolean(KEY_SETUP_COMPLETED, value).apply()

    var voicePaymentEnabled: Boolean
        get() = prefs.getBoolean(KEY_VOICE_PAYMENT_ENABLED, true)
        set(value) = prefs.edit().putBoolean(KEY_VOICE_PAYMENT_ENABLED, value).apply()

    var normalSmsEnabled: Boolean
        get() = prefs.getBoolean(KEY_NORMAL_SMS_ENABLED, false)
        set(value) = prefs.edit().putBoolean(KEY_NORMAL_SMS_ENABLED, value).apply()

    var whatsappAnnouncerEnabled: Boolean
        get() = prefs.getBoolean(KEY_WHATSAPP_ANNOUNCER_ENABLED, false)
        set(value) = prefs.edit().putBoolean(KEY_WHATSAPP_ANNOUNCER_ENABLED, value).apply()

    companion object {
        private const val PREFS_NAME = "laxman_soundbox_prefs"
        private const val KEY_SETUP_COMPLETED = "setup_completed"
        private const val KEY_VOICE_PAYMENT_ENABLED = "voice_payment_enabled"
        private const val KEY_NORMAL_SMS_ENABLED = "normal_sms_enabled"
        private const val KEY_WHATSAPP_ANNOUNCER_ENABLED = "whatsapp_announcer_enabled"
    }
}
