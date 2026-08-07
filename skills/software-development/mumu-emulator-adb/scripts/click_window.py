"""
Click MuMu emulator window at relative coordinates.
Uses Windows API mouse_event (works with OpenGL-rendered apps).

Usage:
    python click_window.py <x_ratio> <y_ratio>
    python click_window.py 0.5 0.45    # Click center-top

The x_ratio and y_ratio are relative to the Android display area
(0.0 = left/top, 1.0 = right/bottom).

Window title: "MuMu安卓设备"
Top border offset: 72px (MuMu toolbar)
Display aspect ratio: 1920:1080 (landscape)
"""

import ctypes
import time
import sys

FindWindow = ctypes.windll.user32.FindWindowW
GetWindowRect = ctypes.windll.user32.GetWindowRect
SetForegroundWindow = ctypes.windll.user32.SetForegroundWindow
SetCursorPos = ctypes.windll.user32.SetCursorPos
mouse_event = ctypes.windll.user32.mouse_event

class RECT(ctypes.Structure):
    _fields_ = [("left", ctypes.c_long), ("top", ctypes.c_long),
                ("right", ctypes.c_long), ("bottom", ctypes.c_long)]

WINDOW_TITLE = "MuMu安卓设备"
BORDER_TOP = 72  # MuMu toolbar height in pixels

def click_window(x_rel=0.5, y_rel=0.5, window_title=WINDOW_TITLE):
    hwnd = FindWindow(None, window_title)
    if not hwnd:
        print(f"Error: '{window_title}' window not found")
        print("Make sure MuMu emulator is running and the window is not minimized.")
        sys.exit(1)

    rect = RECT()
    GetWindowRect(hwnd, ctypes.byref(rect))
    win_w = rect.right - rect.left
    win_h = rect.bottom - rect.top

    if win_w < 0 or win_h < 0:
        print(f"Error: Window appears minimized (rect={rect.left},{rect.top},{rect.right},{rect.bottom})")
        print("Restore the MuMu window first, then retry.")
        sys.exit(1)

    # Android display fits to width, with top border
    disp_w = win_w
    disp_h = win_w * 1080 / 1920  # Assuming 1920x1080 aspect ratio
    border_top = BORDER_TOP

    x = int(rect.left + x_rel * disp_w)
    y = int(rect.top + border_top + y_rel * disp_h)

    print(f"Window: ({rect.left},{rect.top},{rect.right},{rect.bottom}) size={win_w}x{win_h}")
    print(f"Clicking at ({x},{y}) rel=({x_rel},{y_rel})")

    SetForegroundWindow(hwnd)
    time.sleep(0.2)
    SetCursorPos(x, y)
    time.sleep(0.1)
    # Left button down + up
    mouse_event(0x02, 0, 0, 0, 0)  # MOUSEEVENTF_LEFTDOWN
    time.sleep(0.05)
    mouse_event(0x04, 0, 0, 0, 0)  # MOUSEEVENTF_LEFTUP
    print("Clicked")


if __name__ == "__main__":
    x_rel = float(sys.argv[1]) if len(sys.argv) > 1 else 0.5
    y_rel = float(sys.argv[2]) if len(sys.argv) > 2 else 0.5
    click_window(x_rel, y_rel)
