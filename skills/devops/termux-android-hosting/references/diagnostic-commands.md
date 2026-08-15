# Termux/PRoot Diagnostic Cheatsheet

## Quick Environment Check (copy-paste ready)

```bash
echo "HOME=$HOME PREFIX=$PREFIX"
echo "Kernel: $(uname -r)"
echo "Storage mounted: $(ls /storage/emulated/0/ 2>/dev/null | wc -l) items"
echo "Available termux tools:"
which termux-am termux-open termux-open-url termux-toast termux-clipboard-get termux-battery-status 2>/dev/null
```

## Expected Outputs by Environment

### PRoot-Distro (isolated)
```
HOME=/root PREFIX=
Kernel: Linux version 6.17.0-PRoot-Distro ...
Storage mounted: 0 items
Available termux tools:
/data/data/com.termux/files/usr/bin/termux-open
/data/data/com.termux/files/usr/bin/termux-open-url
```

### Native Termux (full access)
```
HOME=/data/data/com.termux/files/home PREFIX=/data/data/com.termux/files/usr
Kernel: Linux version 4.14.xxx ... (actual Android kernel)
Storage mounted: 8+ items (Alarms, Android, DCIM, Download, etc.)
Available termux tools:
/data/data/com.termux/files/usr/bin/termux-am
/data/data/com.termux/files/usr/bin/termux-toast
/data/data/com.termux/files/usr/bin/termux-clipboard-get
[... many more]
```

## Capability Test Commands

Test these to determine what works:

```bash
# URL opening (usually works in PRoot)
termux-open-url https://www.baidu.com

# Android Intent (fails in PRoot with "Could not connect to socket")
termux-am start -a android.intent.action.VIEW -d "https://www.bilibili.com"

# Clipboard (fails in PRoot with "command not found")
termux-clipboard-get

# Toast notification (fails in PRoot with "command not found")
termux-toast "Test message"
```

## Fix Script for Native Termux

When PRoot isolation blocks capabilities, tell user to run this in native Termux:

```bash
# Exit PRoot first if inside it
exit

# Install API package
pkg install -y termux-api

# Grant storage access (interactive - requires user to tap "Allow")
termux-setup-storage

# Verify
ls /storage/emulated/0/
```

Then re-enter PRoot and check if `/storage/emulated/0/` is now accessible.
