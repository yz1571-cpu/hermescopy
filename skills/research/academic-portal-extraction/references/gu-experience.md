# GU Experience Portal (Georgetown University)

## Portal
- URL: https://guexperience.georgetown.edu
- Platform: Ellucian Banner SaaS (Experience)
- Predecessor: MyAccess

## Login flow
1. Click "Log Into GU Experience" → SSO page
2. Enter NetID + password
3. "Is this your device?" → click "Yes, this is my device"
4. Redirects to dashboard (top bar shows initial, e.g. "Y")

## Finding class schedule
- Student tab → scroll down past Student Info, Transcript, Resources, Next of Kin, Veterans, International, Advisors
- "Class Schedule" card shows daily/weekly calendar view
- **"Classes" card** (below Class Schedule) contains the actual course list with details
- Extract with JS targeting section h2 text

## Fall 2026 known structure
- COSC 5200 Algorithms, COSC 5580 Intro to Data Analytics, MSFS 6588 Wargame Design & Practice
- Advisor: Jeremy Fineman, Director of Graduate Studies, jf474@georgetown.edu

## Class search (Banner SSB)

The Experience dashboard cards don't navigate to Banner class search directly. Use the public schedule page to discover deep links:

1. Go to https://schedule.georgetown.edu/
2. Find the "Schedule of Classes" link — it points to the Ellucian Experience deep link:
   `https://experience.elluciancloud.com/gsaasproduction/discover/page/all-accounts/Ellucian/Banner%20in%20Experience/BannerSearchCard/StudentRegistrationSsb/ssb/term/termSelection?mode=search`
3. Navigate directly to that URL from within the Experience session (same browser context).

The Banner SSB app loads inside an iframe from `reg-prod.georgetown.elluciancloud.com`. It's an AngularJS app. The term selection dropdown (`#term-select`) often stays empty because Angular doesn't initialize when loaded outside the proper Experience card context. If the dropdown doesn't populate after two attempts, hand off to the user — the browser is already open and authenticated.

Subjects to search for SFS (School of Foreign Service) courses: MSFS, GEST, IECO, SEST, STIA, GBUS, GHDP, GHD, etc.

## Times note
Portal displays times without explicit timezone label. Georgetown is Eastern Time (UTC-4 summer, UTC-5 winter). Verify against known class times.
