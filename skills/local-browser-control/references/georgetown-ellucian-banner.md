# Georgetown University — GU Experience / Ellucian Banner SaaS

## Portal & URLs

| What | URL |
|------|-----|
| Public landing | https://guexperience.georgetown.edu/ |
| Login ("Log Into GU Experience") | → redirects to experience.elluciancloud.com/gsaasproduction/ |
| SSO page | https://shibb-idp.georgetown.edu/idp/profile/SAML2/POST/SSO |
| Banner S3 SSB | https://reg-prod.georgetown.elluciancloud.com/StudentRegistrationSsb/ |
| Public class schedule | https://schedule.georgetown.edu/ |

## Login Flow

1. Navigate to guexperience.georgetown.edu
2. Click "Log Into GU Experience" → redirects to Ellucian Experience SPA
3. Ellucian redirects to shibb-idp.georgetown.edu (SAML SSO)
4. Fill `#username` (NOT `#netid`) and `#password`
5. Submit → redirects through SAML → back to experience.elluciancloud.com/gsaasproduction/

## Credentials

- NetID: yz1571
- Password: stored in memory under "乔治城 GU Experience"
- DUO 2FA may trigger after password auth

## Finding Course Search

The Ellucian Experience dashboard uses card-based navigation. Cards (Schedule of Classes, Register for Classes, etc.) are S3-hosted iframes that expand inline but don't navigate.

**Working approach** (found through public schedule page):
1. Go to https://schedule.georgetown.edu/
2. Find the "Schedule of Classes" link that points to `experience.elluciancloud.com/gsaasproduction/discover/page/all-accounts/Ellucian/Banner%20in%20Experience/BannerSearchCard/StudentRegistrationSsb/ssb/term/termSelection?mode=search`
3. Navigate there directly — this embeds the Banner SSB iframe in an Ellucian Experience page

**What fails**: Opening the Banner SSB URL directly (reg-prod.georgetown.elluciancloud.com/...) in a new page — the AngularJS term selector never populates. Needs the Ellucian Experience parent frame for SSO context.

**Fallback**: The Edge browser window is left on the login page. User can manually select term → Continue → search by subject code.

## Enrolled Courses (Fall 2026)

From the "Classes" card on the discover page:
- COSC 5200 Algorithms — Wed/Mon 11:00 PM–1:15 AM, Walsh 492
- COSC 5580 Introduction to Data Analytics — Wed 8:00 PM–11:30 PM, ICC 108
- MSFS 6588 Wargame Design & Practice — Thu 5:00 AM–8:30 AM, ICC 209B

## Advisor

Jeremy Fineman, Director of Graduate Studies — jf474@georgetown.edu

## SFS / International Relations Subject Codes

To search for courses from 外交学院 (School of Foreign Service) and related programs, look for:
- MSFS — Master of Science in Foreign Service
- GEST — Global Executive Studies
- IECO — International Economics
- IHIS — International History
- IPOL — International Policy
- Other SFS prefixes visible in the class search dropdown under "Subject"
