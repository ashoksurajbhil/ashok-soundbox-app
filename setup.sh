#!/usr/bin/env bash
set -euo pipefail

echo "Generating crash-proof ASHOK SOUNDBOX (com.ashok.soundbox) Native Android Kotlin project..."

mkdir -p app/src/main/java/com/ashok/soundbox
mkdir -p app/src/main/res/drawable
mkdir -p app/src/main/res/layout
mkdir -p app/src/main/res/mipmap-anydpi-v26
mkdir -p app/src/main/res/values

# ------------------------------------------------------------------------------
# 1. settings.gradle.kts
# ------------------------------------------------------------------------------
cat << 'EOF' > settings.gradle.kts
pluginManagement {
    repositories {
        google {
            content {
                includeGroupByRegex("com\\.android.*")
                includeGroupByRegex("com\\.google.*")
                includeGroupByRegex("androidx.*")
            }
        }
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "AshokSoundbox"
include(":app")
EOF

# ------------------------------------------------------------------------------
# 2. build.gradle.kts (Root)
# ------------------------------------------------------------------------------
cat << 'EOF' > build.gradle.kts
plugins {
    id("com.android.application") version "8.5.2" apply false
    id("org.jetbrains.kotlin.android") version "2.0.21" apply false
}
EOF

# ------------------------------------------------------------------------------
# 3. gradle.properties
# ------------------------------------------------------------------------------
cat << 'EOF' > gradle.properties
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
org.gradle.parallel=true
org.gradle.caching=true
android.useAndroidX=true
android.enableJetifier=false
android.nonTransitiveRClass=true
kotlin.code.style=official
EOF

# ------------------------------------------------------------------------------
# 4. app/build.gradle.kts (R8 Minify & Resource Shrinking DISABLED to prevent crashes)
# ------------------------------------------------------------------------------
cat << 'EOF' > app/build.gradle.kts
import java.io.File
import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

val keystorePropertiesFile = rootProject.file("keystore.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) {
        FileInputStream(keystorePropertiesFile).use { load(it) }
    }
}

fun resolveSigningValue(
    gradlePropKey: String,
    envKey: String,
    filePropKey: String,
    defaultValue: String
): String {
    return project.findProperty(gradlePropKey)?.toString()?.takeIf { it.isNotBlank() }
        ?: System.getenv(envKey)?.takeIf { it.isNotBlank() }
        ?: keystoreProperties.getProperty(filePropKey)?.takeIf { it.isNotBlank() }
        ?: defaultValue
}

android {
    namespace = "com.ashok.soundbox"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.ashok.soundbox"
        minSdk = 29
        targetSdk = 35
        versionCode = 1
        versionName = "1.0.0"

        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
        vectorDrawables {
            useSupportLibrary = true
        }
    }

    signingConfigs {
        create("release") {
            val rawStorePath = resolveSigningValue(
                gradlePropKey = "android.injected.signing.store.file",
                envKey = "KEYSTORE_FILE",
                filePropKey = "storeFile",
                defaultValue = "app/release-key.jks"
            )
            val candidateFile = File(rawStorePath)
            val resolvedFile = if (candidateFile.isAbsolute) candidateFile else rootProject.file(rawStorePath)
            if (resolvedFile.exists()) {
                storeFile = resolvedFile
            }
            storePassword = resolveSigningValue(
                gradlePropKey = "android.injected.signing.store.password",
                envKey = "KEYSTORE_PASSWORD",
                filePropKey = "storePassword",
                defaultValue = "Ashok@1234"
            )
            keyAlias = resolveSigningValue(
                gradlePropKey = "android.injected.signing.key.alias",
                envKey = "KEY_ALIAS",
                filePropKey = "keyAlias",
                defaultValue = "ashok_key"
            )
            keyPassword = resolveSigningValue(
                gradlePropKey = "android.injected.signing.key.password",
                envKey = "KEY_PASSWORD",
                filePropKey = "keyPassword",
                defaultValue = "Ashok@1234"
            )
            enableV1Signing = true
            enableV2Signing = true
            enableV3Signing = true
        }
    }

    buildTypes {
        debug {
            isMinifyEnabled = false
            isShrinkResources = false
            applicationIdSuffix = ".debug"
            versionNameSuffix = "-debug"
        }
        release {
            // Keep R8 shrinking disabled so Activities, Services, Receivers, and TTS are never stripped
            isMinifyEnabled = false
            isShrinkResources = false
            signingConfig = signingConfigs.getByName("release")
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    buildFeatures {
        viewBinding = true
        buildConfig = true
    }

    packaging {
        resources {
            excludes += "/META-INF/{AL2.0,LGPL2.1}"
        }
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.13.1")
    implementation("androidx.appcompat:appcompat:1.7.0")
    implementation("com.google.android.material:material:1.12.0")
    implementation("androidx.constraintlayout:constraintlayout:2.1.4")
    implementation("androidx.recyclerview:recyclerview:1.3.2")
    implementation("androidx.activity:activity-ktx:1.9.2")
    implementation("androidx.cardview:cardview:1.0.0")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.8.6")
}
EOF

# ------------------------------------------------------------------------------
# 5. app/proguard-rules.pro
# ------------------------------------------------------------------------------
cat << 'EOF' > app/proguard-rules.pro
# Keep ASHOK SOUNDBOX Application, Activities, Services, Receivers, Parsers, and Models
-keep class com.ashok.soundbox.SoundboxApp { *; }
-keep class com.ashok.soundbox.CrashFallbackActivity { *; }
-keep class com.ashok.soundbox.SetupWizardActivity { *; }
-keep class com.ashok.soundbox.MainActivity { *; }
-keep class com.ashok.soundbox.PaymentNotificationListener { *; }
-keep class com.ashok.soundbox.SmsPaymentReceiver { *; }
-keep class com.ashok.soundbox.PaymentParser { *; }
-keep class com.ashok.soundbox.PaymentParser$* { *; }
-keep class com.ashok.soundbox.VoiceAnnouncer { *; }
-keep class com.ashok.soundbox.PaymentHistoryManager { *; }
-keep class com.ashok.soundbox.PaymentRecord { *; }
-keep class com.ashok.soundbox.AppPreferences { *; }
-keep class com.ashok.soundbox.HindiTimeFormatter { *; }
-keep class com.ashok.soundbox.PermissionHelper { *; }

# Keep Android Service, BroadcastReceiver, and TTS Listener callbacks
-keep public class * extends android.service.notification.NotificationListenerService
-keep public class * extends android.content.BroadcastReceiver
-keep class * extends android.speech.tts.UtteranceProgressListener { *; }

# Keep JSON serialization and Android ViewBinding classes
-keep class org.json.** { *; }
-keep class com.ashok.soundbox.databinding.** { *; }

# Preserve line numbers for clean crash diagnostics
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile
EOF

# ------------------------------------------------------------------------------
# 6. app/src/main/AndroidManifest.xml
# ------------------------------------------------------------------------------
cat << 'EOF' > app/src/main/AndroidManifest.xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools">

    <uses-feature
        android:name="android.hardware.telephony"
        android:required="false" />

    <!-- SMS & Contact Lookup Permissions -->
    <uses-permission android:name="android.permission.RECEIVE_SMS" />
    <uses-permission android:name="android.permission.READ_SMS" />
    <uses-permission android:name="android.permission.READ_CONTACTS" />

    <!-- Notification & Background Reliability Permissions -->
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS" />
    <uses-permission android:name="android.permission.WAKE_LOCK" />
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />

    <!-- Required on Android 11+ (API 30+) to bind to TextToSpeech engines -->
    <queries>
        <intent>
            <action android:name="android.intent.action.TTS_SERVICE" />
        </intent>
    </queries>

    <application
        android:name=".SoundboxApp"
        android:allowBackup="true"
        android:icon="@mipmap/ic_launcher"
        android:label="@string/app_name"
        android:roundIcon="@mipmap/ic_launcher_round"
        android:supportsRtl="true"
        android:theme="@style/Theme.AshokSoundbox"
        tools:targetApi="35">

        <!-- Launcher Activity: Step-by-Step Permission Setup Wizard (ASHOK SOUNDBOX) -->
        <activity
            android:name=".SetupWizardActivity"
            android:exported="true"
            android:label="@string/app_name"
            android:windowSoftInputMode="adjustResize">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <!-- Main Dashboard Activity (not directly exported) -->
        <activity
            android:name=".MainActivity"
            android:exported="false"
            android:label="@string/app_name" />

        <!-- Isolated Crash Fallback Screen (Zero XML / Material dependency) -->
        <activity
            android:name=".CrashFallbackActivity"
            android:exported="false"
            android:label="@string/app_name"
            android:process=":crash_ui"
            android:theme="@android:style/Theme.DeviceDefault.Light.NoActionBar" />

        <!-- Notification Listener Service for UPI Apps & WhatsApp -->
        <service
            android:name=".PaymentNotificationListener"
            android:exported="true"
            android:label="@string/app_name"
            android:permission="android.permission.BIND_NOTIFICATION_LISTENER_SERVICE">
            <intent-filter>
                <action android:name="android.service.notification.NotificationListenerService" />
            </intent-filter>
            <meta-data
                android:name="android.service.notification.default_filter_types"
                android:value="conversations|alerting|silent" />
        </service>

        <!-- High-Priority SMS Broadcast Receiver for Bank & Normal SMS -->
        <receiver
            android:name=".SmsPaymentReceiver"
            android:enabled="true"
            android:exported="true"
            android:permission="android.permission.BROADCAST_SMS">
            <intent-filter android:priority="999">
                <action android:name="android.provider.Telephony.SMS_RECEIVED" />
            </intent-filter>
        </receiver>

    </application>

</manifest>
EOF

# ------------------------------------------------------------------------------
# 7. Adaptive Vector Launcher Icon & Drawables
# ------------------------------------------------------------------------------
cat << 'EOF' > app/src/main/res/drawable/ic_soundbox_bg.xml
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">

    <!-- Deep Blue Background (#0D47A1) -->
    <path
        android:fillColor="#0D47A1"
        android:pathData="M0,0 L108,0 L108,108 L0,108 Z" />

    <!-- Subtle tonal depth layer -->
    <path
        android:fillColor="#1565C0"
        android:fillAlpha="0.30"
        android:pathData="M14,14 L94,14 L94,94 L14,94 Z" />
</vector>
EOF

cat << 'EOF' > app/src/main/res/drawable/ic_soundbox_fg.xml
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">

    <!-- Crisp White Speaker Cone centered inside the 66dp adaptive icon safe zone -->
    <path
        android:fillColor="#FFFFFF"
        android:pathData="M31,45.5 C31,43.84 32.34,42.5 34,42.5 L42.5,42.5 L55.4,31.4 C57.05,29.98 59.6,31.15 59.6,33.32 L59.6,74.68 C59.6,76.85 57.05,78.02 55.4,76.6 L42.5,65.5 L34,65.5 C32.34,65.5 31,64.16 31,62.5 Z" />

    <!-- Inner Soundwave Arc -->
    <path
        android:strokeColor="#FFFFFF"
        android:strokeWidth="4.2"
        android:strokeLineCap="round"
        android:fillColor="#00000000"
        android:pathData="M65.8,44.2 C69.2,47.0 71.2,50.3 71.2,54.0 C71.2,57.7 69.2,61.0 65.8,63.8" />

    <!-- Outer Soundwave Arc -->
    <path
        android:strokeColor="#FFFFFF"
        android:strokeWidth="4.2"
        android:strokeLineCap="round"
        android:fillColor="#00000000"
        android:pathData="M72.4,37.2 C77.6,41.6 80.6,47.4 80.6,54.0 C80.6,60.6 77.6,66.4 72.4,70.8" />
</vector>
EOF

cat << 'EOF' > app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_soundbox_bg" />
    <foreground android:drawable="@drawable/ic_soundbox_fg" />
    <monochrome android:drawable="@drawable/ic_soundbox_fg" />
</adaptive-icon>
EOF

cat << 'EOF' > app/src/main/res/mipmap-anydpi-v26/ic_launcher_round.xml
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_soundbox_bg" />
    <foreground android:drawable="@drawable/ic_soundbox_fg" />
    <monochrome android:drawable="@drawable/ic_soundbox_fg" />
</adaptive-icon>
EOF

cat << 'EOF' > app/src/main/res/drawable/bg_icon_rounded_blue.xml
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android"
    android:shape="rectangle">
    <solid android:color="@color/brand_blue" />
    <corners android:radius="14dp" />
</shape>
EOF

cat << 'EOF' > app/src/main/res/drawable/bg_status_dot_green.xml
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android"
    android:shape="oval">
    <solid android:color="@color/status_green" />
    <size android:width="12dp" android:height="12dp" />
</shape>
EOF

cat << 'EOF' > app/src/main/res/drawable/bg_status_dot_red.xml
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android"
    android:shape="oval">
    <solid android:color="@color/status_red" />
    <size android:width="12dp" android:height="12dp" />
</shape>
EOF

cat << 'EOF' > app/src/main/res/drawable/ic_notifications.xml
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
    <path
        android:fillColor="#0D47A1"
        android:pathData="M12,22c1.1,0 2,-0.9 2,-2h-4c0,1.1 0.89,2 2,2zM18,16v-5c0,-3.07 -1.64,-5.64 -4.5,-6.32V4c0,-0.83 -0.67,-1.5 -1.5,-1.5s-1.5,0.67 -1.5,1.5v0.68C7.63,5.36 6,7.92 6,11v5l-2,2v1h16v-1l-2,-2z" />
</vector>
EOF

cat << 'EOF' > app/src/main/res/drawable/ic_battery.xml
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
    <path
        android:fillColor="#0D47A1"
        android:pathData="M15.67,4H14V2h-4v2H8.33C7.6,4 7,4.6 7,5.33v15.33C7,21.4 7.6,22 8.33,22h7.33c0.74,0 1.34,-0.6 1.34,-1.33V5.33C17,4.6 16.4,4 15.67,4zM13,18h-2v-2h2v2zM13,14h-2V9h2v5z" />
</vector>
EOF

cat << 'EOF' > app/src/main/res/drawable/ic_sms.xml
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
    <path
        android:fillColor="#0D47A1"
        android:pathData="M20,2H4C2.9,2 2,2.9 2,4v18l4,-4h14c1.1,0 2,-0.9 2,-2V4C22,2.9 21.1,2 20,2zM9,11H7V9h2V11zM13,11h-2V9h2V11zM17,11h-2V9h2V11z" />
</vector>
EOF

cat << 'EOF' > app/src/main/res/drawable/ic_info.xml
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
    <path
        android:fillColor="#B45309"
        android:pathData="M12,2C6.48,2 2,6.48 2,12s4.48,10 10,10 10,-4.48 10,-10S17.52,2 12,2zM13,17h-2v-6h2v6zM13,9h-2V7h2v2z" />
</vector>
EOF

# ------------------------------------------------------------------------------
# 8. Values (colors.xml, strings.xml, themes.xml)
# ------------------------------------------------------------------------------
cat << 'EOF' > app/src/main/res/values/colors.xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="primary">#0D47A1</color>
    <color name="brand_blue">#0D47A1</color>
    <color name="brand_blue_dark">#08306B</color>
    <color name="brand_blue_light">#E8F0FE</color>
    <color name="brand_blue_mid">#1565C0</color>

    <color name="surface_bg">#F6F8FC</color>
    <color name="surface_card">#FFFFFF</color>
    <color name="surface_border">#E2E8F0</color>
    <color name="surface_divider">#EEF2F6</color>

    <color name="text_primary">#0F172A</color>
    <color name="text_secondary">#475569</color>
    <color name="text_muted">#64748B</color>

    <color name="status_green">#16A34A</color>
    <color name="status_green_bg">#ECFDF5</color>
    <color name="status_green_border">#BBF7D0</color>

    <color name="status_red">#DC2626</color>
    <color name="status_red_bg">#FEF2F2</color>
    <color name="status_red_border">#FECACA</color>

    <color name="tip_amber">#B45309</color>
    <color name="tip_amber_bg">#FFFBEB</color>
    <color name="tip_amber_border">#FDE68A</color>

    <color name="white">#FFFFFF</color>
    <color name="black">#000000</color>
</resources>
EOF

cat << 'EOF' > app/src/main/res/values/strings.xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">ASHOK SOUNDBOX</string>
    <string name="app_subtitle">UPI, Bank SMS और WhatsApp वॉइस अनाउंसर</string>

    <!-- Setup Wizard -->
    <string name="wizard_title">ASHOK SOUNDBOX सेटअप</string>
    <string name="wizard_subtitle">पेमेंट की आवाज़ तुरंत सुनने के लिए नीचे दी गई 3 अनुमतियाँ चालू करें</string>
    <string name="wizard_step1_title">1. Notification Access (अनिवार्य)</string>
    <string name="wizard_step1_desc">GPay, PhonePe, Paytm, BHIM, Amazon Pay और WhatsApp से पेमेंट पढ़ने के लिए ज़रूरी</string>
    <string name="wizard_step2_title">2. Battery Optimization Unrestricted</string>
    <string name="wizard_step2_desc">स्क्रीन लॉक होने पर भी वॉइस अनाउंसमेंट बिना रुके चलता रहे</string>
    <string name="wizard_step3_title">3. SMS और Alert Permissions</string>
    <string name="wizard_step3_desc">बैंक SMS, नॉर्मल SMS, नोटिफिकेशन और कॉन्टैक्ट नाम पढ़ने के लिए</string>

    <string name="status_granted">✅ अनुमति चालू है</string>
    <string name="status_pending">⚠️ अनुमति आवश्यक है</string>
    <string name="status_optional_pending">अनुमति दें (सुझावित)</string>
    <string name="btn_grant_access">अनुमति चालू करें</string>
    <string name="btn_granted">पूर्ण हुआ</string>
    <string name="btn_continue_dashboard">आगे बढ़ें (डैशबोर्ड खोलें)</string>
    <string name="btn_open_app_info">App Info खोलें</string>

    <string name="android13_tip_title">Android 13+ टिप: Allow Restricted Settings</string>
    <string name="android13_tip_body">अगर Notification या SMS अनुमति ग्रे (बंद) दिखाई दे, तो नीचे \"App Info खोलें\" पर टैप करें → ऊपर दाईं ओर 3 डॉट (⋮) मेनू दबाएं → \"Allow restricted settings\" चालू करें, फिर वापस आकर अनुमति दें।</string>
    <string name="error_notification_access_required">आगे बढ़ने के लिए Notification Access चालू करना अनिवार्य है।</string>

    <!-- Main Dashboard -->
    <string name="service_active_title">साउंडबॉक्स सेवा सक्रिय है</string>
    <string name="service_active_sub">Notification Listener जुड़ा हुआ है — पेमेंट सुनने के लिए तैयार</string>
    <string name="service_inactive_title">साउंडबॉक्स सेवा बंद है</string>
    <string name="service_inactive_sub">पेमेंट अनाउंसमेंट के लिए Notification Access चालू करें</string>

    <string name="today_collection_label">आज की कुल कमाई (Today\'s Collection)</string>
    <string name="today_tx_count_format">आज %1$d पेमेंट प्राप्त हुए</string>

    <string name="section_voice_controls">वॉइस अनाउंसमेंट सेटिंग्स</string>
    <string name="switch_payment_title">पेमेंट बोलकर सुनाएं</string>
    <string name="switch_payment_sub">UPI ऐप्स और बैंक SMS से आए पेमेंट की आवाज़</string>
    <string name="switch_welcome_title">ऐप खुलने पर वेलकम आवाज़ बोलें</string>
    <string name="switch_welcome_sub">डैशबोर्ड खुलते ही स्वागत संदेश सुनाएं</string>
    <string name="switch_sms_title">नॉर्मल SMS भी बोलकर सुनाएं</string>
    <string name="switch_sms_sub">OTP और बैंक स्पैम को छोड़कर पर्सनल SMS पढ़ें</string>
    <string name="switch_whatsapp_title">WhatsApp मैसेज भी बोलकर सुनाएं</string>
    <string name="switch_whatsapp_sub">पर्सनल व्हाट्सएप संदेश पढ़ें (कॉल/समरी अनदेखा करें)</string>

    <string name="btn_test_voice">🔊 टेस्ट आवाज़ चलाएं (₹500 Demo)</string>
    <string name="btn_notification_settings">Notification Access</string>
    <string name="btn_battery_settings">Battery Settings</string>
    <string name="btn_clear_history">साफ़ करें</string>

    <string name="section_recent_payments">हाल के पेमेंट (Recent Payments)</string>
    <string name="empty_history_title">अभी तक कोई पेमेंट दर्ज नहीं हुआ</string>
    <string name="empty_history_sub">जैसे ही कोई UPI पेमेंट या बैंक SMS आएगा, यहाँ दिखाई देगा। टेस्ट करने के लिए ऊपर Demo बटन दबाएं।</string>

    <string name="clear_dialog_title">पेमेंट इतिहास साफ़ करें?</string>
    <string name="clear_dialog_message">क्या आप सभी सहेजे गए पेमेंट रिकॉर्ड हटाना चाहते हैं?</string>
    <string name="action_clear">हाँ, हटाएं</string>
    <string name="action_cancel">रद्द करें</string>
</resources>
EOF

cat << 'EOF' > app/src/main/res/values/themes.xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="Theme.AshokSoundbox" parent="Theme.Material3.DayNight.NoActionBar">
        <item name="colorPrimary">@color/primary</item>
        <item name="colorOnPrimary">@color/white</item>
        <item name="colorPrimaryContainer">@color/brand_blue_light</item>
        <item name="colorOnPrimaryContainer">@color/brand_blue_dark</item>
        <item name="colorSecondary">@color/brand_blue_mid</item>
        <item name="colorOnSecondary">@color/white</item>
        <item name="android:colorBackground">@color/surface_bg</item>
        <item name="colorSurface">@color/surface_card</item>
        <item name="colorOnSurface">@color/text_primary</item>
        <item name="colorOutline">@color/surface_border</item>
        <item name="android:statusBarColor">@color/brand_blue</item>
        <item name="android:navigationBarColor">@color/surface_bg</item>
        <item name="android:windowLightStatusBar">false</item>
    </style>
</resources>
EOF

# ------------------------------------------------------------------------------
# 9. XML Layouts
# ------------------------------------------------------------------------------
cat << 'EOF' > app/src/main/res/layout/activity_setup_wizard.xml
<?xml version="1.0" encoding="utf-8"?>
<androidx.core.widget.NestedScrollView xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:background="@color/surface_bg"
    android:fillViewport="true">

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="vertical"
        android:padding="20dp">

        <!-- Brand Header -->
        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:gravity="center_vertical"
            android:orientation="horizontal"
            android:paddingTop="8dp"
            android:paddingBottom="16dp">

            <FrameLayout
                android:layout_width="56dp"
                android:layout_height="56dp"
                android:background="@drawable/bg_icon_rounded_blue">

                <ImageView
                    android:layout_width="match_parent"
                    android:layout_height="match_parent"
                    android:contentDescription="@string/app_name"
                    android:padding="4dp"
                    android:src="@drawable/ic_soundbox_fg" />
            </FrameLayout>

            <LinearLayout
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_marginStart="14dp"
                android:layout_weight="1"
                android:orientation="vertical">

                <TextView
                    android:layout_width="wrap_content"
                    android:layout_height="wrap_content"
                    android:text="@string/wizard_title"
                    android:textColor="@color/text_primary"
                    android:textSize="21sp"
                    android:textStyle="bold" />

                <TextView
                    android:layout_width="wrap_content"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="2dp"
                    android:text="@string/wizard_subtitle"
                    android:textColor="@color/text_secondary"
                    android:textSize="13sp" />
            </LinearLayout>
        </LinearLayout>

        <!-- Step 1: Notification Access (Mandatory) -->
        <com.google.android.material.card.MaterialCardView
            android:id="@+id/cardNotificationAccess"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="8dp"
            app:cardBackgroundColor="@color/surface_card"
            app:cardCornerRadius="16dp"
            app:cardElevation="0dp"
            app:strokeColor="@color/surface_border"
            app:strokeWidth="1dp">

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical"
                android:padding="16dp">

                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:gravity="center_vertical"
                    android:orientation="horizontal">

                    <ImageView
                        android:layout_width="24dp"
                        android:layout_height="24dp"
                        android:contentDescription="@string/wizard_step1_title"
                        android:src="@drawable/ic_notifications" />

                    <TextView
                        android:layout_width="0dp"
                        android:layout_height="wrap_content"
                        android:layout_marginStart="10dp"
                        android:layout_weight="1"
                        android:text="@string/wizard_step1_title"
                        android:textColor="@color/text_primary"
                        android:textSize="15sp"
                        android:textStyle="bold" />
                </LinearLayout>

                <TextView
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="6dp"
                    android:text="@string/wizard_step1_desc"
                    android:textColor="@color/text_secondary"
                    android:textSize="13sp" />

                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="12dp"
                    android:gravity="center_vertical"
                    android:orientation="horizontal">

                    <TextView
                        android:id="@+id/tvNotificationStatus"
                        android:layout_width="0dp"
                        android:layout_height="wrap_content"
                        android:layout_weight="1"
                        android:text="@string/status_pending"
                        android:textColor="@color/status_red"
                        android:textSize="13sp"
                        android:textStyle="bold" />

                    <com.google.android.material.button.MaterialButton
                        android:id="@+id/btnGrantNotification"
                        style="@style/Widget.Material3.Button.TonalButton"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="@string/btn_grant_access"
                        android:textAllCaps="false" />
                </LinearLayout>
            </LinearLayout>
        </com.google.android.material.card.MaterialCardView>

        <!-- Step 2: Battery Optimization Unrestricted -->
        <com.google.android.material.card.MaterialCardView
            android:id="@+id/cardBatteryOptimization"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="12dp"
            app:cardBackgroundColor="@color/surface_card"
            app:cardCornerRadius="16dp"
            app:cardElevation="0dp"
            app:strokeColor="@color/surface_border"
            app:strokeWidth="1dp">

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical"
                android:padding="16dp">

                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:gravity="center_vertical"
                    android:orientation="horizontal">

                    <ImageView
                        android:layout_width="24dp"
                        android:layout_height="24dp"
                        android:contentDescription="@string/wizard_step2_title"
                        android:src="@drawable/ic_battery" />

                    <TextView
                        android:layout_width="0dp"
                        android:layout_height="wrap_content"
                        android:layout_marginStart="10dp"
                        android:layout_weight="1"
                        android:text="@string/wizard_step2_title"
                        android:textColor="@color/text_primary"
                        android:textSize="15sp"
                        android:textStyle="bold" />
                </LinearLayout>

                <TextView
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="6dp"
                    android:text="@string/wizard_step2_desc"
                    android:textColor="@color/text_secondary"
                    android:textSize="13sp" />

                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="12dp"
                    android:gravity="center_vertical"
                    android:orientation="horizontal">

                    <TextView
                        android:id="@+id/tvBatteryStatus"
                        android:layout_width="0dp"
                        android:layout_height="wrap_content"
                        android:layout_weight="1"
                        android:text="@string/status_optional_pending"
                        android:textColor="@color/tip_amber"
                        android:textSize="13sp"
                        android:textStyle="bold" />

                    <com.google.android.material.button.MaterialButton
                        android:id="@+id/btnGrantBattery"
                        style="@style/Widget.Material3.Button.TonalButton"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="@string/btn_grant_access"
                        android:textAllCaps="false" />
                </LinearLayout>
            </LinearLayout>
        </com.google.android.material.card.MaterialCardView>

        <!-- Step 3: SMS & Alert Permissions -->
        <com.google.android.material.card.MaterialCardView
            android:id="@+id/cardSmsPermissions"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="12dp"
            app:cardBackgroundColor="@color/surface_card"
            app:cardCornerRadius="16dp"
            app:cardElevation="0dp"
            app:strokeColor="@color/surface_border"
            app:strokeWidth="1dp">

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical"
                android:padding="16dp">

                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:gravity="center_vertical"
                    android:orientation="horizontal">

                    <ImageView
                        android:layout_width="24dp"
                        android:layout_height="24dp"
                        android:contentDescription="@string/wizard_step3_title"
                        android:src="@drawable/ic_sms" />

                    <TextView
                        android:layout_width="0dp"
                        android:layout_height="wrap_content"
                        android:layout_marginStart="10dp"
                        android:layout_weight="1"
                        android:text="@string/wizard_step3_title"
                        android:textColor="@color/text_primary"
                        android:textSize="15sp"
                        android:textStyle="bold" />
                </LinearLayout>

                <TextView
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="6dp"
                    android:text="@string/wizard_step3_desc"
                    android:textColor="@color/text_secondary"
                    android:textSize="13sp" />

                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="12dp"
                    android:gravity="center_vertical"
                    android:orientation="horizontal">

                    <TextView
                        android:id="@+id/tvSmsStatus"
                        android:layout_width="0dp"
                        android:layout_height="wrap_content"
                        android:layout_weight="1"
                        android:text="@string/status_optional_pending"
                        android:textColor="@color/tip_amber"
                        android:textSize="13sp"
                        android:textStyle="bold" />

                    <com.google.android.material.button.MaterialButton
                        android:id="@+id/btnGrantSms"
                        style="@style/Widget.Material3.Button.TonalButton"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="@string/btn_grant_access"
                        android:textAllCaps="false" />
                </LinearLayout>
            </LinearLayout>
        </com.google.android.material.card.MaterialCardView>

        <!-- Android 13+ Tip Card: Allow Restricted Settings -->
        <com.google.android.material.card.MaterialCardView
            android:id="@+id/cardAndroid13Tip"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="14dp"
            app:cardBackgroundColor="@color/tip_amber_bg"
            app:cardCornerRadius="14dp"
            app:cardElevation="0dp"
            app:strokeColor="@color/tip_amber_border"
            app:strokeWidth="1dp">

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical"
                android:padding="14dp">

                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:gravity="center_vertical"
                    android:orientation="horizontal">

                    <ImageView
                        android:layout_width="20dp"
                        android:layout_height="20dp"
                        android:contentDescription="@string/android13_tip_title"
                        android:src="@drawable/ic_info" />

                    <TextView
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:layout_marginStart="8dp"
                        android:text="@string/android13_tip_title"
                        android:textColor="@color/tip_amber"
                        android:textSize="14sp"
                        android:textStyle="bold" />
                </LinearLayout>

                <TextView
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="6dp"
                    android:lineSpacingExtra="2dp"
                    android:text="@string/android13_tip_body"
                    android:textColor="@color/text_primary"
                    android:textSize="12.5sp" />

                <com.google.android.material.button.MaterialButton
                    android:id="@+id/btnOpenAppInfo"
                    style="@style/Widget.Material3.Button.OutlinedButton"
                    android:layout_width="wrap_content"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="10dp"
                    android:text="@string/btn_open_app_info"
                    android:textAllCaps="false"
                    android:textColor="@color/tip_amber"
                    app:strokeColor="@color/tip_amber" />
            </LinearLayout>
        </com.google.android.material.card.MaterialCardView>

        <!-- Primary CTA: आगे बढ़ें (डैशबोर्ड खोलें) -->
        <com.google.android.material.button.MaterialButton
            android:id="@+id/btnContinueDashboard"
            android:layout_width="match_parent"
            android:layout_height="56dp"
            android:layout_marginTop="20dp"
            android:layout_marginBottom="12dp"
            android:text="@string/btn_continue_dashboard"
            android:textAllCaps="false"
            android:textSize="16sp"
            android:textStyle="bold"
            app:backgroundTint="@color/brand_blue"
            app:cornerRadius="14dp" />

    </LinearLayout>
</androidx.core.widget.NestedScrollView>
EOF

cat << 'EOF' > app/src/main/res/layout/item_payment_history.xml
<?xml version="1.0" encoding="utf-8"?>
<com.google.android.material.card.MaterialCardView xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:layout_marginBottom="10dp"
    app:cardBackgroundColor="@color/surface_card"
    app:cardCornerRadius="14dp"
    app:cardElevation="0dp"
    app:strokeColor="@color/surface_border"
    app:strokeWidth="1dp">

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:gravity="center_vertical"
        android:orientation="horizontal"
        android:padding="14dp">

        <LinearLayout
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:orientation="vertical">

            <TextView
                android:id="@+id/tvSenderName"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:ellipsize="end"
                android:maxLines="1"
                android:textColor="@color/text_primary"
                android:textSize="15sp"
                android:textStyle="bold" />

            <TextView
                android:id="@+id/tvGatewayAndTime"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:layout_marginTop="3dp"
                android:ellipsize="end"
                android:maxLines="1"
                android:textColor="@color/text_muted"
                android:textSize="12.5sp" />
        </LinearLayout>

        <TextView
            android:id="@+id/tvAmount"
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:layout_marginStart="12dp"
            android:textColor="@color/status_green"
            android:textSize="17sp"
            android:textStyle="bold" />
    </LinearLayout>
</com.google.android.material.card.MaterialCardView>
EOF

cat << 'EOF' > app/src/main/res/layout/activity_main.xml
<?xml version="1.0" encoding="utf-8"?>
<androidx.core.widget.NestedScrollView xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:background="@color/surface_bg"
    android:fillViewport="true">

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="vertical"
        android:padding="18dp">

        <!-- App Header -->
        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:gravity="center_vertical"
            android:orientation="horizontal"
            android:paddingBottom="14dp">

            <FrameLayout
                android:layout_width="46dp"
                android:layout_height="46dp"
                android:background="@drawable/bg_icon_rounded_blue">

                <ImageView
                    android:layout_width="match_parent"
                    android:layout_height="match_parent"
                    android:contentDescription="@string/app_name"
                    android:padding="4dp"
                    android:src="@drawable/ic_soundbox_fg" />
            </FrameLayout>

            <LinearLayout
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_marginStart="12dp"
                android:layout_weight="1"
                android:orientation="vertical">

                <TextView
                    android:layout_width="wrap_content"
                    android:layout_height="wrap_content"
                    android:text="@string/app_name"
                    android:textColor="@color/text_primary"
                    android:textSize="20sp"
                    android:textStyle="bold" />

                <TextView
                    android:layout_width="wrap_content"
                    android:layout_height="wrap_content"
                    android:text="@string/app_subtitle"
                    android:textColor="@color/text_secondary"
                    android:textSize="12sp" />
            </LinearLayout>
        </LinearLayout>

        <!-- Live Notification Listener Status Card -->
        <com.google.android.material.card.MaterialCardView
            android:id="@+id/cardServiceStatus"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            app:cardBackgroundColor="@color/status_green_bg"
            app:cardCornerRadius="14dp"
            app:cardElevation="0dp"
            app:strokeColor="@color/status_green_border"
            app:strokeWidth="1dp">

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:gravity="center_vertical"
                android:orientation="horizontal"
                android:padding="14dp">

                <View
                    android:id="@+id/viewStatusDot"
                    android:layout_width="12dp"
                    android:layout_height="12dp"
                    android:background="@drawable/bg_status_dot_green" />

                <LinearLayout
                    android:layout_width="0dp"
                    android:layout_height="wrap_content"
                    android:layout_marginStart="12dp"
                    android:layout_weight="1"
                    android:orientation="vertical">

                    <TextView
                        android:id="@+id/tvServiceStatusTitle"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="@string/service_active_title"
                        android:textColor="@color/status_green"
                        android:textSize="14.5sp"
                        android:textStyle="bold" />

                    <TextView
                        android:id="@+id/tvServiceStatusSub"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:layout_marginTop="2dp"
                        android:text="@string/service_active_sub"
                        android:textColor="@color/text_secondary"
                        android:textSize="12sp" />
                </LinearLayout>
            </LinearLayout>
        </com.google.android.material.card.MaterialCardView>

        <!-- Highlighted Card: Today's Total Collection -->
        <com.google.android.material.card.MaterialCardView
            android:id="@+id/cardTodayCollection"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="14dp"
            app:cardBackgroundColor="@color/brand_blue"
            app:cardCornerRadius="18dp"
            app:cardElevation="0dp">

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical"
                android:padding="20dp">

                <TextView
                    android:layout_width="wrap_content"
                    android:layout_height="wrap_content"
                    android:alpha="0.88"
                    android:text="@string/today_collection_label"
                    android:textColor="@color/white"
                    android:textSize="13sp" />

                <TextView
                    android:id="@+id/tvTodayTotal"
                    android:layout_width="wrap_content"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="6dp"
                    android:text="₹0"
                    android:textColor="@color/white"
                    android:textSize="34sp"
                    android:textStyle="bold" />

                <TextView
                    android:id="@+id/tvTodayCount"
                    android:layout_width="wrap_content"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="4dp"
                    android:alpha="0.85"
                    android:textColor="@color/white"
                    android:textSize="12.5sp" />
            </LinearLayout>
        </com.google.android.material.card.MaterialCardView>

        <!-- Test Voice Demo Button -->
        <com.google.android.material.button.MaterialButton
            android:id="@+id/btnTestVoice"
            android:layout_width="match_parent"
            android:layout_height="54dp"
            android:layout_marginTop="14dp"
            android:text="@string/btn_test_voice"
            android:textAllCaps="false"
            android:textSize="15sp"
            android:textStyle="bold"
            app:backgroundTint="@color/brand_blue_mid"
            app:cornerRadius="14dp" />

        <!-- 4 Independent Material 3 Switches -->
        <TextView
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:layout_marginTop="20dp"
            android:layout_marginBottom="8dp"
            android:text="@string/section_voice_controls"
            android:textColor="@color/text_primary"
            android:textSize="15sp"
            android:textStyle="bold" />

        <com.google.android.material.card.MaterialCardView
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            app:cardBackgroundColor="@color/surface_card"
            app:cardCornerRadius="16dp"
            app:cardElevation="0dp"
            app:strokeColor="@color/surface_border"
            app:strokeWidth="1dp">

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical"
                android:paddingHorizontal="16dp"
                android:paddingVertical="6dp">

                <!-- Switch 1: Voice Payment Alerts (Default ON) -->
                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:gravity="center_vertical"
                    android:orientation="horizontal"
                    android:paddingVertical="12dp">

                    <LinearLayout
                        android:layout_width="0dp"
                        android:layout_height="wrap_content"
                        android:layout_marginEnd="12dp"
                        android:layout_weight="1"
                        android:orientation="vertical">

                        <TextView
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:text="@string/switch_payment_title"
                            android:textColor="@color/text_primary"
                            android:textSize="14.5sp"
                            android:textStyle="bold" />

                        <TextView
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:layout_marginTop="2dp"
                            android:text="@string/switch_payment_sub"
                            android:textColor="@color/text_muted"
                            android:textSize="12sp" />
                    </LinearLayout>

                    <com.google.android.material.materialswitch.MaterialSwitch
                        android:id="@+id/switchPaymentVoice"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:checked="true" />
                </LinearLayout>

                <View
                    android:layout_width="match_parent"
                    android:layout_height="1dp"
                    android:background="@color/surface_divider" />

                <!-- Switch 2: Startup Welcome Greeting (Default ON) -->
                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:gravity="center_vertical"
                    android:orientation="horizontal"
                    android:paddingVertical="12dp">

                    <LinearLayout
                        android:layout_width="0dp"
                        android:layout_height="wrap_content"
                        android:layout_marginEnd="12dp"
                        android:layout_weight="1"
                        android:orientation="vertical">

                        <TextView
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:text="@string/switch_welcome_title"
                            android:textColor="@color/text_primary"
                            android:textSize="14.5sp"
                            android:textStyle="bold" />

                        <TextView
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:layout_marginTop="2dp"
                            android:text="@string/switch_welcome_sub"
                            android:textColor="@color/text_muted"
                            android:textSize="12sp" />
                    </LinearLayout>

                    <com.google.android.material.materialswitch.MaterialSwitch
                        android:id="@+id/switchWelcomeGreeting"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:checked="true" />
                </LinearLayout>

                <View
                    android:layout_width="match_parent"
                    android:layout_height="1dp"
                    android:background="@color/surface_divider" />

                <!-- Switch 3: Normal SMS Announcer (Default OFF) -->
                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:gravity="center_vertical"
                    android:orientation="horizontal"
                    android:paddingVertical="12dp">

                    <LinearLayout
                        android:layout_width="0dp"
                        android:layout_height="wrap_content"
                        android:layout_marginEnd="12dp"
                        android:layout_weight="1"
                        android:orientation="vertical">

                        <TextView
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:text="@string/switch_sms_title"
                            android:textColor="@color/text_primary"
                            android:textSize="14.5sp"
                            android:textStyle="bold" />

                        <TextView
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:layout_marginTop="2dp"
                            android:text="@string/switch_sms_sub"
                            android:textColor="@color/text_muted"
                            android:textSize="12sp" />
                    </LinearLayout>

                    <com.google.android.material.materialswitch.MaterialSwitch
                        android:id="@+id/switchNormalSms"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:checked="false" />
                </LinearLayout>

                <View
                    android:layout_width="match_parent"
                    android:layout_height="1dp"
                    android:background="@color/surface_divider" />

                <!-- Switch 4: WhatsApp Message Announcer (Default OFF) -->
                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:gravity="center_vertical"
                    android:orientation="horizontal"
                    android:paddingVertical="12dp">

                    <LinearLayout
                        android:layout_width="0dp"
                        android:layout_height="wrap_content"
                        android:layout_marginEnd="12dp"
                        android:layout_weight="1"
                        android:orientation="vertical">

                        <TextView
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:text="@string/switch_whatsapp_title"
                            android:textColor="@color/text_primary"
                            android:textSize="14.5sp"
                            android:textStyle="bold" />

                        <TextView
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:layout_marginTop="2dp"
                            android:text="@string/switch_whatsapp_sub"
                            android:textColor="@color/text_muted"
                            android:textSize="12sp" />
                    </LinearLayout>

                    <com.google.android.material.materialswitch.MaterialSwitch
                        android:id="@+id/switchWhatsApp"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:checked="false" />
                </LinearLayout>
            </LinearLayout>
        </com.google.android.material.card.MaterialCardView>

        <!-- Quick Action Buttons: Notification Access & Battery Unrestricted -->
        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="14dp"
            android:orientation="horizontal">

            <com.google.android.material.button.MaterialButton
                android:id="@+id/btnNotificationSettings"
                style="@style/Widget.Material3.Button.OutlinedButton"
                android:layout_width="0dp"
                android:layout_height="48dp"
                android:layout_marginEnd="6dp"
                android:layout_weight="1"
                android:ellipsize="end"
                android:maxLines="1"
                android:text="@string/btn_notification_settings"
                android:textAllCaps="false"
                android:textSize="12.5sp"
                app:cornerRadius="12dp" />

            <com.google.android.material.button.MaterialButton
                android:id="@+id/btnBatterySettings"
                style="@style/Widget.Material3.Button.OutlinedButton"
                android:layout_width="0dp"
                android:layout_height="48dp"
                android:layout_marginStart="6dp"
                android:layout_weight="1"
                android:ellipsize="end"
                android:maxLines="1"
                android:text="@string/btn_battery_settings"
                android:textAllCaps="false"
                android:textSize="12.5sp"
                app:cornerRadius="12dp" />
        </LinearLayout>

        <!-- Recent Payments Header -->
        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="22dp"
            android:layout_marginBottom="8dp"
            android:gravity="center_vertical"
            android:orientation="horizontal">

            <TextView
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_weight="1"
                android:text="@string/section_recent_payments"
                android:textColor="@color/text_primary"
                android:textSize="15sp"
                android:textStyle="bold" />

            <com.google.android.material.button.MaterialButton
                android:id="@+id/btnClearHistory"
                style="@style/Widget.Material3.Button.TextButton"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:minHeight="36dp"
                android:text="@string/btn_clear_history"
                android:textAllCaps="false"
                android:textColor="@color/status_red"
                android:textSize="13sp" />
        </LinearLayout>

        <!-- Empty State -->
        <com.google.android.material.card.MaterialCardView
            android:id="@+id/cardEmptyHistory"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            app:cardBackgroundColor="@color/surface_card"
            app:cardCornerRadius="14dp"
            app:cardElevation="0dp"
            app:strokeColor="@color/surface_border"
            app:strokeWidth="1dp">

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:gravity="center"
                android:orientation="vertical"
                android:padding="24dp">

                <TextView
                    android:layout_width="wrap_content"
                    android:layout_height="wrap_content"
                    android:text="@string/empty_history_title"
                    android:textColor="@color/text_primary"
                    android:textSize="14.5sp"
                    android:textStyle="bold" />

                <TextView
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="6dp"
                    android:gravity="center"
                    android:text="@string/empty_history_sub"
                    android:textColor="@color/text_muted"
                    android:textSize="12.5sp" />
            </LinearLayout>
        </com.google.android.material.card.MaterialCardView>

        <!-- Scrollable Recent Payments RecyclerView -->
        <androidx.recyclerview.widget.RecyclerView
            android:id="@+id/rvPaymentHistory"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:nestedScrollingEnabled="false"
            android:visibility="gone" />

    </LinearLayout>
</androidx.core.widget.NestedScrollView>
EOF

# ------------------------------------------------------------------------------
# 10. Kotlin Source Files (Package: com.ashok.soundbox)
# ------------------------------------------------------------------------------
cat << 'EOF' > app/src/main/java/com/ashok/soundbox/SoundboxApp.kt
package com.ashok.soundbox

import android.app.Application
import android.content.Intent
import android.os.Build
import android.os.Process
import java.io.PrintWriter
import java.io.StringWriter
import kotlin.system.exitProcess

/**
 * Crash-proof Application entry point for ASHOK SOUNDBOX.
 * Installs a global UncaughtExceptionHandler so any unexpected startup or runtime exception
 * displays a readable recovery screen instead of silently closing the app in 1 second.
 */
class SoundboxApp : Application() {

    override fun onCreate() {
        super.onCreate()
        installCrashHandler()
    }

    private fun installCrashHandler() {
        val processName = try {
            getProcessName()
        } catch (_: Throwable) {
            packageName
        }
        // Do not intercept exceptions inside the isolated crash recovery UI process
        if (processName.endsWith(":crash_ui")) {
            return
        }

        val previousHandler = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { thread, throwable ->
            try {
                val report = buildReadableCrashReport(thread, throwable)
                val intent = Intent(applicationContext, CrashFallbackActivity::class.java).apply {
                    addFlags(
                        Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_CLEAR_TASK or
                            Intent.FLAG_ACTIVITY_NO_ANIMATION
                    )
                    putExtra(CrashFallbackActivity.EXTRA_ERROR_TITLE, throwable.javaClass.simpleName)
                    putExtra(CrashFallbackActivity.EXTRA_ERROR_MESSAGE, throwable.localizedMessage ?: "Unexpected startup error")
                    putExtra(CrashFallbackActivity.EXTRA_ERROR_STACK, report)
                }
                startActivity(intent)
                Thread.sleep(250L)
            } catch (_: Throwable) {
                previousHandler?.uncaughtException(thread, throwable)
                return@setDefaultUncaughtExceptionHandler
            }

            Process.killProcess(Process.myPid())
            exitProcess(10)
        }
    }

    companion object {
        fun buildReadableCrashReport(thread: Thread, throwable: Throwable): String {
            val sw = StringWriter()
            val pw = PrintWriter(sw)
            pw.println("App: ASHOK SOUNDBOX (com.ashok.soundbox)")
            pw.println("Android SDK: ${Build.VERSION.SDK_INT} (${Build.MANUFACTURER} ${Build.MODEL})")
            pw.println("Thread: ${thread.name}")
            pw.println("Error: ${throwable.javaClass.name}: ${throwable.message ?: "No message"}")
            pw.println()
            throwable.printStackTrace(pw)
            pw.flush()
            return sw.toString().take(6000)
        }
    }
}
EOF

cat << 'EOF' > app/src/main/java/com/ashok/soundbox/CrashFallbackActivity.kt
package com.ashok.soundbox

import android.app.Activity
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.os.Bundle
import android.view.Gravity
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import android.widget.Toast

/**
 * Pure programmatic Activity (zero XML/Material dependency) running in :crash_ui process.
 * Displays any uncaught exception clearly with Copy Log and Restart buttons.
 */
class CrashFallbackActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val titleText = intent?.getStringExtra(EXTRA_ERROR_TITLE).orEmpty().ifBlank { "App Recovery" }
        val messageText = intent?.getStringExtra(EXTRA_ERROR_MESSAGE).orEmpty().ifBlank { "An unexpected error occurred." }
        val stackText = intent?.getStringExtra(EXTRA_ERROR_STACK).orEmpty().ifBlank { messageText }

        val density = resources.displayMetrics.density
        fun dp(value: Int): Int = (value * density).toInt()

        val rootScroll = ScrollView(this).apply {
            setBackgroundColor(Color.parseColor("#F6F8FC"))
            isFillViewport = true
        }

        val container = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(20), dp(32), dp(20), dp(24))
        }

        val header = TextView(this).apply {
            text = "ASHOK SOUNDBOX — Safe Recovery"
            textSize = 20f
            setTypeface(null, Typeface.BOLD)
            setTextColor(Color.parseColor("#0D47A1"))
        }

        val subHeader = TextView(this).apply {
            text = "ऐप में एक तकनीकी त्रुटि पकड़ी गई (Crash Intercepted): $titleText"
            textSize = 14f
            setTextColor(Color.parseColor("#DC2626"))
            setPadding(0, dp(8), 0, dp(12))
        }

        val summaryBox = TextView(this).apply {
            text = messageText
            textSize = 14f
            setTextColor(Color.parseColor("#0F172A"))
            setBackgroundColor(Color.parseColor("#FFFFFF"))
            setPadding(dp(12), dp(12), dp(12), dp(12))
        }

        val buttonRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(0, dp(14), 0, dp(14))
        }

        val restartBtn = Button(this).apply {
            text = "Restart App"
            setBackgroundColor(Color.parseColor("#0D47A1"))
            setTextColor(Color.WHITE)
            setOnClickListener {
                try {
                    val launchIntent = Intent(this@CrashFallbackActivity, SetupWizardActivity::class.java).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
                    }
                    startActivity(launchIntent)
                    finish()
                } catch (_: Throwable) {
                    finish()
                }
            }
        }

        val copyBtn = Button(this).apply {
            text = "Copy Error Log"
            setOnClickListener {
                try {
                    val cm = getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager
                    cm?.setPrimaryClip(ClipData.newPlainText("ASHOK_SOUNDBOX_ERROR", stackText))
                    Toast.makeText(this@CrashFallbackActivity, "Error log copied", Toast.LENGTH_SHORT).show()
                } catch (_: Throwable) {
                    // Ignore clipboard failure
                }
            }
        }

        val lp = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
            setMargins(0, 0, dp(8), 0)
        }
        val lp2 = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
            setMargins(dp(8), 0, 0, 0)
        }
        buttonRow.addView(restartBtn, lp)
        buttonRow.addView(copyBtn, lp2)

        val traceView = TextView(this).apply {
            text = stackText
            textSize = 11.5f
            typeface = Typeface.MONOSPACE
            setTextColor(Color.parseColor("#334155"))
            setBackgroundColor(Color.parseColor("#FFFFFF"))
            setPadding(dp(12), dp(12), dp(12), dp(12))
            setTextIsSelectable(true)
        }

        container.addView(header)
        container.addView(subHeader)
        container.addView(summaryBox)
        container.addView(buttonRow)
        container.addView(traceView)
        rootScroll.addView(container)

        setContentView(rootScroll)
    }

    companion object {
        const val EXTRA_ERROR_TITLE = "extra_error_title"
        const val EXTRA_ERROR_MESSAGE = "extra_error_message"
        const val EXTRA_ERROR_STACK = "extra_error_stack"
    }
}
EOF

