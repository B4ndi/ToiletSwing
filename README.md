# Toilet Swing

Toilet Swing is an original Godot game where a rider swings a toilet from a plunger and rope to reach the last roll of paper. The prototype targets portrait screens and is intended for eventual iPhone playtesting.

## Open the project

Import the root `project.godot` in Godot 4.7.2 and press F5. The bathhouse opens first. Choose **Try the water park** to open the second course.

Press **Start** to get ready. The rider stays still until your first shot attaches. Click or touch and hold a surface to fire, drag sideways to steer, drag down to shorten the rope, and release to fly. On a keyboard, press **R** to restart.

## Courses

- **Bathhouse**. A sheltered cubicle introduces the plunger and the missing roll. Swing across an open pool under the barrel vault and touch down inside the painted circle by the linen hatch.
- **Water park**. An early blockout with offset flumes and a side launch deck. Use it to explore how speed carries across the open space between slides.

`Bathroom.gd` contains shared swing, collision, rider, and camera logic alongside the bathhouse setup. `Waterpark.gd` extends it and builds the water park. The project includes the rider material and the tile and water shaders.

## Level design notes

Give each course a distinct footprint, a route players can read from the chase camera, and room to change direction or recover a missed release. Use height and optional paths to reward exploration. Start in places where a toilet is ordinary, then make the premise increasingly absurd.

| Course idea | Layout and traversal hook |
| --- | --- |
| Shopping centre | Wrap balconies around a multilevel atrium and catch a moving glass lift. The cinema lobby offers another approach. |
| Festival square | Loop above the stalls around the square and use the lighting rigs to reach the stage. |
| Construction site | Swing across an excavation from a rotating crane. Scaffolding along the edge offers a series of shorter swings. |
| Cruise ship | Use both sides of the superstructure and time releases as the deck rolls. |
| Car wash | Follow a horseshoe around moving brushes or use a maintenance passage to approach the dryer. |
| Museum | Explore galleries off a central foyer and swing through a whale skeleton or around it. |
| Haunted house | Connect the ballroom and conservatory by a window and upper corridor. Rope tension moves the chandelier anchor. |
| Space station | Explore modules above and below a central hub and change direction in low gravity. |
| Rocket launch | Build speed around the launch tower, catch the rising rocket, then release toward a service platform. |

The future courses are layout concepts. A Safari playtest package was exported separately.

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
