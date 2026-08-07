"""
Restore a minimized window by title.

Usage:
    python restore_window.py [window_title]

Default title: "MuMu安卓设备"
"""

import ctypes
import sys

FindWindow = ctypes.windll.user32.FindWindowW
ShowWindowAsync = ctypes.windll.user32.ShowWindowAsync
SetForegroundWindow = ctypes.windll.user32.SetForegroundWindow

SW_RESTORE = 9  # SW_RESTORE

def restore_window(title="MuMu安卓设备"):
    hwnd = FindWindow(None, title)
    if not hwnd:
        print(f"Error: '{title}' window not found")
        sys.exit(1)

    ShowWindowAsync(hwnd, SW_RESTORE)
    ctypes.windll.user32.SetForegroundWindow(hwnd)
    print(f"Restored '{title}' (hwnd={hwnd})")


if __name__ == "__main__":
    title = sys.argv[1] if len(sys.argv) > 1 else "MuMu安卓设备"
    restore_window(title)