cat << 'EOF' > app/src/main/java/com/ashok/soundbox/AppPreferences.kt
package com.ashok.soundbox

import android.content.Context
import android.content.SharedPreferences

/**
 * Safe SharedPreferences store for ASHOK SOUNDBOX toggles and setup state.
 */
class AppPreferences(context: Context) {

    private val prefs: SharedPreferences? = try {
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    } catch (_: Throwable) {
        null
    }

    var setupCompleted: Boolean
        get() = safeGetBoolean(KEY_SETUP_COMPLETED, false)
        set(value) = safePutBoolean(KEY_SETUP_COMPLETED, value)

    var voicePaymentEnabled: Boolean
        get() = safeGetBoolean(KEY_VOICE_PAYMENT_ENABLED, true)
        set(value) = safePutBoolean(KEY_VOICE_PAYMENT_ENABLED, value)

    var normalSmsEnabled: Boolean
        get() = safeGetBoolean(KEY_NORMAL_SMS_ENABLED, false)
        set(value) = safePutBoolean(KEY_NORMAL_SMS_ENABLED, value)

    var whatsappAnnouncerEnabled: Boolean
        get() = safeGetBoolean(KEY_WHATSAPP_ANNOUNCER_ENABLED, false)
        set(value) = safePutBoolean(KEY_WHATSAPP_ANNOUNCER_ENABLED, value)

