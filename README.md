# Operation Iron Sky

A complete 2D side-scrolling helicopter arcade game built with Godot 4.

## Run on desktop

1. Install Godot Engine 4.3 or newer.
2. Open this folder in Godot.
3. Import `project.godot`.
4. Press **F6** or the Play button to run.

## Mission 01 test checklist

1. Start **NEW GAME**.
2. Fly in four directions with the left joystick (or WASD / arrow keys); release it to hover.
3. Pick up the three friendly soldiers near Player HQ and check the passenger counter.
4. Use **FIRE** and **MISSILE** against enemy units; check that credits increase after a kill.
5. Open **DEPLOY** to purchase units, then follow the objective to destroy Enemy HQ.
6. Land at Player HQ to repair the helicopter and reload missiles. Press Up to take off.
7. Try **PARACHUTE** to deploy a passenger in the air, or land at the marked zone and use **LAND / UNLOAD**.
8. Confirm the mission-complete screen appears when Enemy HQ is destroyed.
9. Open the pause menu and verify Resume and Restart.

The helicopter has smooth acceleration, a ceiling, horizontal world bounds, pitch and facing animations, a landed/takeoff state, a heat-limited primary gun, and reloading secondary missiles. If destroyed, it respawns at Player HQ after a short timer. Friendly and enemy units advance, select valid air/ground targets, and attack HQs without friendly fire.

Ground units have the requested $0.5–$4 deployment prices and reward $1–$5 by type. Fighter and helicopter deployment prices default to $5 and $4 respectively (matching their kill rewards); each faction is limited to two fighters and three helicopters per mission. Enemy reinforcement choices use a varied random mix and only spend from their available mission budget.

## Android build

1. Install the Android SDK and JDK in Godot's Editor Settings.
2. Install the Android export templates for your Godot 4 version.
3. Open **Project > Export**.
4. Select **Android** and use a release keystore for a store-ready build.
5. Export `builds/OperationIronSky.apk`.

The project uses a 1280x720 virtual viewport stretched to the phone in landscape orientation. The downloadable test APK is debug-signed for sideloading; it is not signed for Google Play.

## Automatic Android releases and updates

Pushes to `main` create a versioned GitHub release with a new arm64 APK. The workflow increases Android's version code on each run. Install the new APK over the existing app; Android keeps its local save data when the package ID and signing key are unchanged. This is a manual APK update, not an automatic download from GitHub.

Before the workflow can publish, add the base64-encoded signing keystore used for the v0.1.0 APK as the repository Actions secret `ANDROID_KEYSTORE_BASE64`. The signing key must remain private and must not be committed to the repository. If the workflow cannot access this same key, Android will reject the APK as an update.