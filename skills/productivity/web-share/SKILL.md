---
name: web-share
description: "Deploy a local file or static HTML page to a globally accessible URL. Covers temporary sharing (Cloudflare Tunnel) and permanent hosting (GitHub Pages, Netlify, Surge)."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [deploy, sharing, static-site, cloudflare, github-pages, tunnel]
    related_skills: [hermes-agent]
---

# Web Share — Local Files to Global URLs

## When to use
- User wants to share a file/page via a link anyone can open globally
- User created an HTML animation/page and wants a public URL
- User needs to quickly expose a local dev server to the internet
- User says "给我个链接", "别人能打开的链接", "deploy this", "share this online"

## Strategy Selection

| Method | Duration | Auth Required | Speed | Best For |
|--------|----------|--------------|-------|----------|
| Cloudflare Tunnel | Temp (while running) | None | ~30s | Quick sharing, demos |
| GitHub Pages | Permanent | GitHub PAT or browser login | ~3min | Permanent links |
| Netlify Drop | Permanent | Netlify token | ~1min | Permanent, no git |
| Surge.sh | Permanent | Email + password | ~1min | Permanent, simple |

## Method 1: Cloudflare Tunnel (Temporary — Recommended First)

Fastest, zero config, no accounts needed.

```bash
# 1. Start local server
cd <directory_with_files>
python -m http.server 8090 &

# 2. Create tunnel (run as background process with watch_patterns)
npx -y cloudflared tunnel --url http://localhost:8090
```

Use `terminal(background=True, watch_patterns=["https://"])` for step 2 — the tunnel URL appears in logs within ~30s.

**Access pattern**: The URL serves the root of your http.server. Access specific files via `https://<random-words>.trycloudflare.com/filename.html`.

**Limitations**:
- Link dies when your computer sleeps or you kill the process
- No custom domain
- No HTTPS cert pinning

**Pitfalls**:
- Remote browser (Browserbase) may get Error 1033 due to DNS routing — verify from the user's own device
- The `npx cloudflared` download may be slow in China; pre-download with `npm install -g cloudflared` if needed
- Use `watch_patterns` to detect the URL in logs — don't poll repeatedly

## Method 2: GitHub Pages (Permanent)

Best for permanent links. Requires GitHub authentication.

### If `gh` CLI is available:
```bash
gh repo create <name> --public --source=. --push
gh pages deploy --source=main
# URL: https://<username>.github.io/<name>/
```

### If no `gh` CLI (common on Windows):

**Option A: Git push with PAT**
```bash
cd <project_dir>
git init && git add . && git commit -m "deploy"
git remote add origin https://<PAT>@github.com/<user>/<repo>.git
git branch -M main && git push -u origin main
```
Then enable Pages in repo Settings > Pages > Source: main branch.

**Option B: Browser automation via local Edge CDP**
Use `local-browser-control` skill to operate the user's logged-in Edge:
1. Navigate to github.com/new
2. Create repo, upload file, enable Pages

### If no credentials at all:
Ask the user for a GitHub Personal Access Token:
1. Direct them to https://github.com/settings/tokens/new
2. Ask for `repo` scope
3. Use the token for git push

**Pitfalls**:
- Windows Credential Manager may not have GitHub tokens cached
- `choco install gh` needs admin/UAC — try `winget install GitHub.cli` instead
- GitHub Pages takes 1-2 minutes to propagate after push

## Method 3: Netlify Drop (Permanent, No Git)

```bash
# Zip the site
cd <project_dir>
powershell -Command "Compress-Archive -Path './*' -DestinationPath './site.zip' -Force"

# Deploy (needs NETLIFY_AUTH_TOKEN)
curl -X POST "https://api.netlify.com/api/v1/sites" \
  -H "Content-Type: application/zip" \
  --data-binary "@site.zip"
```

Without a token, returns 401. User can get one from https://app.netlify.com/user/applications#personal-access-tokens.

## Method 4: Surge.sh (Permanent)

```bash
cd <project_dir>
npx -y surge . "<custom-name>.surge.sh"
```

Requires interactive email + password registration on first use. Use `terminal(pty=True)` for the interactive prompts.

## Decision Flowchart

```
User needs a link →
  ├─ Just for today? → Cloudflare Tunnel (Method 1)
  ├─ Permanent? →
  │   ├─ Has GitHub PAT/token? → GitHub Pages (Method 2)
  │   ├─ Has Netlify token? → Netlify Drop (Method 3)
  │   └─ Nothing? → Start with Tunnel NOW, then ask user to set up permanent
  └─ Single HTML file? → All methods work, just put index.html in a folder
```

## Single-File HTML Tips

When deploying a single HTML file:
- Rename to `index.html` so it's the default page
- Put it in a folder: `mkdir deploy_dir && cp file.html deploy_dir/index.html`
- For Cloudflare Tunnel, serve the folder root — access via `/index.html` or just `/`

## Pitfalls

- **Don't overwrite existing index.html**: When deploying to an existing GitHub Pages repo, keep the new file as a separate HTML (e.g. `fly_to_you.html`) and DON'T copy it over `index.html` unless the user explicitly asks. The original page will be silently replaced.
- **curl on MSYS/Git Bash**: `--data-binary @path` may fail with Windows paths. Use relative paths after `cd` into the directory.
- **Python http.server**: Runs on all interfaces by default, so tunnel can reach it. Port conflicts: try 8090, 8080, 3000 in order.
- **Don't block on tunnel creation**: Always use `background=True` + `watch_patterns` — the tunnel takes 15-30s to establish.
- **Verify locally first**: `curl -s -o /dev/null -w "%{http_code}" http://localhost:PORT/file` before giving the user the tunnel URL.
- **User wants permanent but no creds**: Start the tunnel NOW for instant gratification, then explain permanent options. Don't make them wait through setup before seeing anything work.
- **Edge CDP launch on Windows**: Use full path `"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"` — `msedge` alone doesn't resolve in bash.