    private fun safeGetBoolean(key: String, defaultValue: Boolean): Boolean {
        return try {
            prefs?.getBoolean(key, defaultValue) ?: defaultValue
        } catch (_: Throwable) {
            defaultValue
        }
    }

    private fun safePutBoolean(key: String, value: Boolean) {
        try {
            prefs?.edit()?.putBoolean(key, value)?.apply()
        } catch (_: Throwable) {
            // Ignore storage write errors gracefully
        }
    }

    companion object {
        private const val PREFS_NAME = "ashok_soundbox_prefs"
        private const val KEY_SETUP_COMPLETED = "setup_completed"
        private const val KEY_VOICE_PAYMENT_ENABLED = "voice_payment_enabled"
        private const val KEY_NORMAL_SMS_ENABLED = "normal_sms_enabled"
        private const val KEY_WHATSAPP_ANNOUNCER_ENABLED = "whatsapp_announcer_enabled"
    }
}
EOF

cat << 'EOF' > app/src/main/java/com/ashok/soundbox/HindiTimeFormatter.kt
package com.ashok.soundbox

import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/**
 * Formats timestamps into natural spoken Hindi ("11 बजकर 15 मिनट") and clean UI display strings.
 */
object HindiTimeFormatter {

    fun formatSpokenHindi(timestampMillis: Long = System.currentTimeMillis()): String {
        return try {
            val calendar = Calendar.getInstance().apply {
                timeInMillis = timestampMillis
            }
            val hour12Raw = calendar.get(Calendar.HOUR)
            val hour12 = if (hour12Raw == 0) 12 else hour12Raw
            val minute = calendar.get(Calendar.MINUTE)

            if (minute == 0) {
                "$hour12 बजे"
            } else {
                "$hour12 बजकर $minute मिनट"
            }
        } catch (_: Throwable) {
            "अभी"
        }
    }

