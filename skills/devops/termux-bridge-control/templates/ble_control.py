#!/usr/bin/env python3
"""
BLE Device Control Template
Run on native Termux (not PRoot): python3 control.py [scan|connect|command]

Usage:
    python3 control.py scan                    # Discover devices
    python3 control.py connect <address>       # Connect and enumerate
    python3 control.py command <address> <hex> # Send raw command
    python3 control.py interactive <address>   # Interactive mode

Dependencies: pip install bleak
"""

import asyncio
import sys
from bleak import BleakScanner, BleakClient

# ============================================================================
# CONFIGURATION - Fill these in from your APK analysis
# ============================================================================

# Device identification (substring match on device name)
DEVICE_NAME_PATTERN = "tunebuds"  # Change to your device name

# BLE Service and Characteristic UUIDs
SERVICE_UUID = "0000ffe0-0000-1000-8000-00805f9b34fb"
CHAR_WRITE = "0000ffe1-0000-1000-8000-00805f9b34fb"      # Write commands here
CHAR_NOTIFY = "0000ffe2-0000-1000-8000-00805f9b34fb"     # Receive notifications here
CHAR_READ = "0000ffe3-0000-1000-8000-00805f9b34fb"       # Optional: read state

# Frame format constants (from protocol analysis)
MAGIC_BYTE = 0xA5
FRAME_HEADER_SIZE = 4  # magic + cmd + length(2 bytes)

# ============================================================================
# FRAME BUILDERS - Adapt these based on your protocol
# ============================================================================

def build_frame(command: int, payload: bytes = b"") -> bytes:
    """
    Build a BLE command frame.
    Adapt this based on your protocol analysis.
    
    Example formats:
      Simple: [magic, cmd, payload...]
      With length: [magic, cmd, len_lo, len_hi, payload...]
      With checksum: [magic, cmd, payload..., checksum]
    """
    # Simple format example
    frame = bytes([MAGIC_BYTE, command & 0xFF]) + payload
    
    # With length field (little-endian):
    # length = len(payload)
    # frame = bytes([MAGIC_BYTE, command & 0xFF, length & 0xFF, (length >> 8) & 0xFF]) + payload
    
    # With checksum:
    # checksum = sum(frame) & 0xFF
    # frame = frame + bytes([checksum])
    
    return frame


def parse_response(data: bytes) -> dict:
    """
    Parse a notification response.
    Return structured data for easier handling.
    """
    if len(data) < 2:
        return {"error": "Response too short", "raw": data.hex()}
    
    magic = data[0]
    command = data[1]
    payload = data[2:]
    
    return {
        "magic": magic,
        "command": command,
        "payload": payload.hex(),
        "raw": data.hex()
    }


# ============================================================================
# EXAMPLE COMMANDS - Add your device-specific commands here
# ============================================================================

def cmd_login():
    """Example: login command"""
    return build_frame(0x01, b"\x00\x00")

def cmd_sync_time():
    """Example: sync time command"""
    import time
    timestamp = int(time.time())
    payload = timestamp.to_bytes(4, 'little')
    return build_frame(0x02, payload)

def cmd_get_battery():
    """Example: get battery level"""
    return build_frame(0x03)


# ============================================================================
# CORE FUNCTIONALITY
# ============================================================================

async def scan_devices():
    """Scan for BLE devices matching the pattern"""
    print(f"Scanning for devices containing '{DEVICE_NAME_PATTERN}'...")
    devices = await BleakScanner.discover(timeout=5.0)
    
    found = []
    for device in devices:
        name = device.name or ""
        if DEVICE_NAME_PATTERN.lower() in name.lower():
            print(f"  Found: {name} [{device.address}]")
            found.append((device.address, name))
    
    if not found:
        print("No matching devices found. All devices:")
        for device in devices:
            print(f"  {device.name or 'Unknown'} [{device.address}]")
    
    return found


async def connect_and_enumerate(address: str):
    """Connect to device and list all services/characteristics"""
    print(f"Connecting to {address}...")
    
    async with BleakClient(address) as client:
        print(f"Connected: {client.is_connected}")
        print("\nServices:")
        
        for service in client.services:
            print(f"\n  Service: {service.uuid}")
            print(f"    Description: {service.description}")
            
            for char in service.characteristics:
                props = ", ".join(char.properties)
                print(f"    Characteristic: {char.uuid}")
                print(f"      Properties: {props}")
                print(f"      Description: {char.description}")
                
                # Try to read if readable
                if "read" in char.properties:
                    try:
                        value = await client.read_gatt_char(char.uuid)
                        print(f"      Value: {value.hex()}")
                    except Exception as e:
                        print(f"      Value: (unreadable: {e})")


