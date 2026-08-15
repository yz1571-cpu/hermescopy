# ARM64 Android APK Build (PRoot/Termux)

Building Android APKs on aarch64 without Gradle/AGP. Needed because Android SDK tools (aapt2, zipalign) ship only as x86_64 binaries.

## Prerequisites

```bash
# x86_64 emulation layer
apt install -y qemu-user-binfmt libc6-amd64-cross libstdc++6-amd64-cross

# Android SDK (build-tools 34.0.0, platforms/android-34)
# Java JDK 21, zip utility
```

## The Shim Pattern

AGP downloads its own aapt2 and runs it in **daemon mode** — shell script wrappers break this. Use a compiled C shim:

```c
#include <unistd.h>
#include <stdio.h>
extern char **environ;
int main(int argc, char *argv[]) {
    char self[4096];
    ssize_t len = readlink("/proc/self/exe", self, sizeof(self)-1);
    if (len < 0) return 1;
    self[len] = '\0';
    char orig[4120];
    snprintf(orig, sizeof(orig), "%s.orig", self);
    char **new_argv = malloc(sizeof(char*)*(argc+5));
    int i = 0;
    new_argv[i++] = "qemu-x86_64";
    new_argv[i++] = "-L";
    new_argv[i++] = "/usr/x86_64-linux-gnu";
    new_argv[i++] = orig;
    for (int j = 1; j < argc; j++) new_argv[i++] = argv[j];
    new_argv[i] = NULL;
    execve("/usr/bin/qemu-x86_64", new_argv, environ);
    return 1;
}
```

Deploy:
```bash
gcc -o shim aapt2_shim.c
# For each x86_64 tool (aapt2, zipalign):
mv "$TOOL" "${TOOL}.orig"
cp shim "$TOOL"
chmod +x "$TOOL"
```

