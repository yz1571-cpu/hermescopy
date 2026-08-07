# Device Manager App — Architecture Reference

Full source: `C:\Users\china\device_manager\app.py` (also built as `dist\DeviceManager.exe`)

## Structure

```
device_manager/
├── app.py              # Main tkinter app (~870 lines)
├── build.bat           # PyInstaller build script
├── data/               # JSON export of scan results
├── downloads/          # SSH-downloaded files (by host IP)
├── web/                # Generated GitHub Pages site
│   ├── index.html      # Dashboard (auto-generated)
│   ├── devices.json    # Device metadata
│   ├── files.json      # Downloaded file index
│   └── files/          # Copy of downloads/ for web serving
└── dist/
    └── DeviceManager.exe  # Built EXE (~18MB)
```

## Key Classes & Methods

### DeviceManagerApp (tkinter main window)
- `start_scan()` → thread → `scan_network()` → populate Treeview
- `browse_files()` → `load_files()` → SFTP listdir_attr
- `open_terminal()` / `exec_cmd()` → SSH exec_command
- `download_all()` → `recursive_download()` depth-limited
- `start_publish()` → `generate_web_data()` → `publish_to_github()`

### Core Functions
- `get_real_ips()` — parse ipconfig GBK, filter 198.18.x.x
- `try_ssh_connect(host, user, password/key)` — paramiko with timeout
- `scan_network(cidr, log_fn)` — nmap + credential brute-force
- `list_remote_files(client, path)` — SFTP with stat parsing
- `recursive_download(client, remote, local, log, depth, max_depth)` — skip dotfiles, skip >100MB
- `generate_web_data(devices, download_dir)` — JSON + HTML generation
- `publish_to_github(web_dir, log_fn)` — gh repo create + git push

## Credential List (auto-loaded)
```python
[
    {"user": "toujueshiaiagent1", "password": "12345"},  # Mac Mini
    {"user": "china", "password": "200311170710"},         # Windows PC
    {"user": "root", "password": "root"},
    {"user": "root", "password": ""},
    {"user": "admin", "password": "admin"},
]
```
Plus SSH keys: `~/.ssh/id_rsa`, `~/.ssh/id_ed25519`

## GitHub Pages HTML
Generated index.html shows:
- Stats cards: device count, SSH connected, files downloaded, total size
- Device cards with status badges
- Searchable file table with download links
- All data from devices.json + files.json embedded at build time

## Prerequisites
- `gh` CLI installed and authed (`gh auth login`)
- `git` configured (`git config --global user.name/email`)
- Python packages: paramiko, python-nmap, pyinstaller (for build)
