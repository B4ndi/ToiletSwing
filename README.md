# Toilet Swing

Toilet Swing is an original Godot game where a rider swings a toilet from a plunger and rope to reach the last roll of paper. The game runs in portrait on iPhone.

## Swimming Hall playtest

Open `project.godot` in Godot 4.7.2 and press F5. The indoor greybox opens directly. From the starting stall, make a short drag toward a visible overhead surface and hold. Lift to fly. Holding still briefly catches a nearby surface ahead. Reach the paper at the deep-end diving platform or stay in the hall to practise. Landing on the dry deck at the deep end unlocks a retry there.

## iPhone playtest through TestFlight

The iOS preset targets `com.b4ndi.toiletswing` on Apple Developer team `R5D4WU86F7`. Once the workflow is on the default branch, open **Actions → iOS TestFlight → Run workflow** in GitHub. Leave the upload checkbox clear to compile the iPhone app on a hosted Mac without Apple credentials.

For a TestFlight upload, create an App Store Connect team API key with permission to upload builds. Create an Apple Distribution certificate and an App Store Connect provisioning profile for the bundle ID using that certificate. Export the certificate and its private key as a password-protected PKCS#12 file. In GitHub, add repository secrets under **Settings → Secrets and variables → Actions**:

- `ASC_KEY_ID` holds the API key ID.
- `ASC_ISSUER_ID` holds the team API issuer ID.
- `ASC_PRIVATE_KEY` holds the full contents of the downloaded `.p8` file.

- `IOS_DISTRIBUTION_P12` holds the base64-encoded PKCS#12 file.
- `IOS_DISTRIBUTION_PASSWORD` holds its password.
- `IOS_APP_STORE_PROFILE` holds the base64-encoded App Store Connect `.mobileprovision` file.

Run the workflow again with **Sign and upload to App Store Connect** selected. Once Apple processes the build, open **Toilet Swing → TestFlight** in App Store Connect, complete any build questions Apple shows, and add the build to an internal testing group.
