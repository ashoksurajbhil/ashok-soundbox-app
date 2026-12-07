#!/usr/bin/env bash
set -euo pipefail

echo "Generating ASHOK SOUNDBOX (com.ashok.soundbox) Native Android Kotlin project..."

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
# 4. app/build.gradle.kts
# ------------------------------------------------------------------------------
cat << 'EOF' > app/build.gradle.kts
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

fun resolveSigningValue(envKey: String, propKey: String, defaultValue: String = ""): String {
    return System.getenv(envKey)?.takeIf { it.isNotBlank() }
        ?: keystoreProperties.getProperty(propKey)?.takeIf { it.isNotBlank() }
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
            val storeFilePath = resolveSigningValue("KEYSTORE_FILE", "storeFile", "ashok-release.keystore")
            val resolvedFile = rootProject.file(storeFilePath)
            if (resolvedFile.exists()) {
                storeFile = resolvedFile
            }
            storePassword = resolveSigningValue("KEYSTORE_PASSWORD", "storePassword")
            keyAlias = resolveSigningValue("KEY_ALIAS", "keyAlias")
            keyPassword = resolveSigningValue("KEY_PASSWORD", "keyPassword")
            enableV1Signing = true
            enableV2Signing = true
            enableV3Signing = true
        }
    }

    buildTypes {
        debug {
            isMinifyEnabled = false
            applicationIdSuffix = ".debug"
            versionNameSuffix = "-debug"
        }
        release {
            isMinifyEnabled = true
            isShrinkResources = true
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
# Keep ASHOK SOUNDBOX Activities, Services, BroadcastReceivers, Parsers, and Data Models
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

# Preserve line numbers for clean crash stack traces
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
            android:screenOrientation="portrait"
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
            android:label="@string/app_name"
            android:screenOrientation="portrait" />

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

    <!-- Deep Blue Rounded Square Background (#0D47A1) -->
    <path
        android:fillColor="#0D47A1"
        android:pathData="M0,0h108v108h-108z" />

    <!-- Subtle inner tonal depth rings for crisp launcher presence -->
    <path
        android:fillColor="#1565C0"
        android:fillAlpha="0.35"
        android:pathData="M54,12 A42,42 0 1,1 53.99,12 Z" />

    <path
        android:fillColor="#0B3B8C"
        android:fillAlpha="0.45"
        android:pathData="M54,22 A32,32 0 1,1 53.99,22 Z" />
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
    <string name="android13_tip_body">अगर Notification या SMS अनुमति ग्रे (बंद) दिखाई दे, तो नीचे "App Info खोलें" पर टैप करें → ऊपर दाईं ओर 3 डॉट (⋮) मेनू दबाएं → "Allow restricted settings" चालू करें, फिर वापस आकर अनुमति दें।</string>
    <string name="error_notification_access_required">आगे बढ़ने के लिए Notification Access चालू करना अनिवार्य है।</string>

    <!-- Main Dashboard -->
    <string name="service_active_title">साउंडबॉक्स सेवा सक्रिय है</string>
    <string name="service_active_sub">Notification Listener जुड़ा हुआ है — पेमेंट सुनने के लिए तैयार</string>
    <string name="service_inactive_title">साउंडबॉक्स सेवा बंद है</string>
    <string name="se
