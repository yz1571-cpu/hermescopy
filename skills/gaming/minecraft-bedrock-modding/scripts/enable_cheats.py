"""
Enable cheats in Minecraft Bedrock level.dat file.

Edits the binary NBT data to set:
  - commandsEnabled = 1
  - cheatsEnabled = 1

Usage:
    python enable_cheats.py <path_to_level.dat>
    python enable_cheats.py "C:/Users/china/Desktop/level.dat"

If no argument is given, defaults to "C:/Users/china/Desktop/level.dat".

Bedrock NBT format (little-endian):
  Byte tag = 0x01 (tag type) + 2-byte name length (LE) + name string + 1-byte value

The script searches for byte tags named "commandsEnabled" and "cheatsEnabled"
and sets their value to 1.

IMPORTANT: The Minecraft world must NOT be running when editing level.dat,
or the game will overwrite the changes on save.
"""

import struct
import sys
import shutil


def enable_cheats(filepath):
    # Backup original
    backup = filepath + ".bak"
    shutil.copy2(filepath, backup)
    print(f"Backup saved: {backup}")

    with open(filepath, "rb") as f:
        data = bytearray(f.read())

    targets = [b"commandsEnabled", b"cheatsEnabled"]
    found_count = 0

    for target in targets:
        idx = 0
        while True:
            idx = data.find(target, idx)
            if idx == -1:
                print(f"'{target.decode()}' not found in level.dat")
                break

            # Check if preceded by the name length (2 bytes LE = len of string)
            name_len = len(target)
            if idx >= 2:
                expected_len = struct.unpack_from("<H", data, idx - 2)[0]
                if expected_len == name_len:
                    # The value byte is right after the name string
                    value_offset = idx + name_len
                    old_val = data[value_offset]
                    print(f"Found '{target.decode()}' at offset {idx}, current value = {old_val}")

                    # Check if there's a tag type byte before the length
                    if idx >= 3:
                        tag_type = data[idx - 3]
                        print(f"  Tag type: {tag_type} (1=Byte)")
                        if tag_type == 0x01:  # Byte tag
                            data[value_offset] = 1
                            print(f"  -> Set to 1 (enabled)")
                            found_count += 1
                    else:
                        data[value_offset] = 1
                        print(f"  -> Set to 1 (enabled)")
                        found_count += 1

            idx += 1

    with open(filepath, "wb") as f:
        f.write(data)

    if found_count > 0:
        print(f"\nDone! {found_count} field(s) updated - cheats and commands enabled.")
    else:
        print("\nWarning: No cheat fields were found. The level.dat format may differ.")


if __name__ == "__main__":
    filepath = sys.argv[1] if len(sys.argv) > 1 else "C:/Users/china/Desktop/level.dat"
    enable_cheats(filepath)