async def send_command(address: str, hex_command: str):
    """Send a raw hex command to the device"""
    data = bytes.fromhex(hex_command.replace(" ", ""))
    print(f"Sending: {data.hex()}")
    
    responses = []
    
    def notification_handler(sender, data):
        parsed = parse_response(data)
        print(f"Response: {parsed}")
        responses.append(parsed)
    
    async with BleakClient(address) as client:
        # Subscribe to notifications
        try:
            await client.start_notify(CHAR_NOTIFY, notification_handler)
            print(f"Subscribed to notifications on {CHAR_NOTIFY}")
        except Exception as e:
            print(f"Warning: Could not subscribe to notifications: {e}")
        
        # Send command
        try:
            await client.write_gatt_char(CHAR_WRITE, data, response=True)
            print("Command sent successfully")
        except Exception as e:
            print(f"Error sending command: {e}")
            return
        
        # Wait for response
        print("Waiting for response (3 seconds)...")
        await asyncio.sleep(3)
        
        if not responses:
            print("No response received")


async def interactive_mode(address: str):
    """Interactive command-line interface"""
    print(f"Interactive mode with {address}")
    print("Commands:")
    print("  scan              - Scan for devices")
    print("  send <hex>        - Send raw hex command")
    print("  login             - Send login command")
    print("  sync              - Send sync time command")
    print("  battery           - Get battery level")
    print("  help              - Show this help")
    print("  quit              - Exit")
    
    async with BleakClient(address) as client:
        print(f"\nConnected: {client.is_connected}")
        
        # Subscribe to notifications
        def notification_handler(sender, data):
            parsed = parse_response(data)
            print(f"\n[Notification] {parsed}")
        
        try:
            await client.start_notify(CHAR_NOTIFY, notification_handler)
            print("Listening for notifications...")
        except Exception as e:
            print(f"Warning: {e}")
        
        while True:
            try:
                cmd = input("\n> ").strip().lower()
                
                if cmd == "quit" or cmd == "exit":
                    break
                elif cmd == "help":
                    print("Commands: scan, send <hex>, login, sync, battery, help, quit")
                elif cmd == "login":
                    await client.write_gatt_char(CHAR_WRITE, cmd_login())
                    print("Login command sent")
                elif cmd == "sync":
                    await client.write_gatt_char(CHAR_WRITE, cmd_sync_time())
                    print("Sync command sent")
                elif cmd == "battery":
                    await client.write_gatt_char(CHAR_WRITE, cmd_get_battery())
                    print("Battery query sent")
                elif cmd.startswith("send "):
                    hex_data = cmd[5:].strip()
                    try:
                        data = bytes.fromhex(hex_data.replace(" ", ""))
                        await client.write_gatt_char(CHAR_WRITE, data)
                        print(f"Sent: {data.hex()}")
                    except ValueError:
                        print("Invalid hex string")
                else:
                    print("Unknown command. Type 'help' for options.")
                    
            except KeyboardInterrupt:
                break
            except EOFError:
                break
            except Exception as e:
                print(f"Error: {e}")


# ============================================================================
# MAIN
# ============================================================================

async def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return
    
    action = sys.argv[1].lower()
    
    if action == "scan":
        await scan_devices()
    
    elif action == "connect":
        if len(sys.argv) < 3:
            print("Usage: python3 control.py connect <address>")
            return
        await connect_and_enumerate(sys.argv[2])
    
    elif action == "command":
        if len(sys.argv) < 4:
            print("Usage: python3 control.py command <address> <hex>")
            return
        await send_command(sys.argv[2], sys.argv[3])
    
    elif action == "interactive":
        if len(sys.argv) < 3:
            print("Usage: python3 control.py interactive <address>")
            return
        await interactive_mode(sys.argv[2])
    
    else:
        print(f"Unknown action: {action}")
        print(__doc__)


if __name__ == "__main__":
    asyncio.run(main())