    fun formatDisplayTime(timestampMillis: Long = System.currentTimeMillis()): String {
        return try {
            val formatter = SimpleDateFormat("hh:mm a", Locale.ENGLISH)
            formatter.format(Date(timestampMillis))
        } catch (_: Throwable) {
            "--:--"
        }
    }

    fun formatDateKey(timestampMillis: Long = System.currentTimeMillis()): String {
        return try {
            val formatter = SimpleDateFormat("yyyy-MM-dd", Locale.US)
            formatter.format(Date(timestampMillis))
        } catch (_: Throwable) {
            "1970-01-01"
        }
    }

    fun formatAmountForDisplay(amount: Double): String {
        return try {
            if (amount % 1.0 == 0.0) {
                String.format(Locale("en", "IN"), "₹%,.0f", amount)
            } else {
                String.format(Locale("en", "IN"), "₹%,.2f", amount)
            }
        } catch (_: Throwable) {
            "₹${amount.toLong()}"
        }
    }

    fun formatAmountForSpeech(amount: Double): String {
        return try {
            val whole = amount.toLong()
            val paise = Math.round((amount - whole) * 100).toInt()
            if (paise == 0) {
                "$whole रुपये"
            } else {
                "$whole रुपये $paise पैसे"
            }
        } catch (_: Throwable) {
            "${amount.toLong()} रुपये"
        }
    }
}
EOF

