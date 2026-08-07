---
name: android-apk-build-windows
description: "Use when building Android APK on Windows with Gradle."
tags: [android, apk, gradle, kotlin, windows, build]
---

# Android APK Build on Windows

Build Android apps from source on Windows without Android Studio GUI.

## Prerequisites

- **Android SDK**: `C:\Users\china\AppData\Local\Android\Sdk` (platforms: android-33, android-34, android-35)
- **Build tools**: `C:\Users\china\AppData\Local\Android\Sdk\build-tools\35.0.0`
- **Gradle**: `C:\Users\china\gradle\gradle-8.13\bin\gradle`
- **JDK 21**: `C:\Program Files\Java\jdk-21`

## Project Structure

```
android_app/
├── app/
│   ├── build.gradle.kts
│   └── src/main/
│       ├── AndroidManifest.xml
│       ├── java/com/example/app/
│       │   └── MainActivity.kt
│       └── res/
│           ├── drawable/
│           ├── mipmap-hdpi/
│           └── values/colors.xml
├── build.gradle.kts
├── settings.gradle.kts
├── gradle.properties         # CRITICAL
└── local.properties
```

## Critical Config Files

### gradle.properties (MUST have)
```properties
android.useAndroidX=true
android.enableJetifier=true
org.gradle.jvmargs=-Xmx2048m
kotlin.code.style=official
```
**Pitfall**: Missing `android.useAndroidX=true` → `checkDebugAarMetadata` fails.

### local.properties
```properties
sdk.dir=C\:\\Users\\china\\AppData\\Local\\Android\\Sdk
```

### settings.gradle.kts (Aliyun mirror for China)
```kotlin
pluginManagement {
    repositories {
        maven { url = uri("https://maven.aliyun.com/repository/gradle-plugin") }
        maven { url = uri("https://maven.aliyun.com/repository/google") }
        maven { url = uri("https://maven.aliyun.com/repository/public") }
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.PREFER_SETTINGS)
    repositories {
        maven { url = uri("https://maven.aliyun.com/repository/google") }
        maven { url = uri("https://maven.aliyun.com/repository/public") }
        google()
        mavenCentral()
    }
}
rootProject.name = "MyApp"
include(":app")
```

### app/build.gradle.kts
```kotlin
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}
android {
    namespace = "com.example.app"
    compileSdk = 34
    defaultConfig {
        applicationId = "com.example.app"
        minSdk = 26; targetSdk = 34
        versionCode = 1; versionName = "1.0"
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }
}
dependencies {
    implementation("androidx.core:core-ktx:1.12.0")
    implementation("androidx.appcompat:appcompat:1.6.1")
}
```

### Root build.gradle.kts
```kotlin
plugins {
    id("com.android.application") version "8.2.0" apply false
    id("org.jetbrains.kotlin.android") version "1.9.20" apply false
}
```

## Build Command

```bash
export ANDROID_HOME="C:/Users/china/AppData/Local/Android/Sdk"
export JAVA_HOME="C:/Program Files/Java/jdk-21"
cd /path/to/project
"C:/Users/china/gradle/gradle-8.13/bin/gradle" clean assembleDebug --no-daemon 2>&1
```

**Always use `--no-daemon`**: Gradle daemon hangs on Windows silently.

**Output**: `app/build/outputs/apk/debug/app-debug.apk`

## Pitfalls

### 1. "resource mipmap/ic_launcher not found"
Create minimal icon: `res/values/colors.xml`, `res/drawable/ic_launcher_foreground.xml`, `res/mipmap-hdpi/ic_launcher.xml`. See `references/icon-resources.xml` for templates.

### 2. TLS handshake failure (DNS hijacking)
Mihomo/Clash TUN mode hijacks DNS → Gradle can't download deps.
- **Kill**: `gsudo taskkill /F /IM mihomo.exe` (normal taskkill = "Access Denied")
- **Verify**: `nslookup maven.aliyun.com` should return 117.33.x.x, NOT 198.18.x.x
- **Pitfall**: `netsh interface ip set dns` does NOT fix TUN hijacking. Must kill process.

### 3. Gradle daemon hangs
Always use `--no-daemon`. Background=true + notify_on_complete=true for long builds.

### 4. "tools:" prefix in manifest
Add: `xmlns:tools="http://schemas.android.com/tools"` to `<manifest>` tag.

### 5. SecurityException on foregroundServiceType="specialUse" (Android 14+, API 34)
Using `foregroundServiceType="specialUse"` requires BOTH:
- `android.permission.FOREGROUND_SERVICE_SPECIAL_USE` in manifest
- A `<property android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE" android:value="..."/>` inside the `<service>` tag

Without both, the app crashes immediately with `SecurityException: Starting FGS with type specialUse requires permissions: FOREGROUND_SERVICE_SPECIAL_USE`.

**Fix**: Use `foregroundServiceType="dataSync"` instead — it only needs `FOREGROUND_SERVICE_DATA_SYNC` permission (no property tag). For SSH/shell servers, dataSync is semantically correct.

On API 34+, `startForeground()` also needs the type as third arg:
```kotlin
startForeground(1, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
```

Also add `POST_NOTIFICATIONS` permission for Android 13+ notification display.

**Confirmed working on Android 16 (API 36)**: targetSdk=34 APK with `dataSync` fix installs and runs fine on Android 16. The `specialUse` crash reproduces identically on Android 16.

## Verify APK

```bash
AAPT="C:/Users/china/AppData/Local/Android/Sdk/build-tools/35.0.0/aapt"
"$AAPT" dump badging app/build/outputs/apk/debug/app-debug.apk
"$AAPT" dump permissions app/build/outputs/apk/debug/app-debug.apk
```

## Install

```bash
adb install app/build/outputs/apk/debug/app-debug.apk
# Or copy to Desktop for manual transfer
```

## Foreground SSH Service Pattern

Android app starting a TCP shell server for remote control:
- **MainActivity**: permissions + UI
- **Service**: ServerSocket on port 8022, command dispatch
- **BootReceiver**: auto-start on boot
- Use `foregroundServiceType="dataSync"` (NOT `specialUse` — see pitfall #5)
- `startForeground()` on API 34+ needs the third arg: `ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC`
- Required manifest permissions: `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC`, `POST_NOTIFICATIONS` (Android 13+)
