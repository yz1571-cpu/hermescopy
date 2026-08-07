---
name: android-reverse-engineering
description: Android APK逆向 — Frida动态插桩、JADX静态分析、加固脱壳、协议抓取、重打包。配合骁龙安卓手机实战。
tags: [android, reverse-engineering, frida, jadx, mobile, pentest, hooking]
---

# Android逆向工程 (2024-2025)

## Tool Setup
```bash
# On PC (already have frida-tools installing):
pip install frida-tools objection androguard
# jadx (Java decompiler): download from github.com/skylot/jadx
# apktool: java -jar apktool.jar
# adb: Android SDK Platform Tools

# On phone (Termux or Magisk):
# frida-server (push to /data/local/tmp, chmod 755, run as root)
# Or use Frida Gadget (no root needed)
```

---

## 1. Static Analysis with JADX

```bash
# Decompile APK
jadx-gui target.apk  # GUI mode (interactive)
jadx -d output_dir target.apk  # CLI mode
```

### jadx CLI on Windows (headless, git-bash)
The `bin/jadx` shell script may not work on Windows. Use direct java invocation:
```bash
# Download (needs VPN or proxy for github.com in China, ~110MB)
curl -L -o jadx.zip https://github.com/skylot/jadx/releases/download/v1.5.1/jadx-1.5.1.zip
unzip jadx.zip -d jadx

# Run decompile (large APK needs more heap, 4GB recommended)
java -Xmx4g -cp jadx/lib/jadx-1.5.1-all.jar jadx.cli.JadxCLI -d output_dir target.apk
# Progress: "progress: 43187 of 43214 (99%)" then "finished with errors, count: N"
# N<10 is normal for large APKs. 677MB APK with 43k classes takes ~2min on R7-6800H.
```

### JADX不可用时的Fallback（Python zipfile）
当jadx下载失败（GitHub超时等）时，用Python zipfile做基础分析：

```python
import zipfile

apk = 'target.apk'
z = zipfile.ZipFile(apk, 'r')
names = z.namelist()

# 基本信息
print(f'Total files: {len(names)}')
dirs = set(n.split('/')[0] for n in names)
print(f'Top-level: {sorted(dirs)}')

# DEX文件（字节码，需要反编译工具才能读）
dex = [n for n in names if n.endswith('.dex')]
print(f'DEX files: {dex}')

# Native库架构
libs = [n for n in z.namelist() if n.startswith('lib/')]
arch = set(n.split('/')[1] for n in libs if len(n.split('/')) > 2)
print(f'Native archs: {arch}')

# 提取特定资源文件
z.extract('assets/some_file.json', 'output_dir/')
z.close()
```

**识别APK身份技巧**：
- `@xxx` 目录 → 发布者标记
- `assets/behavior_packs/` → Minecraft
- `billing.properties` → Google Play内购
- `firebase-*.properties` → Firebase集成

# Key things to look for:
# 1. AndroidManifest.xml → exported components, permissions, intent filters
# 2. Hardcoded secrets in strings.xml or Java code
# 3. Insecure WebView settings (JS enabled, file access)
# 4. Exported activities/services/receivers (attack surface)
# 5. Custom URL schemes (deep links)
# 6. Crypto implementations (weak algorithms, hardcoded keys)
```

### Find Interesting Code Fast
```bash
# Search for secrets
grep -rn "password\|secret\|api_key\|token\|AES\|DES\|RSA" jadx_output/
# Search for SQL injection points
grep -rn "rawQuery\|execSQL\|INSERT\|SELECT" jadx_output/
# Search for intent handling
grep -rn "getIntent\|getStringExtra\|getParcelableExtra" jadx_output/
# Search for WebView
grep -rn "addJavascriptInterface\|loadUrl\|evaluateJavascript" jadx_output/
```

---

## 2. Frida Dynamic Instrumentation

### Basic Hook Setup
```bash
# Push frida-server to phone (needs root)
adb push frida-server-16.x.x-android-x86_64 /data/local/tmp/frida-server
adb shell "chmod 755 /data/local/tmp/frida-server"
adb shell "/data/local/tmp/frida-server &"

