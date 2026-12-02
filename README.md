# Toilet Swing

Toilet Swing is an original Godot game where a rider swings a toilet from a plunger and rope to reach the last roll of paper. The game runs in portrait on iPhone.

## Giant Public Bathroom playtest

Open the project in Godot 4.7.2 and press F5. Touch the desired grip, hold to swing, drag sideways to steer, drag down to shorten the rope or up to lengthen it, and release to fly. The camera follows automatically. Reach the spherical zone around the roll at the far end. Restart returns to the stall. Each completed tutorial step is saved on the device.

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
