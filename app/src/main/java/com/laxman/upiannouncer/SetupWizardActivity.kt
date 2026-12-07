package com.laxman.upiannouncer

import android.content.Intent
import android.os.Bundle
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.ContextCompat
import com.google.android.material.snackbar.Snackbar
import com.laxman.upiannouncer.databinding.ActivitySetupWizardBinding

/**
 * Launcher Activity for ASHOK SOUNDBOX guiding merchants through the 3 permissions needed
 * for reliable background UPI, Bank SMS, and WhatsApp voice announcements.
 * Skips directly to [MainActivity] once setup_completed is true and Notification Access is active.
 */
class SetupWizardActivity : AppCompatActivity() {

    private lateinit var binding: ActivitySetupWizardBinding
    private lateinit var preferences: AppPreferences

    private val runtimePermissionsLauncher = registerForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions()
    ) {
        refreshPermissionCards()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        title = getString(R.string.app_name)
        preferences = AppPreferences(this)

        val forceWizard = intent.getBooleanExtra(EXTRA_FORCE_WIZARD, false)
        if (!forceWizard &&
            preferences.setupCompleted &&
            PermissionHelper.isNotificationAccessGranted(this)
        ) {
            navigateToDashboard()
            return
        }

        binding = ActivitySetupWizardBinding.inflate(layoutInflater)
        setContentView(binding.root)

        VoiceAnnouncer.warmUp(this)
        bindActions()
        refreshPermissionCards()
    }

    override fun onResume() {
        super.onResume()
        if (::binding.isInitialized) {
            refreshPermissionCards()
        }
    }

    private fun bindActions() {
        binding.btnGrantNotification.setOnClickListener {
            PermissionHelper.openNotificationListenerSettings(this)
        }

        binding.btnGrantBattery.setOnClickListener {
            PermissionHelper.openBatteryOptimizationSettings(this)
        }

        binding.btnGrantSms.setOnClickListener {
            runtimePermissionsLauncher.launch(PermissionHelper.getRequiredRuntimePermissions())
        }

        binding.btnOpenAppInfo.setOnClickListener {
            PermissionHelper.openAppInfoSettings(this)
        }

        binding.btnContinueDashboard.setOnClickListener {
            if (!PermissionHelper.isNotificationAccessGranted(this)) {
                Snackbar.make(
                    binding.root,
                    getString(R.string.error_notification_access_required),
                    Snackbar.LENGTH_LONG
                ).setAction(getString(R.string.btn_grant_access)) {
                    PermissionHelper.openNotificationListenerSettings(this)
                }.show()
                return@setOnClickListener
            }

            preferences.setupCompleted = true
            navigateToDashboard()
        }
    }

    private fun refreshPermissionCards() {
        val notificationGranted = PermissionHelper.isNotificationAccessGranted(this)
        val batteryGranted = PermissionHelper.isBatteryOptimizationIgnored(this)
        val smsAndAlertsGranted = PermissionHelper.areCoreSmsAndAlertPermissionsGranted(this)
        val contactsGranted = PermissionHelper.isContactsPermissionGranted(this)

        // Card 1: Notification Access (Mandatory)
        if (notificationGranted) {
            binding.tvNotificationStatus.text = getString(R.string.status_granted)
            binding.tvNotificationStatus.setTextColor(ContextCompat.getColor(this, R.color.status_green))
            binding.cardNotificationAccess.strokeColor = ContextCompat.getColor(this, R.color.status_green_border)
            binding.btnGrantNotification.text = getString(R.string.btn_granted)
            binding.btnGrantNotification.isEnabled = false
        } else {
            binding.tvNotificationStatus.text = getString(R.string.status_pending)
            binding.tvNotificationStatus.setTextColor(ContextCompat.getColor(this, R.color.status_red))
            binding.cardNotificationAccess.strokeColor = ContextCompat.getColor(this, R.color.status_red_border)
            binding.btnGrantNotification.text = getString(R.string.btn_grant_access)
            binding.btnGrantNotification.isEnabled = true
        }

        // Card 2: Battery Optimization Unrestricted
        if (batteryGranted) {
            binding.tvBatteryStatus.text = getString(R.string.status_granted)
            binding.tvBatteryStatus.setTextColor(ContextCompat.getColor(this, R.color.status_green))
            binding.cardBatteryOptimization.strokeColor = ContextCompat.getColor(this, R.color.status_green_border)
            binding.btnGrantBattery.text = getString(R.string.btn_granted)
            binding.btnGrantBattery.isEnabled = false
        } else {
            binding.tvBatteryStatus.text = getString(R.string.status_optional_pending)
            binding.tvBatteryStatus.setTextColor(ContextCompat.getColor(this, R.color.tip_amber))
            binding.cardBatteryOptimization.strokeColor = ContextCompat.getColor(this, R.color.surface_border)
            binding.btnGrantBattery.text = getString(R.string.btn_grant_access)
            binding.btnGrantBattery.isEnabled = true
        }

        // Card 3: SMS & Alert Permissions (+ Optional Contacts)
        if (smsAndAlertsGranted) {
            val statusLabel = if (contactsGranted) {
                "✅ SMS, Alerts और Contacts चालू हैं"
            } else {
                "✅ SMS और Alerts चालू हैं (Contacts वैकल्पिक)"
            }
            binding.tvSmsStatus.text = statusLabel
            binding.tvSmsStatus.setTextColor(ContextCompat.getColor(this, R.color.status_green))
            binding.cardSmsPermissions.strokeColor = ContextCompat.getColor(this, R.color.status_green_border)
            binding.btnGrantSms.text = if (contactsGranted) {
                getString(R.string.btn_granted)
            } else {
                "Contacts जोड़ें"
            }
            binding.btnGrantSms.isEnabled = !contactsGranted
        } else {
            binding.tvSmsStatus.text = getString(R.string.status_optional_pending)
            binding.tvSmsStatus.setTextColor(ContextCompat.getColor(this, R.color.tip_amber))
            binding.cardSmsPermissions.strokeColor = ContextCompat.getColor(this, R.color.surface_border)
            binding.btnGrantSms.text = getString(R.string.btn_grant_access)
            binding.btnGrantSms.isEnabled = true
        }

        binding.btnContinueDashboard.alpha = if (notificationGranted) 1.0f else 0.72f
    }

    private fun navigateToDashboard() {
        val intent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
        }
        startActivity(intent)
        finish()
    }

    companion object {
        const val EXTRA_FORCE_WIZARD = "extra_force_wizard"
    }
}