cat << 'EOF' > app/src/main/java/com/ashok/soundbox/PaymentRecord.kt
package com.ashok.soundbox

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
        fun fromJson(json: JSONObject): PaymentRecord? {
            return try {
                val ts = json.optLong("timestampMillis", System.currentTimeMillis())
                val rawAmount = json.optDouble("amount", 0.0)
                val safeAmount = if (rawAmount.isNaN() || rawAmount.isInfinite() || rawAmount < 0.0) 0.0 else rawAmount
                PaymentRecord(
                    id = json.optString("id", UUID.randomUUID().toString()).ifBlank { UUID.randomUUID().toString() },
                    amount = safeAmount,
                    sender = json.optString("sender", "ग्राहक").ifBlank { "ग्राहक" },
                    gateway = json.optString("gateway", "UPI").ifBlank { "UPI" },
                    timeHindi = json.optString("timeHindi", HindiTimeFormatter.formatSpokenHindi(ts)),
                    timeDisplay = json.optString("timeDisplay", HindiTimeFormatter.formatDisplayTime(ts)),
                    timestampMillis = ts,
                    dateKey = json.optString("dateKey", HindiTimeFormatter.formatDateKey(ts)),
                    sourceType = json.optString("sourceType", "UPI")
                )
            } catch (_: Throwable) {
                null
            }
        }
    }
}
EOF

cat << 'EOF' > app/src/main/java/com/ashok/soundbox/PaymentHistoryManager.kt
package com.ashok.soundbox

import android.content.Context
import android.content.Intent
import org.json.JSONArray
import kotlin.math.roundToLong

/**
 * Crash-safe persistence for recent payments (SharedPreferences JSON), Today's Total Collection,
 * startup welcome greeting toggle, and 45-second duplicate prevention window.
 */
object PaymentHistoryManager {

    const val ACTION_PAYMENT_UPDATED = "com.ashok.soundbox.ACTION_PAYMENT_UPDATED"

    private const val PREFS_NAME = "ashok_payment_history"
    private const val KEY_HISTORY_JSON = "payment_history_json"
    private const val KEY_WELCOME_GREETING_ENABLED = "welcome_greeting_enabled"
    private const val MAX_RECORDS = 150
    private const val DUPLICATE_WINDOW_MS = 45_000L

    private val lock = Any()

    fun isWelcomeGreetingEnabled(context: Context): Boolean {
        return try {
            val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.getBoolean(KEY_WELCOME_GREETING_ENABLED, true)
        } catch (_: Throwable) {
            true
        }
    }

    fun setWelcomeGreetingEnabled(context: Context, enabled: Boolean) {
        try {
            val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit().putBoolean(KEY_WELCOME_GREETING_ENABLED, enabled).apply()
        } catch (_: Throwable) {
            // Ignore write failure safely
        }
    }

