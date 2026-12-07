# Toilet Swing: App Store candidate

Draft only. App Store Connect metadata has not been entered, no build has been submitted for review, and this candidate still needs hands-on iPhone testing.

This release adds five courses (50 total) and keeps existing clears, skins and swing mechanics. Levels and Skins use the new Sticker Book, and a swipe cannot select a sticker just because it ends over one. The main screen prioritizes Play/Continue; all courses are still browsable.

## Store listing draft

- **Name:** Toilet Swing
- **Subtitle:** Grab. Swing. Find the roll.
- **Suggested category:** Games / Arcade
- **Keywords:** plunger,physics,grapple,arcade,obstacle,rope,platformer

One plunger. One toilet. One last roll. Hold to grab, steer through the swing, and let go to fly. Chase better times across 50 courses, from a water park with a launch slide to a space station with a wormhole.

Finish courses to earn coins, with a bonus for your first daily clear. Every wheel spin unlocks a new outfit or toilet skin, with no duplicates. The whole game can be played offline.

## Before submitting

- **Exact build:** Run the full Godot regression suite on the release commit. Verify the signed archive has the correct bundle ID, build/version, iPhone portrait settings, opaque Shitter icon, launch storyboard and a valid [bundled privacy manifest](https://developer.apple.com/documentation/bundleresources/privacy-manifest-files). Verify that the same build is installable in internal TestFlight. Uploading for TestFlight is not submitting for public review.
- **On iPhone:** Test a fresh install, first swing, wipeout and retry, Bathroom clear and Water Park unlock. Check the restart/HUD around the notch and navigation above the home indicator. Background the app during a hold and resume. Test offline play, spin with earned coins, equip a skin, and quit/reopen. On a separate install, upgrade an existing TestFlight save and verify unlocks, coins and skins survive.
- **App Store Connect:** Confirm version, category, availability, copyright and review contact; supply actual in-game screenshots at the [required iPhone sizes](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications). Good shots: Bathroom mid-swing, Water Park slide, Orbital portal and the skin wheel. Complete [age-rating questions](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions) honestly for crude humor, cartoon crashes and the chance-based wheel. Complete [App Privacy](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/) for the exact build and resolve [export compliance](https://developer.apple.com/help/app-store-connect/manage-app-information/overview-of-export-compliance/) before review.
- **Public links:** Test the in-app privacy link and add the same public URL to App Store Connect. The draft policy is being added to the public build branch. If the repo goes private, first move it to a lasting public URL and update both the app link and App Store Connect. Provide a working [Support URL](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information) with actual contact details; verify both links while signed out.
- **SDK:** The Intel build uses Xcode 26.3, which meets the [present SDK floor](https://developer.apple.com/support/upcoming-requirements/requirement-20260428a). In April 2027, new uploads need [iOS 27 SDK or later and an iOS 15+ deployment target](https://developer.apple.com/app-store/submitting/). Recheck screenshots and launch-screen rules if the submission slips into that window.

## Review notes draft

> No login is required. From Levels, tap Play for the Bathroom. Finish it to unlock Giant Dog Groomer; levels unlock in order. Courses award the coins used in Skins. A 500-earned-coin spin awards one new, unowned cosmetic; odds are visible before spinning. There are no new in-app purchases in this build. Prior paid coins cannot fund spins. StoreKit remains only to finish eligible prior transactions. The Privacy page is accessible from the level menu.

Do not attach retired coin-pack products to this submission. Confirm the app, URLs and submitted metadata match the [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) before selecting Submit for Review.