**Wrap these tools**: aapt2, zipalign. Do NOT wrap d8 or apksigner (they're Java shell scripts, not ELF).

## Manual Build Pipeline (no Gradle)

Avoid AGP entirely — no AndroidX, no dependency resolution, no daemon issues. Pure Android SDK API only.

### Step 1: Compile resources
```bash
$AAPT2 compile --dir app/src/main/res -o build/resources.zip
```

### Step 2: Link resources (generates R.java)
```bash
$AAPT2 link -o build/base.apk \
  -I $ANDROID_HOME/platforms/android-34/android.jar \
  --manifest app/src/main/AndroidManifest.xml \
  --java build/gen \
  build/resources.zip
```

Manifest MUST have `package="com.example.app"` attribute.

### Step 3: Compile Java
```bash
javac -source 1.8 -target 1.8 \
  -classpath $ANDROID_HOME/platforms/android-34/android.jar \
  -d build/obj \
  build/gen/com/example/app/R.java \
  app/src/main/java/com/example/app/*.java
```

### Step 4: DEX
```bash
mkdir -p build/dex
$D8 --lib $ANDROID_HOME/platforms/android-34/android.jar \
  --output build/dex build/obj/com/example/app/*.class
```

### Step 5: Package APK
```bash
rm -rf build/apk && mkdir build/apk
unzip -q -o build/base.apk -d build/apk
cp build/dex/classes.dex build/apk/
cd build/apk && zip -rq ../unsigned.apk . && cd ..
```

### Step 6: Align + Sign
```bash
$ZIPALIGN -f 4 unsigned.apk aligned.apk
keytool -genkey -v -keystore debug.keystore -alias key \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -storepass android -keypass android -dname "CN=Dev"
$APKSIGNER sign --ks debug.keystore \
  --ks-pass pass:android --key-pass pass:android \
  --out app.apk aligned.apk
```

## WebView App Pattern (Rich UI without AndroidX)

For apps needing rich UI (designers, editors, dashboards), use WebView + local Python HTTP server:

```java
// MainActivity.java — no AndroidX needed
public class MainActivity extends Activity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        WebView wv = new WebView(this);
        wv.getSettings().setJavaScriptEnabled(true);
        wv.getSettings().setDomStorageEnabled(true);
        wv.setWebViewClient(new WebViewClient());
        wv.loadUrl("http://127.0.0.1:PORT");
        setContentView(wv);
    }
}
```

Manifest needs: `<uses-permission android:name="android.permission.INTERNET" />` and `android:usesCleartextTraffic="true"`.

**Architecture**: APK = thin WebView shell (~8KB). Real UI = HTML/JS served by a Python server in PRoot/Termux. This avoids all AndroidX dependency hell while enabling drag-and-drop, canvas, etc.

## Common Pitfalls

| Pitfall | Fix |
|---|---|
| `adaptive-icon` errors | Remove mipmap XML icons, use `android:icon` drawable or omit |
| `Theme.MaterialComponents.*` not found | Use `android:Theme.Material.*` (system theme, no AndroidX) |
| AGP aapt2 daemon fails | Don't use AGP; manual pipeline above |
| Shell wrapper breaks daemon mode | Use C shim (compiled ELF), not `#!/bin/sh` |
| d8 "Invalid output" | Output dir must exist before calling d8 |
| **d8 NPE on anonymous inner classes** | Extract anonymous classes to separate top-level class files |
| `apksigner --out` before APK | Flag order: `--out output.apk input.apk` |
| manifest missing package attr | Add `package="com.x.y"` to `<manifest>` tag |
| `termux-open-file` not found | Install `termux-api` pkg or use file manager manually |
| WebView file input doesn't work | Implement WebChromeClient.onShowFileChooser (see below) |
| Splash screen stays visible | Use WebViewClient.onPageFinished to hide it |

## WebView File Upload (WebChromeClient)

Android WebView's `<input type="file">` does NOT work by default. Must implement `WebChromeClient.onShowFileChooser`:

```java
package com.example.app;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebView;

public class MyChromeClient extends WebChromeClient {
    private Activity activity;
    private ValueCallback<Uri[]> fileUploadCallback;
    private static final int FILE_CHOOSER_REQUEST_CODE = 1001;

    public MyChromeClient(Activity activity) {
        this.activity = activity;
    }

    @Override
    public boolean onShowFileChooser(WebView webView, ValueCallback<Uri[]> callback, FileChooserParams params) {
        if (fileUploadCallback != null) {
            fileUploadCallback.onReceiveValue(null);
        }
        fileUploadCallback = callback;

        Intent intent = params.createIntent();
        try {
            activity.startActivityForResult(intent, FILE_CHOOSER_REQUEST_CODE);
        } catch (Exception e) {
            fileUploadCallback = null;
            return false;
        }
        return true;
    }

    public void handleActivityResult(int requestCode, int resultCode, Intent data) {
        if (requestCode == FILE_CHOOSER_REQUEST_CODE) {
            if (fileUploadCallback != null) {
                Uri[] results = null;
                if (resultCode == Activity.RESULT_OK && data != null) {
                    String dataString = data.getDataString();
                    if (dataString != null) {
                        results = new Uri[]{Uri.parse(dataString)};
                    }
                }
                fileUploadCallback.onReceiveValue(results);
                fileUploadCallback = null;
            }
        }
    }
}
```

**Critical**: MainActivity must call `chromeClient.handleActivityResult()` in its `onActivityResult` override.

## Splash Screen Pattern

Hide splash screen after page loads using WebViewClient:

```java
package com.example.app;

import android.view.View;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.FrameLayout;

public class MyWebViewClient extends WebViewClient {
    private FrameLayout splash;
    
    public void setSplash(FrameLayout s) {
        this.splash = s;
    }
    
    @Override
    public void onPageFinished(WebView view, String url) {
        super.onPageFinished(view, url);
        if (splash != null) {
            splash.setVisibility(View.GONE);
        }
    }
}
```

### D8 Compiler Crashes on Anonymous Inner Classes

**Symptom**: `NullPointerException: Cannot invoke "String.length()" because "<parameter1>" is null` when d8 processes `*.class` files containing anonymous inner classes like `MainActivity$1.class`.

**Fix**: Refactor anonymous inner classes to separate top-level classes. For example:

**Before (crashes):**
```java
// MainActivity.java
webView.setWebViewClient(new WebViewClient() {
    @Override
    public void onPageFinished(WebView view, String url) {
        splash.setVisibility(View.GONE);
    }
});
```

**After (works):**
```java
// MyWebViewClient.java (separate file)
public class MyWebViewClient extends WebViewClient {
    private FrameLayout splash;
    public void setSplash(FrameLayout s) { this.splash = s; }
    
    @Override
    public void onPageFinished(WebView view, String url) {
        super.onPageFinished(view, url);
        if (splash != null) splash.setVisibility(View.GONE);
    }
}

// MainActivity.java
MyWebViewClient client = new MyWebViewClient();
client.setSplash(splashScreen);
webView.setWebViewClient(client);
```

**Why**: The d8 dex compiler in build-tools 34.0.0 has a bug where it cannot handle certain anonymous inner class bytecode patterns generated by javac 17+. Extracting to named classes avoids the problematic bytecode sequence.

## Hermes Subprocess Error Handling

When calling Hermes from a Python backend, separate stdout and stderr to avoid mixing error traces with output:
```python
proc = subprocess.run(
    ['hermes', 'chat', '-q', message, '-Q', '--toolsets', ''],
    capture_output=True, text=True, timeout=120
)
if proc.returncode != 0:
    return {'error': proc.stderr.strip()}
reply = proc.stdout.strip()
# Strip session_id line that -Q still outputs
if reply.startswith('session_id:'):
    reply = reply.split('\n', 1)[-1].strip()
return {'reply': reply}
```

**PITFALL**: `hermes <message>` (without `chat`) treats message as subcommand and fails "invalid choice". Always use `hermes chat -q <message> -Q`.