    /**
     * Records a new payment unless an identical amount was already recorded within the last 45 seconds.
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
        return try {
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
                record
            }
        } catch (_: Throwable) {
            null
        }
    }

    fun isDuplicateWithinWindow(
        context: Context,
        amount: Double,
        nowMillis: Long = System.currentTimeMillis()
    ): Boolean {
        return try {
            synchronized(lock) {
                val history = loadHistoryLocked(context)
                isDuplicateWithinWindowLocked(history, amount, nowMillis)
            }
        } catch (_: Throwable) {
            false
        }
    }

    fun getHistory(context: Context): List<PaymentRecord> {
        return try {
            synchronized(lock) {
                loadHistoryLocked(context)
            }
        } catch (_: Throwable) {
            emptyList()
        }
    }

    fun getTodayTotalCollection(context: Context): Double {
        return try {
            val todayKey = HindiTimeFormatter.formatDateKey()
            getHistory(context)
                .asSequence()
                .filter { it.dateKey == todayKey }
                .sumOf { it.amount }
        } catch (_: Throwable) {
            0.0
        }
    }

    fun getTodayTransactionCount(context: Context): Int {
        return try {
            val todayKey = HindiTimeFormatter.formatDateKey()
            getHistory(context).count { it.dateKey == todayKey }
        } catch (_: Throwable) {
            0
        }
    }

    fun clearHistory(context: Context) {
        try {
            synchronized(lock) {
                val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                prefs.edit().remove(KEY_HISTORY_JSON).apply()
                notifyDashboard(context)
            }
        } catch (_: Throwable) {
            // Ignore failure safely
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
        return try {
            val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_HISTORY_JSON, null)
            if (raw.isNullOrBlank()) return emptyList()

            val array = JSONArray(raw)
            val result = ArrayList<PaymentRecord>(array.length())
            for (i in 0 until array.length()) {
                val obj = array.optJSONObject(i) ?: continue
                PaymentRecord.fromJson(obj)?.let { result.add(it) }
            }
            result.sortByDescending { it.timestampMillis }
            result
        } catch (_: Throwable) {
            emptyList()
        }
    }

    private fun saveHistoryLocked(context: Context, records: List<PaymentRecord>) {
        try {
            val array = JSONArray()
            for (record in records) {
                array.put(record.toJson())
            }
            val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit().putString(KEY_HISTORY_JSON, array.toString()).apply()
        } catch (_: Throwable) {
            // Ignore serialization/write failures safely
        }
    }

    private fun notifyDashboard(context: Context) {
        try {
            val intent = Intent(ACTION_PAYMENT_UPDATED).apply {
                setPackage(context.packageName)
            }
            context.applicationContext.sendBroadcast(intent)
        } catch (_: Throwable) {
            // Ignore broadcast delivery failures safely
        }
    }
}
EOF

cat << 'EOF' > app/src/main/java/com/ashok/soundbox/VoiceAnnouncer.kt
package com.ashok.soundbox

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
 * Crash-safe Hindi (hi-IN) & English (en-IN) Voice Announcer with automatic
 * STREAM_MUSIC 85% volume boost, guaranteed restoration on utterance completion,
 * and safe queueing prior to TextToSpeech onInit completion.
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
        try {
            ensureInitialized(context.applicationContext)
        } catch (_: Throwable) {
            // Never allow missing TTS engine to crash startup
        }
    }

    /**
     * Speaks the startup welcome greeting, safely queuing it if TextToSpeech onInit
     * has not completed yet so it plays immediately once initialization succeeds.
     */
    fun announceWelcome(context: Context? = null) {
        try {
            val resolvedContext = context?.applicationContext ?: appContext ?: return
            speak(resolvedContext, WELCOME_GREETING)
        } catch (_: Throwable) {
            // Ignore TTS failure safely
        }
    }

    fun announcePayment(
        context: Context,
        gateway: String,
        sender: String,
        amount: Double,
        timeHindi: String
    ) {
        try {
            val cleanGateway = gateway.ifBlank { "UPI" }
            val cleanSender = sender.ifBlank { "ग्राहक" }
            val amountSpeech = HindiTimeFormatter.formatAmountForSpeech(amount)
            val announcement = "$cleanGateway से $cleanSender द्वारा $amountSpeech प्राप्त हुए, समय $timeHindi."
            speak(context, announcement)
        } catch (_: Throwable) {
            // Ignore safely
        }
    }

    fun announceWhatsAppMessage(context: Context, sender: String, message: String) {
        try {
            val cleanSender = sender.ifBlank { "अज्ञात" }
            val cleanMessage = sanitizeMessageForSpeech(message)
            if (cleanMessage.isBlank()) return
            val announcement = "$cleanSender का व्हाट्सएप संदेश आया है: $cleanMessage"
            speak(context, announcement)
        } catch (_: Throwable) {
            // Ignore safely
        }
    }

    fun announceNormalSms(context: Context, senderOrNumber: String, message: String) {
        try {
            val cleanSender = senderOrNumber.ifBlank { "अज्ञात नंबर" }
            val cleanMessage = sanitizeMessageForSpeech(message)
            if (cleanMessage.isBlank()) return
            val announcement = "$cleanSender का नया संदेश आया है: $cleanMessage"
            speak(context, announcement)
        } catch (_: Throwable) {
            // Ignore safely
        }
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
        try {
            val ctx = context.applicationContext
            synchronized(lock) {
                appContext = ctx
                if (isInitialized && tts != null) {
                    enqueueUtteranceLocked(ctx, text)
                } else {
                    if (pendingQueue.size < 15) {
                        pendingQueue.addLast(text)
                    }
                    ensureInitializedLocked(ctx)
                }
            }
        } catch (_: Throwable) {
            // Ignore safely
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

        try {
            tts = TextToSpeech(context) { status ->
                try {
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
                } catch (_: Throwable) {
                    isInitializing = false
                    isInitialized = false
                    pendingQueue.clear()
                }
            }
        } catch (_: Throwable) {
            isInitializing = false
            isInitialized = false
            tts = null
            pendingQueue.clear()
        }
    }

    private fun configureEngine(engine: TextToSpeech) {
        try {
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
        } catch (_: Throwable) {
            // Keep default TTS parameters if device engine rejects a setting
        }
    }

    private fun enqueueUtteranceLocked(context: Context, text: String) {
        val engine = tts ?: return
        try {
            boostVolumeIfNeededLocked(context)
            activeUtterances += 1

            val utteranceId = "ashok_${UUID.randomUUID()}"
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
        } catch (_: Throwable) {
            activeUtterances = (activeUtterances - 1).coerceAtLeast(0)
            if (activeUtterances == 0) {
                restoreVolumeIfNeededLocked(context)
            }
        }
    }

    private fun onUtteranceFinished() {
        try {
            synchronized(lock) {
                activeUtterances = (activeUtterances - 1).coerceAtLeast(0)
                if (activeUtterances == 0) {
                    appContext?.let { restoreVolumeIfNeededLocked(it) }
                }
            }
        } catch (_: Throwable) {
            // Ignore safely
        }
    }

    private fun boostVolumeIfNeededLocked(context: Context) {
        try {
            val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
            val maxVolume = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            if (maxVolume <= 0) return

            val currentVolume = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
            val targetVolume = ceil(maxVolume * VOLUME_BOOST_RATIO).toInt().coerceIn(1, maxVolume)

            if (savedOriginalVolume == null && currentVolume < targetVolume) {
                savedOriginalVolume = currentVolume
                audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, targetVolume, 0)
            }
        } catch (_: Throwable) {
            savedOriginalVolume = null
        }
    }