# List processes
frida-ps -U  # USB connected device
# Attach and run script
frida -U -f com.target.app -l hook.js --no-pause
```

### Essential Frida Scripts
```javascript
// Hook all methods of a class
Java.perform(function() {
    var TargetClass = Java.use("com.target.app.AuthManager");
    
    // Hook specific method
    TargetClass.checkPassword.implementation = function(password) {
        console.log("[*] checkPassword called with: " + password);
        var result = this.checkPassword(password);
        console.log("[*] Returns: " + result);
        return true;  // Force return true (bypass auth)
    };
    
    // Hook all overloads
    TargetClass.login.overloads.forEach(function(overload) {
        overload.implementation = function() {
            console.log("[*] login called with args: " + JSON.stringify(arguments));
            return this.login.apply(this, arguments);
        };
    });
});

// SSL Pinning bypass (universal)
Java.perform(function() {
    // OkHttp3
    var CertificatePinner = Java.use("okhttp3.CertificatePinner");
    CertificatePinner.check.overload('java.lang.String', 'java.util.List').implementation = function(a, b) {
        console.log("[*] SSL Pin bypass for: " + a);
        return;
    };
    
    // TrustManagerImpl
    var TrustManagerImpl = Java.use("com.android.org.conscrypt.TrustManagerImpl");
    TrustManagerImpl.verifyChain.implementation = function() {
        console.log("[*] TrustManager bypass");
        return arguments[0];
    };
});

// Decrypt encrypted SharedPreferences
Java.perform(function() {
    var AESCrypt = Java.use("com.scottyab.aescrypt.AESCrypt");
    AESCrypt.decrypt.implementation = function(password, message) {
        console.log("[*] AESCrypt.decrypt key=" + password + " msg=" + message);
        var result = this.decrypt(password, message);
        console.log("[*] Decrypted: " + result);
        return result;
    };
});
```

### Objection (Frida wrapper, no scripting needed)
```bash
# Attach to running app
objection -g com.target.app explore

# Inside objection:
android sslpinning disable
android root disable
android hooking list activities
android hooking watch class com.target.app.AuthManager
android intent launch_activity com.target.app.SecretActivity
android keystore list
android clipboard monitor
```

---

## 3. Packing/Unpacking (加固脱壳)

### Common Packers
```
360加固、腾讯乐固、梆梆加固、爱加密、娜迦加固、网易易盾
```

### Dump Dex from Memory
```javascript
// Frida script to dump loaded DEX files
Java.perform(function() {
    Java.enumerateClassLoaders({
        onMatch: function(loader) {
            try {
                var dexFiles = loader.loadedDex;
                // Or use DexFile enumeration
            } catch(e) {}
        },
        onComplete: function() {}
    });
});

// Better: use FRIDA-DEXDump
// https://github.com/hluwa/FRIDA-DEXDump
python3 frida_dexdump.py -U -n com.target.app
# Dumps all loaded DEX from memory → decompile with jadx
```

### FART (ART环境下自动脱壳)
```bash
# Modified Android with FART hooks
# Auto-dumps all classes when loaded
# Requires custom ROM or Magisk module
# Alternative: BlackDex (no root, works on most apps)
# Download: https://github.com/CodingGay/BlackDex
```

---

## 4. Traffic Interception

### Bypass Proxy Detection
```javascript
// Some apps check for proxy and refuse to connect
Java.perform(function() {
    var System = Java.use("java.lang.System");
    System.getProperty.overload("java.lang.String").implementation = function(key) {
        if (key == "http.proxyHost" || key == "http.proxyPort") return null;
        return this.getProperty(key);
    };
});
```

### MITM with Burp + Custom CA
```bash
# 1. Install Burp CA cert as system cert (needs root)
# Convert Burp cert to Android format:
openssl x509 -inform PEM -subject_hash_old -in cacert.pem | head -1
# Rename to <hash>.0 and push:
adb push cacert.pem /system/etc/security/cacerts/<hash>.0
adb shell "chmod 644 /system/etc/security/cacerts/<hash>.0"

