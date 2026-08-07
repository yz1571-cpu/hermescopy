---
name: windows-dev-setup
description: "Install dev tools on Windows — Git, Miniconda, Gradle, JDK — without admin rights."
version: 1.0.0
author: Hermes Agent
platforms: [windows]
metadata:
  hermes:
    tags: [Windows, Tool-Install, Miniconda, Gradle, JDK]
---

# Windows Dev Tool Setup

Installing common dev tools on Windows when Chocolatey has permission issues or you lack admin rights.

## Miniconda — silent install

```powershell
# Download
curl -sL -o "$HOME/Downloads/Miniconda3-latest-Windows-x86_64.exe" \
  "https://repo.anaconda.com/miniconda/Miniconda3-latest-Windows-x86_64.exe"

# Install (MUST use PowerShell Start-Process, not bash)
powershell -Command "
  Start-Process -FilePath 'C:\Users\china\Downloads\Miniconda3-latest-Windows-x86_64.exe' \
    -ArgumentList '/InstallationType=JustMe','/RegisterPython=0','/AddToPath=0','/S','/D=C:\Users\china\miniconda3' \
    -Wait
"
# Initialize for git-bash
~/miniconda3/Scripts/conda.exe init bash
```

**Pitfall**: Don't run the installer directly from git-bash/MSYS. The `/RegisterPython=0` flag gets mangled by MSYS path translation. Always wrap in `powershell -Command "Start-Process ... -Wait"`.

## Gradle — manual install

When `choco install gradle` fails (permission denied to `C:\ProgramData\chocolatey\lib-bad`):

```bash
# Download
curl -sL --max-time 180 -o "$HOME/Downloads/gradle-8.13-bin.zip" \
  "https://downloads.gradle.org/distributions/gradle-8.13-bin.zip"

# Extract
mkdir -p "$HOME/gradle"
unzip -q "$HOME/Downloads/gradle-8.13-bin.zip" -d "$HOME/gradle"

# Add to Windows user PATH (persistent, survives terminal restarts)
powershell -Command \
  "[Environment]::SetEnvironmentVariable('Path', \
    [Environment]::GetEnvironmentVariable('Path','User') + \
    ';C:\Users\china\gradle\gradle-8.13\bin', 'User')"
```

Also add to `.bashrc` for immediate use in current session:
```bash
echo 'export PATH="$HOME/gradle/gradle-8.13/bin:$PATH"' >> ~/.bashrc
```

## gsudo — single-command admin elevation

When `choco install gsudo` fails (no admin rights), download portable zip from GitHub mirror:

```bash
# Download via ghfast.top proxy (avoids DNS issues)
curl -sL -o "$HOME/Downloads/gsudo.zip" \
  "https://ghfast.top/https://github.com/gerardog/gsudo/releases/download/v2.6.1/gsudo.portable.zip"

# Extract
mkdir -p "$HOME/gsudo"
unzip -q "$HOME/Downloads/gsudo.zip" -d "$HOME/gsudo"

# Add to Windows user PATH
powershell -Command \
  "[Environment]::SetEnvironmentVariable('Path', \
    [Environment]::GetEnvironmentVariable('Path','User') + \
    ';C:\Users\china\gsudo\x64', 'User')"
```

**Usage**: `gsudo <command>` — e.g., `gsudo choco install something`. First use triggers UAC prompt, subsequent uses are cached for 5 minutes.

## pip — available via Miniconda

Miniconda ships with pip. On this machine: `pip 26.0.1` from Python 3.13 at `C:\Users\china\miniconda3`.

```bash
pip install <package>        # works directly
pip list | grep <name>       # check what's installed
```

**Pitfall**: Don't confuse the system Python 3.10/3.11 (no pip) with miniconda's Python 3.13 (has pip). If `pip` seems missing, run `~/miniconda3/Scripts/pip.exe` explicitly.

### Large package timeout workaround

Packages with heavy deps (angr, frida-tools, volatility3, torch) exceed the default 300s terminal timeout. Solutions:
1. **Background install** (preferred): `terminal(background=true, notify_on_complete=true)` — runs without blocking, notifies when done.
2. **Chinese pip mirror** (CRITICAL): Default PyPI times out from China. Always use Aliyun mirror:
   ```bash
   python -m pip install <pkg> -i https://mirrors.aliyun.com/pypi/simple/ --trusted-host mirrors.aliyun.com
   ```
3. **Split into batches**: Heavy deps (z3-solver 58MB, pypcode 14MB) can stall a single install. Split:
   ```bash
   python -m pip install volatility3 yara-python lief -i https://mirrors.aliyun.com/pypi/simple/ --trusted-host mirrors.aliyun.com
   python -m pip install angr frida-tools -i https://mirrors.aliyun.com/pypi/simple/ --trusted-host mirrors.aliyun.com
   ```
4. **Increase timeout**: `python -m pip install <pkg> --timeout 600` with `timeout=600` on the terminal call.
5. **Log output**: pipe to a file so you can check progress: `pip install <pkg> 2>&1 | tee /c/Users/china/pip_install_log.txt`

## Security / pentest tools — pip installable

