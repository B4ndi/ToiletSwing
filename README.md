# Toilet Swing

Toilet Swing is an original Godot game where a rider swings a toilet from a plunger and rope to reach the last roll of paper. The game runs in portrait on iPhone.

## Open the project

Import the root `project.godot` in Godot 4.7.2 and press F5. Public Baths opens first. Its start card also opens **Folded Bathhouse**, **Plunge Park**, and **The Lido**.

Each course opens in Shitter’s stall. Tap once to skip the intro, then tap **Start**. Hold anywhere to catch the highlighted beam. Lift to fly and hold again for the next catch. You can keep your thumb in the same spot. On a keyboard, **R** restarts the course.

The camera turns into the next opening as the rope tightens. A rising wind tone and the thickening rope mark the release window. A fast upswing can send Shitter into a spin or flip. In the Folded Bathhouse, holding longer at the northern crossing opens the high line. A low sea-green pipe can catch a short swing. Both larger courses let you keep swinging after collecting the roll.

## Courses

- **Bathhouse**. A sheltered cubicle introduces the plunger and the missing roll. Swing across an open pool under the barrel vault and touch down inside the painted circle by the linen hatch.
- **Folded Bathhouse**. Burst through the stall roof, bank around the ventilation tower and break the archive glass at speed. A high pipe cuts across the northern bend. The pump galleries reconnect below the balconies.
- **The Lido**. The water park greybox has two connected basins, a continuous dry deck, a covered wave deck, an open rescue bridge and a high dive. Enter beside the changing rooms.
- **Water park**. An S-curve through wave pools, a slide tower, and a raised linen deck. Bank between the gold beams, cut down the middle on smaller orange targets, or use shore anchors and dry checkpoints to recover.

`Bathroom.gd` contains shared swing, collision, rider, and camera logic alongside the bathhouse setup. `Waterpark.gd` extends it and builds the water park. The project includes the rider material and the tile and water shaders.

## Level design notes

Use the [level design framework](docs/level-design-framework.md) and plan each course before building. [Plunge Park’s seven-beat plan](docs/plunge-park-plan.md) is the first application. See the [swing-course layout briefs](docs/swing-level-design.md) for research, route designs for the nine planned courses, and blockout checks. A Safari playtest package was exported separately.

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
