# Georgetown University SSO Flow

## Credentials
- NetID: yz1571
- Email: yz1571@georgetown.edu
- Same password for both

## Login Path
1. Google login → `accounts.google.com` → enter `yz1571@georgetown.edu`
2. Google recognizes Georgetown Workspace domain → redirects to `shibb-idp.georgetown.edu/idp/profile/SAML2/Redirect/SSO?execution=e1s1`
3. Georgetown SSO form: `#username` (j_username), `#password` (j_password)
4. Click `button:has-text("Sign in")` or `input[name="_eventId_proceed"]`

## Duo 2FA
After SSO credentials, Georgetown requires Duo:
- Redirects to: `api-*.duosecurity.com/prompt/*`
- Device trust question appears first: "这是您的设备吗？" (Is this your device?)
  - Click "是，这是我的设备" (Yes, this is my device)
- Then Duo prompt: "使用 Windows Hello" / "其他选项"
- **Cannot be automated** — user must approve on their desktop

## After Auth
SAML flow returns through `google.com/a/georgetown.edu/acs` → target service (Gmail, etc.)

## Service URLs
- GU Experience (course reg): `https://guexperience.georgetown.edu/`
- Gmail: `https://mail.google.com/mail/u/0/`
- GU SSO: `https://shibb-idp.georgetown.edu/idp/profile/SAML2/Redirect/SSO`

## Error: "The username you entered cannot be identified"
Occurs when password is entered in wrong field or Google session is stale. Re-fill both `#username` and `#password` on the SSO page.

## OAuth Consent
When signing into third-party apps (June Homes, etc.) via Google, an account chooser appears (`accounts.google.com/v3/signin/accountchooser`) followed by a consent page asking to grant access. Click "Continue" on the consent page. The target app opens in a new tab.
