# Email Account Configuration (张洋溢)

## Georgetown University Mail
- **Email**: yz1571@georgetown.edu
- **Type**: Google Workspace (Gmail backend)
- **Web Access**: https://mail.google.com/ → SSO redirects to Georgetown Shibboleth
- **Auth**: NetID yz1571 + password → Georgetown SSO → Duo 2FA
- **IMAP**: imap.gmail.com:993 (requires App Password from Google Account → Security → App Passwords)
- **SMTP**: smtp.gmail.com:465 (requires same App Password)
- **Note**: Regular password does NOT work for IMAP/SMTP — must use App Password

## QQ Mail
- **Email**: 2936745@qq.com (note: 2936745, NOT 2936475 — user gave wrong number initially)
- **Web Access**: https://mail.qq.com/ → QR scan or password login
- **IMAP**: imap.qq.com:993 (must enable IMAP/SMTP service in Settings → Account)
- **SMTP**: smtp.qq.com:465/587
- **Auth Code**: Generate from QQ Mail Settings → Account → IMAP/SMTP → Generate Authorization Code
- **Previous attempts**: Auth code `leqwlfbmucktbifb` and `yengqvdxfddvbhgf` both failed — service likely not enabled or DNS blocked

## Network Restriction
Terminal/execute_code environment has fake DNS (all hosts → 198.18.x.x). IMAP/SMTP will not work from execute_code or cron. Use browser-based webmail access instead for all email operations.

## Browser-based Email Access
- Start Edge with CDP (see windows-browser-automation skill)
- Gmail: works after SSO + Duo approval (Duo prompt appears on user's desktop)
- QQ Mail: user must log in once; cookies persist across browser restarts