    private fun restoreVolumeIfNeededLocked(context: Context) {
        val original = savedOriginalVolume ?: return
        savedOriginalVolume = null
        try {
            val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
            audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, original, 0)
        } catch (_: Throwable) {
            // Device DND/policy prevented stream adjustment; ignore gracefully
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
EOF

cat << 'EOF' > app/src/main/java/com/ashok/soundbox/PaymentParser.kt
package com.ashok.soundbox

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

    fun parseUpiNotification(
        packageName: String,
        title: String,
        body: String
    ): ParsedPayment? {
        return try {
            val gateway = SUPPORTED_UPI_PACKAGES[packageName] ?: return null
            val combined = "$title $body".trim()
            if (combined.isBlank()) return null

            if (!isCreditedPaymentText(combined)) return null

            val amount = extractAmount(combined) ?: return null
            if (amount <= 0.0 || amount > 10_000_000.0) return null

            val sender = extractSenderFromNotification(title, body, gateway)
            ParsedPayment(
                amount = amount,
                sender = sender,
                gateway = gateway
            )
        } catch (_: Throwable) {
            null
        }
    }

    fun isTransactionalBankSender(senderAddress: String): Boolean {
        val clean = senderAddress.trim().uppercase(Locale.ENGLISH)
        if (clean.isBlank()) return false
        if (TRANSACTIONAL_HEADER_REGEX.matches(clean)) return true
        val hasLetters = clean.any { it.isLetter() }
        val isShortCode = clean.length in 5..12 && !clean.startsWith("+")
        return hasLetters && isShortCode
    }

    fun parseBankPaymentSms(senderAddress: String, messageBody: String): ParsedPayment? {
        return try {
            if (messageBody.isBlank()) return null
            val normalizedBody = messageBody.trim()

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

            ParsedPayment(
                amount = amount,
                sender = senderName,
                gateway = bankGateway
            )
        } catch (_: Throwable) {
            null
        }
    }

    fun isWhatsAppSummaryOrCall(title: String, body: String): Boolean {
        val combined = "$title $body".lowercase(Locale.ENGLISH).trim()
        if (combined.isBlank()) return true

        if (WHATSAPP_IGNORED_PHRASES.any { combined.contains(it) }) {
            return true
        }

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

    fun isOtpOrSpamOrBankAlert(senderAddress: String, messageBody: String): Boolean {
        val lower = messageBody.lowercase(Locale.ENGLISH)
        if (lower.isBlank()) return true

        if (isTransactionalBankSender(senderAddress)) return true

        val digitsOnly = senderAddress.filter { it.isDigit() }
        if (digitsOnly.length in 3..6) return true

        if (OTP_OR_SPAM_KEYWORDS.any { lower.contains(it) }) return true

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
        if (DEBIT_OR_NON_CREDIT_KEYWORDS.any { lower.contains(it) }) {
            return false
        }
        return CREDIT_KEYWORDS.any { lower.contains(it) }
    }

    private fun extractSenderFromNotification(title: String, body: String, gateway: String): String {
        val cleanTitle = title.trim()
        val cleanBody = body.trim()

        Regex("""(?i)^([A-Za-z\u0900-\u097F][A-Za-z\u0900-\u097F.\s]{1,35}?)\s+(?:paid|sent|has paid|has sent)\s+you\b""")
            .find(cleanTitle)?.let { return sanitizePersonName(it.groupValues[1]) }

        Regex("""(?i)^([A-Za-z\u0900-\u097F][A-Za-z\u0900-\u097F.\s]{1,35}?)\s+(?:paid|sent|has paid|has sent)\s+you\b""")
            .find(cleanBody)?.let { return sanitizePersonName(it.groupValues[1]) }

        Regex("""(?i)\bfrom\s+([A-Za-z\u0900-\u097F][A-Za-z\u0900-\u097F.\s]{1,35}?)(?:\s+(?:on|via|for|using|in|to|at|upi|ref|txnid)|[.,!]|$)""")
            .find(cleanBody)?.let { return sanitizePersonName(it.groupValues[1]) }

        Regex("""(?i)\bfrom\s+([A-Za-z\u0900-\u097F][A-Za-z\u0900-\u097F.\s]{1,35}?)(?:\s+(?:on|via|for|using|in|to|at|upi|ref)|[.,!]|$)""")
            .find(cleanTitle)?.let { return sanitizePersonName(it.groupValues[1]) }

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
EOF

cat << 'EOF' > app/src/main/java/com/ashok/soundbox/PaymentNotificationListener.kt
package com.ashok.soundbox

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import java.util.concurrent.ConcurrentHashMap

/**
 * Crash-safe Notification Listener for Indian UPI payment apps and WhatsApp / WhatsApp Business.
 * Announces received payments in natural Hindi and optionally announces personal WhatsApp messages.
 */
class PaymentNotificationListener : NotificationListenerService() {

    private var preferences: AppPreferences? = null
    private val recentWhatsAppCache = ConcurrentHashMap<String, Long>()

    override fun onCreate() {
        super.onCreate()
        try {
            preferences = AppPreferences(applicationContext)
            VoiceAnnouncer.warmUp(applicationContext)
        } catch (_: Throwable) {
            // Prevent background service startup crash
        }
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
        try {
            if (sbn == null) return
            val packageName = sbn.packageName ?: return
            if (packageName == applicationContext.packageName) return

            if (!PaymentParser.SUPPORTED_UPI_PACKAGES.containsKey(packageName)) return

            val notification = sbn.notification ?: return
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

            val prefs = preferences ?: AppPreferences(applicationContext).also { preferences = it }

            // Step 1: Parse credited UPI payment
            val parsedPayment = PaymentParser.parseUpiNotification(
                packageName = packageName,
                title = title,
                body = effectiveBody
            )

            if (parsedPayment != null) {
                handleParsedPayment(parsedPayment, sbn.postTime, prefs)
                return
            }

            // Step 2: If WhatsApp / WhatsApp Business and NOT a payment, check WhatsApp Announcer toggle
            if (PaymentParser.WHATSAPP_PACKAGES.contains(packageName) &&
                prefs.whatsappAnnouncerEnabled
            ) {
                handleWhatsAppMessage(title = title, message = effectiveBody)
            }
        } catch (_: Throwable) {
            // Never allow malformed third-party notifications to crash listener
        }
    }

    private fun handleParsedPayment(
        payment: PaymentParser.ParsedPayment,
        postTime: Long,
        prefs: AppPreferences
    ) {
        val timestamp = if (postTime > 0L) postTime else System.currentTimeMillis()
        val savedRecord = PaymentHistoryManager.recordPaymentIfNotDuplicate(
            context = applicationContext,
            amount = payment.amount,
            sender = payment.sender,
            gateway = payment.gateway,
            sourceType = "UPI_NOTIFICATION",
            timestampMillis = timestamp
        ) ?: return

        if (prefs.voicePaymentEnabled) {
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
        if (recentWhatsAppCache.size > 40) {
            recentWhatsAppCache.entries.removeIf { (now - it.value) > 30_000L }
        }

        VoiceAnnouncer.announceWhatsAppMessage(
            context = applicationContext,
            sender = cleanSender,
            message = message
        )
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
EOF

cat << 'EOF' > app/src/main/java/com/ashok/soundbox/SmsPaymentReceiver.kt
package com.ashok.soundbox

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
 * Crash-safe High-Priority SMS BroadcastReceiver (priority 999) supporting:
 * 1. Bank Payment SMS parsing (e.g., VM-SBIUPI, AX-HDFCBK) with 45-second duplicate prevention.
 * 2. Normal SMS Voice Announcer with OTP/promo/bank-alert filtering and ContactsContract lookup.
 */
class SmsPaymentReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent?) {
        try {
            if (intent?.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return

            val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent)
            if (messages.isNullOrEmpty()) return

            val groupedBySender = LinkedHashMap<String, StringBuilder>()
            var latestTimestamp = System.currentTimeMillis()

            for (sms in messages) {
                val address = sms?.displayOriginatingAddress?.trim().orEmpty()
                val bodyPart = sms?.displayMessageBody.orEmpty()
                if (address.isNotBlank()) {
                    groupedBySender.getOrPut(address) { StringBuilder() }.append(bodyPart)
                }
                if (sms != null && sms.timestampMillis > 0L) {
                    latestTimestamp = sms.timestampMillis
                }
            }

            val appContext = context.applicationContext
            val prefs = AppPreferences(appContext)

            for ((senderAddress, bodyBuilder) in groupedBySender) {
                val fullMessage = bodyBuilder.toString().trim()
                if (fullMessage.isBlank()) continue

                // Step 1: Parse Bank Payment SMS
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

                // Step 2: Normal SMS Announcer (if enabled)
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
        } catch (_: Throwable) {
            // Prevent malformed PDU or system broadcast errors from crashing the receiver
        }
    }

    private fun resolveContactNameOrFallback(context: Context, phoneNumber: String): String {
        return try {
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
        } catch (_: Throwable) {
            phoneNumber
        }
    }
}
EOF

cat << 'EOF' > app/src/main/java/com/ashok/soundbox/PermissionHelper.kt
package com.ashok.soundbox

import android.Manifest
import android.annotation.SuppressLint
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.widget.Toast
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat

/**
 * Crash-safe permission checker and Android system settings launcher for Android 10–16 (API 29–35+).
 */
object PermissionHelper {

    fun isNotificationAccessGranted(context: Context): Boolean {
        return try {
            val enabledPackages = NotificationManagerCompat.getEnabledListenerPackages(context)
            if (enabledPackages.contains(context.packageName)) {
                return true
            }
            val flat = Settings.Secure.getString(
                context.contentResolver,
                "enabled_notification_listeners"
            ) ?: return false
            val expectedComponent = ComponentName(context, PaymentNotificationListener::class.java)
            flat.split(":").any { entry ->
                ComponentName.unflattenFromString(entry) == expectedComponent
            }
        } catch (_: Throwable) {
            false
        }
    }

    fun isBatteryOptimizationIgnored(context: Context): Boolean {
        return try {
            val powerManager = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
                ?: return false
            powerManager.isIgnoringBatteryOptimizations(context.packageName)
        } catch (_: Throwable) {
            false
        }
    }

    fun getRequiredRuntimePermissions(): Array<String> {
        val list = mutableListOf(
            Manifest.permission.RECEIVE_SMS,
            Manifest.permission.READ_SMS,
            Manifest.permission.READ_CONTACTS
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            list.add(Manifest.permission.POST_NOTIFICATIONS)
        }
        return list.toTypedArray()
    }

    fun areCoreSmsAndAlertPermissionsGranted(context: Context): Boolean {
        return try {
            val smsGranted = ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.RECEIVE_SMS
            ) == PackageManager.PERMISSION_GRANTED &&
                ContextCompat.checkSelfPermission(
                    context,
                    Manifest.permission.READ_SMS
                ) == PackageManager.PERMISSION_GRANTED

            val notificationsGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                ContextCompat.checkSelfPermission(
                    context,
                    Manifest.permission.POST_NOTIFICATIONS
                ) == PackageManager.PERMISSION_GRANTED
            } else {
                true
            }

            smsGranted && notificationsGranted
        } catch (_: Throwable) {
            false
        }
    }

    fun isContactsPermissionGranted(context: Context): Boolean {
        return try {
            ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.READ_CONTACTS
            ) == PackageManager.PERMISSION_GRANTED
        } catch (_: Throwable) {
            false
        }
    }

    fun openNotificationListenerSettings(context: Context) {
        try {
            val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
        } catch (_: Throwable) {
            openAppInfoSettings(context)
        }
    }

    @SuppressLint("BatteryLife")
    fun openBatteryOptimizationSettings(context: Context) {
        try {
            val requestIntent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                data = Uri.parse("package:${context.packageName}")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(requestIntent)
        } catch (_: Throwable) {
            try {
                val fallback = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                context.startActivity(fallback)
            } catch (_: Throwable) {
                openAppInfoSettings(context)
            }
        }
    }

    fun openAppInfoSettings(context: Context) {
        try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", context.packageName, null)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
        } catch (_: Throwable) {
            try {
                Toast.makeText(context, "कृपया फोन की Settings खोलकर अनुमति दें।", Toast.LENGTH_SHORT).show()
            } catch (_: Throwable) {
                // Ignore safely
            }
        }
    }
}
EOF

cat << 'EOF' > app/src/main/java/com/ashok/soundbox/SetupWizardActivity.kt
package com.ashok.soundbox

import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.ContextCompat
import com.ashok.soundbox.databinding.ActivitySetupWizardBinding
import com.google.android.material.snackbar.Snackbar

/**
 * Crash-safe Launcher Activity for ASHOK SOUNDBOX guiding merchants through the 3 permissions needed
 * for reliable background UPI, Bank SMS, and WhatsApp voice announcements.
 * Skips directly to [MainActivity] once setup_completed is true and Notification Access is active.
 */
class SetupWizardActivity : AppCompatActivity() {

    private var binding: ActivitySetupWizardBinding? = null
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

        val forceWizard = intent?.getBooleanExtra(EXTRA_FORCE_WIZARD, false) ?: false
        if (!forceWizard &&
            preferences.setupCompleted &&
            PermissionHelper.isNotificationAccessGranted(this)
        ) {
            navigateToDashboard()
            return
        }

        try {
            val inflated = ActivitySetupWizardBinding.inflate(layoutInflater)
            binding = inflated
            setContentView(inflated.root)

            VoiceAnnouncer.warmUp(this)
            bindActions(inflated)
            refreshPermissionCards()
        } catch (t: Throwable) {
            showInlineInflationFallback(t)
        }
    }

    override fun onResume() {
        super.onResume()
        refreshPermissionCards()
    }

    private fun bindActions(ui: ActivitySetupWizardBinding) {
        ui.btnGrantNotification.setOnClickListener {
            PermissionHelper.openNotificationListenerSettings(this)
        }

        ui.btnGrantBattery.setOnClickListener {
            PermissionHelper.openBatteryOptimizationSettings(this)
        }

        ui.btnGrantSms.setOnClickListener {
            try {
                runtimePermissionsLauncher.launch(PermissionHelper.getRequiredRuntimePermissions())
            } catch (_: Throwable) {
                PermissionHelper.openAppInfoSettings(this)
            }
        }

        ui.btnOpenAppInfo.setOnClickListener {
            PermissionHelper.openAppInfoSettings(this)
        }

        ui.btnContinueDashboard.setOnClickListener {
            if (!PermissionHelper.isNotificationAccessGranted(this)) {
                try {
                    Snackbar.make(
                        ui.root,
                        getString(R.string.error_notification_access_required),
                        Snackbar.LENGTH_LONG
                    ).setAction(getString(R.string.btn_grant_access)) {
                        PermissionHelper.openNotificationListenerSettings(this)
                    }.show()
                } catch (_: Throwable) {
                    PermissionHelper.openNotificationListenerSettings(this)
                }
                return@setOnClickListener
            }

            preferences.setupCompleted = true
            navigateToDashboard()
        }
    }

    private fun refreshPermissionCards() {
        val ui = binding ?: return
        try {
            val notificationGranted = PermissionHelper.isNotificationAccessGranted(this)
            val batteryGranted = PermissionHelper.isBatteryOptimizationIgnored(this)
            val smsAndAlertsGranted = PermissionHelper.areCoreSmsAndAlertPermissionsGranted(this)
            val contactsGranted = PermissionHelper.isContactsPermissionGranted(this)

            // Step 1: Notification Access (Mandatory)
            if (notificationGranted) {
                ui.tvNotificationStatus.text = getString(R.string.status_granted)
                ui.tvNotificationStatus.setTextColor(ContextCompat.getColor(this, R.color.status_green))
                ui.cardNotificationAccess.strokeColor = ContextCompat.getColor(this, R.color.status_green_border)
                ui.btnGrantNotification.text = getString(R.string.btn_granted)
                ui.btnGrantNotification.isEnabled = false
            } else {
                ui.tvNotificationStatus.text = getString(R.string.status_pending)
                ui.tvNotificationStatus.setTextColor(ContextCompat.getColor(this, R.color.status_red))
                ui.cardNotificationAccess.strokeColor = ContextCompat.getColor(this, R.color.status_red_border)
                ui.btnGrantNotification.text = getString(R.string.btn_grant_access)
                ui.btnGrantNotification.isEnabled = true
            }

            // Step 2: Battery Optimization Unrestricted
            if (batteryGranted) {
                ui.tvBatteryStatus.text = getString(R.string.status_granted)
                ui.tvBatteryStatus.setTextColor(ContextCompat.getColor(this, R.color.status_green))
                ui.cardBatteryOptimization.strokeColor = ContextCompat.getColor(this, R.color.status_green_border)
                ui.btnGrantBattery.text = getString(R.string.btn_granted)
                ui.btnGrantBattery.isEnabled = false
            } else {
                ui.tvBatteryStatus.text = getString(R.string.status_optional_pending)
                ui.tvBatteryStatus.setTextColor(ContextCompat.getColor(this, R.color.tip_amber))
                ui.cardBatteryOptimization.strokeColor = ContextCompat.getColor(this, R.color.surface_border)
                ui.btnGrantBattery.text = getString(R.string.btn_grant_access)
                ui.btnGrantBattery.isEnabled = true
            }

            // Step 3: SMS & Alert Permissions (+ Contacts)
            if (smsAndAlertsGranted) {
                val statusLabel = if (contactsGranted) {
                    "✅ SMS, Alerts और Contacts चालू हैं"
                } else {
                    "✅ SMS और Alerts चालू हैं (Contacts वैकल्पिक)"
                }
                ui.tvSmsStatus.text = statusLabel
                ui.tvSmsStatus.setTextColor(ContextCompat.getColor(this, R.color.status_green))
                ui.cardSmsPermissions.strokeColor = ContextCompat.getColor(this, R.color.status_green_border)
                ui.btnGrantSms.text = if (contactsGranted) {
                    getString(R.string.btn_granted)
                } else {
                    "Contacts जोड़ें"
                }
                ui.btnGrantSms.isEnabled = !contactsGranted
            } else {
                ui.tvSmsStatus.text = getString(R.string.status_optional_pending)
                ui.tvSmsStatus.setTextColor(ContextCompat.getColor(this, R.color.tip_amber))
                ui.cardSmsPermissions.strokeColor = ContextCompat.getColor(this, R.color.surface_border)
                ui.btnGrantSms.text = getString(R.string.btn_grant_access)
                ui.btnGrantSms.isEnabled = true
            }

            ui.btnContinueDashboard.alpha = if (notificationGranted) 1.0f else 0.72f
        } catch (_: Throwable) {
            // Prevent UI update exception from crashing activity
        }
    }

    private fun navigateToDashboard() {
        try {
            val intent = Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
            }
            startActivity(intent)
            finish()
        } catch (t: Throwable) {
            showInlineInflationFallback(t)
        }
    }