```bash
# Install via Aliyun mirror (see Large package timeout workaround above)
pip install scapy              # packet construction/analysis
pip install impacket           # SMB/NTLM/Kerberos/MSSQL attack suite
pip install pycryptodome       # AES/RSA/hash crypto
pip install pwntools           # CTF/binary exploitation
pip install capstone           # disassembler framework
pip install unicorn            # CPU emulator framework
pip install volatility3        # memory forensics
pip install yara-python        # malware signature matching
pip install lief               # binary format parser (PE/ELF/MachO)
pip install pefile             # PE file parser
pip install angr               # symbolic execution engine (large, ~80MB deps)
pip install frida-tools        # dynamic instrumentation/hooking
pip install gmpy2              # fast big-number arithmetic (RSA cracking)
```

Already present: `requests`, `beautifulsoup4`, `lxml`, `curl`, `openssl`, `sympy`.

**Verify all tools**: run `python C:\Users\china\Desktop\pentest_tools_test.py` — tests 17 tools with real operations (disassembly, emulation, crypto, PE parsing).

**tshark** (Wireshark CLI): `C:\Program Files\Wireshark\tshark.exe` — needs admin for live capture.

**gsudo UAC limitation**: `gsudo.exe` triggers a UAC popup that requires a physical click. It CANNOT be used non-interactively from an automated terminal session — the command will time out waiting for the click. For scripted admin tasks, pre-authorize or use a persistent elevated shell.

**choco/winget for binary tools** (need admin via gsudo click):
```bash
# After UAC click:
choco install nmap sqlmap -y
winget install nmap
```

## Installing into Hermes Agent venv (Windows)

The Hermes venv at `C:\Users\china\AppData\Local\hermes\hermes-agent\venv\` is **stripped** — no `pip` module, no `Scripts/pip*`. To install packages (plugins, extra deps) into it, use `uv`:

```bash
uv pip install --python "C:/Users/china/AppData/Local/hermes/hermes-agent/venv/Scripts/python.exe" <package>
```

This works for PyPI packages, git repos, and local paths. Examples:

```bash
# Install a plugin from git
uv pip install --python "C:/Users/china/AppData/Local/hermes/hermes-agent/venv/Scripts/python.exe" \
  git+https://github.com/w87x/hermes-plugin-anysearch.git

# Install a PyPI package
uv pip install --python "C:/Users/china/AppData/Local/hermes/hermes-agent/venv/Scripts/python.exe" \
  some-package
```

After installing a plugin, enable it and restart:
```bash
hermes plugins enable <name>
# Then /reset or restart hermes for it to take effect
```

**Pitfall**: The path must use forward slashes or be quoted with backslashes. `uv` does not resolve MSYS-style `/c/Users/...` paths — pass Windows-native paths.

## AnySearch Web Search Plugin

Unified web search across 19 providers (Exa, Tavily, Brave, SerpAPI, DuckDuckGo, SearXNG, etc.) via one plugin.

```bash
# 1. Install into Hermes venv (see section above)
uv pip install --python "C:/Users/china/AppData/Local/hermes/hermes-agent/venv/Scripts/python.exe" \
  git+https://github.com/w87x/hermes-plugin-anysearch.git

# 2. Enable plugin
hermes plugins enable anysearch

# 3. Set as web backend
hermes config set web.backend anysearch

# 4. Get free API key (1000 req/day, no credit card)
#    Register at: https://www.anysearch.com/console/api-keys

# 5. Add key to ~/.hermes/.env
#    ANYSEARCH_API_KEY=***
```

Provides both `web_search` and `web_extract` tools. Free tier is generous enough for daily use.

## Find and delete empty directories

```bash
find "D:\path" -type d -empty -delete
```

Always run `find -type d -empty` without `-delete` first to review what will be removed.

## GPU Driver Installation — Mihomo/Clash Proxy Interference

AMD/NVIDIA web installers (small ~23MB files) download the full driver (~600MB) at runtime. If Mihomo/Clash TUN mode is active, the installer cannot reach the vendor servers and fails silently or hangs.

### Diagnosis

```bash
# Check if DNS is hijacked (198.18.x.x = Mihomo TUN mode)
nslookup amd.com
ping -n 1 amd.com

# Check GPU driver status
wmic path win32_videocontroller get name,driverversion,status /format:list

# Verify exe integrity (should start with "MZ", anything else = corrupted download)
python3 -c "f=open(r'path\to\file.exe','rb'); print(f.read(4)); f.close()"
```

### Fix

1. **Disable Mihomo/Clash** — changing DNS via `netsh interface ip set dns` does NOT help when TUN mode is active. Mihomo intercepts at the network layer before `netsh` settings apply. Must quit Mihomo entirely.
2. **Unblock downloaded exe**: `powershell -Command "Unblock-File -Path 'C:\Users\china\Downloads\file.exe'"`
3. **Re-download if corrupted**: web installer files downloaded through proxy can be truncated/corrupted. Check magic bytes — valid PE starts with `MZ` (0x4D 0x5A).
4. **Prefer full offline installer** over web installer to avoid network dependency entirely. Download from vendor site with proxy disabled.

**Pitfall**: `netsh interface ip set dns` is useless against Mihomo TUN — the proxy creates a virtual NIC that intercepts all traffic before real NIC DNS settings apply. The only fix is to disable the proxy software itself.

**Pitfall**: Running AMD installer from git-bash with `start "" "path"` or direct invocation can produce encoding errors. Use `powershell -Command "& 'path'"` or `cmd /c start` instead.

**Pitfall**: Old RadeonSoftware.exe in WindowsApps may still be running — it's the previously installed driver app, NOT the installer you just launched. Check `wmic process where "name='RadeonSoftware.exe'" get CommandLine` to distinguish.