# 2. Or use Magisk module: MagiskTrustUserCerts
# Makes user certs trusted system-wide

# 3. Or patch APK to trust user certs
# Modify network_security_config.xml:
# <network-security-config>
#   <base-config>
#     <trust-anchors>
#       <certificates src="system" />
#       <certificates src="user" />  ← ADD THIS
#     </trust-anchors>
#   </base-config>
# </network-security-config>
```

---

## 5. APK Repackaging & Patching

```bash
# 1. Decompile
apktool d target.apk -o target_src

# 2. Modify smali code
# E.g., bypass license check:
# Find: if-eqz v0, :cond_fail
# Change to: if-nez v0, :cond_fail (invert logic)

# 3. Rebuild
apktool b target_src -o patched.apk

# 4. Sign (important!)
keytool -genkey -v -keystore my.keystore -alias test -keyalg RSA -keysize 2048
jarsigner -verbose -keystore my.keystore patched.apk test
# Align:
zipalign -v 4 patched.apk final.apk

# Alternative: use apkeditor (no smali knowledge needed)
# APK Editor Pro on phone → Common Edit → modify strings/permissions
```

---

## 6. Advanced Techniques

### Native Library Hooking (JNI/so files)
```javascript
// Hook native functions with Frida
var moduleName = "libtarget.so";
var baseAddr = Module.findBaseAddress(moduleName);
var funcAddr = baseAddr.add(0x1234);  // offset from Ghidra

Interceptor.attach(funcAddr, {
    onEnter: function(args) {
        console.log("[*] native_func(" + args[0] + ", " + args[1] + ")");
        this.buf = args[0];
    },
    onLeave: function(retval) {
        console.log("[*] Return: " + retval);
        console.log("[*] Buffer: " + Memory.readUtf8String(this.buf));
    }
});

// Hook by symbol name
Interceptor.attach(Module.findExportByName("libcrypto.so", "AES_encrypt"), {
    onEnter: function(args) {
        console.log("[*] AES_encrypt key: " + hexdump(args[2], {length: 16}));
    }
});
```

### Root Detection Bypass
```javascript
// Universal root detection bypass
Java.perform(function() {
    // File.exists bypass for known root paths
    var File = Java.use("java.io.File");
    File.exists.implementation = function() {
        var path = this.getAbsolutePath();
        var blocked = ["/system/app/Superuser.apk", "/system/xbin/su", 
                       "/sbin/su", "/data/local/xbin/su"];
        if (blocked.indexOf(path) >= 0) {
            console.log("[*] Bypass root check: " + path);
            return false;
        }
        return this.exists();
    };
    
    // Runtime.exec bypass
    var Runtime = Java.use("java.lang.Runtime");
    Runtime.exec.overload("java.lang.String").implementation = function(cmd) {
        if (cmd.indexOf("su") >= 0 || cmd.indexOf("which") >= 0) {
            console.log("[*] Bypass exec: " + cmd);
            throw Java.use("java.io.IOException").$new("Not found");
        }
        return this.exec(cmd);
    };
});
```

---

## Pitfalls
- frida-server版本必须和frida-tools版本匹配（用`frida --version`确认）
- Android 14+对非SDK接口限制更严，部分hook点失效
- 加固app必须先脱壳才能有效分析
- 系统证书安装需要root或Magisk模块
- 骁龙处理器支持硬件断点调试（ARM DWT），比x86方便
- 没有root的手机用Frida Gadget模式（注入so到APK）
- **GitHub下载在国内经常超时**：jadx/apktool等工具从github.com下载可能连接超时。备选：用Python zipfile做基础分析（见§1 fallback）、找国内镜像、或用代理下载
- **商业APK（如Minecraft）源码有版权风险**：先识别APK身份再决定是否反编译