    private fun showInlineInflationFallback(error: Throwable) {
        val layout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.WHITE)
            setPadding(48, 72, 48, 48)
        }
        val info = TextView(this).apply {
            text = "ASHOK SOUNDBOX Setup Fallback\n\nError: ${error.javaClass.simpleName}\n${error.localizedMessage ?: ""}"
            setTextColor(Color.BLACK)
            textSize = 14f
        }
        val openNotifBtn = Button(this).apply {
            text = "Open Notification Access"
            setOnClickListener { PermissionHelper.openNotificationListenerSettings(this@SetupWizardActivity) }
        }
        val openDashBtn = Button(this).apply {
            text = "Open Dashboard"
            setOnClickListener {
                preferences.setupCompleted = true
                startActivity(Intent(this@SetupWizardActivity, MainActivity::class.java))
            }
        }
        layout.addView(info)
        layout.addView(openNotifBtn)
        layout.addView(openDashBtn)
        setContentView(layout)
    }

    companion object {
        const val EXTRA_FORCE_WIZARD = "extra_force_wizard"
    }
}
EOF

cat << 'EOF' > app/src/main/java/com/ashok/soundbox/PaymentHistoryAdapter.kt
package com.ashok.soundbox

import android.view.LayoutInflater
import android.view.ViewGroup
import androidx.recyclerview.widget.RecyclerView
import com.ashok.soundbox.databinding.ItemPaymentHistoryBinding

/**
 * RecyclerView adapter displaying recent UPI and Bank SMS payments with tap-to-replay voice support.
 */
class PaymentHistoryAdapter(
    private val onReplayClick: (PaymentRecord) -> Unit
) : RecyclerView.Adapter<PaymentHistoryAdapter.PaymentViewHolder>() {

    private val items = mutableListOf<PaymentRecord>()

    fun submitList(records: List<PaymentRecord>) {
        items.clear()
        items.addAll(records)
        notifyDataSetChanged()
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): PaymentViewHolder {
        val binding = ItemPaymentHistoryBinding.inflate(
            LayoutInflater.from(parent.context),
            parent,
            false
        )
        return PaymentViewHolder(binding)
    }

    override fun onBindViewHolder(holder: PaymentViewHolder, position: Int) {
        val item = items.getOrNull(position) ?: return
        holder.bind(item)
    }

    override fun getItemCount(): Int = items.size

    inner class PaymentViewHolder(
        private val binding: ItemPaymentHistoryBinding
    ) : RecyclerView.ViewHolder(binding.root) {

        fun bind(record: PaymentRecord) {
            binding.tvSenderName.text = record.sender
            binding.tvGatewayAndTime.text = "${record.gateway} · ${record.timeDisplay}"
            binding.tvAmount.text = "+${HindiTimeFormatter.formatAmountForDisplay(record.amount)}"
            binding.root.setOnClickListener {
                onReplayClick(record)
            }
        }
    }
}
EOF

cat << 'EOF' > app/src/main/java/com/ashok/soundbox/MainActivity.kt
package com.ashok.soundbox

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Color
import android.os.Bundle
import android.view.View
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.ContextCompat
import androidx.recyclerview.widget.LinearLayoutManager
import com.ashok.soundbox.databinding.ActivityMainBinding
import com.google.android.material.dialog.MaterialAlertDialogBuilder

/**
 * Crash-safe Main Dashboard for ASHOK SOUNDBOX:
 * - Live green/red Notification Listener Service status indicator
 * - Today's Total Collection (आज की कुल कमाई)
 * - 4 independent Material 3 Switches (Payment Voice, Startup Welcome, Normal SMS, WhatsApp)
 * - Quick actions (Test ₹500 Demo, Notification Access, Battery Unrestricted)
 * - Scrollable recent payment history persisted via SharedPreferences JSON
 */
class MainActivity : AppCompatActivity() {

    private var binding: ActivityMainBinding? = null
    private lateinit var preferences: AppPreferences
    private var historyAdapter: PaymentHistoryAdapter? = null
    private val testAnnouncer = VoiceAnnouncer
    private var isReceiverRegistered = false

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

        try {
            val inflated = ActivityMainBinding.inflate(layoutInflater)
            binding = inflated
            setContentView(inflated.root)

            testAnnouncer.warmUp(this)
            setupHistoryList(inflated)
            setupSwitches(inflated)
            setupButtons(inflated)
            refreshServiceStatus()
            refreshPaymentHistoryAndTotals()

            if (savedInstanceState == null && PaymentHistoryManager.isWelcomeGreetingEnabled(this)) {
                testAnnouncer.announceWelcome(this)
            }
        } catch (t: Throwable) {
            showInlineInflationFallback(t)
        }
    }

    override fun onStart() {
        super.onStart()
        try {
            val filter = IntentFilter(PaymentHistoryManager.ACTION_PAYMENT_UPDATED)
            ContextCompat.registerReceiver(
                this,
                paymentUpdatedReceiver,
                filter,
                ContextCompat.RECEIVER_NOT_EXPORTED
            )
            isReceiverRegistered = true
        } catch (_: Throwable) {
            isReceiverRegistered = false
        }
    }

    override fun onStop() {
        super.onStop()
        if (isReceiverRegistered) {
            try {
                unregisterReceiver(paymentUpdatedReceiver)
            } catch (_: Throwable) {
                // Receiver already unregistered
            } finally {
                isReceiverRegistered = false
            }
        }
    }

    override fun onResume() {
        super.onResume()
        refreshServiceStatus()
        refreshPaymentHistoryAndTotals()
    }

    private fun setupHistoryList(ui: ActivityMainBinding) {
        val adapter = PaymentHistoryAdapter { record ->
            VoiceAnnouncer.announcePayment(
                context = this,
                gateway = record.gateway,
                sender = record.sender,
                amount = record.amount,
                timeHindi = record.timeHindi
            )
        }
        historyAdapter = adapter
        ui.rvPaymentHistory.layoutManager = LinearLayoutManager(this)
        ui.rvPaymentHistory.adapter = adapter
    }

    private fun setupSwitches(ui: ActivityMainBinding) {
        ui.switchPaymentVoice.isChecked = preferences.voicePaymentEnabled
        ui.switchWelcomeGreeting.isChecked = PaymentHistoryManager.isWelcomeGreetingEnabled(this)
        ui.switchNormalSms.isChecked = preferences.normalSmsEnabled
        ui.switchWhatsApp.isChecked = preferences.whatsappAnnouncerEnabled

        ui.switchPaymentVoice.setOnCheckedChangeListener { _, isChecked ->
            preferences.voicePaymentEnabled = isChecked
        }

        ui.switchWelcomeGreeting.setOnCheckedChangeListener { _, isChecked ->
            PaymentHistoryManager.setWelcomeGreetingEnabled(this, isChecked)
        }

        ui.switchNormalSms.setOnCheckedChangeListener { _, isChecked ->
            preferences.normalSmsEnabled = isChecked
        }

        ui.switchWhatsApp.setOnCheckedChangeListener { _, isChecked ->
            preferences.whatsappAnnouncerEnabled = isChecked
        }
    }

    private fun setupButtons(ui: ActivityMainBinding) {
        ui.btnTestVoice.setOnClickListener {
            VoiceAnnouncer.announceTestPayment(this)
            refreshPaymentHistoryAndTotals()
        }

        ui.btnNotificationSettings.setOnClickListener {
            PermissionHelper.openNotificationListenerSettings(this)
        }

        ui.btnBatterySettings.setOnClickListener {
            PermissionHelper.openBatteryOptimizationSettings(this)
        }

        ui.cardServiceStatus.setOnClickListener {
            if (!PermissionHelper.isNotificationAccessGranted(this)) {
                PermissionHelper.openNotificationListenerSettings(this)
            }
        }

        ui.btnClearHistory.setOnClickListener {
            try {
                MaterialAlertDialogBuilder(this)
                    .setTitle(R.string.clear_dialog_title)
                    .setMessage(R.string.clear_dialog_message)
                    .setNegativeButton(R.string.action_cancel, null)
                    .setPositiveButton(R.string.action_clear) { _, _ ->
                        PaymentHistoryManager.clearHistory(this)
                        refreshPaymentHistoryAndTotals()
                    }
                    .show()
            } catch (_: Throwable) {
                PaymentHistoryManager.clearHistory(this)
                refreshPaymentHistoryAndTotals()
            }
        }
    }

    private fun refreshServiceStatus() {
        val ui = binding ?: return
        try {
            val isGranted = PermissionHelper.isNotificationAccessGranted(this)
            if (isGranted) {
                ui.cardServiceStatus.setCardBackgroundColor(
                    ContextCompat.getColor(this, R.color.status_green_bg)
                )
                ui.cardServiceStatus.strokeColor =
                    ContextCompat.getColor(this, R.color.status_green_border)
                ui.viewStatusDot.setBackgroundResource(R.drawable.bg_status_dot_green)
                ui.tvServiceStatusTitle.text = getString(R.string.service_active_title)
                ui.tvServiceStatusTitle.setTextColor(
                    ContextCompat.getColor(this, R.color.status_green)
                )
                ui.tvServiceStatusSub.text = getString(R.string.service_active_sub)
            } else {
                ui.cardServiceStatus.setCardBackgroundColor(
                    ContextCompat.getColor(this, R.color.status_red_bg)
                )
                ui.cardServiceStatus.strokeColor =
                    ContextCompat.getColor(this, R.color.status_red_border)
                ui.viewStatusDot.setBackgroundResource(R.drawable.bg_status_dot_red)
                ui.tvServiceStatusTitle.text = getString(R.string.service_inactive_title)
                ui.tvServiceStatusTitle.setTextColor(
                    ContextCompat.getColor(this, R.color.status_red)
                )
                ui.tvServiceStatusSub.text = getString(R.string.service_inactive_sub)
            }
        } catch (_: Throwable) {
            // Keep UI alive if theme/resource read fails
        }
    }

    private fun refreshPaymentHistoryAndTotals() {
        val ui = binding ?: return
        try {
            val history = PaymentHistoryManager.getHistory(this)
            val todayTotal = PaymentHistoryManager.getTodayTotalCollection(this)
            val todayCount = PaymentHistoryManager.getTodayTransactionCount(this)

            ui.tvTodayTotal.text = HindiTimeFormatter.formatAmountForDisplay(todayTotal)
            ui.tvTodayCount.text = getString(R.string.today_tx_count_format, todayCount)

            if (history.isEmpty()) {
                ui.cardEmptyHistory.visibility = View.VISIBLE
                ui.rvPaymentHistory.visibility = View.GONE
                ui.btnClearHistory.visibility = View.INVISIBLE
            } else {
                ui.cardEmptyHistory.visibility = View.GONE
                ui.rvPaymentHistory.visibility = View.VISIBLE
                ui.btnClearHistory.visibility = View.VISIBLE
                historyAdapter?.submitList(history)
            }
        } catch (_: Throwable) {
            // Keep UI alive safely
        }
    }

    private fun showInlineInflationFallback(error: Throwable) {
        val layout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.WHITE)
            setPadding(48, 72, 48, 48)
        }
        val info = TextView(this).apply {
            text = "ASHOK SOUNDBOX Dashboard Fallback\n\nError: ${error.javaClass.simpleName}\n${error.localizedMessage ?: ""}"
            setTextColor(Color.BLACK)
            textSize = 14f
        }
        val testBtn = Button(this).apply {
            text = "🔊 टेस्ट आवाज़ चलाएं (₹500 Demo)"
            setOnClickListener { VoiceAnnouncer.announceTestPayment(this@MainActivity) }
        }
        layout.addView(info)
        layout.addView(testBtn)
        setContentView(layout)
    }
}
EOF

echo "Done! All crash-proof ASHOK SOUNDBOX (com.ashok.soundbox) project files generated cleanly."
