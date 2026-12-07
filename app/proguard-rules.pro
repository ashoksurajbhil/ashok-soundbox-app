# Keep ASHOK SOUNDBOX Activities, Services, BroadcastReceivers, Parsers, and Data Models
-keep class com.laxman.upiannouncer.SetupWizardActivity { *; }
-keep class com.laxman.upiannouncer.MainActivity { *; }
-keep class com.laxman.upiannouncer.PaymentNotificationListener { *; }
-keep class com.laxman.upiannouncer.SmsPaymentReceiver { *; }
-keep class com.laxman.upiannouncer.PaymentParser { *; }
-keep class com.laxman.upiannouncer.PaymentParser$* { *; }
-keep class com.laxman.upiannouncer.VoiceAnnouncer { *; }
-keep class com.laxman.upiannouncer.PaymentHistoryManager { *; }
-keep class com.laxman.upiannouncer.PaymentRecord { *; }
-keep class com.laxman.upiannouncer.AppPreferences { *; }
-keep class com.laxman.upiannouncer.HindiTimeFormatter { *; }
-keep class com.laxman.upiannouncer.PermissionHelper { *; }

# Keep Android Service, BroadcastReceiver, and TTS Listener callbacks
-keep public class * extends android.service.notification.NotificationListenerService
-keep public class * extends android.content.BroadcastReceiver
-keep class * extends android.speech.tts.UtteranceProgressListener { *; }

# Keep JSON serialization and Android ViewBinding classes
-keep class org.json.** { *; }
-keep class com.laxman.upiannouncer.databinding.** { *; }

# Preserve line numbers for clean crash stack traces
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile
