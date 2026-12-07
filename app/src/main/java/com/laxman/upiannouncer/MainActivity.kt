package com.laxman.upiannouncer

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Bundle
import android.view.View
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.ContextCompat
import androidx.recyclerview.widget.LinearLayoutManager
import com.google.android.material.dialog.MaterialAlertDialogBuilder
import com.laxman.upiannouncer.databinding.ActivityMainBinding

/**
 * Main Dashboard for ASHOK SOUNDBOX:
 * - Live green/red Notification Listener Service status indicator
 * - Today's Total Collection (आज की कुल कमाई)
 * - 3 independent Material 3 Switches (Payment Voice, Normal SMS, WhatsApp)
 * - Quick actions (Test ₹500 Demo, Notification Settings, Battery Settings)
 * - Scrollable recent payment history persisted via SharedPreferences JSON
 */
class MainActivity : AppCompatActivity() {

    private lateinit var binding: ActivityMainBinding
    private lateinit var preferences: AppPreferences
    private lateinit var historyAdapter: PaymentHistoryAdapter
    private val testAnnouncer = VoiceAnnouncer

    private val paymentUpdatedReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == PaymentHistoryManager.ACTION_PAYMENT_UPDATED) {
                refreshPaymentHistoryAndTotals()
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        title = getString(R.string.app_name)
        preferences = AppPreferences(this)

        binding = ActivityMainBinding.inflate(layoutInflater)
        setContentView(binding.root)

        testAnnouncer.warmUp(this)
        setupHistoryList()
        setupSwitches()
        setupButtons()
        refreshServiceStatus()
        refreshPaymentHistoryAndTotals()

        if (savedInstanceState == null && PaymentHistoryManager.isWelcomeGreetingEnabled(this)) {
            testAnnouncer.announceWelcome()
        }
    }

    override fun onStart() {
        super.onStart()
        val filter = IntentFilter(PaymentHistoryManager.ACTION_PAYMENT_UPDATED)
        ContextCompat.registerReceiver(
            this,
            paymentUpdatedReceiver,
            filter,
            ContextCompat.RECEIVER_NOT_EXPORTED
        )
    }

    override fun onStop() {
        super.onStop()
        try {
            unregisterReceiver(paymentUpdatedReceiver)
        } catch (_: IllegalArgumentException) {
            // Receiver was already unregistered
        }
    }

    override fun onResume() {
        super.onResume()
        refreshServiceStatus()
        refreshPaymentHistoryAndTotals()
    }

    private fun setupHistoryList() {
        historyAdapter = PaymentHistoryAdapter { record ->
            VoiceAnnouncer.announcePayment(
                context = this,
                gateway = record.gateway,
                sender = record.sender,
                amount = record.amount,
                timeHindi = record.timeHindi
            )
        }
        binding.rvPaymentHistory.layoutManager = LinearLayoutManager(this)
        binding.rvPaymentHistory.adapter = historyAdapter
    }

    private fun setupSwitches() {
        binding.switchPaymentVoice.isChecked = preferences.voicePaymentEnabled
        binding.switchNormalSms.isChecked = preferences.normalSmsEnabled
        binding.switchWhatsApp.isChecked = preferences.whatsappAnnouncerEnabled
        binding.switchWelcomeGreeting.isChecked = PaymentHistoryManager.isWelcomeGreetingEnabled(this)

        binding.switchPaymentVoice.setOnCheckedChangeListener { _, isChecked ->
            preferences.voicePaymentEnabled = isChecked
        }

        binding.switchNormalSms.setOnCheckedChangeListener { _, isChecked ->
            preferences.normalSmsEnabled = isChecked
        }

        binding.switchWhatsApp.setOnCheckedChangeListener { _, isChecked ->
            preferences.whatsappAnnouncerEnabled = isChecked
        }

        binding.switchWelcomeGreeting.setOnCheckedChangeListener { _, isChecked ->
            PaymentHistoryManager.setWelcomeGreetingEnabled(this, isChecked)
        }
    }

    private fun setupButtons() {
        binding.btnTestVoice.setOnClickListener {
            VoiceAnnouncer.announceTestPayment(this)
            refreshPaymentHistoryAndTotals()
        }

        binding.btnNotificationSettings.setOnClickListener {
            PermissionHelper.openNotificationListenerSettings(this)
        }

        binding.btnBatterySettings.setOnClickListener {
            PermissionHelper.openBatteryOptimizationSettings(this)
        }

        binding.cardServiceStatus.setOnClickListener {
            if (!PermissionHelper.isNotificationAccessGranted(this)) {
                PermissionHelper.openNotificationListenerSettings(this)
            }
        }

        binding.btnClearHistory.setOnClickListener {
            MaterialAlertDialogBuilder(this)
                .setTitle(R.string.clear_dialog_title)
                .setMessage(R.string.clear_dialog_message)
                .setNegativeButton(R.string.action_cancel, null)
                .setPositiveButton(R.string.action_clear) { _, _ ->
                    PaymentHistoryManager.clearHistory(this)
                    refreshPaymentHistoryAndTotals()
                }
                .show()
        }
    }

    private fun refreshServiceStatus() {
        val isGranted = PermissionHelper.isNotificationAccessGranted(this)
        if (isGranted) {
            binding.cardServiceStatus.setCardBackgroundColor(
                ContextCompat.getColor(this, R.color.status_green_bg)
            )
            binding.cardServiceStatus.strokeColor =
                ContextCompat.getColor(this, R.color.status_green_border)
            binding.viewStatusDot.setBackgroundResource(R.drawable.bg_status_dot_green)
            binding.tvServiceStatusTitle.text = getString(R.string.service_active_title)
            binding.tvServiceStatusTitle.setTextColor(
                ContextCompat.getColor(this, R.color.status_green)
            )
            binding.tvServiceStatusSub.text = getString(R.string.service_active_sub)
        } else {
            binding.cardServiceStatus.setCardBackgroundColor(
                ContextCompat.getColor(this, R.color.status_red_bg)
            )
            binding.cardServiceStatus.strokeColor =
                ContextCompat.getColor(this, R.color.status_red_border)
            binding.viewStatusDot.setBackgroundResource(R.drawable.bg_status_dot_red)
            binding.tvServiceStatusTitle.text = getString(R.string.service_inactive_title)
            binding.tvServiceStatusTitle.setTextColor(
                ContextCompat.getColor(this, R.color.status_red)
            )
            binding.tvServiceStatusSub.text = getString(R.string.service_inactive_sub)
        }
    }

    private fun refreshPaymentHistoryAndTotals() {
        val history = PaymentHistoryManager.getHistory(this)
        val todayTotal = PaymentHistoryManager.getTodayTotalCollection(this)
        val todayCount = PaymentHistoryManager.getTodayTransactionCount(this)

        binding.tvTodayTotal.text = HindiTimeFormatter.formatAmountForDisplay(todayTotal)
        binding.tvTodayCount.text = getString(R.string.today_tx_count_format, todayCount)

        if (history.isEmpty()) {
            binding.cardEmptyHistory.visibility = View.VISIBLE
            binding.rvPaymentHistory.visibility = View.GONE
            binding.btnClearHistory.visibility = View.INVISIBLE
        } else {
            binding.cardEmptyHistory.visibility = View.GONE
            binding.rvPaymentHistory.visibility = View.VISIBLE
            binding.btnClearHistory.visibility = View.VISIBLE
            historyAdapter.submitList(history)
        }
    }
}
